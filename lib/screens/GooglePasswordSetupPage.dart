import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GooglePasswordSetupPage extends StatefulWidget {
  final User user;
  const GooglePasswordSetupPage({super.key, required this.user});

  @override
  State<GooglePasswordSetupPage> createState() => _GooglePasswordSetupPageState();
}

class _GooglePasswordSetupPageState extends State<GooglePasswordSetupPage> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _isObscure = true;
  final _formKey = GlobalKey<FormState>();

  Future<void> _completeSetup() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).update({
          'password': _passwordController.text.trim(),
          'isSetupComplete': true,
        });

        if (mounted) {
          Navigator.pushReplacementNamed(context, '/MainPage');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error saving data: $e"), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Google Logo Representation
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _googleLetter("G", Colors.blue),
                      _googleLetter("o", Colors.red),
                      _googleLetter("o", Colors.orange),
                      _googleLetter("g", Colors.blue),
                      _googleLetter("l", Colors.green),
                      _googleLetter("e", Colors.red),
                    ],
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    "Set a password",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w400, fontFamily: 'GoogleSans'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Use a strong password to protect your ShopSphere account",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                  const SizedBox(height: 35),
                  
                  // Professional Container
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        _buildGoogleField(
                          controller: _passwordController,
                          hint: "Create password",
                          isDark: isDark,
                          obscureText: _isObscure,
                        ),
                        Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade300),
                        _buildGoogleField(
                          controller: _confirmPasswordController,
                          hint: "Confirm",
                          isDark: isDark,
                          obscureText: _isObscure,
                          validator: (v) => v != _passwordController.text ? "Passwords don't match" : null,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        height: 24,
                        width: 24,
                        child: Checkbox(
                          value: !_isObscure,
                          onChanged: (v) => setState(() => _isObscure = !v!),
                          activeColor: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text("Show password", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  
                  const SizedBox(height: 40),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          if (mounted) Navigator.pushReplacementNamed(context, '/HomePage');
                        },
                        child: const Text("Cancel", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                      ),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _completeSetup,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        child: _isLoading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text("Next", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _googleLetter(String letter, Color color) {
    return Text(
      letter,
      style: TextStyle(
        color: color,
        fontSize: 32,
        fontWeight: FontWeight.bold,
        fontFamily: 'ProductSans', // You can use standard bold if font not found
      ),
    );
  }

  Widget _buildGoogleField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator ?? (v) => v!.length < 6 ? "At least 6 characters" : null,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontSize: 15),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      ),
    );
  }
}
