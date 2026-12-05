import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'admin_controller.dart';

class AdminDriversPage extends GetView<AdminController> {
  const AdminDriversPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEAF8EF),
    appBar: AppBar(title: const Text('Driver management'),
      actions: [IconButton(onPressed: controller.refreshAll, icon: const Icon(Icons.refresh))]),
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)])),
      child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1050),
        child: Obx(() {
          final drivers = controller.drivers.toList();
          final pending = drivers.where((d) => d.data()['status'] == 'pending').length;
          final active = drivers.where((d) => d.data()['status'] == 'approved' && d.data()['active'] != false).length;
          return ListView(padding: const EdgeInsets.all(20), children: [
            const Text('Driver registry', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF17452D))),
            const Text('Create driver accounts, assign buses and manage your fleet.'),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _Metric(label: 'Total drivers', value: drivers.length.toString(), icon: Icons.people_alt_outlined),
              _Metric(label: 'Awaiting approval', value: pending.toString(), icon: Icons.hourglass_top),
              _Metric(label: 'Active drivers', value: active.toString(), icon: Icons.verified_user_outlined),
            ]),
            const SizedBox(height: 18),
            Row(children: [
              const Expanded(child: Text('Registered drivers', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
              FilledButton.icon(onPressed: () => Get.dialog(const _CreateDriverDialog(), barrierDismissible: false),
                icon: const Icon(Icons.person_add_alt_1), label: const Text('Add driver')),
            ]),
            if (controller.error.isNotEmpty) Text(controller.error.value, style: const TextStyle(color: Colors.red)),
            if (controller.isLoading.value && drivers.isEmpty) const Center(child: CircularProgressIndicator()),
            if (drivers.isEmpty && !controller.isLoading.value)
              const _Panel(child: Text('No driver accounts yet. Create the first driver account to get started.')),
            for (final driver in drivers) _DriverCard(driver: driver),

          ]);
        }),
      )),
    ),
  );
}

class _DriverCard extends GetView<AdminController> {
  const _DriverCard({required this.driver});
  final QueryDocumentSnapshot<Map<String, dynamic>> driver;
  @override
  Widget build(BuildContext context) {
    final data = driver.data();
    final status = data['status']?.toString() ?? 'pending';
    final enabled = data['active'] != false;
    return _Panel(child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(data['name']?.toString().isNotEmpty == true ? data['name'].toString() : (data['email']?.toString() ?? driver.id)),
      subtitle: Text((data['email'] ?? 'No email').toString() + ' · ' + (data['phone'] ?? 'No phone').toString() +
        '\nLicence: ' + (data['licenseId'] ?? 'Not provided').toString() +
        '\nAddress: ' + (data['address'] ?? 'Not provided').toString() +
        '\nBus: ' + (data['busNumber'] ?? 'Not assigned').toString() + ' · Route: ' + (data['routeName'] ?? 'Not assigned').toString() +
        '\nStatus: ' + status.toUpperCase() + ' · ' + (enabled ? 'Enabled' : 'Disabled')),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (action) async {
          try {
            if (action == 'approve') await controller.reviewDriver(driver, approve: true);
            if (action == 'reject') await controller.reviewDriver(driver, approve: false);
            if (action == 'assign') {
              final buses = controller.buses.where((b) => b.data()['active'] == true).toList();
              if (buses.isEmpty) { Get.snackbar('No active buses', 'Register and activate a bus first.'); }
              else { Get.dialog(_AssignBusDialog(driver: driver, buses: buses), barrierDismissible: false); }
            }
            if (action == 'toggle') await controller.toggleDriver(driver);
            if (action == 'delete') {
              final ok = await Get.dialog<bool>(AlertDialog(
                title: const Text('Remove driver record?'),
                content: const Text('This removes the driver profile and clears its bus assignment. The Firebase Authentication account is not deleted.'),
                actions: [
                  TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Get.back(result: true), child: const Text('Remove')),
                ]));
              if (ok == true) await controller.deleteDriver(driver);
            }
          } catch (e) { Get.snackbar('Action failed', e.toString()); }
        },
        itemBuilder: (_) => [
          if (status == 'pending') const PopupMenuItem(value: 'approve', child: Text('Approve driver')),
          if (status == 'pending') const PopupMenuItem(value: 'reject', child: Text('Reject registration')),
          const PopupMenuItem(value: 'assign', child: Text('Assign / change bus')),
          if (status == 'approved') PopupMenuItem(value: 'toggle', child: Text(enabled ? 'Disable driver' : 'Enable driver')),
          const PopupMenuItem(value: 'delete', child: Text('Remove driver record')),
        ],
      ),
    ));
  }
}

class _CreateDriverDialog extends StatefulWidget {
  const _CreateDriverDialog();
  @override State<_CreateDriverDialog> createState() => _CreateDriverDialogState();
}
class _CreateDriverDialogState extends State<_CreateDriverDialog> {
  final name = TextEditingController(), licenseId = TextEditingController(), address = TextEditingController(), email = TextEditingController(), phone = TextEditingController(), password = TextEditingController();
  String? busId, error;
  bool saving = false;
  @override void dispose() { name.dispose(); licenseId.dispose(); address.dispose(); email.dispose(); phone.dispose(); password.dispose(); super.dispose(); }
  Future<void> save() async {
    if (busId == null) { setState(() => error = 'Select a bus.'); return; }
    setState(() { saving = true; error = null; });
    try {
      await Get.find<AdminController>().createDriver(name: name.text, licenseId: licenseId.text, address: address.text, email: email.text, phone: phone.text, password: password.text, busId: busId!);
      if (mounted) Get.back();
      Get.snackbar('Driver account created', 'The driver can now sign in using the email and password you set.');
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) {
    final buses = Get.find<AdminController>().buses.where((b) => b.data()['active'] == true && (b.data()['driverUid'] == null || b.data()['driverUid'].toString().isEmpty)).toList();
    return AlertDialog(
      title: const Text('Add driver'),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Enter the driver details, create their sign-in account, and assign an active bus.'),
        TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Driver full name *')),
        TextField(controller: licenseId, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Driving licence ID *')),
        TextField(controller: address, minLines: 2, maxLines: 3, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Residential address *')),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Driver email *')),
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number')),
        TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Temporary password *', helperText: 'At least 6 characters')),
        const SizedBox(height: 12),
        if (buses.isEmpty) const Text('No unassigned active buses are available. Register a bus or remove the current assignment first.', style: TextStyle(color: Colors.redAccent))
        else DropdownButtonFormField<String>(
          value: busId, isExpanded: true, decoration: const InputDecoration(labelText: 'Assign bus *'),
          items: [for (final b in buses) DropdownMenuItem(value: b.id,
            child: Text((b.data()['busNumber'] ?? '').toString() + ' · ' + (b.data()['routeName'] ?? 'No route').toString()))],
          onChanged: saving ? null : (v) => setState(() => busId = v)),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      ]))),
      actions: [
        TextButton(onPressed: saving ? null : Get.back, child: const Text('Cancel')),
        FilledButton(onPressed: saving || buses.isEmpty ? null : save, child: Text(saving ? 'Creating…' : 'Create driver')),
      ],
    );
  }
}

class _AssignBusDialog extends StatefulWidget {
  const _AssignBusDialog({required this.driver, required this.buses});
  final QueryDocumentSnapshot<Map<String, dynamic>> driver;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> buses;
  @override State<_AssignBusDialog> createState() => _AssignBusDialogState();
}
class _AssignBusDialogState extends State<_AssignBusDialog> {
  String? selected;
  bool saving = false;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Assign bus'),
    content: SizedBox(width: 380, child: DropdownButtonFormField<String>(
      value: selected, isExpanded: true, decoration: const InputDecoration(labelText: 'Active bus'),
      items: [for (final b in widget.buses) DropdownMenuItem(value: b.id,
        child: Text((b.data()['busNumber'] ?? '').toString() + ' · ' + (b.data()['routeName'] ?? 'No route').toString()))],
      onChanged: saving ? null : (v) => setState(() => selected = v))),
    actions: [
      TextButton(onPressed: saving ? null : Get.back, child: const Text('Cancel')),
      FilledButton(onPressed: saving || selected == null ? null : () async {
        setState(() => saving = true);
        try { await Get.find<AdminController>().assignDriver(driver: widget.driver, busId: selected!); if (mounted) Get.back(); }
        catch (e) { Get.snackbar('Assignment failed', e.toString()); }
        finally { if (mounted) setState(() => saving = false); }
      }, child: Text(saving ? 'Assigning…' : 'Assign')),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;
  @override Widget build(BuildContext context) => Container(width: 210, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(18)),
    child: Row(children: [Icon(icon, color: const Color(0xFF328B55)), const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), Text(label),
      ])]));
}
class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .78), borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3))), child: child);
}
