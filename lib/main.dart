import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_commerce_app/screens/HomePage.dart';
import 'package:e_commerce_app/screens/MainPage.dart';
import 'package:e_commerce_app/screens/Admin/Admin_login.dart';
import 'package:e_commerce_app/screens/Admin/Admin_Dashboard.dart';
import 'package:e_commerce_app/screens/Admin/AddProductPage.dart';
import 'package:e_commerce_app/screens/Admin/ViewUsersPage.dart';
import 'package:e_commerce_app/screens/Admin/ManageProductsPage.dart';
import 'package:e_commerce_app/screens/Admin/ViewOrdersPage.dart';
import 'package:e_commerce_app/screens/Admin/ManageSalesPage.dart';
import 'package:e_commerce_app/screens/Admin/AddSalePage.dart';
import 'package:e_commerce_app/screens/SignupPage.dart';
import 'package:e_commerce_app/screens/CartPage.dart';
import 'package:e_commerce_app/screens/HelpSupportPage.dart';
import 'package:e_commerce_app/screens/SettingsPage.dart';
import 'package:e_commerce_app/screens/Admin/ManageAdminsPage.dart';
import 'package:e_commerce_app/screens/Admin/ManageCategoriesPage.dart';
import 'package:e_commerce_app/screens/PrivacyPolicyPage.dart';
import 'package:e_commerce_app/screens/TermsOfServicePage.dart';
import 'package:e_commerce_app/screens/NotificationsPage.dart';
import 'package:e_commerce_app/screens/TrackOrdersPage.dart';
import 'package:e_commerce_app/screens/AboutDeveloperPage.dart';
import 'package:e_commerce_app/screens/WishlistPage.dart';
import 'package:e_commerce_app/screens/Admin/ViewMessagesPage.dart';
import 'package:e_commerce_app/screens/Admin/ManageUpdatesPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Global ValueNotifier for Theme Mode
ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blueAccent,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFF),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
            cardTheme: CardThemeData(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.white,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
              ),
              labelStyle: const TextStyle(color: Colors.black87),
              hintStyle: const TextStyle(color: Colors.black38),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blueAccent,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF0F172A), // Modern Navy Dark
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E293B),
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
            cardTheme: CardThemeData(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: const Color(0xFF1E293B),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF1E293B),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white10),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
              ),
              labelStyle: const TextStyle(color: Colors.white70),
              hintStyle: const TextStyle(color: Colors.white30),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),

          home: const InitialScreen(),
          routes: {
            '/HomePage': (context) => const HomePage(),
            '/MainPage': (context) => const MainPage(),
            '/AdminLogin': (context) => const AdminLoginPage(),
            '/AdminDashboard': (context) => const AdminDashboard(),
            '/AddProduct': (context) => const AddProductPage(),
            '/ViewUsers': (context) => const ViewUsersPage(),
            '/ManageProducts': (context) => const ManageProductsPage(),
            '/ViewOrders': (context) => const ViewOrdersPage(),
            '/Signup': (context) => const SignupPage(),
            '/Cart': (context) => CartPage(),
            '/ManageSales': (context) => const ManageSalesPage(),
            '/HelpSupport': (context) => const HelpSupportPage(),
            '/Settings': (context) => const SettingsPage(),
            '/ManageAdmins': (context) => const ManageAdminsPage(),
            '/ManageCategories': (context) => const ManageCategoriesPage(),
            '/PrivacyPolicy': (context) => const PrivacyPolicyPage(),
            '/TermsOfService': (context) => const TermsOfServicePage(),
            '/Notifications': (context) => const NotificationsPage(),
            '/TrackOrders': (context) => const TrackOrdersPage(),
            '/AboutDeveloper': (context) => const AboutDeveloperPage(),
            '/AddSale': (context) => const AddSalePage(),
            '/Wishlist': (context) => const WishlistPage(),
            '/ViewMessages': (context) => const ViewMessagesPage(),
            '/ManageUpdates': (context) => const ManageUpdatesPage(),
          },
        );
      },
    );
  }
}

class InitialScreen extends StatefulWidget {
  const InitialScreen({super.key});

  @override
  State<InitialScreen> createState() => _InitialScreenState();
}

class _InitialScreenState extends State<InitialScreen> {
  bool? isAdmin;

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isAdmin = prefs.getBool('isAdminLoggedIn') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isAdmin == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (isAdmin!) {
       return const AdminDashboard();
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        User? user = snapshot.data;
        if (user != null) {
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
            builder: (context, userSnap) {
              if (userSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }

              if (userSnap.hasData && userSnap.data!.exists) {
                var data = userSnap.data!.data() as Map<String, dynamic>?;
                bool isFrozen = data != null && data.containsKey('isFrozen') ? data['isFrozen'] : false;

                if (isFrozen) {
                   // Account is frozen, force sign out and show login with message
                   FirebaseAuth.instance.signOut();
                   WidgetsBinding.instance.addPostFrameCallback((_) {
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(
                         content: Text("Account Disabled: Your access has been restricted. Please create a new account with a different Gmail address."),
                         backgroundColor: Colors.red,
                         duration: Duration(seconds: 8),
                       ),
                     );
                   });
                   return const HomePage();
                }
              }

              if (user.emailVerified) {
                return const MainPage();
              }
              return const HomePage();
            },
          );
        }
        return const HomePage();
      },
    );
  }
}
