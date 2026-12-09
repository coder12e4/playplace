import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'admin_controller.dart';

const _green = Color(0xFF328B55);
const _dark = Color(0xFF17452D);
const _muted = Color(0xFF64816D);

class AdminProfilePage extends GetView<AdminController> {
  const AdminProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }
    final profileRef = FirebaseFirestore.instance.collection('admins').doc(user.uid);
    return Scaffold(
      backgroundColor: const Color(0xFFEAF8EF),
      appBar: AppBar(
        title: const Text('Administrator profile'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: controller.refreshAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)],
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: profileRef.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Could not load profile: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: _green));
                }
                final data = snapshot.data!.data() ?? <String, dynamic>{};
                final subscription = data['subscription'] is Map
                    ? Map<String, dynamic>.from(data['subscription'])
                    : <String, dynamic>{};
                final uid = user.uid;
                // Only show fleet records belonging to this administrator.
                // Drivers can be linked by creator, assigner, or their owned bus.
                final buses = controller.buses.where((b) =>
                    b.data()['createdBy'] == uid ||
                    b.data()['adminUid'] == uid ||
                    b.data()['ownerUid'] == uid).toList();
                final ownedBusIds = buses.map((b) => b.id).toSet();
                final drivers = controller.drivers.where((d) =>
                    d.data()['createdBy'] == uid ||
                    d.data()['assignedBy'] == uid ||
                    d.data()['adminUid'] == uid ||
                    ownedBusIds.contains(d.data()['busId']?.toString())).toList();
                final activeBuses = buses.where((b) => b.data()['active'] == true).length;
                final activeDrivers = drivers.where((d) =>
                    d.data()['status'] == 'approved' && d.data()['active'] != false).length;
                final expires = subscription['expiresAt'] ?? data['expiresAt'];
                final expiryDate = expires is Timestamp ? expires.toDate() : null;
                final now = DateTime.now();
                final daysRemaining = expiryDate == null
                    ? null
                    : DateTime(expiryDate.year, expiryDate.month, expiryDate.day)
                        .difference(DateTime(now.year, now.month, now.day)).inDays;
                final isExpired = expiryDate != null && expiryDate.isBefore(now);
                final expiryText = expiryDate == null
                    ? 'Not assigned'
                    : _date(expiryDate);
                final started = subscription['startedAt'];
                final startedText = started is Timestamp
                    ? _date(started.toDate())
                    : 'Not started';
                final storedStatus = subscription['status']?.toString() ??
                    (data['active'] == true ? 'active' : 'pending');
                final status = isExpired ? 'expired' : storedStatus;
                final name = data['name']?.toString().trim().isNotEmpty == true
                    ? data['name'].toString()
                    : (user.displayName?.trim().isNotEmpty == true
                        ? user.displayName! : 'Administrator');
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _Panel(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 34,
                            backgroundColor: Color(0xFFDDF2E3),
                            child: Icon(Icons.admin_panel_settings_outlined,
                                color: _green, size: 36),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(
                                  color: _dark, fontSize: 22,
                                  fontWeight: FontWeight.w800)),
                                Text(user.email ?? 'Email unavailable',
                                    style: const TextStyle(color: _muted)),
                                const SizedBox(height: 5),
                                _StatusPill(
                                  label: data['active'] == true ? 'Active account' :
                                    (data['approvalStatus'] ?? 'Pending').toString(),
                                  active: data['active'] == true,
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Edit profile',
                            onPressed: () => _editProfile(context, user, data),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Organization details', style: _heading),
                    const SizedBox(height: 8),
                    _Panel(child: Column(children: [
                      _InfoRow(label: 'Full name', value: name),
                      _InfoRow(label: 'Email address', value: user.email ?? 'Not available'),
                      _InfoRow(label: 'Phone number', value: _value(data['phone'])),
                      _InfoRow(label: 'Organization', value: _value(data['organization'])),
                      _InfoRow(label: 'Address', value: _value(data['address'])),
                      _InfoRow(label: 'Administrator ID', value: uid, selectable: true),
                      _InfoRow(label: 'Registered on', value: _dateValue(data['createdAt'])),
                    ])),
                    const SizedBox(height: 18),
                    const Text('Fleet overview', style: _heading),
                    const SizedBox(height: 8),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      _Metric(label: 'My buses', value: buses.length, icon: Icons.directions_bus_outlined),
                      _Metric(label: 'Active buses', value: activeBuses, icon: Icons.check_circle_outline),
                      _Metric(label: 'My drivers', value: drivers.length, icon: Icons.groups_outlined),
                      _Metric(label: 'Active drivers', value: activeDrivers, icon: Icons.verified_user_outlined),
                    ]),
                    const SizedBox(height: 12),
                    _Panel(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Buses under this admin',
                            style: TextStyle(color: _dark, fontWeight: FontWeight.w800)),
                        if (buses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text('No buses are linked to this administrator.'),
                          ),
                        for (final bus in buses)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.directions_bus_outlined, color: _green),
                            title: Text('${bus.data()['busNumber'] ?? 'Bus'} · ${bus.data()['registrationNumber'] ?? ''}'),
                            subtitle: Text('${bus.data()['routeName'] ?? 'No route'} · Driver: ${bus.data()['driverName'] ?? 'Not assigned'}'),
                            trailing: Text(bus.data()['active'] == true ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  color: bus.data()['active'] == true ? _green : _muted,
                                  fontWeight: FontWeight.w700,
                                )),
                          ),
                      ],
                    )),
                    _Panel(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Drivers under this admin',
                            style: TextStyle(color: _dark, fontWeight: FontWeight.w800)),
                        if (drivers.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text('No drivers are linked to this administrator.'),
                          ),
                        for (final driver in drivers)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.person_outline, color: _green),
                            title: Text((driver.data()['name'] ?? driver.data()['email'] ?? 'Driver').toString()),
                            subtitle: Text('${driver.data()['email'] ?? 'No email'} · ${driver.data()['phone'] ?? 'No phone'}\nBus: ${driver.data()['busNumber'] ?? 'Not assigned'} · ${driver.data()['routeName'] ?? 'No route'}'),
                            isThreeLine: true,
                            trailing: Text(
                              (driver.data()['status'] ?? 'pending').toString(),
                              style: const TextStyle(color: _green, fontWeight: FontWeight.w700),
                            ),
                          ),
                      ],
                    )),
                    const SizedBox(height: 18),
                    const Text('Subscription & package', style: _heading),
                    const SizedBox(height: 8),
                    _Panel(child: Column(children: [
                      Row(children: [
                        const CircleAvatar(
                          backgroundColor: Color(0xFFDDF2E3),
                          child: Icon(Icons.card_membership_outlined, color: _green),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(subscription['packageName']?.toString() ??
                                data['packageName']?.toString() ?? 'No package selected',
                                style: const TextStyle(fontWeight: FontWeight.w800,
                                    fontSize: 17, color: _dark)),
                            Text('₹${subscription['price'] ?? data['price'] ?? 0}',
                                style: const TextStyle(color: _muted)),
                          ],
                        )),
                        _StatusPill(label: status, active: status == 'active'),
                      ]),
                      const Divider(height: 24),
                      _InfoRow(label: 'Package ID',
                          value: _value(subscription['packageId'] ?? data['packageId'])),
                      _InfoRow(label: 'Duration',
                          value: subscription['durationDays'] == null
                              ? 'Not set' : '${subscription['durationDays']} days'),
                      _InfoRow(label: 'Bus allowance',
                          value: _value(subscription['maxBuses'])),
                      _InfoRow(label: 'Started on', value: startedText),
                      _InfoRow(label: 'Expiry date', value: expiryText),
                      _InfoRow(
                        label: 'Time remaining',
                        value: daysRemaining == null
                            ? 'Not available'
                            : isExpired
                                ? (daysRemaining == 0
                                    ? 'Expired today'
                                    : 'Expired ${daysRemaining.abs()} days ago')
                                : daysRemaining == 0
                                    ? 'Expires today'
                                    : '$daysRemaining days remaining',
                      ),
                      if (daysRemaining != null && daysRemaining <= 7)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            isExpired
                                ? 'Your package has expired. Contact the Super Admin to renew it.'
                                : 'Your package expires soon. Contact the Super Admin for renewal.',
                            style: TextStyle(
                              color: isExpired ? Colors.redAccent : Colors.orange.shade800,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (subscription['features'] is List)
                        _InfoRow(label: 'Features',
                            value: (subscription['features'] as List).join(', ')),
                      if (status == 'pending_payment' || data['paymentStatus'] == 'awaiting_payment')
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'Your subscription is awaiting payment review and administrator approval.',
                            style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ])),
                    const SizedBox(height: 18),
                    const Text('Account actions', style: _heading),
                    const SizedBox(height: 8),
                    _Panel(child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.lock_reset_outlined, color: _green),
                      title: const Text('Reset password'),
                      subtitle: const Text('Send a password reset link to your registered email.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _sendPasswordReset(context, user.email),
                    )),
                    _Panel(child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.logout, color: Colors.redAccent),
                      title: const Text('Sign out'),
                      onTap: controller.signOut,
                    )),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, User user,
      Map<String, dynamic> current) async {
    final name = TextEditingController(text: current['name']?.toString() ?? user.displayName ?? '');
    final phone = TextEditingController(text: current['phone']?.toString() ?? '');
    final organization = TextEditingController(text: current['organization']?.toString() ?? '');
    final address = TextEditingController(text: current['address']?.toString() ?? '');
    bool saving = false;
    await Get.dialog(
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Edit administrator profile'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name')),
              TextField(controller: phone, keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number')),
              TextField(controller: organization,
                  decoration: const InputDecoration(labelText: 'Organization / business')),
              TextField(controller: address, minLines: 2, maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Address')),
              const SizedBox(height: 8),
              const Text('Email address cannot be changed here.',
                  style: TextStyle(color: _muted, fontSize: 12)),
            ],
          )),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Get.back(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: saving ? null : () async {
              if (name.text.trim().isEmpty) {
                Get.snackbar('Name required', 'Enter your full name.');
                return;
              }
              setDialogState(() => saving = true);
              try {
                await FirebaseFirestore.instance.collection('admins').doc(user.uid).update({
                  'name': name.text.trim(),
                  'phone': phone.text.trim(),
                  'organization': organization.text.trim(),
                  'address': address.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                await user.updateDisplayName(name.text.trim());
                if (Get.isDialogOpen == true) Get.back();
                Get.snackbar('Profile updated', 'Your administrator profile has been saved.');
              } catch (e) {
                setDialogState(() => saving = false);
                Get.snackbar('Update failed', e.toString());
              }
            },
            child: Text(saving ? 'Saving…' : 'Save changes'),
          ),
        ],
      )),
      barrierDismissible: false,
    );
    name.dispose();
    phone.dispose();
    organization.dispose();
    address.dispose();
  }

  Future<void> _sendPasswordReset(BuildContext context, String? email) async {
    if (email == null || email.isEmpty) {
      Get.snackbar('Email unavailable', 'This account does not have a registered email.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      Get.snackbar('Email sent', 'A password reset link was sent to $email.');
    } catch (e) {
      Get.snackbar('Could not send email', e.toString());
    }
  }
}

const _heading = TextStyle(
  color: _dark, fontSize: 20, fontWeight: FontWeight.w800);

String _value(dynamic value) =>
    value == null || value.toString().trim().isEmpty ? 'Not provided' : value.toString();

String _dateValue(dynamic value) {
  if (value is Timestamp) return _date(value.toDate());
  return 'Not available';
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.selectable = false});
  final String label, value;
  final bool selectable;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 138, child: Text(label,
          style: const TextStyle(color: _muted, fontWeight: FontWeight.w600))),
      Expanded(child: selectable ? SelectableText(value) : Text(value)),
    ]),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label;
  final int value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 190,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .8),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3)),
    ),
    child: Row(children: [
      Icon(icon, color: _green, size: 26),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: const TextStyle(
              color: _dark, fontSize: 23, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
        ])),
    ]),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.active});
  final String label;
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: active ? const Color(0xFFDDF2E3) : const Color(0xFFFFF0D9),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label.toUpperCase(), style: TextStyle(
      color: active ? _green : Colors.orange.shade800,
      fontSize: 10, fontWeight: FontWeight.w800)),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .78),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3)),
    ),
    child: child,
  );
}
