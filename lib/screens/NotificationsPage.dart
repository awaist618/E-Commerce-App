import 'package:flutter/material.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("NOTIFICATIONS"),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 20),
            Text("No new notifications", style: TextStyle(fontSize: 18, color: Colors.grey)),
            SizedBox(height: 10),
            Text("We'll let you know when something important happens.", style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
