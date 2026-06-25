import 'package:flutter/material.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("TERMS OF SERVICE"),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text("Terms of Service", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 15),
            Text("By using ShopSphere, you agree to the following terms and conditions. Please read them carefully."),
            SizedBox(height: 20),
            Text("1. Account Responsibility", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("You are responsible for maintaining the confidentiality of your account credentials and for all activities that occur under your account."),
            SizedBox(height: 20),
            Text("2. User Conduct", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("You agree not to use the application for any unlawful purpose or to interfere with the operation of the services."),
            SizedBox(height: 20),
            Text("3. Orders and Payments", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("All orders are subject to acceptance and availability. Prices are subject to change without notice."),
            SizedBox(height: 20),
            Text("4. Intellectual Property", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("The content and logos within ShopSphere are the property of the developer and are protected by copyright laws."),
            SizedBox(height: 20),
            Text("5. Limitation of Liability", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("We are not liable for any indirect or consequential damages arising from the use of our services."),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
