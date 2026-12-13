import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _titleController = TextEditingController();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // Add a new favorite route route to the user's sub-collection
  void _addNewFavorite() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Favorite Route', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Shortcut Name (e.g., Home to Class)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _originController,
                decoration: const InputDecoration(labelText: 'Pick-up Location', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _destinationController,
                decoration: const InputDecoration(labelText: 'Destination Campus', border: OutlineInputBorder()),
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
            onPressed: () async {
              if (_titleController.text.isEmpty || _originController.text.isEmpty || _destinationController.text.isEmpty) return;

              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(_currentUser!.uid)
                  .collection('favorites')
                  .add({
                'title': _titleController.text.trim(),
                'origin': _originController.text.trim(),
                'destination': _destinationController.text.trim(),
                'createdAt': Timestamp.now(),
              });

              _titleController.clear();
              _originController.clear();
              _destinationController.clear();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(body: Center(child: Text('Please log in.')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorite Routes', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .collection('favorites')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.star_border_rounded, size: 70, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No favorite routes saved yet!\nTap the button below to add one.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 15)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var data = snapshot.data!.docs[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: const CircleAvatar(
                    backgroundColor: Colors.amber,
                    child: Icon(Icons.star, color: Colors.white),
                  ),
                  title: Text(data['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    key: ValueKey(data.id),
                    child: Text('${data['origin']} ➔ ${data['destination']}', style: TextStyle(color: Colors.grey[800])),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(_currentUser!.uid)
                          .collection('favorites')
                          .doc(data.id)
                          .delete();
                    },
                  ),
                  onTap: () {
                    // Send selected route back to the HomeScreen search form field natively
                    Navigator.pop(context, {
                      'origin': data['origin'],
                      'destination': data['destination']
                    });
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNewFavorite,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Route'),
      ),
    );
  }
}