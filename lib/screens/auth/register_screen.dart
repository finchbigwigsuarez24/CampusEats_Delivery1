import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/primary_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (!form.currentState!.validate()) return;
    setState(() => loading = true);

    User? created;

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(), password: password.text,
      );
      created = credential.user!;

      await FirebaseFirestore.instance.collection('users').doc(created.uid).set({
        'fullName': name.text.trim(), 'email': created.email,
        'role': 'campus_user', 'isActive': true,
      });

      created = null;
      var emailSent = true;
      try {
        await credential.user!.sendEmailVerification();
      } on FirebaseAuthException {
        emailSent = false;
      }
      
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(emailSent
          ? 'Account created. Check your email for the verification link before signing in.'
          : 'Account created, but the email could not be sent. Sign in to request another link.')));
    } catch (error) {
      if (created != null) {
        try { await created.delete(); } catch (_) { await FirebaseAuth.instance.signOut(); }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Registration failed: $error')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Campus user registration')),
    body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430), child: Form(
      key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Create your account', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Register as a campus user. Verify your email before signing in.'),
        const SizedBox(height: 24),
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Full name'),
          validator: (value) => value == null || value.trim().isEmpty ? 'Enter your name.' : null),
        const SizedBox(height: 16),
        TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email', helperText: 'Use an email address you can access.', helperMaxLines: 2),
          validator: (value) => value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim()) ? 'Enter a valid email.' : null),
        const SizedBox(height: 16),
        TextFormField(controller: password, obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
          validator: (value) => value == null || value.length < 6 ? 'Use at least 6 characters.' : null),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Create account', onPressed: register, isLoading: loading),
      ]),
    ))))),
  );
}
