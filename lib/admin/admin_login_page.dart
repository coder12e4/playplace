import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'admin_gate.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final organization = TextEditingController();
  final address = TextEditingController();

  bool signup = false;
  bool busy = false;
  bool hide = true;
  bool checkingSetup = true;
  bool setupAvailable = false;
  bool superAdminLogin = false;
  String? error;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> packages = [];
  String? selectedPackageId;

  @override
  void initState() {
    super.initState();
    _checkSetup();
  }

  Future<void> _checkSetup() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('appConfig').doc('superAdmin').get();
      if (mounted) {
        setState(() => setupAvailable = !doc.exists);
        if (doc.exists) await _loadPackages();
      }
    } catch (_) {
      if (mounted) setState(() => setupAvailable = false);
    } finally {
      if (mounted) setState(() => checkingSetup = false);
    }
  }

  Future<void> _loadPackages() async {
    try {
      final result = await FirebaseFirestore.instance
          .collection('subscriptionPackages')
          .where('active', isEqualTo: true)
          .get();
      if (!mounted) return;
      setState(() {
        packages = result.docs;
        if (packages.isNotEmpty && selectedPackageId == null) {
          selectedPackageId = packages.first.id;
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = 'Could not load packages: $e');
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    phone.dispose();
    organization.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    User? createdUser;
    try {
      final mail = email.text.trim().toLowerCase();
      if (!mail.contains('@') || password.text.length < 6) {
        throw FirebaseAuthException(
          code: 'invalid-input',
          message: 'Enter a valid email and a password of at least 6 characters.',
        );
      }

      if (!signup) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: mail, password: password.text,
        );
      } else {
        final configRef = FirebaseFirestore.instance.collection('appConfig').doc('superAdmin');
        final config = await configRef.get();

        // The first account remains the one-time Super Admin setup.
        if (!config.exists) {
          final user = (await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: mail, password: password.text,
          )).user!;
          createdUser = user;
          await configRef.set({
            'uid': user.uid,
            'email': mail,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          if (name.text.trim().isEmpty || phone.text.trim().isEmpty ||
              organization.text.trim().isEmpty || address.text.trim().isEmpty) {
            throw FirebaseAuthException(
              code: 'missing-details',
              message: 'Complete your name, phone, organization and address.',
            );
          }
          if (packages.isEmpty || selectedPackageId == null) {
            throw FirebaseAuthException(
              code: 'no-packages',
              message: 'There are no active packages available. Please contact the Super Admin.',
            );
          }

          // Firebase Authentication enforces a unique email across accounts.
          final user = (await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: mail, password: password.text,
          )).user!;
          createdUser = user;
          final package = packages.firstWhere((p) => p.id == selectedPackageId);
          final plan = package.data();
          final price = (plan['price'] as num?)?.toDouble() ?? 0;
          final isFree = price <= 0;
          final now = DateTime.now();
          final duration = (plan['durationDays'] as num?)?.toInt() ?? 30;

          await FirebaseFirestore.instance.collection('admins').doc(user.uid).set({
            'uid': user.uid,
            'name': name.text.trim(),
            'email': mail,
            'phone': phone.text.trim(),
            'organization': organization.text.trim(),
            'address': address.text.trim(),
            'packageId': package.id,
            'packageName': plan['name'] ?? 'Selected package',
            'price': price,
            'active': isFree,
            'approvalStatus': isFree ? 'approved' : 'pending',
            'paymentStatus': isFree ? 'not_required' : 'awaiting_payment',
            'source': 'self_registration',
            'subscription': {
              'packageId': package.id,
              'packageName': plan['name'] ?? 'Selected package',
              'price': price,
              'durationDays': duration,
              'maxBuses': plan['maxBuses'] ?? 1,
              'features': plan['features'] ?? [],
              'startedAt': isFree ? Timestamp.fromDate(now) : null,
              'expiresAt': isFree ? Timestamp.fromDate(now.add(Duration(days: duration))) : null,
              'status': isFree ? 'active' : 'pending_payment',
            },
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AdminGate()),
          (_) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (createdUser != null) await FirebaseAuth.instance.signOut();
      if (mounted) setState(() => error = e.message ?? e.code);
    } on FirebaseException catch (e) {
      if (createdUser != null) await FirebaseAuth.instance.signOut();
      if (mounted) setState(() => error = e.message ?? 'A Firebase request failed.');
    } catch (e) {
      if (createdUser != null) await FirebaseAuth.instance.signOut();
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType? keyboard, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: lines,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      ),
    );
  }

  Widget _packageSelector() {
    if (packages.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('No active packages are available. Please contact the Super Admin.',
          style: TextStyle(color: Colors.redAccent)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: selectedPackageId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Choose a subscription package',
          prefixIcon: Icon(Icons.card_membership),
        ),
        items: [
          for (final item in packages)
            DropdownMenuItem(
              value: item.id,
              child: Text(
                '${item.data()['name'] ?? 'Package'} · ₹${item.data()['price'] ?? 0} · ${item.data()['durationDays'] ?? 30} days',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: busy ? null : (value) => setState(() => selectedPackageId = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF4FCF6), Color(0xFFE3F4E8), Color(0xFFD5EEDD)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .82),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFF80B996).withValues(alpha: .35)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2E6C45).withValues(alpha: .08),
                    blurRadius: 30,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFF4EAA70),
                    child: Icon(Icons.admin_panel_settings_outlined, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 18),
                  const Text('PlayPlace Admin',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: Color(0xFF17452D))),
                  const SizedBox(height: 6),
                  Text(
                    signup
                      ? (setupAvailable ? 'Set up the first Super Admin account' : 'Register your administrator account')
                      : (superAdminLogin ? 'Sign in with your Super Admin email address' : 'Sign in to manage PlayPlace'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF64816D)),
                  ),
                  const SizedBox(height: 24),
                  if (signup && !setupAvailable) ...[
                    _field(name, 'Full name', Icons.person_outline),
                    _field(phone, 'Mobile number', Icons.phone_outlined, keyboard: TextInputType.phone),
                    _field(organization, 'Organization / business name', Icons.business_outlined),
                    _field(address, 'Full address', Icons.location_on_outlined, lines: 2),
                    _packageSelector(),
                    if (selectedPackageId != null && packages.any((p) => p.id == selectedPackageId))
                      Builder(builder: (_) {
                        final p = packages.firstWhere((x) => x.id == selectedPackageId).data();
                        final free = ((p['price'] as num?)?.toDouble() ?? 0) <= 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            free
                              ? 'This free package will activate immediately after registration.'
                              : 'Paid package: your request will be sent to the Super Admin. Account activation is pending payment review and approval.',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF52745E)),
                          ),
                        );
                      }),
                  ],
                  _field(email, 'Email address', Icons.email_outlined, keyboard: TextInputType.emailAddress),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: password,
                      obscureText: hide,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => hide = !hide),
                          icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      onSubmitted: (_) => submit(),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(error!, style: const TextStyle(color: Colors.red)),
                    ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: busy || checkingSetup ||
                        (signup && !setupAvailable && (packages.isEmpty || selectedPackageId == null))
                      ? null : submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: busy
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(signup
                            ? (setupAvailable ? 'Create Super Admin account' : 'Submit registration')
                            : 'Sign in'),
                    ),
                  ),
                  TextButton(
                    onPressed: busy || checkingSetup ? null : () async {
                      setState(() { signup = !signup; error = null; });
                      if (signup && !setupAvailable && packages.isEmpty) await _loadPackages();
                    },
                    child: Text(signup ? 'Already registered? Sign in'
                      : (setupAvailable ? 'First time here? Set up Super Admin' : 'Register as a new admin')),
                  ),
                  TextButton(
                    onPressed: busy || checkingSetup ? null : () {
                      setState(() { signup = false; superAdminLogin = true; error = null; });
                    },
                    child: const Text('Super Admin? Login here'),
                  ),
                  Text(
                    checkingSetup
                      ? 'Checking initial setup…'
                      : (setupAvailable
                        ? 'Only the first account can claim Super Admin. Use your real email address.'
                        : 'One account per email address. Free packages activate immediately; paid registrations require Super Admin approval.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF789080)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
