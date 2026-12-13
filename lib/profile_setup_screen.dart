import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  @override
  _ProfileSetupScreenState createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  String selectedRole = 'passenger'; // Default role
  final _nameController = TextEditingController();

  // NEW: Vehicle detail controllers
  final _carModelController = TextEditingController();
  final _plateNumberController = TextEditingController();

  bool _isLoading = false;

  void saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter your full name')),
      );
      return;
    }

    // Validation check for drivers before processing database write
    if (selectedRole == 'driver') {
      if (_carModelController.text.trim().isEmpty || _plateNumberController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Drivers must provide car model and plate number')),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // Create base mapping payload data
        Map<String, dynamic> userData = {
          'uid': user.uid,
          'name': _nameController.text.trim(),
          'role': selectedRole, // 'driver' or 'passenger'
          'createdAt': DateTime.now(),
          'rating': 0.0, // Initialize starting baseline rating for calculation endpoints
          'totalRidesCompleted': 0
        };

        // If role is driver, append vehicle structural mappings to doc
        if (selectedRole == 'driver') {
          userData['carModel'] = _carModelController.text.trim();
          userData['plateNumber'] = _plateNumberController.text.trim().toUpperCase();
        }

        // Save the user profile information directly to Firestore
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set(userData);

        // Get the current user's email safely
        String? currentUserEmail = FirebaseAuth.instance.currentUser?.email;

        // Navigate and pass the required parameter
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(userEmail: currentUserEmail ?? 'User'),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving profile: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Ensure controllers are disposed properly to avoid memory leakage crashes
  @override
  void dispose() {
    _nameController.dispose();
    _carModelController.dispose();
    _plateNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Complete Your Profile'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView( // Added scroll layout view support to avoid keyboard overflow crash
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 20),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person, color: Colors.indigo),
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Select Your Default Role:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Radio(
                  value: 'passenger',
                  groupValue: selectedRole,
                  activeColor: Colors.indigo,
                  onChanged: (value) {
                    setState(() { selectedRole = value.toString(); });
                  },
                ),
                Text('Passenger', style: TextStyle(fontSize: 15)),
                SizedBox(width: 30),
                Radio(
                  value: 'driver',
                  groupValue: selectedRole,
                  activeColor: Colors.indigo,
                  onChanged: (value) {
                    setState(() { selectedRole = value.toString(); });
                  },
                ),
                Text('Driver', style: TextStyle(fontSize: 15)),
              ],
            ),

            // conditionally animate/render inputs only when 'driver' state is triggered active
            if (selectedRole == 'driver') ...[
              const SizedBox(height: 24),
              const Divider(color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Vehicle Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _carModelController,
                decoration: InputDecoration(
                  labelText: 'Car Model (e.g. Myvi, Alza, Saga)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.directions_car, color: Colors.indigo),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _plateNumberController,
                textCapitalization: TextCapitalization.characters, // Automatically force uppercase text plate type
                decoration: InputDecoration(
                  labelText: 'License Plate Number (e.g. VAA 1234)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge, color: Colors.indigo),
                ),
              ),
            ],

            SizedBox(height: 40),
            _isLoading
                ? Center(child: CircularProgressIndicator())
                : ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              onPressed: saveProfile,
              child: Text('Get Started', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}