import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce_app/main.dart';
import 'package:e_commerce_app/screens/GooglePasswordSetupPage.dart';
import '../services/tutorial_service.dart';
import '../widgets/tutorial_overlay.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isObscure = true;
  bool _rememberMe = true;

  final ScrollController _scrollController = ScrollController();

  final GlobalKey _devKey = GlobalKey();
  final GlobalKey _mascotKey = GlobalKey();
  final GlobalKey _signupKey = GlobalKey();
  final GlobalKey _googleKey = GlobalKey();
  final GlobalKey _adminKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkTutorial();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkTutorial() async {
    if (await tutorialService.isFirstTimeOnboarding()) {
      _showTutorialChoice();
    }
  }

  void _scrollToBottom() {
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }

  void _showTutorialChoice() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Column(
          children: [
            Icon(Icons.auto_awesome, color: Colors.blueAccent, size: 50),
            SizedBox(height: 10),
            Text("Quick Tour?", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "Welcome to ShopSphere! Would you like a 1-minute tour of the features before you start?",
          textAlign: TextAlign.center,
        ),
        actionsPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    tutorialService.setOnboardingShown();
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("SKIP", style: TextStyle(color: Colors.grey)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    tutorialService.setOnboardingShown();
                    Navigator.pop(context);
                    tutorialService.startOnboardingTutorial();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("START", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _emailController.text = prefs.getString('saved_email') ?? '';
      _passwordController.text = prefs.getString('saved_password') ?? '';
      _rememberMe = prefs.getBool('remember_me') ?? true;
    });
  }

  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString('saved_email', _emailController.text.trim());
      await prefs.setString('saved_password', _passwordController.text.trim());
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
      await prefs.setBool('remember_me', false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      
      // Force account selection by signing out first
      await googleSignIn.signOut();
      
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      User? user = userCredential.user;

      if (user != null) {
        var userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

        // Check if account is frozen
        if (userDoc.exists && (userDoc.data()?['isFrozen'] ?? false)) {
          await googleSignIn.signOut();
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Account Disabled: Please register a new account with a fresh Gmail ID."), 
                backgroundColor: Colors.red,
                duration: Duration(seconds: 5),
              )
            );
          }
          setState(() => _isLoading = false);
          return;
        }

        bool isSetupComplete = userDoc.exists && (userDoc.data() as Map<String, dynamic>).containsKey('isSetupComplete') 
            ? userDoc.get('isSetupComplete') : true;

        if (!userDoc.exists || !isSetupComplete) {
          if (!userDoc.exists) {
            // 1. First save basic data to "admin database" (Firestore)
            await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
              'username': user.displayName ?? "User",
              'email': user.email,
              'profilePic': user.photoURL,
              'phone': "",
              'address': "",
              'createdAt': Timestamp.now(),
              'provider': 'google',
              'isSetupComplete': false, // Mark as incomplete
            });
          }

          // 2. Then show the interface to choose a password
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => GooglePasswordSetupPage(user: user)),
            );
          }
          return;
        }

        if (mounted) {
          Navigator.pushReplacementNamed(context, '/MainPage');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Google Sign-In Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _forgotPassword() async {
    String email = "";
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Reset Password"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter your registered email address to receive a reset link."),
            const SizedBox(height: 20),
            TextField(
              onChanged: (value) => email = value,
              decoration: InputDecoration(
                hintText: "example@gmail.com",
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (email.isNotEmpty) {
                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Reset link sent! Check your inbox.")),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            child: const Text("Send Link", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        // Check if account is frozen
        var userDoc = await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).get();
        if (userDoc.exists && (userDoc.data()?['isFrozen'] ?? false)) {
          await FirebaseAuth.instance.signOut();
          throw "Your account is permanently frozen due to policy violations. Please create a new account using a different Gmail address to continue using ShopSphere.";
        }

        if (userCredential.user != null && !userCredential.user!.emailVerified) {
          await FirebaseAuth.instance.signOut();
          throw "Please verify your email before logging in.";
        }

        await _saveCredentials();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login Successful!')));
          Navigator.pushReplacementNamed(context, '/MainPage');
        }
      } on FirebaseAuthException catch (e) {
        String message = e.message ?? "Login Failed";
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.orange));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    final Size size = MediaQuery.of(context).size;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: Stack(
        children: [
          // Background Gradient
          Container(
            height: double.infinity,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark 
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [Colors.blueAccent, Colors.white],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.3, 0.7],
              ),
            ),
          ),
          
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo / Icon
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
                        ),
                        child: Icon(Icons.shopping_bag_rounded, size: 70, color: isDark ? Colors.white : Colors.blueAccent),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "SHOPSPHERE",
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2, color: Colors.white),
                      ),
                      const SizedBox(height: 40),
                      
                      // Login Card
                      Container(
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
                        ),
                        child: Column(
                          children: [
                            Text("Welcome Back", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                            const SizedBox(height: 25),
                            _buildTextField(
                              controller: _emailController,
                              label: "Email Address",
                              icon: Icons.email_outlined,
                              isDark: isDark,
                              keyboard: TextInputType.emailAddress,
                              validator: (v) => v!.isEmpty ? "Enter email" : null,
                            ),
                            const SizedBox(height: 20),
                            _buildTextField(
                              controller: _passwordController,
                              label: "Password",
                              icon: Icons.lock_outline,
                              isPass: true,
                              isDark: isDark,
                              obscureText: _isObscure,
                              onToggle: () => setState(() => _isObscure = !_isObscure),
                              validator: (v) => v!.isEmpty ? "Enter password" : null,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: Checkbox(
                                    value: _rememberMe,
                                    onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                    activeColor: Colors.blueAccent,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Remember Me",
                                    style: TextStyle(color: isDark ? Colors.white60 : Colors.grey[600], fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _forgotPassword,
                                  child: const Text("Forgot Password?", style: TextStyle(color: Colors.blueAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                  elevation: 5,
                                  shadowColor: Colors.blueAccent.withOpacity(0.5),
                                ),
                                child: _isLoading 
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text("LOGIN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 30),
                      
                      // Social Login
                      const Text("OR CONTINUE WITH", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      const SizedBox(height: 20),
                      InkWell(
                        key: _googleKey,
                        onTap: _signInWithGoogle,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.network(
                                'https://cdn-icons-png.flaticon.com/512/2991/2991148.png', 
                                height: 20,
                                cacheHeight: 40,
                              ),
                              const SizedBox(width: 12),
                              Text("Google Account", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black)),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("New here? ", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                          TextButton(
                            key: _signupKey,
                            onPressed: () => Navigator.pushNamed(context, '/Signup'),
                            child: const Text("Create Account", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                          ),
                        ],
                      ),
                      
                      Divider(height: 20, indent: 50, endIndent: 50, color: isDark ? Colors.white10 : Colors.black12),
                      
                      TextButton.icon(
                        key: _devKey,
                        onPressed: () => Navigator.pushNamed(context, '/AboutDeveloper'),
                        icon: const Icon(Icons.info_outline, size: 18, color: Colors.blueAccent),
                        label: const Text("ABOUT DEVELOPER", style: TextStyle(color: Colors.blueAccent, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ),

                      const SizedBox(height: 10),
                      TextButton(
                        key: _adminKey,
                        onPressed: () => Navigator.pushNamed(context, '/AdminLogin'),
                        child: Text("ACCESS ADMIN PANEL", style: TextStyle(color: isDark ? Colors.white30 : Colors.black45, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          if (!isKeyboardVisible)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: false, // User can still click mascot to change theme
                child: GestureDetector(
                  key: _mascotKey,
                  onTap: () {
                    themeNotifier.value = themeNotifier.value == ThemeMode.light 
                        ? ThemeMode.dark 
                        : ThemeMode.light;
                    if (tutorialService.currentStep.value == 2) {
                      tutorialService.nextStep();
                    }
                  },
                  child: const SizedBox(
                    height: 100,
                    width: double.infinity,
                    child: WalkingCat()
                  ),
                ),
              ),
            ),

          // Tutorials
          TutorialOverlay(
            step: 1,
            text: "Welcome to ShopSphere! 🚀 Tap here to learn about our mission and the technology behind this platform.",
            alignment: Alignment.center,
            targetKey: _devKey,
          ),
          TutorialOverlay(
            step: 2,
            text: "Personalize your experience! 🌙 Tap our mascot to instantly toggle between beautiful Light and Dark themes.",
            alignment: Alignment.center,
            targetKey: _mascotKey,
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 3,
            text: "Ready to shop? 🛍️ Create a secure account in seconds and join our growing community of shoppers.",
            alignment: Alignment.center,
            targetKey: _signupKey,
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 4,
            text: "Speed things up! ⚡ Use your Google account for a seamless, one-tap login experience.",
            alignment: Alignment.center,
            targetKey: _googleKey,
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 5,
            text: "Authorized Personnel only 🔐. This portal allows administrators to manage inventory and oversee operations.",
            alignment: Alignment.center,
            targetKey: _adminKey,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPass = false,
    bool isDark = false,
    bool obscureText = false,
    VoidCallback? onToggle,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.grey[100], 
        borderRadius: BorderRadius.circular(15)
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboard,
        validator: validator,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey[600], fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.blueAccent, size: 22),
          suffixIcon: isPass 
            ? IconButton(icon: Icon(obscureText ? Icons.visibility : Icons.visibility_off, color: Colors.blueAccent, size: 20), onPressed: onToggle)
            : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),
    );
  }
}

class WalkingCat extends StatefulWidget {
  const WalkingCat({super.key});

  @override
  State<WalkingCat> createState() => _WalkingCatState();
}

class _WalkingCatState extends State<WalkingCat> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isWalkingRight = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(seconds: 10), vsync: this)..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller)
      ..addListener(() {
        if (_controller.status == AnimationStatus.forward) {
          if (!_isWalkingRight) setState(() => _isWalkingRight = true);
        } else {
          if (_isWalkingRight) setState(() => _isWalkingRight = false);
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _animation,
        child: Lottie.network(
          'https://assets10.lottiefiles.com/packages/lf20_96bovdur.json',
          width: 80,
          height: 80,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.pets, color: Colors.blueAccent, size: 30),
        ),
        builder: (context, child) {
          return Stack(
            children: [
              Positioned(
                left: _animation.value * (screenWidth - 80),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..scale(_isWalkingRight ? -1.0 : 1.0, 1.0),
                  child: child,
                ),
              ),
              const SizedBox(height: 80, width: double.infinity),
            ],
          );
        },
      ),
    );
  }
}
