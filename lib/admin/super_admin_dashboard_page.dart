import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'super_admin_controller.dart';
import 'live_bus_map_page.dart';

const _green = Color(0xFF328B55);
const _darkGreen = Color(0xFF17452D);
const _muted = Color(0xFF64816D);

class SuperAdminDashboardPage extends GetView<SuperAdminController> {
  const SuperAdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEAF8EF),
    appBar: AppBar(title: const Text('PlayPlace Super Admin'), actions: [
      Obx(() => IconButton(
        tooltip: 'Refresh all data',
        onPressed: controller.isLoading.value ? null : controller.refreshAll,
        icon: const Icon(Icons.refresh))),
      IconButton(
        tooltip: 'Sign out',
        onPressed: () => Get.dialog(AlertDialog(
          icon: const Icon(Icons.logout, color: _green),
          title: const Text('Log out of PlayPlace?'),
          content: const Text('Are you sure you want to sign out of your super admin account?'),
          actions: [
            TextButton(onPressed: Get.back, child: const Text('Cancel')),
            FilledButton.icon(
              onPressed: () {
                Get.back();
                controller.signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ],
        )),
        icon: const Icon(Icons.logout),
      ),
      const SizedBox(width: 8),
    ]),
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)])),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Obx(() {
          if (controller.isLoading.value && controller.admins.isEmpty &&
              controller.packages.isEmpty && controller.buses.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: _green));
          }
          final pending = controller.admins.where(
            (a) => a.data()['approvalStatus'] == 'pending').toList();
          return ListView(padding: const EdgeInsets.all(22), children: [
            _ProfileHeader(),
            const SizedBox(height: 18),
            const Text('Platform overview', style: TextStyle(
              fontSize: 25, fontWeight: FontWeight.w800, color: _darkGreen)),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: FilledButton.icon(
              onPressed: () => Get.to(() => LiveBusMapPage(
                buses: controller.buses.toList(),
                title: 'All fleet live locations',
              )),
              icon: const Icon(Icons.map_outlined),
              label: const Text('View all live buses'),
            )),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, children: [
              _MetricCard(label: 'Total admins', value: controller.admins.length,
                icon: Icons.admin_panel_settings_outlined),
              _MetricCard(label: 'Active admins', value: controller.activeAdminCount,
                icon: Icons.verified_user_outlined),
              _MetricCard(label: 'Pending approvals', value: controller.pendingAdminCount,
                icon: Icons.pending_actions_outlined),
              _MetricCard(label: 'Total buses', value: controller.buses.length,
                icon: Icons.directions_bus_outlined),
              _MetricCard(label: 'Active buses', value: controller.activeBusCount,
                icon: Icons.directions_bus_filled_outlined),
              _MetricCard(label: 'Approved drivers', value: controller.activeDriverCount,
                icon: Icons.groups_2_outlined),
            ]),
            if (controller.loadError.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Panel(child: Text(controller.loadError.value,
                style: const TextStyle(color: Colors.red))),
            ],
            const SizedBox(height: 26),
            Row(children: [
              const Expanded(child: Text('Subscription packages',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _darkGreen))),
              FilledButton.icon(onPressed: () => Get.dialog(const _PackageDialog(),
                barrierDismissible: false), icon: const Icon(Icons.add),
                label: const Text('Create package')),
            ]),
            const SizedBox(height: 10),
            if (controller.packages.isEmpty)
              const _Panel(child: Text('No packages yet. Create your first subscription package.')),
            for (final item in controller.packages) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Panel(child: ListTile(contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFDDF2E3),
                  child: Icon(Icons.card_membership, color: _green)),
                title: Text(item.data()['name']?.toString() ?? 'Package',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('₹${item.data()['price'] ?? 0} · ${item.data()['durationDays'] ?? 30} days · ${item.data()['maxBuses'] ?? 1} buses · ${item.data()['active'] == true ? 'Active' : 'Disabled'}'),
                trailing: Wrap(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Edit', onPressed: () => Get.dialog(
                    _PackageDialog(item: item), barrierDismissible: false),
                    icon: const Icon(Icons.edit_outlined)),
                  IconButton(tooltip: 'Enable/disable', onPressed: () => controller.togglePackage(item),
                    icon: Icon(item.data()['active'] == true
                      ? Icons.pause_circle_outline : Icons.play_circle_outline)),
                  IconButton(tooltip: 'Delete', onPressed: () => Get.dialog(AlertDialog(
                    title: const Text('Delete package?'),
                    content: Text('Delete "${item.data()['name'] ?? 'this package'}"?'),
                    actions: [
                      TextButton(onPressed: Get.back, child: const Text('Cancel')),
                      FilledButton(onPressed: () { Get.back(); controller.deletePackage(item); },
                        child: const Text('Delete')),
                    ])), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
                ]))),
            ),
            const SizedBox(height: 26),
            Row(children: [
              const Expanded(child: Text('Admin approval requests',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _darkGreen))),
              Chip(label: Text('${pending.length} pending')),
            ]),
            const SizedBox(height: 10),
            if (pending.isEmpty) const _Panel(child: Text('No pending admin requests.')),
            for (final admin in pending) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _AdminTile(admin: admin)),
            const SizedBox(height: 26),
            Row(children: [
              Expanded(child: Text('All administrators (${controller.admins.length})',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _darkGreen))),
              TextButton.icon(onPressed: controller.refreshAll,
                icon: const Icon(Icons.sync), label: const Text('Refresh')),
            ]),
            const SizedBox(height: 10),
            if (controller.admins.isEmpty)
              const _Panel(child: Text('No administrator accounts registered yet.')),
            for (final admin in controller.admins) Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _AdminTile(admin: admin)),
            const SizedBox(height: 26),
            const Text('Pending invitations', style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800, color: _darkGreen)),
            const SizedBox(height: 10),
            if (controller.invitations.isEmpty)
              const _Panel(child: Text('No pending administrator invitations.')),
            if (controller.invitations.isNotEmpty) _Panel(child: Column(children: [
              for (final invite in controller.invitations) ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mail_outline, color: _green),
                title: Text(invite.id),
                subtitle: const Text('Waiting for the invited user to register'),
                trailing: IconButton(onPressed: () => controller.deleteInvitation(invite),
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent))),
            ])),
          ]);
        }),
      )),
    ),
  );
}

class _ProfileHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? 'Super Admin';
    final display = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName! : 'Platform owner';
    return _Panel(child: Row(children: [
      const CircleAvatar(radius: 28, backgroundColor: Color(0xFFDDF2E3),
        child: Icon(Icons.shield_outlined, color: _green, size: 30)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Super Admin profile', style: TextStyle(
          color: _muted, fontWeight: FontWeight.w600, fontSize: 12)),
        Text(display, style: const TextStyle(
          fontSize: 19, fontWeight: FontWeight.w800, color: _darkGreen)),
        Text(email, style: const TextStyle(color: _muted)),
      ])),
      const Chip(avatar: Icon(Icons.verified, size: 16, color: _green),
        label: Text('Owner access')),
    ]));
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});
  final String label;
  final int value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 175, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .78),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3))),
    child: Row(children: [
      Icon(icon, color: _green, size: 27),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: const TextStyle(
          fontSize: 24, fontWeight: FontWeight.w800, color: _darkGreen)),
        Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
      ])),
    ]),
  );
}

class _AdminTile extends GetView<SuperAdminController> {
  const _AdminTile({required this.admin});
  final QueryDocumentSnapshot<Map<String, dynamic>> admin;

  @override
  Widget build(BuildContext context) {
    final data = admin.data();
    final subscription = data['subscription'] is Map
      ? Map<String, dynamic>.from(data['subscription']) : <String, dynamic>{};
    final adminBuses = controller.busesForAdmin(admin.id);
    final adminDrivers = controller.driversForAdmin(admin.id);
    final expiry = subscription['expiresAt'];
    final expiryText = expiry is Timestamp ? _date(expiry.toDate()) : 'Not set';
    final state = controller.subscriptionState(data);
    final pending = data['approvalStatus'] == 'pending';
    final name = data['name']?.toString().trim().isNotEmpty == true
        ? data['name'].toString() : (data['email']?.toString() ?? admin.id);
    return _Panel(child: ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 3),
      onTap: () => Get.dialog(_AdminDetailsDialog(admin: admin)),
      leading: CircleAvatar(backgroundColor: data['active'] == true
        ? const Color(0xFFDDF2E3) : const Color(0xFFEEEEEE),
        child: Icon(data['active'] == true ? Icons.person : Icons.person_off_outlined,
          color: _green)),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(
        '${data['email'] ?? admin.id} · ${data['phone'] ?? 'No phone'}\n'
        'Status: ${data['active'] == true ? 'Active' : (pending ? 'Awaiting approval' : (data['approvalStatus'] == 'rejected' ? 'Rejected' : 'Disabled'))}'
        '  •  Plan: ${subscription['packageName'] ?? data['packageName'] ?? 'No plan'}'
        '  •  Expires: $expiryText\n'
        'Buses: ${adminBuses.length}  •  Drivers: ${adminDrivers.length}',
        maxLines: 3, overflow: TextOverflow.ellipsis)),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (value) async {
          if (value == 'details') Get.dialog(_AdminDetailsDialog(admin: admin));
          if (value == 'approve') await controller.approveAdmin(admin, true);
          if (value == 'reject') await controller.approveAdmin(admin, false);
          if (value == 'toggle') await controller.toggleAdmin(admin);
          if (value == 'assign') {
            final plans = await controller.activePackages();
            if (Get.context != null) Get.dialog(_AssignDialog(admin: admin, packages: plans),
              barrierDismissible: false);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'details', child: Text('View admin profile')),
          if (pending) const PopupMenuItem(value: 'approve', child: Text('Approve admin')),
          if (pending) const PopupMenuItem(value: 'reject', child: Text('Reject admin')),
          if (!pending) PopupMenuItem(value: 'toggle',
            child: Text(data['active'] == true ? 'Disable admin' : 'Enable admin')),
          const PopupMenuItem(value: 'assign', child: Text('Assign / renew package')),
        ],
      ),
    ));
  }
}

class _AdminDetailsDialog extends StatelessWidget {
  const _AdminDetailsDialog({required this.admin});
  final QueryDocumentSnapshot<Map<String, dynamic>> admin;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SuperAdminController>();
    final data = admin.data();
    final sub = data['subscription'] is Map
        ? Map<String, dynamic>.from(data['subscription']) : <String, dynamic>{};
    final buses = controller.busesForAdmin(admin.id);
    final drivers = controller.driversForAdmin(admin.id);
    String value(String key) {
      final v = data[key];
      if (v == null || v.toString().trim().isEmpty) return 'Not provided';
      if (v is Timestamp) return _date(v.toDate());
      return v.toString();
    }
    String subValue(String key) {
      final v = sub[key];
      if (v is Timestamp) return _date(v.toDate());
      return v?.toString() ?? 'Not set';
    }
    Widget detail(String label, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 126, child: Text(label, style: const TextStyle(
          color: _muted, fontWeight: FontWeight.w600))),
        Expanded(child: SelectableText(text)),
      ]),
    );
    return AlertDialog(
      title: Text(data['name']?.toString().trim().isNotEmpty == true
          ? data['name'].toString() : 'Administrator profile'),
      content: SizedBox(width: 560, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ADMIN PROFILE', style: TextStyle(
            color: _green, fontWeight: FontWeight.w800, letterSpacing: 1)),
          detail('Admin UID', admin.id),
          detail('Email', value('email')),
          detail('Phone', value('phone')),
          detail('Organization', value('organization')),
          detail('Address', value('address')),
          detail('Account status', value('active')),
          detail('Approval', value('approvalStatus')),
          detail('Payment status', value('paymentStatus')),
          detail('Registered', value('createdAt')),
          const Divider(height: 24),
          const Text('SUBSCRIPTION', style: TextStyle(
            color: _green, fontWeight: FontWeight.w800, letterSpacing: 1)),
          detail('Selected package', sub['packageName']?.toString() ?? value('packageName')),
          detail('Package ID', sub['packageId']?.toString() ?? value('packageId')),
          detail('Price', sub['price'] == null ? value('price') : '₹${sub['price']}'),
          detail('Duration', subValue('durationDays')),
          detail('Subscription status', subValue('status')),
          detail('Started on', subValue('startedAt')),
          detail('Expiry date', subValue('expiresAt')),
          detail('Bus allowance', subValue('maxBuses')),
          if (sub['features'] is List)
            detail('Features', (sub['features'] as List).join(', ')),
          const Divider(height: 24),
          Row(children: [
            const Expanded(child: Text('BUSES UNDER THIS ADMIN',
              style: TextStyle(color: _green, fontWeight: FontWeight.w800, letterSpacing: .5))),
            Text('${buses.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          if (buses.isEmpty) const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No buses are linked to this admin yet.',
              style: TextStyle(color: _muted))),
          for (final bus in buses) Builder(builder: (_) {
            final b = bus.data();
            final busDrivers = drivers.where((d) => d.data()['busId'] == bus.id).toList();
            return Container(
              margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: const Color(0xFFF0F8F2),
                borderRadius: BorderRadius.circular(13)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${b['busNumber'] ?? 'Bus'} · ${b['registrationNumber'] ?? 'No registration'}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('Route: ${b['routeName'] ?? 'Not set'}  •  ${b['active'] == true ? 'Active' : 'Inactive'}',
                  style: const TextStyle(color: _muted, fontSize: 12)),
                const SizedBox(height: 5),
                Text('Drivers (${busDrivers.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                if (busDrivers.isEmpty) const Text('No drivers linked to this bus.',
                  style: TextStyle(color: _muted, fontSize: 12)),
                for (final driver in busDrivers) Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('• ${driver.data()['name'] ?? driver.data()['email'] ?? driver.id}'
                    '  ·  ${driver.data()['status'] ?? 'Unknown'}'
                    '  ·  ${driver.data()['phone'] ?? 'No phone'}',
                    style: const TextStyle(fontSize: 12))),
              ]),
            );
          }),
          const Divider(height: 24),
          Row(children: [
            const Expanded(child: Text('ALL DRIVERS LINKED TO THIS ADMIN',
              style: TextStyle(color: _green, fontWeight: FontWeight.w800, letterSpacing: .4))),
            Text('${drivers.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          if (drivers.isEmpty) const Text('No linked drivers.',
            style: TextStyle(color: _muted)),
          for (final driver in drivers) ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outline, color: _green),
            title: Text((driver.data()['name'] ?? driver.data()['email'] ?? driver.id).toString()),
            subtitle: Text('${driver.data()['email'] ?? ''} · Bus ${driver.data()['busNumber'] ?? driver.data()['busId'] ?? 'Unassigned'}'),
            trailing: Text((driver.data()['status'] ?? 'Unknown').toString(),
              style: const TextStyle(fontSize: 11, color: _muted))),
        ],
      ))),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Close')),
        FilledButton.tonal(onPressed: () async {
          final plans = await controller.activePackages();
          if (Get.context != null) {
            Get.back();
            Get.dialog(_AssignDialog(admin: admin, packages: plans), barrierDismissible: false);
          }
        }, child: const Text('Change package')),
      ],
    );
  }
}

String _date(DateTime date) {
  final d = date.toLocal();
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}

class _PackageDialog extends StatefulWidget {
  const _PackageDialog({this.item});
  final QueryDocumentSnapshot<Map<String, dynamic>>? item;
  @override State<_PackageDialog> createState() => _PackageDialogState();
}
class _PackageDialogState extends State<_PackageDialog> {
  late final name = TextEditingController(text: widget.item?.data()['name']?.toString() ?? '');
  late final price = TextEditingController(text: widget.item?.data()['price']?.toString() ?? '');
  late final days = TextEditingController(text: widget.item?.data()['durationDays']?.toString() ?? '30');
  late final buses = TextEditingController(text: widget.item?.data()['maxBuses']?.toString() ?? '1');
  late final features = TextEditingController(text: (widget.item?.data()['features'] as List?)?.join(', ') ?? '');
  bool active = true, saving = false;
  @override void initState() { super.initState(); active = widget.item?.data()['active'] != false; }
  @override void dispose() { name.dispose(); price.dispose(); days.dispose(); buses.dispose(); features.dispose(); super.dispose(); }
  Future<void> save() async {
    final p = double.tryParse(price.text.trim());
    final d = int.tryParse(days.text.trim());
    final b = int.tryParse(buses.text.trim());
    if (name.text.trim().isEmpty || p == null || p < 0 || d == null || d < 1 || b == null || b < 1) {
      Get.snackbar('Check package details', 'Enter a name, valid price, duration and bus limit.');
      return;
    }
    setState(() => saving = true);
    final ok = await Get.find<SuperAdminController>().savePackage(
      id: widget.item?.id, name: name.text, price: p, durationDays: d,
      maxBuses: b, features: features.text.split(',').map((x) => x.trim())
        .where((x) => x.isNotEmpty).toList(), active: active);
    if (mounted) { setState(() => saving = false); if (ok) Get.back(); }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? 'Create subscription package' : 'Edit subscription package'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Package name')),
        TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Price (₹)')),
        TextField(controller: days, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Duration (days)')),
        TextField(controller: buses, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Maximum buses')),
        TextField(controller: features, maxLines: 2,
          decoration: const InputDecoration(labelText: 'Features (comma separated)')),
        SwitchListTile(value: active, onChanged: (v) => setState(() => active = v),
          title: const Text('Package active')),
      ]))),
    actions: [
      TextButton(onPressed: saving ? null : Get.back, child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save,
        child: Text(saving ? 'Saving…' : 'Save package')),
    ],
  );
}

class _AssignDialog extends StatefulWidget {
  const _AssignDialog({required this.admin, required this.packages});
  final QueryDocumentSnapshot<Map<String, dynamic>> admin;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> packages;
  @override State<_AssignDialog> createState() => _AssignDialogState();
}
class _AssignDialogState extends State<_AssignDialog> {
  String? selected;
  bool saving = false;
  Future<void> save() async {
    if (selected == null) return;
    setState(() => saving = true);
    final item = widget.packages.firstWhere((p) => p.id == selected);
    final ok = await Get.find<SuperAdminController>().assignPackage(widget.admin, item);
    if (mounted) { setState(() => saving = false); if (ok) Get.back(); }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Assign / renew subscription'),
    content: SizedBox(width: 360, child: widget.packages.isEmpty
      ? const Text('Create an active package first.')
      : DropdownButtonFormField<String>(
        value: selected, decoration: const InputDecoration(labelText: 'Package'),
        items: [for (final p in widget.packages) DropdownMenuItem(value: p.id,
          child: Text('${p.data()['name']} · ₹${p.data()['price']}'))],
        onChanged: saving ? null : (v) => setState(() => selected = v))),
    actions: [
      TextButton(onPressed: saving ? null : Get.back, child: const Text('Cancel')),
      FilledButton(onPressed: saving || widget.packages.isEmpty ? null : save,
        child: Text(saving ? 'Assigning…' : 'Assign')),
    ],
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .78),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .3))),
    child: child);
}