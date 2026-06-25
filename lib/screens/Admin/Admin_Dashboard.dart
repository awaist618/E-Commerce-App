import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../config.dart';
import '../../services/tutorial_service.dart';
import '../../widgets/tutorial_overlay.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final GlobalKey _statsKey = GlobalKey();
  final GlobalKey _addProductKey = GlobalKey();

  bool isSuperAdmin = false;
  Map<String, dynamic>? adminData;
  String? docId;
  bool isLoading = true;

  late Stream<QuerySnapshot> _productsStream;
  late Stream<QuerySnapshot> _usersStream;
  late Stream<QuerySnapshot> _ordersStream;
  late Stream<QuerySnapshot> _salesStream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAdminData();
    });
  }

  void _initializeStreams() {
    String currentAdminId = docId ?? 'SUPER_ADMIN';
    
    if (isSuperAdmin) {
      _productsStream = FirebaseFirestore.instance.collection('products').snapshots();
      _ordersStream = FirebaseFirestore.instance.collection('orders').snapshots();
    } else {
      _productsStream = FirebaseFirestore.instance.collection('products')
          .where('adminId', isEqualTo: currentAdminId).snapshots();
      _ordersStream = FirebaseFirestore.instance.collection('orders')
          .where('adminIds', arrayContains: currentAdminId).snapshots();
    }
    
    _usersStream = FirebaseFirestore.instance.collection('users').snapshots();
    _salesStream = FirebaseFirestore.instance.collection('sales').snapshots();
  }

  Future<void> _loadAdminData() async {
    try {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        setState(() {
          isSuperAdmin = args['isMain'] ?? false;
          adminData = args['adminData'];
          docId = args['docId'];
          _initializeStreams();
          isLoading = false;
        });
      } else {
        final prefs = await SharedPreferences.getInstance();
        final String? adminDataStr = prefs.getString('adminData');
        setState(() {
          isSuperAdmin = prefs.getBool('isMainAdmin') ?? false;
          docId = prefs.getString('adminDocId');
          if (adminDataStr != null) {
            adminData = json.decode(adminDataStr);
          }
          _initializeStreams();
          isLoading = false;
        });
      }

      if (!isSuperAdmin) {
        _checkAdminTutorial();
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _checkAdminTutorial() async {
    if (await tutorialService.isFirstTimeAdmin()) {
      _showAdminTutorialChoice();
    }
  }

  void _showAdminTutorialChoice() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Column(
          children: [
            Icon(Icons.admin_panel_settings_rounded, color: Colors.blueAccent, size: 50),
            SizedBox(height: 10),
            Text("Admin Onboarding", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Ready to manage your store? Let's take a quick tour.", textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () { tutorialService.setAdminPromptShown(); Navigator.pop(context); }, child: const Text("SKIP")),
          ElevatedButton(onPressed: () { tutorialService.setAdminPromptShown(); Navigator.pop(context); tutorialService.startAdminTutorial(); }, child: const Text("START")),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isAdminLoggedIn');
    await prefs.remove('isMainAdmin');
    await prefs.remove('adminDocId');
    await prefs.remove('adminUsername');
    await prefs.remove('adminData');
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/HomePage', (route) => false);
  }

  bool hasAccess(String feature) {
    if (isSuperAdmin) return true;
    final Map<String, dynamic> permissions = adminData?['permissions'] ?? {'Products': true, 'Orders': true, 'Users': false, 'Sales': false};
    return permissions[feature] ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 180,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            isSuperAdmin ? "Hello, Awais!" : "Hello, ${adminData?['username'] ?? 'Admin'}!",
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              isSuperAdmin ? "SUPER ADMIN" : "STORE MANAGER",
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: Colors.white)),
                  IconButton(onPressed: _logout, icon: const Icon(Icons.logout_rounded, color: Colors.white)),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Quick Insights", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      const SizedBox(height: 16),
                      GridView(
                        key: _statsKey,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: 120,
                        ),
                        children: [
                          _buildStatTile("Products", _productsStream, Icons.inventory_2_rounded, Colors.orange),
                          _buildStatTile("Customers", _usersStream, Icons.people_alt_rounded, Colors.green),
                          _buildStatTile("Total Orders", _ordersStream, Icons.shopping_bag_rounded, Colors.blue),
                          _buildStatTile("Active Sales", _salesStream, Icons.campaign_rounded, Colors.purple),
                        ],
                      ),
                      
                      const SizedBox(height: 40),
                      const Text("Core Management", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      const SizedBox(height: 16),
                      
                      if (hasAccess('Products')) ...[
                        _buildNavCard("Add New Product", "List items on the marketplace", Icons.add_box_rounded, Colors.indigo, '/AddProduct', key: _addProductKey),
                        _buildNavCard("Manage Catalog", "Edit, update or delete products", Icons.collections_bookmark_rounded, Colors.purple, '/ManageProducts'),
                        _buildNavCard("Categories", "Organize store categories", Icons.category_rounded, Colors.teal, '/ManageCategories'),
                      ],
                      if (hasAccess('Orders'))
                        _buildNavCard("Order Center", "Track and process client orders", Icons.assignment_rounded, Colors.blueGrey, '/ViewOrders'),
                      
                      _buildNavCard("Customer Messages", "View help & support inquiries", Icons.message_rounded, Colors.teal, '/ViewMessages'),

                      if (hasAccess('Sales'))
                        _buildNavCard("Marketing Banners", "Run promotional campaigns", Icons.auto_awesome_rounded, Colors.amber.shade700, '/ManageSales', arguments: {'isSuperAdmin': isSuperAdmin, 'adminId': docId}),
                      if (hasAccess('Users'))
                        _buildNavCard("User Database", "Manage customer accounts", Icons.group_rounded, Colors.cyan, '/ViewUsers'),
                      
                      if (isSuperAdmin) ...[
                        _buildNavCard("Admin Control", "Manage team permissions", Icons.admin_panel_settings_rounded, Colors.redAccent, '/ManageAdmins', arguments: isSuperAdmin),
                        _buildNavCard("App Updates", "Push new versions to users", Icons.system_update_rounded, Colors.blueAccent, '/ManageUpdates'),
                      ],

                      const SizedBox(height: 40),
                      const Text("Account Security", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      const SizedBox(height: 16),
                      _buildSecurityCard(),
                      const SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
            ],
          ),
          TutorialOverlay(
            step: 30,
            text: "Welcome to the Executive Dashboard 📊. This is your central hub for monitoring store performance and managing data.",
            alignment: Alignment.center,
          ),
          TutorialOverlay(
            step: 31,
            text: "Real-time Metrics 📈. These tiles provide instant visibility into your inventory, customer base, and sales volume.",
            alignment: Alignment.center,
            targetKey: _statsKey,
          ),
          TutorialOverlay(
            step: 32,
            text: "Inventory Expansion 📦. Tap 'Add New Product' to digitize your stock and make it available to customers worldwide.",
            alignment: Alignment.center,
            targetKey: _addProductKey,
            isActionStep: true,
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(String label, Stream<QuerySnapshot> stream, IconData icon, Color color) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: stream,
                builder: (context, snapshot) {
                  String val = snapshot.hasData ? snapshot.data!.docs.length.toString() : "0";
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(val, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  );
                },
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard(String title, String subtitle, IconData icon, Color color, String route, {Object? arguments, Key? key}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      key: key,
      onTap: () => Navigator.pushNamed(context, route, arguments: arguments),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(15)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => _showChangePasswordDialog(context, isSuperAdmin, adminData, docId),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.1)),
        ),
        child: const Row(
          children: [
            CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.lock_person_rounded, color: Colors.white, size: 20)),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Update Password", style: TextStyle(fontWeight: FontWeight.bold)),
                  Text("Keep your admin account secure", style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, bool isSuperAdmin, Map<String, dynamic>? adminData, String? docId) {
    final TextEditingController oldPassController = TextEditingController();
    final TextEditingController newPassController = TextEditingController();
    final TextEditingController confirmPassController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(isSuperAdmin ? "Master Password" : "Change Password", style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isSuperAdmin) ...[
              TextField(controller: oldPassController, obscureText: true, decoration: const InputDecoration(labelText: "Old Password")),
              const SizedBox(height: 12),
            ],
            TextField(controller: newPassController, obscureText: true, decoration: const InputDecoration(labelText: "New Password")),
            const SizedBox(height: 12),
            TextField(controller: confirmPassController, obscureText: true, decoration: const InputDecoration(labelText: "Confirm Password")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          ElevatedButton(
            onPressed: () async {
              String newPass = newPassController.text.trim();
              if (newPass.length < 6 || newPass != confirmPassController.text.trim()) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Verify your password entries")));
                return;
              }
              try {
                if (isSuperAdmin) {
                  final String mainEmail = AppConfig.adminEmail;
                  var q = await FirebaseFirestore.instance.collection('admins').where('username', isEqualTo: mainEmail).get();
                  if (q.docs.isNotEmpty) {
                    await q.docs.first.reference.update({'password': newPass});
                  } else {
                    // Create main admin record if it doesn't exist
                    await FirebaseFirestore.instance.collection('admins').add({
                      'username': mainEmail,
                      'password': newPass,
                      'isMain': true,
                      'permissions': {'Products': true, 'Orders': true, 'Users': true, 'Sales': true}
                    });
                  }
                } else {
                  if (docId == null) return;
                  var doc = await FirebaseFirestore.instance.collection('admins').doc(docId).get();
                  if (doc.exists && doc.data()?['password'] == oldPassController.text.trim()) {
                    await FirebaseFirestore.instance.collection('admins').doc(docId).update({'password': newPass});
                  } else { throw "Invalid current password"; }
                }
                if (mounted) { 
                  Navigator.pop(context); 
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password updated!"), backgroundColor: Colors.green)); 
                }
              } catch (e) { 
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red)); 
                }
              }
            },
            child: const Text("UPDATE"),
          ),
        ],
      ),
    );
  }
}
