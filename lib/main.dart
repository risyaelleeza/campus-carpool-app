import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart'; // Make sure this matches your exact filename
import 'home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const CampusCarpoolApp());
}

class CampusCarpoolApp extends StatelessWidget {
  const CampusCarpoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Carpool',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      // StreamBuilder listens to Firebase Auth token cache state changes
      home: const AuthSessionGate(),
    );
  }
}

class AuthSessionGate extends StatelessWidget {
  const AuthSessionGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. If Firebase is still reading the device storage cache, show a loader
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 2. If a user token is active and valid, go directly to the HomeScreen
        if (snapshot.hasData && snapshot.data != null) {
          return HomeScreen(userEmail: snapshot.data!.email ?? 'Student');
        }

        // 3. Otherwise, if no user is signed in, prompt them to log in
        return const LoginScreen();
      },
    );
  }
}