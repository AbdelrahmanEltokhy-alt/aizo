import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/firebase.dart';
import 'core/theme.dart';
import 'features/auth/auth_screens.dart';
import 'features/home/main_shell.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AizoApp());
}

class AizoApp extends StatelessWidget {
  const AizoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Aizo',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: const AuthGate(),
      );
}

/// Listens to the login state: verified user -> Home, otherwise -> Login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: auth.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.red)));
          }
          final verified = snapshot.data?.emailVerified ?? false;
          return verified ? const MainShell() : const LoginScreen();
        },
      );
}
