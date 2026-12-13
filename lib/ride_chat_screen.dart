import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class RideChatScreen extends StatefulWidget {
  final String rideId;
  final String currentUserName;

  const RideChatScreen({super.key, required this.rideId, required this.currentUserName});

  @override
  State<RideChatScreen> createState() => _RideChatScreenState();
}

class _RideChatScreenState extends State<RideChatScreen> {
  List<dynamic> _messages = [];
  bool _isLoading = false;

  final List<String> _quickTemplates = [
    "I've arrived at the pickup point!📍",
    "On my way down now.🏃‍♂️",
    "Running 5 mins late due to campus traffic.🚗",
    "I'm waiting near the faculty main foyer.🏢",
  ];

  @override
  void initState() {
    super.initState();
    _fetchMessages();
  }

  Future<void> _fetchMessages() async {
    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/get-messages/${widget.rideId}';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _messages = data['messages'];
        });
      }
    } catch (e) {
      print("Error loading updates: $e");
    }
  }

  Future<void> _sendBroadcast(String text) async {
    setState(() => _isLoading = true);

    String computerIpAddress = '10.30.176.66';
    String url = 'http://$computerIpAddress:3000/api/send-message';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "rideId": widget.rideId,
          "senderName": widget.currentUserName,
          "messageText": text
        }),
      );

      if (response.statusCode == 200) {
        _fetchMessages(); // Refresh message log instantly
      }
    } catch (e) {
      print("Send failure: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Coordination Chat', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.indigo,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchMessages,
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
              child: Text('No coordination updates sent yet.\nTap a template below to broadcast status.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                bool isMe = msg['senderName'] == widget.currentUserName;

                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.indigo : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12).copyWith(
                        bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                        bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg['senderName'],
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              color: isMe ? Colors.white70 : Colors.black54),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          msg['messageText'],
                          style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          msg['timestamp'] ?? '',
                          style: TextStyle(fontSize: 9, color: isMe ? Colors.white60 : Colors.black38),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(color: Colors.indigo),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: const Border(top: BorderSide(color: Colors.black12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick Tap Message Templates:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 45,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickTemplates.length,
                    itemBuilder: (context, idx) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        key: ValueKey(idx),
                        child: ActionChip(
                          backgroundColor: Colors.indigo.withOpacity(0.08),
                          label: Text(_quickTemplates[idx], style: const TextStyle(color: Colors.indigo, fontSize: 13)),
                          onPressed: () => _sendBroadcast(_quickTemplates[idx]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}