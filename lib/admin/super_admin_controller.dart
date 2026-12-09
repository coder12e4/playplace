import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';

class SuperAdminController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final packages = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final admins = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final buses = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final drivers = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final invitations = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final isLoading = false.obs;
  final loadError = ''.obs;

  int get activeAdminCount => admins.where((d) => d.data()['active'] == true).length;
  int get pendingAdminCount => admins.where((d) => d.data()['approvalStatus'] == 'pending').length;
  int get activeBusCount => buses.where((d) => d.data()['active'] == true).length;
  int get activeDriverCount => drivers.where((d) => d.data()['active'] == true &&
      d.data()['status'] == 'approved').length;

  @override
  void onInit() { super.onInit(); refreshAll(); }

  Future<void> refreshAll() async {
    isLoading.value = true;
    loadError.value = '';
    final errors = <String>[];
    await Future.wait([
      _db.collection('subscriptionPackages').orderBy('createdAt', descending: true).get()
          .then((v) => packages.assignAll(v.docs))
          .catchError((Object e) { errors.add('Packages: $e'); }),
      _db.collection('admins').get().then((v) {
        admins.assignAll(v.docs);
        admins.sort((a, b) {
          final ad = a.data()['createdAt'], bd = b.data()['createdAt'];
          final am = ad is Timestamp ? ad.millisecondsSinceEpoch : 0;
          final bm = bd is Timestamp ? bd.millisecondsSinceEpoch : 0;
          return bm.compareTo(am);
        });
      }).catchError((Object e) { errors.add('Admin accounts: $e'); }),
      _db.collection('buses').get().then((v) => buses.assignAll(v.docs))
          .catchError((Object e) { errors.add('Buses: $e'); }),
      _db.collection('driverProfiles').get().then((v) => drivers.assignAll(v.docs))
          .catchError((Object e) { errors.add('Driver profiles: $e'); }),
      _db.collection('adminInvites').where('status', isEqualTo: 'pending').get()
          .then((v) => invitations.assignAll(v.docs))
          .catchError((Object e) { errors.add('Invitations: $e'); }),
    ]);
    if (errors.isNotEmpty) {
      loadError.value = errors.join('\\n');
      _error('Some Super Admin data could not be loaded', errors.join('\\n'));
    }
    isLoading.value = false;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> busesForAdmin(String adminUid) =>
      buses.where((b) => b.data()['createdBy'] == adminUid ||
          b.data()['adminUid'] == adminUid || b.data()['ownerUid'] == adminUid).toList();

  List<QueryDocumentSnapshot<Map<String, dynamic>>> driversForAdmin(String adminUid) {
    final ownedBusIds = busesForAdmin(adminUid).map((b) => b.id).toSet();
    return drivers.where((d) => d.data()['createdBy'] == adminUid ||
        d.data()['assignedBy'] == adminUid ||
        ownedBusIds.contains(d.data()['busId']?.toString())).toList();
  }

  String subscriptionState(Map<String, dynamic> data) {
    final sub = data['subscription'] is Map
        ? Map<String, dynamic>.from(data['subscription']) : <String, dynamic>{};
    final expiry = sub['expiresAt'];
    if (expiry is Timestamp && expiry.toDate().isBefore(DateTime.now())) return 'Expired';
    if (data['active'] != true) return data['approvalStatus'] == 'pending' ? 'Pending approval' : 'Inactive';
    if (sub.isEmpty) return 'No subscription';
    return (sub['status'] ?? 'Active').toString();
  }

  Future<bool> savePackage({String? id, required String name, required double price,
    required int durationDays, required int maxBuses, required List<String> features,
    required bool active}) async {
    try {
      final data = {'name': name.trim(), 'price': price, 'durationDays': durationDays,
        'maxBuses': maxBuses, 'features': features, 'active': active,
        'updatedAt': FieldValue.serverTimestamp()};
      final col = _db.collection('subscriptionPackages');
      if (id == null) {
        await col.add({...data, 'createdAt': FieldValue.serverTimestamp()});
      } else { await col.doc(id).update(data); }
      await refreshAll();
      return true;
    } catch (e) { _error('Could not save package', e); return false; }
  }

  Future<void> togglePackage(QueryDocumentSnapshot<Map<String, dynamic>> item) async {
    try {
      await item.reference.update({'active': item.data()['active'] != true,
        'updatedAt': FieldValue.serverTimestamp()});
      await refreshAll();
    } catch (e) { _error('Could not update package', e); }
  }

  Future<void> deletePackage(QueryDocumentSnapshot<Map<String, dynamic>> item) async {
    try { await item.reference.delete(); await refreshAll(); }
    catch (e) { _error('Could not delete package', e); }
  }

  Future<void> approveAdmin(QueryDocumentSnapshot<Map<String, dynamic>> item, bool approve) async {
    try {
      final data = item.data();
      final subscription = data['subscription'] is Map
          ? Map<String, dynamic>.from(data['subscription']) : <String, dynamic>{};
      final now = DateTime.now();
      final durationDays = (subscription['durationDays'] as num?)?.toInt() ?? 30;
      if (approve && subscription.isNotEmpty) {
        subscription['status'] = 'active';
        subscription['startedAt'] = Timestamp.fromDate(now);
        subscription['expiresAt'] = Timestamp.fromDate(now.add(Duration(days: durationDays)));
      }
      await item.reference.update({
        'active': approve,
        'approvalStatus': approve ? 'approved' : 'rejected',
        'paymentStatus': approve ? 'verified_by_super_admin' : 'not_approved',
        if (subscription.isNotEmpty) 'subscription': subscription,
        (approve ? 'approvedAt' : 'rejectedAt'): FieldValue.serverTimestamp(),
        'reviewedBy': FirebaseAuth.instance.currentUser?.uid,
      });
      await refreshAll();
    } catch (e) { _error('Could not update administrator', e); }
  }

  Future<void> toggleAdmin(QueryDocumentSnapshot<Map<String, dynamic>> item) async {
    try {
      await item.reference.update({'active': item.data()['active'] != true});
      await refreshAll();
    } catch (e) { _error('Could not change administrator status', e); }
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> activePackages() async {
    final result = await _db.collection('subscriptionPackages').where('active', isEqualTo: true).get();
    return result.docs;
  }

  Future<bool> assignPackage(QueryDocumentSnapshot<Map<String, dynamic>> admin,
      QueryDocumentSnapshot<Map<String, dynamic>> package) async {
    try {
      final data = package.data();
      final days = (data['durationDays'] as num?)?.toInt() ?? 30;
      final now = DateTime.now();
      await admin.reference.update({'subscription': {
        'packageId': package.id, 'packageName': data['name'], 'price': data['price'],
        'durationDays': days, 'maxBuses': data['maxBuses'],
        'features': data['features'] ?? [], 'startedAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(now.add(Duration(days: days))), 'status': 'active'
      }});
      await refreshAll();
      return true;
    } catch (e) { _error('Could not assign subscription', e); return false; }
  }

  Future<void> deleteInvitation(QueryDocumentSnapshot<Map<String, dynamic>> item) async {
    try { await item.reference.delete(); await refreshAll(); }
    catch (e) { _error('Could not delete invitation', e); }
  }

  Future<void> signOut() async {
    try { await FirebaseAuth.instance.signOut(); Get.offAllNamed('/admin'); }
    catch (e) { _error('Could not sign out', e); }
  }

  void _error(String title, Object error) => Get.snackbar(title, error.toString(),
    snackPosition: SnackPosition.BOTTOM, backgroundColor: const Color(0xFFFFE9E9),
    colorText: const Color(0xFF7A2424), margin: const EdgeInsets.all(12));
}