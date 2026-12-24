import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/firebase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

String authError(FirebaseAuthException e) => switch (e.code) {
      'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Wrong email or password',
      'email-already-in-use' => 'An account already exists for that email',
      'weak-password' => 'Password is too weak',
      'too-many-requests' => 'Too many attempts, try again later',
      'network-request-failed' => 'Check your internet connection',
      _ => e.message ?? e.code,
    };

/// Black header with the logo + a white rounded sheet holding the form.
/// It always fills the whole screen and scrolls only if the screen is too small.
class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.title, required this.subtitle, required this.children, this.showBack = false});
  final String title, subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.black,
        body: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final headerHeight = (box.maxHeight * .24).clamp(110.0, 210.0);
            return SingleChildScrollView(
              child: Column(children: [
                SizedBox(
                  height: headerHeight,
                  child: Stack(alignment: Alignment.center, children: [
                    Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Logo(size: (headerHeight * .32).clamp(30.0, 46.0)),
                      const SizedBox(height: 8),
                      const Text('ANIME GEAR  ·  COSPLAY  ·  MERCH',
                          style: TextStyle(color: C.orange, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w600)),
                    ]),
                    if (showBack) const Positioned(left: 4, top: 4, child: BackButton(color: C.white)),
                  ]),
                ),
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: box.maxHeight - headerHeight),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: const BoxDecoration(
                      color: C.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: C.black)),
                        const SizedBox(height: 4),
                        Text(subtitle, style: const TextStyle(color: C.grey)),
                        const SizedBox(height: 22),
                        ...children,
                      ]),
                    ),
                  ),
                ),
              ]),
            );
          }),
        ),
      );
}

class _Footer extends StatelessWidget {
  const _Footer(this.question, this.action, this.onTap);
  final String question, action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(question, style: const TextStyle(color: C.grey)),
        TextButton(onPressed: onTap, child: Text(action)),
      ]);
}

// ---------------------------------------------------------------- Login
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final user = (await auth.signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text)).user!;
      if (!user.emailVerified) {
        // Not verified: send a fresh link and block the login.
        try {
          await user.sendEmailVerification();
        } catch (_) {}
        await auth.signOut();
        if (mounted) showMessage(context, 'Verify your email first. We sent you a new link', error: true);
      }
      // If verified, the AuthGate in main.dart switches to the home screen by itself.
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, authError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthShell(
        title: 'Welcome back',
        subtitle: 'Log in to continue shopping',
        children: [
          Form(
            key: _form,
            child: Column(children: [
              AizoField(controller: _email, hint: 'Email address', icon: Icons.email_outlined, validator: validateEmail, keyboardType: TextInputType.emailAddress),
              AizoField(controller: _password, hint: 'Password', icon: Icons.lock_outline, validator: validatePassword, isPassword: true, action: TextInputAction.done),
            ]),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                child: const Text('Forgot password?')),
          ),
          AizoButton('Log In', busy: _busy, onPressed: _login),
          const SizedBox(height: 12),
          _Footer("Don't have an account?", 'Sign Up',
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpScreen()))),
        ],
      );
}

// -------------------------------------------------------------- Sign up
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final user = (await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _password.text)).user!;
      await user.updateDisplayName(_name.text.trim());
      // Save the profile in Firestore: users/{uid}
      await db.collection('users').doc(user.uid).set({
        'name': _name.text.trim(),
        'email': _email.text.trim().toLowerCase(),
        'isAdmin': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await user.sendEmailVerification();
      await auth.signOut();
      if (!mounted) return;
      showMessage(context, 'Account created! Check your email to verify it, then log in');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, authError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthShell(
        title: 'Create account',
        subtitle: 'Join Aizo and gear up',
        showBack: true,
        children: [
          Form(
            key: _form,
            child: Column(children: [
              AizoField(controller: _name, hint: 'Full name', icon: Icons.person_outline, validator: (v) => validateRequired(v, 'Enter your name')),
              AizoField(controller: _email, hint: 'Email address', icon: Icons.email_outlined, validator: validateEmail, keyboardType: TextInputType.emailAddress),
              AizoField(controller: _password, hint: 'Password', icon: Icons.lock_outline, validator: validatePassword, isPassword: true),
              AizoField(
                hint: 'Confirm password', icon: Icons.lock_outline, isPassword: true, action: TextInputAction.done,
                validator: (v) => v != _password.text || (v?.isEmpty ?? true) ? 'Passwords do not match' : null,
              ),
            ]),
          ),
          const SizedBox(height: 8),
          AizoButton('Sign Up', busy: _busy, onPressed: _signUp),
          const SizedBox(height: 12),
          _Footer('Already have an account?', 'Log In', () => Navigator.pop(context)),
        ],
      );
}

// ------------------------------------------------------- Forgot password
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await auth.sendPasswordResetEmail(email: _email.text.trim());
      if (mounted) showMessage(context, 'If that account exists, a reset link was sent');
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, authError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthShell(
        title: 'Forgot password?',
        subtitle: "Enter your email and we'll send you a reset link",
        showBack: true,
        children: [
          Form(
            key: _form,
            child: AizoField(controller: _email, hint: 'Email address', icon: Icons.email_outlined, validator: validateEmail, keyboardType: TextInputType.emailAddress, action: TextInputAction.done),
          ),
          const SizedBox(height: 8),
          AizoButton('Send Reset Link', busy: _busy, onPressed: _reset),
          const SizedBox(height: 12),
          Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Login'))),
        ],
      );
}
