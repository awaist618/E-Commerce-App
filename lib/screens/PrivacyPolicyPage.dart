import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("PRIVACY POLICY"),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text("Privacy Policy", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 15),
            Text("Your privacy is important to us. This Privacy Policy explains how we collect, use, and protect your personal information when you use our ShopSphere application."),
            SizedBox(height: 20),
            Text("1. Information Collection", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("We collect information you provide directly to us, such as when you create an account, place an order, or contact customer support. This may include your name, email address, phone number, and delivery address."),
            SizedBox(height: 20),
            Text("2. Use of Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("We use the information we collect to process your orders, provide customer support, improve our services, and communicate with you about promotions and updates."),
            SizedBox(height: 20),
            Text("3. Data Security", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("We implement reasonable security measures to protect your personal information from unauthorized access, use, or disclosure."),
            SizedBox(height: 20),
            Text("4. Third-Party Services", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("We may use third-party services, such as payment processors and delivery services, to facilitate our business operations. These third parties have their own privacy policies."),
            SizedBox(height: 20),
            Text("5. Contact Us", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("If you have any questions or concerns about our Privacy Policy, please contact us via the Help & Support section in the app."),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
