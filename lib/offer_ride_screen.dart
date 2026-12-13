import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OfferRideScreen extends StatefulWidget {
  @override
  _OfferRideScreenState createState() => _OfferRideScreenState();
}

class _OfferRideScreenState extends State<OfferRideScreen> {
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _seatsController = TextEditingController();

  DateTime? selectedDateTime;
  bool _isLoading = false;

  // Function to pick Date and Time
  void _pickDateTime() async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 30)),
    );

    if (date != null) {
      TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          selectedDateTime = DateTime(
              date.year, date.month, date.day, time.hour, time.minute
          );
        });
      }
    }
  }

  void publishRide() async {
    String pickup = _pickupController.text.trim();
    String destination = _destinationController.text.trim();
    String seatsText = _seatsController.text.trim();

    if (pickup.isEmpty || destination.isEmpty || seatsText.isEmpty || selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill up all fields and pick a time')),
      );
      return;
    }

    int? totalSeats = int.tryParse(seatsText);
    if (totalSeats == null || totalSeats <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid number of seats')),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // 1. Fetch the driver's real name and vehicle profiles from the 'users' collection first
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        String driverName = 'Driver';
        String carModel = 'Unknown Vehicle';
        String plateNumber = 'N/A';

        if (userDoc.exists && userDoc.data() != null) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          driverName = userData['name'] ?? 'Driver';

          // safe fallback extracts for vehicle metadata arrays
          carModel = userData['carModel'] ?? 'Unknown Vehicle';
          plateNumber = userData['plateNumber'] ?? 'N/A';
        }

        // 2. Save everything—including names and vehicle information—directly into the 'rides' collection
        await FirebaseFirestore.instance.collection('rides').add({
          'driverId': user.uid,
          'driverName': driverName,
          'driverEmail': user.email,
          'pickupPoint': pickup,
          'destination': destination,
          'departureTime': Timestamp.fromDate(selectedDateTime!),
          'availableSeats': totalSeats,
          'passengersJoined': [],
          'status': 'active', // Vital status parameter layout used by backend filter matches
          'createdAt': DateTime.now(),

          // automatically append saved account hardware profile metrics seamlessly
          'carModel': carModel,
          'plateNumber': plateNumber,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride published successfully! 🎉'), backgroundColor: Colors.green),
        );

        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to publish ride: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _seatsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Offer a Ride'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              TextField(
                controller: _pickupController,
                decoration: InputDecoration(
                  labelText: 'Pick-up Location',
                  prefixIcon: Icon(Icons.location_on, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
              TextField(
                controller: _destinationController,
                decoration: InputDecoration(
                  labelText: 'Destination (e.g., Shah Alam)',
                  prefixIcon: Icon(Icons.flag, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
              TextField(
                controller: _seatsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Available Seats',
                  prefixIcon: Icon(Icons.event_seat, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 20),
              ListTile(
                title: Text(selectedDateTime == null
                    ? 'No Departure Time Selected'
                    : 'Departure: ${selectedDateTime.toString().substring(0, 16)}'),
                trailing: Icon(Icons.calendar_month, color: Colors.indigo),
                tileColor: Colors.indigo.withOpacity(0.05),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                onTap: _pickDateTime,
              ),
              SizedBox(height: 40),
              _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: publishRide,
                child: Text('Publish Ride Listing', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}