import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart'; // 🗺️ ADDED: Essential Maps library import
import 'offer_ride_screen.dart';
import 'driver_management_screen.dart';
import 'passenger_history_screen.dart';
import 'ride_chat_screen.dart';
import 'favourites_screen.dart';

class HomeScreen extends StatefulWidget {
  final String userEmail;

  const HomeScreen({super.key, required this.userEmail});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _destinationController = TextEditingController();
  List<dynamic> _matchedRides = [];
  bool _isLoading = false;
  String _profileName = ''; // Stores the real name

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  // Fetch the real name of the logged-in user from Firestore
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
      print("Error loading profile name: $e");
    }

    // Fallback if name is empty or not found
    if (_profileName.isEmpty) {
      setState(() {
        _profileName = widget.userEmail.contains('@')
            ? widget.userEmail.split('@')[0]
            : widget.userEmail;
      });
    }
  }

  Future<void> _findCarpoolMatches() async {
    if (_destinationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a destination first')),
      );
      return;
    }

    setState(() => _isLoading = true);

    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/match-ride';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "passengerDestination": _destinationController.text.trim()
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _matchedRides = data['matches'];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Server returned an internal error.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection failed: Ensure your backend is running. Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Displays a pop-up confirmation modal before committing the choice
  void _showJoinConfirmationDialog(String rideId, String driverName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Join Carpool?', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Do you want to book a seat with Driver $driverName?'),
                const SizedBox(height: 16),

                // Fixed height container displaying the live Google Map widget interface
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: const GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(3.2172, 101.5411), // Default near UiTM Shah Alam [cite: 3]
                        zoom: 14.0,
                      ),
                      mapType: MapType.normal,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
              onPressed: () {
                Navigator.pop(context);
                _joinRideAction(rideId);
              },
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Sends the join execution request over the hotspot network to laptop backend node
  Future<void> _joinRideAction(String rideId) async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/join-ride';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "rideId": rideId,
          "passengerId": currentUser.uid
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Success! You have joined this carpool! 🎉'),
              backgroundColor: Colors.green
          ),
        );
        // Refresh the search listings dynamically to reflect the updated seat subtraction
        _findCarpoolMatches();
      } else {
        String errorMsg = data['error'] ?? 'Failed to join ride.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection failed: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _destinationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Welcome, $_profileName',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.indigo,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.confirmation_number, color: Colors.white),
            tooltip: 'My Booked Rides',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PassengerHistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.directions_car, color: Colors.white),
            tooltip: 'Manage My Offered Rides',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DriverManagementScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Logging out...'), duration: Duration(milliseconds: 500)),
              );
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            TextField(
              controller: _destinationController,
              decoration: InputDecoration(
                labelText: 'Search Campus Destination',
                hintText: 'e.g., Shah Alam',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.location_on, color: Colors.indigo),
                // suffix row layout to display both Favorites Star and Search Glass cleanly side-by-side
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.star_rate_rounded, color: Colors.amber, size: 28),
                      tooltip: 'Saved Favorites Shortcuts',
                      onPressed: () async {
                        // Navigate to favorites list panel screen and listen for choice pop returns
                        final selectedRoute = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                        );

                        // If a favorite was tapped, auto-populate the field and trigger execution matches instantly
                        if (selectedRoute != null && context.mounted) {
                          setState(() {
                            _destinationController.text = selectedRoute['destination'];
                          });
                          _findCarpoolMatches(); // Auto execute search query parameters refresh
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.indigo, size: 28),
                      onPressed: _findCarpoolMatches,
                    ),
                  ],
                ),
              ),
              onSubmitted: (_) => _findCarpoolMatches(),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _matchedRides.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Type "Shah Alam" or "Puncak Alam"\nand tap search to fetch available matches.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                  itemCount: _matchedRides.length,
                  itemBuilder: (context, index) {
                    final ride = _matchedRides[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          _showJoinConfirmationDialog(ride['id'], ride['driver']);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // 1. Left Side Profile Avatar
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.indigo.withOpacity(0.1),
                                child: const Icon(Icons.person, color: Colors.indigo, size: 24),
                              ),
                              const SizedBox(width: 14),

                              // 2. Middle Main Ride Details Block
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Driver Name + Star Badge Row
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            ride['driver'],
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Colors.black87
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.star, color: Colors.amber, size: 16),
                                        const SizedBox(width: 2),
                                        Text(
                                          ride['driverRating'] != null && ride['driverRating'] > 0
                                              ? '${ride['driverRating']}'
                                              : 'New',
                                          style: TextStyle(
                                            color: Colors.grey[700],
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),

                                    // Elegant Route Layout
                                    Text(
                                      '${ride['origin']} ➔ ${ride['destination']}',
                                      style: TextStyle(
                                          color: Colors.grey[800],
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500
                                      ),
                                    ),
                                    const SizedBox(height: 4),

                                    // Departure Time Display Row
                                    Row(
                                      children: [
                                        Icon(Icons.access_time_rounded, color: Colors.grey[600], size: 14),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            ride['departureTime'] ?? 'No time set',
                                            style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12,
                                                fontWeight: FontWeight.w400
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),

                                    // real-time vehicle description row badge
                                    Row(
                                      children: [
                                        Icon(Icons.directions_car_filled_rounded, color: Colors.grey[600], size: 14),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            '${ride['carModel'] ?? 'Unknown Vehicle'} • ${ride['plateNumber'] ?? 'N/A'}',
                                            style: TextStyle(
                                                color: Colors.indigo[700],
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // 3. Right Side Trailing Action/Status Badges Block
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  // Seats Available Tag Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.indigo.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${ride['availableSeats']} left',
                                      style: const TextStyle(
                                        color: Colors.indigo,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),

                                  // Chat IconButton Layout Wrap
                                  IconButton(
                                    icon: const Icon(Icons.chat_bubble_outline, color: Colors.indigo, size: 22),
                                    tooltip: 'Coordinate Ride',
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(8),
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
                            ],
                          ),
                        ),
                      ),
                    );
                  }
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => OfferRideScreen()),
          );
        },
        label: const Text('Offer a Ride'),
        icon: const Icon(Icons.add_location_alt_rounded),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
    );
  }
}