import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import '../services/tutorial_service.dart';
import '../widgets/tutorial_overlay.dart';

class CheckoutPage extends StatefulWidget {
  final List<QueryDocumentSnapshot> cartItems;
  final double totalAmount;

  const CheckoutPage({super.key, required this.cartItems, required this.totalAmount});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  String _paymentMethod = "Online Payment"; // Default to Online as requested
  XFile? _paymentScreenshot;
  bool _isLoading = false;
  bool _isInfoComplete = true;

  final String cloudName = "dv6pxf0hh";
  final String uploadPreset = "f4lxkbpv";

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      var userData = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (userData.exists) {
        setState(() {
          _nameController.text = userData['username'] ?? "";
          _phoneController.text = userData['phone'] ?? "";
          _addressController.text = userData['address'] ?? "";
          _isInfoComplete = _phoneController.text.isNotEmpty && _addressController.text.isNotEmpty;
        });
      }
    }
  }

  Future<void> _pickScreenshot() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _paymentScreenshot = image);
    }
  }

  Future<void> _placeOrder() async {
    if (!_isInfoComplete) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Complete your profile first!")));
      return;
    }

    if (_paymentMethod == "Online Payment" && _paymentScreenshot == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please upload payment screenshot"), backgroundColor: Colors.orange));
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      User? user = FirebaseAuth.instance.currentUser;

      try {
        String screenshotUrl = "";
        if (_paymentScreenshot != null) {
          final cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);
          CloudinaryResponse response = await cloudinary.uploadFile(
            CloudinaryFile.fromFile(_paymentScreenshot!.path, resourceType: CloudinaryResourceType.Image),
          );
          screenshotUrl = response.secureUrl;
        }

        List<Map<String, dynamic>> items = widget.cartItems.map((doc) {
          var data = doc.data() as Map<String, dynamic>;
          return {
            'title': data['title'],
            'price': data['price'],
            'imageUrl': data['imageUrl'],
            'adminId': data['adminId'] ?? 'SUPER_ADMIN',
          };
        }).toList();

        await FirebaseFirestore.instance.collection('orders').add({
          'userId': user!.uid,
          'customerName': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'totalAmount': widget.totalAmount,
          'paymentMethod': _paymentMethod,
          'paymentScreenshot': screenshotUrl,
          'paymentStatus': _paymentMethod == "Online Payment" ? 'Pending Verification' : 'N/A',
          'items': items,
          'adminIds': items.map((e) => e['adminId']).toSet().toList(),
          'status': 'Pending',
          'orderStatus': 'Pending', // Added for consistency with TrackOrdersPage
          'createdAt': Timestamp.now(),
        });

        for (var doc in widget.cartItems) {
          await FirebaseFirestore.instance.collection('carts').doc(doc.id).delete();
        }

        if (mounted) {
          if (tutorialService.currentStep.value == 24) {
            tutorialService.nextStep();
          }
          _showSuccessDialog();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.check_circle, color: Colors.green, size: 80),
        content: const Text(
          "Order Placed Successfully!\n\nYour payment is being verified by the admin. You can track it in your profile.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(context, '/MainPage', (route) => false);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text("BACK TO SHOPPING", style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("CHECKOUT", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        backgroundColor: Colors.blueAccent,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Payment Instructions
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Colors.blueAccent, Colors.blue]),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.blueAccent.withOpacity(0.3), blurRadius: 10)],
                              ),
                              child: const Column(
                                children: [
                                  Text("PAYMENT INSTRUCTIONS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                  SizedBox(height: 15),
                                  Text("Please send exactly the total amount to:", style: TextStyle(color: Colors.white70)),
                                  SizedBox(height: 10),
                                  Text("Payment Number will be provided by Admin", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text("(JazzCash - Admin)", style: TextStyle(color: Colors.white, fontSize: 14)),
                                  SizedBox(height: 15),
                                  Text("Take a screenshot after payment and upload it below.", style: TextStyle(color: Colors.white, fontSize: 12, fontStyle: FontStyle.italic)),
                                ],
                              ),
                            ),
                            
                            const SizedBox(height: 30),
                            const Text("Delivery Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 15),
                            _buildField(_nameController, "Full Name", Icons.person),
                            const SizedBox(height: 15),
                            _buildField(_phoneController, "Phone Number", Icons.phone),
                            const SizedBox(height: 15),
                            _buildField(_addressController, "Full Address", Icons.location_on, maxLines: 2),
                            
                            const SizedBox(height: 30),
                            const Text("Payment Screenshot", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 15),
                            GestureDetector(
                              onTap: _pickScreenshot,
                              child: Container(
                                height: 200,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.blueAccent.withOpacity(0.3), style: BorderStyle.solid),
                                ),
                                child: _paymentScreenshot == null 
                                  ? const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.cloud_upload_outlined, size: 50, color: Colors.blueAccent),
                                        SizedBox(height: 10),
                                        Text("Tap to upload JazzCash Receipt", style: TextStyle(color: Colors.grey)),
                                      ],
                                    )
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.file(File(_paymentScreenshot!.path), fit: BoxFit.contain),
                                    ),
                              ),
                            ),
                            
                            const Spacer(),
                            const SizedBox(height: 30),
                            const Divider(),
                            const SizedBox(height: 15),
                            FittedBox(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("Payable Amount", style: TextStyle(fontSize: 18, color: Colors.grey)),
                                  const SizedBox(width: 20),
                                  Text("Rs. ${widget.totalAmount}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                                ],
                              ),
                            ),
                            
                            const SizedBox(height: 30),
                            SizedBox(
                              width: double.infinity,
                              height: 60,
                              child: ElevatedButton(
                                onPressed: _placeOrder,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                  elevation: 5,
                                ),
                                child: const Text("PLACE ORDER NOW", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                            ),
                            const SizedBox(height: 50),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
            ),
          TutorialOverlay(
            step: 24,
            text: "Final Step! Fill your delivery info, upload your JazzCash receipt, and click 'PLACE ORDER NOW' to finish. Welcome to the family!",
            alignment: Alignment.topCenter,
            pointerOffset: Offset(size.width / 2, size.height - 80),
          ),
          ],
        ),
    );
  }

  Widget _buildField(TextEditingController controller, String label, IconData icon, {int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blueAccent),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
      validator: (val) => val!.isEmpty ? "Required" : null,
    );
  }
}
