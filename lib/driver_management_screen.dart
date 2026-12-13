import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'ride_chat_screen.dart';

class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  List<dynamic> _driverRides = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDriverActiveRides();
  }

  Future<void> _fetchDriverActiveRides() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    if (mounted) setState(() => _isLoading = true);

    // Keep using verified hotspot IP address
    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/driver-rides';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"driverId": currentUser.uid}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _driverRides = data['activeRides'];
        });
      } else {
        print("Server error tracking stats.");
      }
    } catch (e) {
      print("Connection error: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Function to mark the ride as completed via Node.js backend
  Future<void> _completeRide(String rideId) async {
    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/complete-ride';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"rideId": rideId}),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Ride marked as completed! 🎉'),
                backgroundColor: Colors.green
            ),
          );
        }
        _fetchDriverActiveRides(); // Refresh dashboard data fields
      }
    } catch (e) {
      print("Error completing ride: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Offered Rides', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.indigo,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchDriverActiveRides,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _driverRides.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.assignment_late_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'You have not offered any rides yet.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _driverRides.length,
        itemBuilder: (context, index) {
          final ride = _driverRides[index];
          List<dynamic> passengers = ride['passengers'] ?? [];
          bool isCompleted = ride['status'] == 'completed';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${ride['origin']} ➔ ${ride['destination']}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline, color: Colors.indigo, size: 22),
                        tooltip: 'Open Ride Chat',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RideChatScreen(
                                rideId: ride['id'],
                                currentUserName: "Driver",
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${ride['availableSeats']} seats left',
                          style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Departure Time: ${ride['departureTime']}', style: const TextStyle(color: Colors.grey)),
                  const Divider(height: 24),
                  const Text(
                    'Booked Passengers:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  passengers.isEmpty
                      ? const Text('No passengers have joined this ride yet.', style: TextStyle(color: Colors.grey, fontSize: 13))
                      : Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: passengers.map((name) {
                      return Chip(
                        avatar: const CircleAvatar(
                          backgroundColor: Colors.indigo,
                          child: Icon(Icons.person, size: 12, color: Colors.white),
                        ),
                        label: Text(name, style: const TextStyle(fontSize: 13)),
                        backgroundColor: Colors.indigo.withOpacity(0.08),
                      );
                    }).toList(),
                  ),

                  // Completion Status Check or Action Button Trigger
                  const Divider(height: 32),
                  isCompleted
                      ? Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '✅ Completed',
                        style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  )
                      : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                      label: const Text('Mark as Completed', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _completeRide(ride['id']),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}