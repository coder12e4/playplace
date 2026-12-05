import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import '../firebase_options.dart';

class AdminController extends GetxController {
  final buses = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final drivers = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final driverInvites = <QueryDocumentSnapshot<Map<String, dynamic>>>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final error = ''.obs;
  Timer? _poller;

  final _db = FirebaseFirestore.instance;
  String get _adminUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    refreshAll();
    _poller = Timer.periodic(const Duration(seconds: 20), (_) => refreshAll());
  }

  Future<void> refreshAll() async {
    if (isLoading.value) return;
    isLoading.value = true;
    error.value = '';
    try {
      final results = await Future.wait([
        _db.collection('buses').orderBy('createdAt', descending: true).get(),
        _db.collection('driverProfiles').orderBy('createdAt', descending: true).get(),
        _db.collection('driverInvites').orderBy('createdAt', descending: true).get(),
      ]);
      buses.assignAll(results[0].docs);
      drivers.assignAll(results[1].docs);
      driverInvites.assignAll(results[2].docs);
    } catch (e) {
      error.value = 'Could not load fleet data: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshBuses() => refreshAll();

  Future<void> saveBus({
    String? id,
    required String busNumber,
    required String registrationNumber,
    required String routeName,
    required String driverName,
    required String driverPhone,
    String? driverUid,
    required bool active,
  }) async {
    final number = busNumber.trim();
    final registration = registrationNumber.trim().toUpperCase();
    if (number.isEmpty || registration.isEmpty) {
      throw ArgumentError('Bus number and registration number are required.');
    }
    final duplicateNumber = await _db.collection('buses')
        .where('busNumber', isEqualTo: number).get();
    if (duplicateNumber.docs.any((doc) => doc.id != id)) {
      throw ArgumentError('This bus number is already registered.');
    }
    final duplicateRegistration = await _db.collection('buses')
        .where('registrationNumber', isEqualTo: registration).get();
    if (duplicateRegistration.docs.any((doc) => doc.id != id)) {
      throw ArgumentError('This vehicle registration number is already registered.');
    }

    String assignedDriverName = driverName.trim();
    String assignedDriverPhone = driverPhone.trim();
    if (driverUid != null && driverUid.trim().isNotEmpty) {
      final driver = await _db.collection('driverProfiles').doc(driverUid).get();
      if (!driver.exists || driver.data()?['status'] != 'approved' || driver.data()?['active'] == false) {
        throw StateError('Only an approved, enabled driver can be assigned to a bus.');
      }
      assignedDriverName = driver.data()?['name']?.toString() ?? assignedDriverName;
      assignedDriverPhone = driver.data()?['phone']?.toString() ?? assignedDriverPhone;
    }
    final data = <String, dynamic>{
      'busNumber': number,
      'registrationNumber': registration,
      'routeName': routeName.trim(),
      'driverName': assignedDriverName,
      'driverPhone': assignedDriverPhone,
      'driverUid': (driverUid?.trim().isEmpty ?? true) ? null : driverUid!.trim(),
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final ref = _db.collection('buses');
    final busRef = id == null ? ref.doc() : ref.doc(id);
    String? previousDriverUid;
    if (id != null) {
      final previousBus = await busRef.get();
      previousDriverUid = previousBus.data()?['driverUid']?.toString();
    }
    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      data['createdBy'] = _adminUid;
    }
    await busRef.set(data, SetOptions(merge: true));

    final selectedDriverUid = driverUid?.trim();
    if (previousDriverUid != null && previousDriverUid.isNotEmpty &&
        previousDriverUid != selectedDriverUid) {
      await _db.collection('driverProfiles').doc(previousDriverUid).update({
        'busId': FieldValue.delete(),
        'busNumber': FieldValue.delete(),
        'routeName': FieldValue.delete(),
        'unassignedAt': FieldValue.serverTimestamp(),
      });
    }
    if (selectedDriverUid != null && selectedDriverUid.isNotEmpty) {
      await _db.collection('driverProfiles').doc(selectedDriverUid).set({
        'busId': busRef.id,
        'busNumber': number,
        'routeName': routeName.trim(),
        'assignedAt': FieldValue.serverTimestamp(),
        'assignedBy': _adminUid,
      }, SetOptions(merge: true));
    }
    await refreshAll();
  }

  Future<void> deleteBus(String id) async {
    final assigned = await _db.collection('driverProfiles')
        .where('busId', isEqualTo: id).get();
    if (assigned.docs.isNotEmpty) {
      throw StateError('Reassign or remove the assigned driver before deleting this bus.');
    }
    await _db.collection('buses').doc(id).delete();
    await refreshAll();
  }

  Future<void> createDriver({
    required String name,
    required String licenseId,
    required String address,
    required String email,
    required String phone,
    required String password,
    required String busId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty ||
        licenseId.trim().isEmpty ||
        address.trim().isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail) ||
        password.length < 6 ||
        busId.isEmpty) {
      throw ArgumentError(
        'Enter the driver name, licence ID, address, a valid email, a password of at least 6 characters, and select a bus.',
      );
    }
    // Use a secondary Firebase app so creating the driver's account does not
    // replace the currently signed-in administrator session.
    final secondaryAppName = 'playplace-driver-account-creator';
    final secondaryApp = Firebase.apps.any((app) => app.name == secondaryAppName)
        ? Firebase.app(secondaryAppName)
        : await Firebase.initializeApp(
            name: secondaryAppName,
            options: DefaultFirebaseOptions.currentPlatform,
          );
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    User? createdUser;

    try {
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw StateError('Firebase did not return the new driver account.');
      }
      await createdUser.updateDisplayName(name.trim());

      final busRef = _db.collection('buses').doc(busId);
      final profileRef = _db.collection('driverProfiles').doc(createdUser.uid);
      await _db.runTransaction((transaction) async {
        final busSnapshot = await transaction.get(busRef);
        final busData = busSnapshot.data();
        if (!busSnapshot.exists || busData?['active'] != true) {
          throw StateError('Select an active bus.');
        }
        final existingDriverUid = busData?['driverUid']?.toString() ?? '';
        if (existingDriverUid.isNotEmpty) {
          throw StateError('This bus already has a driver. Reassign it before creating another.');
        }

        transaction.set(profileRef, {
          'uid': createdUser!.uid,
          'name': name.trim(),
          'licenseId': licenseId.trim().toUpperCase(),
          'address': address.trim(),
          'email': cleanEmail,
          'phone': phone.trim(),
          'busId': busId,
          'busNumber': busData?['busNumber'] ?? '',
          'routeName': busData?['routeName'] ?? '',
          'status': 'approved',
          'active': true,
          'createdBy': _adminUid,
          'createdAt': FieldValue.serverTimestamp(),
          'assignedAt': FieldValue.serverTimestamp(),
          'assignedBy': _adminUid,
        });
        transaction.update(busRef, {
          'driverUid': createdUser!.uid,
          'driverName': name.trim(),
          'driverPhone': phone.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      // Avoid leaving an Auth-only account if the Firestore assignment fails.
      if (createdUser != null) {
        try {
          await createdUser!.delete();
        } catch (_) {
          // Preserve the original failure; cleanup may require a recent login.
        }
      }
      rethrow;
    } finally {
      await secondaryAuth.signOut();
    }

    await refreshAll();
  }

  Future<void> assignDriver({
    required QueryDocumentSnapshot<Map<String, dynamic>> driver,
    required String busId,
  }) async {
    final bus = await _db.collection('buses').doc(busId).get();
    if (!bus.exists || bus.data()?['active'] != true) {
      throw StateError('Select an active bus.');
    }
    final batch = _db.batch();
    batch.set(driver.reference, {
      'busId': busId,
      'busNumber': bus.data()?['busNumber'] ?? '',
      'routeName': bus.data()?['routeName'] ?? '',
      'assignedAt': FieldValue.serverTimestamp(),
      'assignedBy': _adminUid,
    }, SetOptions(merge: true));
    batch.set(bus.reference, {
      'driverUid': driver.id,
      'driverName': driver.data()['name'] ?? '',
      'driverPhone': driver.data()['phone'] ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    await refreshAll();
  }

  Future<void> reviewDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver,
      {required bool approve}) async {
    await driver.reference.update({
      'status': approve ? 'approved' : 'rejected',
      'approvedBy': approve ? _adminUid : null,
      'reviewedAt': FieldValue.serverTimestamp(),
      'approvedAt': approve ? FieldValue.serverTimestamp() : null,
    });
    await refreshAll();
  }

  Future<void> toggleDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver) async {
    final current = driver.data()['active'] != false;
    await driver.reference.update({
      'active': !current,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await refreshAll();
  }

  Future<void> deleteDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver) async {
    final batch = _db.batch();
    batch.delete(driver.reference);
    final busesForDriver = await _db.collection('buses')
        .where('driverUid', isEqualTo: driver.id).get();
    for (final bus in busesForDriver.docs) {
      batch.update(bus.reference, {
        'driverUid': FieldValue.delete(),
        'driverName': '',
        'driverPhone': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await refreshAll();
  }

  Future<void> deleteDriverInvite(String email) async {
    await _db.collection('driverInvites').doc(email.toLowerCase()).delete();
    await refreshAll();
  }

  Future<void> inviteAdmin(String email) async {
    final value = email.trim().toLowerCase();
    if (!value.contains('@')) throw ArgumentError('Enter a valid email.');
    await _db.collection('adminInvites').doc(value).set({
      'email': value, 'status': 'pending',
      'invitedBy': _adminUid,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
    });
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('/admin');
  }

  @override
  void onClose() {
    _poller?.cancel();
    super.onClose();
  }
}
).hasMatch(cleanEmail) ||
        password.length < 6 || busId.isEmpty) {
      throw ArgumentError('Enter the driver name, licence ID, address, a valid email, a password of at least 6 characters, and select a bus.');
    }
    // Use a secondary Firebase app so creating the driver's account does not
    // replace the currently signed-in administrator session.
    final secondaryAppName = 'playplace-driver-account-creator';
    final secondaryApp = Firebase.apps.any((app) => app.name == secondaryAppName)
        ? Firebase.app(secondaryAppName)
        : await Firebase.initializeApp(
            name: secondaryAppName,
            options: DefaultFirebaseOptions.currentPlatform,
          );
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    User? createdUser;

    try {
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw StateError('Firebase did not return the new driver account.');
      }
      await createdUser.updateDisplayName(name.trim());

      final busRef = _db.collection('buses').doc(busId);
      final profileRef = _db.collection('driverProfiles').doc(createdUser.uid);
      await _db.runTransaction((transaction) async {
        final busSnapshot = await transaction.get(busRef);
        final busData = busSnapshot.data();
        if (!busSnapshot.exists || busData?['active'] != true) {
          throw StateError('Select an active bus.');
        }
        final existingDriverUid = busData?['driverUid']?.toString() ?? '';
        if (existingDriverUid.isNotEmpty) {
          throw StateError('This bus already has a driver. Reassign it before creating another.');
        }

        transaction.set(profileRef, {
          'uid': createdUser!.uid,
          'name': name.trim(),
          'email': cleanEmail,
          'phone': phone.trim(),
          'busId': busId,
          'busNumber': busData?['busNumber'] ?? '',
          'routeName': busData?['routeName'] ?? '',
          'status': 'approved',
          'active': true,
          'createdBy': _adminUid,
          'createdAt': FieldValue.serverTimestamp(),
          'assignedAt': FieldValue.serverTimestamp(),
          'assignedBy': _adminUid,
        });
        transaction.update(busRef, {
          'driverUid': createdUser!.uid,
          'driverName': name.trim(),
          'driverPhone': phone.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      // Avoid leaving an Auth-only account if the Firestore assignment fails.
      if (createdUser != null) {
        try {
          await createdUser!.delete();
        } catch (_) {
          // Preserve the original failure; cleanup may require a recent login.
        }
      }
      rethrow;
    } finally {
      await secondaryAuth.signOut();
    }

    await refreshAll();
  }

  Future<void> assignDriver({
    required QueryDocumentSnapshot<Map<String, dynamic>> driver,
    required String busId,
  }) async {
    final bus = await _db.collection('buses').doc(busId).get();
    if (!bus.exists || bus.data()?['active'] != true) {
      throw StateError('Select an active bus.');
    }
    final batch = _db.batch();
    batch.set(driver.reference, {
      'busId': busId,
      'busNumber': bus.data()?['busNumber'] ?? '',
      'routeName': bus.data()?['routeName'] ?? '',
      'assignedAt': FieldValue.serverTimestamp(),
      'assignedBy': _adminUid,
    }, SetOptions(merge: true));
    batch.set(bus.reference, {
      'driverUid': driver.id,
      'driverName': driver.data()['name'] ?? '',
      'driverPhone': driver.data()['phone'] ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    await refreshAll();
  }

  Future<void> reviewDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver,
      {required bool approve}) async {
    await driver.reference.update({
      'status': approve ? 'approved' : 'rejected',
      'approvedBy': approve ? _adminUid : null,
      'reviewedAt': FieldValue.serverTimestamp(),
      'approvedAt': approve ? FieldValue.serverTimestamp() : null,
    });
    await refreshAll();
  }

  Future<void> toggleDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver) async {
    final current = driver.data()['active'] != false;
    await driver.reference.update({
      'active': !current,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await refreshAll();
  }

  Future<void> deleteDriver(QueryDocumentSnapshot<Map<String, dynamic>> driver) async {
    final batch = _db.batch();
    batch.delete(driver.reference);
    final busesForDriver = await _db.collection('buses')
        .where('driverUid', isEqualTo: driver.id).get();
    for (final bus in busesForDriver.docs) {
      batch.update(bus.reference, {
        'driverUid': FieldValue.delete(),
        'driverName': '',
        'driverPhone': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await refreshAll();
  }

  Future<void> deleteDriverInvite(String email) async {
    await _db.collection('driverInvites').doc(email.toLowerCase()).delete();
    await refreshAll();
  }

  Future<void> inviteAdmin(String email) async {
    final value = email.trim().toLowerCase();
    if (!value.contains('@')) throw ArgumentError('Enter a valid email.');
    await _db.collection('adminInvites').doc(value).set({
      'email': value, 'status': 'pending',
      'invitedBy': _adminUid,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
    });
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('/admin');
  }

  @override
  void onClose() {
    _poller?.cancel();
    super.onClose();
  }
}
