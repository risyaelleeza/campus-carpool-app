import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ride_chat_screen.dart';

class PassengerHistoryScreen extends StatefulWidget {
  const PassengerHistoryScreen({super.key});

  @override
  State<PassengerHistoryScreen> createState() => _PassengerHistoryScreenState();
}

class _PassengerHistoryScreenState extends State<PassengerHistoryScreen> {
  List<dynamic> _bookedRides = [];
  bool _isLoading = true;
  String _profileName = ''; // Stores resolved passenger real name for the chat room

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _fetchPassengerBookings();
  }

  // Fetch the passenger's real name from Firestore to use inside the chat layout
  Future<void> _loadUserProfile() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _profileName = data['name'] ?? '';
          });
        }
      }
    } catch (e) {
      print("Error loading profile name inside history: $e");
    }
  }

  Future<void> _fetchPassengerBookings() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    if (mounted) setState(() => _isLoading = true);

    // Using your verified local hotspot IP address configuration
    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/passenger-rides';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"passengerId": currentUser.uid}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _bookedRides = data['bookedRides'];
        });
      } else {
        print("Server error fetching passenger history.");
      }
    } catch (e) {
      print("Connection error: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Displays an interactive feedback modal dialog for star selection
  void _showRatingDialog(String rideId, String driverId) {
    int selectedRating = 5;
    final TextEditingController reviewController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false, // Prevents closing without interacting
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Rate Your Ride Experience', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('How was your trip with this driver?'),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        iconSize: 28,
                        padding: EdgeInsets.zero, // Clears extra default material padding
                        constraints: const BoxConstraints(), // Lets the button wrap tightly around the icon
                        icon: Icon(
                          index < selectedRating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                        ),
                        onPressed: () {
                          setDialogState(() => selectedRating = index + 1);
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reviewController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Add a helpful comment (optional)...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    Navigator.pop(context); // Close modal instantly
                    await _submitRating(rideId, driverId, selectedRating, reviewController.text);
                  },
                  child: const Text('Submit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // NEW: Posts rating metrics down to Node server collection
  Future<void> _submitRating(String rideId, String driverId, int rating, String review) async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (driverId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Driver context missing.'), backgroundColor: Colors.red),
      );
      return;
    }

    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/rate-driver';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "rideId": rideId,
          "driverId": driverId,
          "passengerId": currentUser?.uid,
          "rating": rating,
          "reviewText": review
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Thanks for your feedback! ⭐'), backgroundColor: Colors.teal),
          );
        }
        _fetchPassengerBookings(); // Refresh list to handle custom status layouts
      }
    } catch (e) {
      print("Error submitting review metrics: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Booked Rides', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.indigo,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchPassengerBookings,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bookedRides.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.confirmation_number_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'You haven\'t booked any rides yet.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _bookedRides.length,
        itemBuilder: (context, index) {
          final ride = _bookedRides[index];
          bool isCompleted = ride['status'] == 'completed';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: isCompleted ? Colors.amber.withOpacity(0.2) : Colors.teal,
                child: Icon(isCompleted ? Icons.star : Icons.beenhere, color: isCompleted ? Colors.amber[800] : Colors.white),
              ),
              title: Text(
                'Driver: ${ride['driverName']}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  Text(
                    'Route: ${ride['origin']} ➔ ${ride['destination']}',
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Departure: ${ride['departureTime']}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              trailing: SizedBox(
                width: 140, // Increased width allocation to hold action elements cleanly
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // UPDATED: Swap badge for interactive text button if ride execution is complete
                    isCompleted
                        ? InkWell(
                      onTap: () => _showRatingDialog(ride['id'], ride['driverId'] ?? ''),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.star, color: Colors.amber, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Rate',
                              style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    )
                        : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Booked',
                        style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 2),

                    IconButton(
                      icon: const Icon(Icons.chat_bubble_outline, color: Colors.indigo, size: 22),
                      tooltip: 'Chat with Driver',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RideChatScreen(
                              rideId: ride['id'],
                              currentUserName: _profileName.isNotEmpty ? _profileName : "Passenger",
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}