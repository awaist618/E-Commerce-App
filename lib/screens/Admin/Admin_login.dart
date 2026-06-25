import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import 'dart:convert';
import 'dart:async';
import '../../config.dart';
import '../../services/email_service.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isObscure = true;
  bool _isLoading = false;
  bool _rememberMe = true;
  final String mainAdminEmail = AppConfig.adminEmail;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _usernameController.text = prefs.getString('saved_admin_username') ?? '';
      _passwordController.text = prefs.getString('saved_admin_password') ?? '';
      _rememberMe = prefs.getBool('admin_remember_me') ?? true;
    });
  }

  void _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      String user = _usernameController.text.trim();
      String pass = _passwordController.text.trim();

      try {
        // ... rest of login logic ...
        // 1. Check Firestore Admins (including Main Admin if stored there)
        var adminQuery = await FirebaseFirestore.instance
            .collection('admins')
            .where('username', isEqualTo: user)
            .where('password', isEqualTo: pass)
            .get();

        if (adminQuery.docs.isNotEmpty) {
          var data = adminQuery.docs.first.data();
          bool isMain = data['username'] == mainAdminEmail || (data['isMain'] ?? false);
          _successRedirect(isMain: isMain, adminData: data, docId: adminQuery.docs.first.id);
        } 
        else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Invalid Admin Credentials'), backgroundColor: Colors.redAccent),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _forgotPassword() async {
    String email = _usernameController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your registered admin email first."),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Core Check: Account Existence
      var query = await FirebaseFirestore.instance.collection('admins').where('username', isEqualTo: email).get();
      
      if (query.docs.isEmpty && email != mainAdminEmail) {
        throw "Admin account not found in our records.";
      }

      // 2. Generate and Send Code
      String generatedCode = (Random().nextInt(9000) + 1000).toString();
      
      // Send Real Email via EmailService
      bool sent = await EmailService.sendRecoveryCode(email, generatedCode);

      if (mounted) {
        if (sent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(email == mainAdminEmail 
                  ? "A secure master code has been sent to your inbox." 
                  : "Recovery code sent to $email"),
              backgroundColor: Colors.blueAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Email service busy. Check console for code."), backgroundColor: Colors.orange),
          );
        }
        _showEnhancedRecoveryDialog(email, generatedCode);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEnhancedRecoveryDialog(String email, String initialCode) {
    final TextEditingController codeController = TextEditingController();
    final TextEditingController newPassController = TextEditingController();
    final TextEditingController confirmPassController = TextEditingController();
    
    int step = 1; // 1: Verify Code, 2: New Password
    String currentCode = initialCode;
    bool isVerifying = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            scrollable: true,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.security_rounded, color: Colors.blueAccent),
                const SizedBox(width: 10),
                Text(step == 1 ? "Verification" : "Reset Password"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (step == 1) ...[
                  const Text("A 4-digit security code has been sent to:", style: TextStyle(fontSize: 13, color: Colors.grey)),
                  Text(email, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
                    decoration: InputDecoration(
                      hintText: "0000",
                      counterText: "",
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text("Check your Gmail inbox (including spam) for the code.", style: TextStyle(fontSize: 11, color: Colors.grey)),
                ] else ...[
                  const Text("Create a strong new password for your admin account.", style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: newPassController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "New Password",
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: confirmPassController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Confirm Password",
                      prefixIcon: const Icon(Icons.lock_reset),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                onPressed: isVerifying ? null : () async {
                  if (step == 1) {
                    if (codeController.text == currentCode) {
                      setDialogState(() => step = 2);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Invalid verification code!"), backgroundColor: Colors.red),
                      );
                    }
                  } else {
                    String p1 = newPassController.text.trim();
                    String p2 = confirmPassController.text.trim();
                    
                    if (p1.length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password too short (min 6 chars)")));
                      return;
                    }
                    if (p1 != p2) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Passwords do not match!")));
                      return;
                    }

                    setDialogState(() => isVerifying = true);
                    try {
                      var query = await FirebaseFirestore.instance.collection('admins').where('username', isEqualTo: email).get();
                      if (query.docs.isNotEmpty) {
                        await query.docs.first.reference.update({'password': p1});
                      } else if (email == mainAdminEmail) {
                        // Create super admin record if it doesn't exist
                        await FirebaseFirestore.instance.collection('admins').add({
                          'username': email,
                          'password': p1,
                          'isMain': true,
                          'permissions': {'Products': true, 'Orders': true, 'Users': true, 'Sales': true}
                        });
                      }
                      
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Password Reset Successful! Login now."), backgroundColor: Colors.green),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                      }
                      setDialogState(() => isVerifying = false);
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: isVerifying 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(step == 1 ? "VERIFY" : "UPDATE"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _successRedirect({required bool isMain, Map<String, dynamic>? adminData, String? docId}) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Save credentials for next time if Remember Me is checked
    await prefs.setBool('admin_remember_me', _rememberMe);
    if (_rememberMe) {
      await prefs.setString('saved_admin_username', _usernameController.text.trim());
      await prefs.setString('saved_admin_password', _passwordController.text.trim());
    } else {
      await prefs.remove('saved_admin_username');
      await prefs.remove('saved_admin_password');
    }

    await prefs.setBool('isAdminLoggedIn', true);
    await prefs.setBool('isMainAdmin', isMain);
    if (docId != null) await prefs.setString('adminDocId', docId);
    if (adminData != null) {
      await prefs.setString('adminUsername', adminData['username'] ?? "");
      await prefs.setString('adminData', json.encode(adminData));
    } else if (isMain) {
       await prefs.setString('adminUsername', mainAdminEmail);
       await prefs.setString('adminData', json.encode({
         'username': mainAdminEmail,
         'isMain': true,
         'permissions': {'Products': true, 'Orders': true, 'Users': true, 'Sales': true}
       }));
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isMain ? 'Welcome back, Awais!' : 'Welcome, Admin')));
      Navigator.pushReplacementNamed(
        context, 
        '/AdminDashboard', 
        arguments: {'isMain': isMain, 'adminData': adminData, 'docId': docId}
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 300,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blueAccent, Colors.blue], begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(60), bottomRight: Radius.circular(60)),
            ),
          ),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          const Icon(Icons.admin_panel_settings_rounded, size: 80, color: Colors.white),
                          const SizedBox(height: 10),
                          const Text("ADMIN PANEL", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2)),
                          const SizedBox(height: 30),
                          Card(
                            elevation: 8,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text("Login to continue", style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 30),
                                    TextFormField(
                                      controller: _usernameController,
                                      decoration: const InputDecoration(labelText: "Username / Email", prefixIcon: Icon(Icons.person_outline)),
                                      validator: (v) => v!.isEmpty ? "Required" : null,
                                    ),
                                    const SizedBox(height: 20),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _isObscure,
                                      decoration: InputDecoration(
                                        labelText: "Password",
                                        prefixIcon: const Icon(Icons.lock_outline),
                                        suffixIcon: IconButton(
                                          icon: Icon(_isObscure ? Icons.visibility : Icons.visibility_off),
                                          onPressed: () => setState(() => _isObscure = !_isObscure),
                                        ),
                                      ),
                                      validator: (v) => v!.isEmpty ? "Required" : null,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: Checkbox(
                                                value: _rememberMe,
                                                onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                                activeColor: Colors.blueAccent,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Text("Remember Me", style: TextStyle(color: Colors.grey, fontSize: 13)),
                                          ],
                                        ),
                                        TextButton(
                                          onPressed: _forgotPassword,
                                          child: const Text("Forgot Password?", style: TextStyle(color: Colors.blueAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 55,
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : _login,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blueAccent,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                          elevation: 4,
                                        ),
                                        child: _isLoading 
                                          ? const CircularProgressIndicator(color: Colors.white)
                                          : const Text("AUTHENTICATE", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 20),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Back to Store", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(height: 20),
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
    );
  }
}
