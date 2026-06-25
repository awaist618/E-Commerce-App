import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import '../config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'ProductDetailPage.dart';
import 'TrackOrdersPage.dart';
import 'CartPage.dart';
import 'GooglePasswordSetupPage.dart';
import '../services/tutorial_service.dart';
import '../widgets/tutorial_overlay.dart';
import '../services/update_service.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _selectedCategory = "All";
  int _selectedIndex = 0;

  // Cache streams for better performance
  late Stream<QuerySnapshot> _salesStream;
  late Stream<QuerySnapshot> _productsStream;
  late Stream<QuerySnapshot> _categoriesStream;
  Stream<DocumentSnapshot>? _userStream;
  Stream<QuerySnapshot>? _wishlistStream;
  List<String> _wishlistProductIds = [];

  final GlobalKey _editProfileKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateOnlineStatus(true);
    _salesStream = FirebaseFirestore.instance.collection('sales').orderBy('createdAt', descending: true).snapshots();
    _productsStream = FirebaseFirestore.instance.collection('products').orderBy('createdAt', descending: true).snapshots();
    _categoriesStream = FirebaseFirestore.instance.collection('categories').snapshots();
    
    // Check for app updates
    updateService.checkForUpdate(context);
    
    // Initialize user stream if logged in
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Security Check: Ensure setup is complete for Google users
      FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((doc) {
        if (doc.exists && doc.data()?.containsKey('isSetupComplete') == true && doc.get('isSetupComplete') == false) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => GooglePasswordSetupPage(user: user)),
            );
          }
        }
      });

      _userStream = FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots();
      _wishlistStream = FirebaseFirestore.instance.collection('wishlist').where('userId', isEqualTo: user.uid).snapshots();
      _wishlistStream?.listen((snapshot) {
        if (mounted) {
          setState(() {
            _wishlistProductIds = snapshot.docs.map((doc) => doc['productId'].toString()).toList();
          });
        }
      });
    }

    // Check for tutorial
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkTutorial();
    });
  }

  Future<void> _toggleFavorite(Map<String, dynamic> product) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login to add favorites")));
      return;
    }

    String productId = product['id'] ?? '';
    bool isFavorite = _wishlistProductIds.contains(productId);

    try {
      if (isFavorite) {
        var doc = await FirebaseFirestore.instance
            .collection('wishlist')
            .where('userId', isEqualTo: user.uid)
            .where('productId', isEqualTo: productId)
            .get();
        for (var d in doc.docs) {
          await d.reference.delete();
        }
      } else {
        await FirebaseFirestore.instance.collection('wishlist').add({
          'userId': user.uid,
          'productId': productId,
          'title': product['title'],
          'price': product['price'],
          'imageUrl': product['imageUrl'],
          'addedAt': Timestamp.now(),
        });
      }
    } catch (e) {
      debugPrint("Error toggling favorite: $e");
    }
  }

  Future<void> _checkTutorial() async {
    if (await tutorialService.isFirstTimeUser()) {
      if (mounted) {
        _showTutorialChoice();
      }
    }
  }

  void _showTutorialChoice() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Column(
          children: [
            Icon(Icons.auto_awesome, color: Colors.blueAccent, size: 50),
            SizedBox(height: 10),
            Text("Welcome to ShopSphere!", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "New here? We can show you a quick tutorial on how to browse and order your first product. It only takes a minute!",
          textAlign: TextAlign.center,
        ),
        actionsPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    tutorialService.setUserPromptShown();
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: Colors.grey),
                  ),
                  child: const Text("SKIP", style: TextStyle(color: Colors.grey)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    tutorialService.setUserPromptShown();
                    Navigator.pop(context);
                    tutorialService.startUserTutorial();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("START TOUR", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateOnlineStatus(false);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateOnlineStatus(true);
    } else {
      _updateOnlineStatus(false);
    }
  }

  Future<void> _updateOnlineStatus(bool online) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'isOnline': online,
        'lastSeen': Timestamp.now(),
      }).catchError((_) {});
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    if (index == 2 && tutorialService.currentStep.value == 22) {
      tutorialService.nextStep();
    }
    if (index == 3 && tutorialService.currentStep.value == 25) {
      tutorialService.nextStep();
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    // Don't use clear() to keep saved_email
    await prefs.remove('isAdminLoggedIn'); 

    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/HomePage', (route) => false);
    }
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('carts').add({
        'userId': user.uid,
        'productId': product['id'] ?? '',
        'title': product['title'],
        'price': product['price'],
        'imageUrl': product['imageUrl'],
        'adminId': product['adminId'] ?? 'SUPER_ADMIN',
        'quantity': 1,
        'addedAt': Timestamp.now(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${product['title']} added to cart!"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _changePassword() async {
    String newPassword = "";
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text("Change Password"),
        content: TextField(
          onChanged: (value) => newPassword = value,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: "Enter new password",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (newPassword.length >= 6) {
                try {
                  await FirebaseAuth.instance.currentUser!.updatePassword(newPassword);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Password changed successfully!")),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
                    );
                  }
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Password must be at least 6 characters"), backgroundColor: Colors.orange),
                );
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  final String cloudName = AppConfig.cloudinaryCloudName;
  final String uploadPreset = AppConfig.cloudinaryUploadPreset;

  Future<void> _updateProfilePicture() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      try {
        final cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);
        CloudinaryResponse response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(image.path, resourceType: CloudinaryResourceType.Image),
        );

        String imageUrl = response.secureUrl;
        String uid = FirebaseAuth.instance.currentUser!.uid;
        
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'profilePic': imageUrl,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profile picture updated successfully!")),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Upload Error: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _editProfileInfo() async {
    final TextEditingController usernameController = TextEditingController();
    final TextEditingController phoneController = TextEditingController();
    final TextEditingController addressController = TextEditingController();

    User? user = FirebaseAuth.instance.currentUser;
    var userData = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
    
    if (userData.exists) {
      usernameController.text = userData['username'] ?? "";
      phoneController.text = userData['phone'] ?? "";
      addressController.text = userData['address'] ?? "";
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text("Edit Profile"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: usernameController, decoration: const InputDecoration(labelText: "Username")),
            TextField(controller: phoneController, decoration: const InputDecoration(labelText: "Phone Number"), keyboardType: TextInputType.phone),
            TextField(controller: addressController, decoration: const InputDecoration(labelText: "Address"), maxLines: 2),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                  'username': usernameController.text.trim(),
                  'phone': phoneController.text.trim(),
                  'address': addressController.text.trim(),
                });
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile updated!")));
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Size size = MediaQuery.of(context).size;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      drawer: _buildMenuDrawer(),
      appBar: _selectedIndex == 0 
        ? AppBar(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.blueAccent,
            elevation: 0,
            centerTitle: false,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_open_rounded, color: Colors.white, size: 28),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            title: const Text(
              "SHOPSPHERE", 
              style: TextStyle(
                color: Colors.white, 
                fontWeight: FontWeight.w900, 
                letterSpacing: 1.5,
                fontSize: 20
              )
            ),
            actions: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('carts').where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
                builder: (context, snapshot) {
                  int cartCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
                  return Stack(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _selectedIndex = 2),
                        icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
                      ),
                      if (cartCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                            constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                            child: Text(
                              cartCount.toString(), 
                              style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold), 
                              textAlign: TextAlign.center
                            ),
                          ),
                        ),
                    ],
                  );
                }
              ),
              const SizedBox(width: 8),
            ],
          )
        : (_selectedIndex == 3 ? AppBar(
            title: const Text("MY PROFILE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.blueAccent,
            centerTitle: true,
            elevation: 0,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_open_rounded, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ) : null),
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              _buildHomeView(),
              TrackOrdersPage(),
              CartPage(onStartShopping: () => setState(() => _selectedIndex = 0)),
              _buildProfileView(isDark),
            ],
          ),
          TutorialOverlay(
            step: 20,
            text: "Explore the Catalog 🛒. Browse our curated selection of products. Tap any item to view detailed specifications and reviews.",
            alignment: Alignment.center,
            pointerOffset: Offset(size.width / 2, size.height / 2),
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 22,
            text: "Review your Bag 🛍️. Your selected items are saved here. Tap the 'Cart' tab to manage quantities and begin checkout.",
            alignment: Alignment.topCenter,
            pointerOffset: Offset(size.width * 5 / 8, size.height - 60),
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 25,
            text: "Personalize your Hub 👤. Navigate to the 'Profile' tab to track orders, manage your wishlist, and update security settings.",
            alignment: Alignment.topCenter,
            pointerOffset: Offset(size.width * 7 / 8, size.height - 60),
            isActionStep: true,
          ),
          TutorialOverlay(
            step: 26,
            text: "Account Control Center ⚙️. From here, you have complete control over your ShopSphere experience and transaction history.",
            alignment: Alignment.center,
            targetKey: _editProfileKey,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        elevation: 20,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.local_shipping_rounded), label: "Orders"),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_bag_rounded), label: "Cart"),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: "Profile"),
        ],
      ),
    );
  }

  Widget _buildHomeView() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: [
        // Modern Search & Filter Section
        Container(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.blueAccent,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: "What are you looking for?",
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.blueAccent),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 35,
                child: StreamBuilder<QuerySnapshot>(
                  stream: _categoriesStream,
                  builder: (context, snapshot) {
                    List<String> categories = ["All"];
                    if (snapshot.hasData) {
                      categories.addAll(snapshot.data!.docs.map((d) => d['name'].toString()));
                    }
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        bool isSelected = _selectedCategory == categories[index];
                        return GestureDetector(
                          onTap: () => setState(() => _selectedCategory = categories[index]),
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: isSelected 
                                ? (isDark ? Colors.blueAccent : Colors.white.withOpacity(0.3))
                                : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white24),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              categories[index],
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Promotional Slider
                  StreamBuilder(
                    stream: _salesStream,
                    builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
                      
                      return Container(
                        height: 200,
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        child: PageView.builder(
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            var sale = snapshot.data!.docs[index];
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.blueAccent, Colors.blue.shade800],
                                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [BoxShadow(color: Colors.blueAccent.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Stack(
                                  children: [
                                    Positioned(right: -30, bottom: -30, child: Icon(Icons.local_offer_rounded, size: 150, color: Colors.white.withOpacity(0.1))),
                                    Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                            child: const Text("EXCLUSIVE", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(sale['title'], style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold), maxLines: 1),
                                          Text(sale['subtitle'], style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13), maxLines: 2),
                                          const SizedBox(height: 12),
                                          ElevatedButton(
                                            onPressed: () {},
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.white, foregroundColor: Colors.blueAccent,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                              padding: const EdgeInsets.symmetric(horizontal: 20),
                                            ),
                                            child: const Text("SHOP NOW", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                  // Products Grid
                  StreamBuilder(
                    stream: _productsStream,
                    builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      
                      var docs = snapshot.data?.docs.where((doc) {
                        bool matchesSearch = doc['title'].toString().toLowerCase().contains(_searchQuery);
                        String prodCat = (doc['category'] ?? "Others").toString().toLowerCase().trim();
                        String selectedCat = _selectedCategory.toLowerCase().trim();
                        bool matchesCategory = selectedCat == "all" || prodCat == selectedCat;
                        return matchesSearch && matchesCategory;
                      }).toList() ?? [];

                      if (docs.isEmpty) return const Padding(padding: EdgeInsets.only(top: 50), child: Text("No products found"));

                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, childAspectRatio: 0.7, crossAxisSpacing: 16, mainAxisSpacing: 16,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          var product = docs[index];
                          var productData = product.data() as Map<String, dynamic>;
                          productData['id'] = product.id;
                          
                          return GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(product: productData))),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 5))],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        Hero(
                                          tag: 'product_${product.id}',
                                          child: ClipRRect(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                            child: CachedNetworkImage(
                                              imageUrl: product['imageUrl'],
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                              placeholder: (context, url) => Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
                                              errorWidget: (context, url, error) => const Icon(Icons.error),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 10, right: 10,
                                          child: GestureDetector(
                                            onTap: () => _toggleFavorite(productData),
                                            child: CircleAvatar(
                                              radius: 15, 
                                              backgroundColor: Colors.white.withOpacity(0.9),
                                              child: Icon(
                                                _wishlistProductIds.contains(product.id) ? Icons.favorite : Icons.favorite_border, 
                                                size: 16, 
                                                color: Colors.redAccent
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(product['category'].toString().toUpperCase(), style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 9)),
                                        const SizedBox(height: 4),
                                        Text(product['title'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: Alignment.centerLeft,
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text("Rs. ${product['price']}", style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w900, fontSize: 15)),
                                                    if (productData.containsKey('oldPrice'))
                                                      Text(
                                                        "Rs. ${productData['oldPrice']}", 
                                                        style: const TextStyle(color: Colors.grey, fontSize: 10, decoration: TextDecoration.lineThrough)
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            GestureDetector(
                                              onTap: () => _addToCart(productData),
                                              child: Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                                                child: const Icon(Icons.add, color: Colors.white, size: 16),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileView(bool isDark) {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Please Login First"));

    return StreamBuilder<DocumentSnapshot>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError || !snapshot.hasData) return const Center(child: Text("Error loading profile"));

        var userData = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        String? profilePic = userData['profilePic'] ?? user.photoURL;

        return SingleChildScrollView(
          child: Column(
            children: [
              // Premium Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(bottom: 30, top: 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: CircleAvatar(
                            radius: 55,
                            backgroundColor: Colors.blueAccent.withOpacity(0.1),
                            backgroundImage: (profilePic != null && profilePic.isNotEmpty) ? NetworkImage(profilePic) : null,
                            child: (profilePic == null || profilePic.isEmpty) 
                              ? const Icon(Icons.person, size: 60, color: Colors.blueAccent) 
                              : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _updateProfilePicture,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt, color: Colors.blueAccent, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Text(userData['username'] ?? "User", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                    Text(userData['email'] ?? user.email ?? "", style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14)),
                  ],
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                      ),
                      child: Column(
                        children: [
                          _buildInfoRow(Icons.phone_iphone, "Phone", userData['phone'] ?? "Not provided"),
                          const Divider(height: 30),
                          _buildInfoRow(Icons.location_on_outlined, "Address", userData['address'] ?? "Not provided"),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              key: _editProfileKey,
                              onPressed: _editProfileInfo,
                              icon: const Icon(Icons.edit_note),
                              label: const Text("EDIT PROFILE"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 25),
                    
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("ACCOUNT SECURITY", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueAccent, letterSpacing: 1)),
                    ),
                    const SizedBox(height: 15),
                    _buildActivityCard(Icons.lock_reset, "Change Password", "Update your security credentials", _changePassword, isDark),
                    
                    const SizedBox(height: 25),
                    
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("MY ACTIVITY", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueAccent, letterSpacing: 1)),
                    ),
                    const SizedBox(height: 15),
                    
                    _buildActivityCard(Icons.favorite_rounded, "My Wishlist", "Items you saved for later", () => Navigator.pushNamed(context, '/Wishlist'), isDark),
                    _buildActivityCard(Icons.local_shipping_rounded, "Track Orders", "Check status of your orders", () => setState(() => _selectedIndex = 1), isDark),
                    _buildActivityCard(Icons.notifications_active_rounded, "Notifications", "News and offer alerts", () => Navigator.pushNamed(context, '/Notifications'), isDark),
                    
                    const SizedBox(height: 30),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: OutlinedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout),
                        label: const Text("SIGN OUT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActivityCard(IconData icon, String title, String subtitle, VoidCallback onTap, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[200]!),
      ),
      child: ListTile(
        onTap: onTap,
        visualDensity: VisualDensity.compact,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blueAccent.withOpacity(0.1),
          child: Icon(icon, color: Colors.blueAccent, size: 18),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: Colors.blueAccent, size: 20),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 12), overflow: TextOverflow.ellipsis),
              Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis, maxLines: 2),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuDrawer() {
    User? user = FirebaseAuth.instance.currentUser;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Drawer(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      child: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: _userStream,
              builder: (context, snapshot) {
                String? name = "User";
                String? email = user?.email ?? "";
                String? pic = user?.photoURL;
                
                if (snapshot.hasData && snapshot.data!.exists) {
                  var d = snapshot.data!.data() as Map<String, dynamic>;
                  name = d['username'] ?? name;
                  if (d['profilePic'] != null && d['profilePic'].toString().isNotEmpty) {
                    pic = d['profilePic'];
                  }
                }

                return UserAccountsDrawerHeader(
                  accountName: Text(name!, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18), overflow: TextOverflow.ellipsis),
                  accountEmail: Text(email, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13), overflow: TextOverflow.ellipsis),
                  currentAccountPicture: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: CircleAvatar(
                      backgroundColor: Colors.blueAccent.withOpacity(0.1),
                      backgroundImage: (pic != null && pic.isNotEmpty) ? NetworkImage(pic) : null,
                      child: (pic == null || pic.isEmpty) ? const Icon(Icons.person, size: 40, color: Colors.blueAccent) : null,
                    ),
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.only(bottomRight: Radius.circular(40)),
                  ),
                );
              }
            ),
          
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                _buildDrawerItem(Icons.home_outlined, "Home", 0, () {
                  setState(() {
                    _selectedCategory = "All";
                    _selectedIndex = 0;
                  });
                  Navigator.pop(context);
                }),
                _buildDrawerItem(Icons.shopping_cart_outlined, "My Cart", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/Cart');
                }),
                
                const Padding(
                  padding: EdgeInsets.only(left: 20, top: 20, bottom: 10),
                  child: Text("SHOP BY CATEGORY", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueAccent, letterSpacing: 1)),
                ),
                _buildDrawerItem(
                  Icons.grid_view_rounded, 
                  "All Categories", 
                  null, 
                  () {
                    setState(() {
                      _selectedCategory = "All";
                      _selectedIndex = 0;
                    });
                    Navigator.pop(context);
                  }, 
                  isSelected: _selectedCategory == "All"
                ),
                StreamBuilder<QuerySnapshot>(
                  stream: _categoriesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text("Error loading categories", style: TextStyle(color: Colors.red, fontSize: 12)),
                      );
                    }
                    
                    var cats = snapshot.data?.docs ?? [];
                    
                    if (snapshot.connectionState == ConnectionState.waiting && cats.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                      );
                    }
                    
                    if (cats.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text("No categories found", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      );
                    }

                    return Column(
                      children: cats.map((c) {
                        String catName = c['name'];
                        return _buildDrawerItem(
                          Icons.category_rounded,
                          catName, 
                          null, 
                          () {
                            setState(() {
                              _selectedCategory = catName;
                              _selectedIndex = 0;
                            });
                            Navigator.pop(context);
                          },
                          isSelected: _selectedCategory == catName
                        );
                      }).toList(),
                    );
                  }
                ),
                
                const Divider(indent: 20, endIndent: 20, height: 40),
                _buildDrawerItem(Icons.help_outline, "Help & Support", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/HelpSupport');
                }),
                _buildDrawerItem(Icons.notifications_none, "Notifications", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/Notifications');
                }),
                _buildDrawerItem(Icons.privacy_tip_outlined, "Privacy Policy", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/PrivacyPolicy');
                }),
                _buildDrawerItem(Icons.description_outlined, "Terms of Service", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/TermsOfService');
                }),
                _buildDrawerItem(Icons.settings_outlined, "Settings", null, () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/Settings');
                }),
              ],
            ),
          ),
          
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: InkWell(
              onTap: _logout,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 20),
                    Text("Logout", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, int? index, VoidCallback onTap, {bool? isSelected}) {
    bool selected = isSelected ?? (index != null && _selectedIndex == index);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        leading: Icon(
          icon, 
          color: selected ? Colors.blueAccent : (isDark ? Colors.white70 : Colors.grey[700]),
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.blueAccent : (isDark ? Colors.white : Colors.black87),
            fontWeight: selected ? FontWeight.w900 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        selected: selected,
        selectedTileColor: Colors.blueAccent.withOpacity(0.08),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
