import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';
import 'profile_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  // Firebase Auth transaction block
  Future<void> _handleFirebaseLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackbar('Please fill in your student email and password');
      return;
    }

    // Auto-append campus domain if the student just writes their ID number
    if (!email.contains('@')) {
      email = '$email@student.uitm.edu.my';
    }

    setState(() => _isLoading = true);

    try {
      // 1. Attempt to log into the cloud with entered credentials
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      _navigateToHome(userCredential.user?.email ?? email);

    } on FirebaseAuthException catch (e) {
      // Handles both old and new Firebase error codes for non-existent profiles
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          // Attempt auto-registration assuming it's a new student user profile
          UserCredential newCredential = await FirebaseAuth.instance
              .createUserWithEmailAndPassword(email: email, password: password);

          _showSnackbar('New student profile registered successfully!');
          _navigateToHome(newCredential.user?.email ?? email);
        } catch (signUpError) {
          // If it really was just a wrong password for an existing account, catch will trigger
          _showSnackbar('Authentication failed: Invalid credentials or password mismatch.');
        }
      } else if (e.code == 'wrong-password') {
        _showSnackbar('Incorrect password entered.');
      } else {
        _showSnackbar(e.message ?? 'Authentication error occurred.');
      }
    } catch (e) {
      _showSnackbar('Network error: Ensure your device has internet access.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _navigateToHome(String email) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => ProfileSetupScreen()),
    );
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.indigo),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'UiTM Carpool Login',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.indigo,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cloud_done, size: 80, color: Colors.indigo),
              const SizedBox(height: 16),
              const Text(
                'Campus Carpool Hub',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const Text(
                'Secured via Google Firebase Cloud',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Student Email or ID',
                  hintText: 'e.g., 2023277456',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person, color: Colors.indigo),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock, color: Colors.indigo),
                ),
              ),
              const SizedBox(height: 28),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _handleFirebaseLogin,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.indigo,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text(
                  'Secure Sign In / Register',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}