import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'main.dart';

class DriverAuthGate extends StatefulWidget {
  const DriverAuthGate({super.key});
  @override
  State<DriverAuthGate> createState() => _DriverAuthGateState();
}

class _DriverAuthGateState extends State<DriverAuthGate> {
  late Future<_DriverAccess> _access;

  @override
  void initState() {
    super.initState();
    _access = _loadAccess();
  }

  Future<_DriverAccess> _loadAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const _DriverAccess.signIn();
    try {
      final profile = await FirebaseFirestore.instance
          .collection('driverProfiles').doc(user.uid).get();
      if (!profile.exists || profile.data() == null) {
        return const _DriverAccess.problem(
          'No driver profile is linked to this login. Ask your administrator to create or verify your driver account.');
      }
      final data = profile.data()!;
      final status = (data['status'] ?? 'pending').toString().toLowerCase();
      if (data['active'] == false) return const _DriverAccess.pending('disabled');
      if (status != 'approved') return _DriverAccess.pending(status);

      final busId = data['busId']?.toString();
      if (busId == null || busId.isEmpty) {
        return const _DriverAccess.problem(
          'Your driver account is approved, but no bus is assigned. Ask your administrator to assign an active bus.');
      }

      // The Firestore rules permit an approved driver to read only their active bus.
      final bus = await FirebaseFirestore.instance.collection('buses').doc(busId).get();
      if (!bus.exists || bus.data()?['active'] != true) {
        return const _DriverAccess.problem(
          'Your assigned bus is unavailable or inactive. Contact your administrator.');
      }
      return const _DriverAccess.allowed();
    } on FirebaseException catch (e) {
      return _DriverAccess.problem(
        e.code == 'permission-denied'
            ? 'PlayPlace could not verify your driver or bus permissions. Ask your administrator to check your account and bus assignment.'
            : 'Could not load your driver profile (${e.code}). Check your connection and try again.');
    } catch (e) {
      return _DriverAccess.problem('Could not verify your driver account: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) return const DriverSignInPage();
    return FutureBuilder<_DriverAccess>(
      future: _access,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final result = snapshot.data;
        if (snapshot.hasError || result == null) {
          return _DriverMessagePage(
            title: 'Could not verify driver account',
            message: 'Check your internet connection and try again.',
            onRetry: () => setState(() => _access = _loadAccess()),
          );
        }
        switch (result.kind) {
          case _DriverAccessKind.signIn:
            return const DriverSignInPage();
          case _DriverAccessKind.allowed:
            return const Home();
          case _DriverAccessKind.pending:
            return _ApprovalPendingPage(status: result.message);
          case _DriverAccessKind.problem:
            return _DriverMessagePage(
              title: 'Driver account needs attention',
              message: result.message,
              onRetry: () => setState(() => _access = _loadAccess()),
            );
        }
      },
    );
  }
}

enum _DriverAccessKind { signIn, allowed, pending, problem }

class _DriverAccess {
  const _DriverAccess._(this.kind, this.message);
  const _DriverAccess.signIn() : this._(_DriverAccessKind.signIn, '');
  const _DriverAccess.allowed() : this._(_DriverAccessKind.allowed, '');
  const _DriverAccess.pending(String status)
      : this._(_DriverAccessKind.pending, status);
  const _DriverAccess.problem(String message)
      : this._(_DriverAccessKind.problem, message);
  final _DriverAccessKind kind;
  final String message;
}

class DriverSignInPage extends StatefulWidget {
  const DriverSignInPage({super.key});
  @override
  State<DriverSignInPage> createState() => _DriverSignInPageState();
}

class _DriverSignInPageState extends State<DriverSignInPage> {
  final bus = TextEditingController();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false, busy = false, obscurePassword = true;
  String? error;

  @override
  void dispose() {
    bus.dispose(); name.dispose(); email.dispose(); password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final busNumber = bus.text.trim();
    final mail = email.text.trim().toLowerCase();
    final pass = password.text;
    if (mail.isEmpty || !mail.contains('@') || pass.isEmpty) {
      setState(() => error = 'Enter a valid email address and password.');
      return;
    }
    if (register &&
        (busNumber.isEmpty || name.text.trim().isEmpty || pass.length < 6)) {
      setState(() => error =
          'Enter your bus number, full name and a password of at least 6 characters.');
      return;
    }

    setState(() { busy = true; error = null; });
    try {
      if (register) {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: mail, password: pass);
        try {
          final inviteRef = FirebaseFirestore.instance.collection('driverInvites').doc(mail);
          final invite = await inviteRef.get();
          final invitedBusId = invite.data()?['busId']?.toString();
          final invitedBus = invitedBusId != null && invitedBusId.isNotEmpty
              ? await FirebaseFirestore.instance.collection('buses').doc(invitedBusId).get()
              : null;
          final matchingBuses = invitedBus == null
              ? await FirebaseFirestore.instance.collection('buses')
                  .where('busNumber', isEqualTo: busNumber)
                  .where('active', isEqualTo: true).limit(1).get()
              : null;
          late final String busId;
          late final Map<String, dynamic>? busData;

          if (invitedBus != null) {
            if (!invitedBus.exists) {
              throw Exception('The bus linked to your invitation could not be found. Contact your admin.');
            }
            busId = invitedBus.id;
            busData = invitedBus.data();
          } else {
            if (matchingBuses == null || matchingBuses.docs.isEmpty) {
              throw Exception('No active bus was found for this bus number. Check the number with your admin.');
            }
            final matchedBus = matchingBuses.docs.first;
            busId = matchedBus.id;
            busData = matchedBus.data();
          }

          if (busData == null || busData['active'] != true) {
            throw Exception('The assigned bus is inactive. Contact your administrator.');
          }
          if (invite.exists && invite.data()?['busNumber']?.toString() != busNumber) {
            throw Exception('Enter the bus number assigned in your invitation.');
          }
          await FirebaseFirestore.instance.collection('driverProfiles')
              .doc(credential.user!.uid).set({
            'uid': credential.user!.uid,
            'name': invite.data()?['name'] ?? name.text.trim(),
            'email': mail,
            'phone': invite.data()?['phone'] ?? '',
            'busNumber': busData?['busNumber'] ?? busNumber,
            'busId': busId,
            'routeName': busData?['routeName'] ?? '',
            'status': 'pending',
            'active': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
          if (invite.exists) await inviteRef.delete();
        } catch (_) {
          try {
            await credential.user?.delete();
          } catch (_) {
            await FirebaseAuth.instance.signOut();
          }
          rethrow;
        }
      } else {
        // Login is email/password only. The UID-linked Firestore profile
        // determines approval and bus assignment after authentication.
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: mail, password: pass);
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DriverAuthGate()), (_) => false);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authError(e));
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => error = e.code == 'permission-denied'
            ? 'Permission denied while creating your driver profile. Ask your admin to check Firestore access rules.'
            : 'Could not complete the request (${e.code}). Please try again.');
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _authError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'No matching driver account was found. Check your email and password.';
      case 'wrong-password': return 'Incorrect password. Please try again.';
      case 'invalid-email': return 'Enter a valid email address.';
      case 'user-disabled': return 'This login account is disabled. Contact your administrator.';
      case 'email-already-in-use': return 'This email already has an account. Switch to Sign in.';
      case 'weak-password': return 'Choose a password with at least 6 characters.';
      case 'network-request-failed': return 'Network error. Check your internet connection.';
      default: return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)])),
      child: Center(child: SingleChildScrollView(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          color: Colors.white.withValues(alpha: .86),
          margin: const EdgeInsets.all(24),
          child: Padding(padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.directions_bus, size: 52, color: Color(0xFF328B55)),
              const SizedBox(height: 12),
              Text(register ? 'Driver registration' : 'Driver sign in',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(register
                  ? 'Register with your bus number and personal details. Your admin must approve your account.'
                  : 'Sign in using the email address and password provided by your administrator.',
                textAlign: TextAlign.center),
              const SizedBox(height: 18),
              if (register) ...[
                TextField(controller: bus,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Bus number',
                    hintText: 'Example: KL01AB1234')),
                const SizedBox(height: 10),
                TextField(controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name')),
                const SizedBox(height: 10),
              ],
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Driver email')),
              const SizedBox(height: 10),
              TextField(controller: password, obscureText: obscurePassword,
                decoration: InputDecoration(labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => obscurePassword = !obscurePassword),
                    icon: Icon(obscurePassword
                        ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 16),
              FilledButton(onPressed: busy ? null : submit,
                child: Text(busy ? 'Please wait…' : register
                    ? 'Register for admin approval' : 'Sign in')),
              TextButton(onPressed: busy ? null : () => setState(() {
                register = !register; error = null;
              }), child: Text(register
                  ? 'Already have an account? Sign in'
                  : 'New driver? Register here')),
            ])),
        ),
      ))),
    ),
  );
}

class _ApprovalPendingPage extends StatelessWidget {
  const _ApprovalPendingPage({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final rejected = status == 'rejected';
    final disabled = status == 'disabled';
    return _DriverMessagePage(
      title: rejected ? 'Registration not approved'
          : disabled ? 'Driver account disabled' : 'Waiting for admin approval',
      message: rejected
          ? 'Your driver registration was rejected. Contact your administrator for assistance.'
          : disabled
              ? 'Your administrator has disabled this driver account. Contact them to restore access.'
              : 'Your driver account is registered, but an administrator must approve it before you can access the driver dashboard.',
    );
  }
}

class _DriverMessagePage extends StatelessWidget {
  const _DriverMessagePage({
    required this.title, required this.message, this.onRetry,
  });
  final String title, message;
  final VoidCallback? onRetry;

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DriverAuthGate()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(padding: const EdgeInsets.all(28),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.directions_bus_outlined, size: 56, color: Color(0xFF328B55)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          if (onRetry != null) OutlinedButton.icon(
            onPressed: onRetry, icon: const Icon(Icons.refresh),
            label: const Text('Try again')),
          OutlinedButton.icon(onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout), label: const Text('Sign out')),
        ]),
      ),
    )),
  );
}
