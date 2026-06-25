import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/tutorial_service.dart';
import '../../widgets/tutorial_overlay.dart';
import 'package:e_commerce_app/screens/Admin/EditProductPage.dart';

class ManageProductsPage extends StatefulWidget {
  const ManageProductsPage({super.key});

  @override
  State<ManageProductsPage> createState() => _ManageProductsPageState();
}

class _ManageProductsPageState extends State<ManageProductsPage> {
  String? adminId;
  bool isSuperAdmin = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdminStatus();
  }

  Future<void> _loadAdminStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      adminId = prefs.getString('adminDocId') ?? 'SUPER_ADMIN';
      isSuperAdmin = prefs.getBool('isMainAdmin') ?? false;
      isLoading = false;
    });

    if (tutorialService.currentStep.value == 33) tutorialService.nextStep();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    Query query = FirebaseFirestore.instance.collection('products');
    if (!isSuperAdmin) {
      query = query.where('adminId', isEqualTo: adminId);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: const Text("PRODUCT CATALOG", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        elevation: 0,
      ),
      body: Stack(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              
              var docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2_rounded, size: 80, color: Colors.grey.withOpacity(0.3)),
                      const SizedBox(height: 16),
                      const Text("No products found", style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }

              var products = docs.toList();
              products.sort((a, b) {
                var aTime = (a.data() as Map<String, dynamic>)['createdAt'] ?? Timestamp.now();
                var bTime = (b.data() as Map<String, dynamic>)['createdAt'] ?? Timestamp.now();
                return bTime.compareTo(aTime);
              });

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  var product = products[index];
                  var data = product.data() as Map<String, dynamic>;
                  data['id'] = product.id;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: CachedNetworkImage(
                            imageUrl: data['imageUrl'] ?? "", 
                            width: 100, height: 100, fit: BoxFit.cover,
                            placeholder: (context, url) => Container(color: Colors.grey[100]),
                            errorWidget: (c, url, error) => Container(color: Colors.grey[200], width: 100, height: 100, child: const Icon(Icons.broken_image)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(data['title'] ?? "N/A", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                                child: Text(data['category'] ?? "N/A", style: const TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                              ),
                              const SizedBox(height: 12),
                              Text("Rs. ${data['price']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.blueAccent)),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            _actionBtn(Icons.edit_note_rounded, Colors.blue, () => Navigator.push(context, MaterialPageRoute(builder: (context) => EditProductPage(product: data)))),
                            const SizedBox(height: 8),
                            _actionBtn(Icons.delete_outline_rounded, Colors.red, () => _confirmDelete(context, product.id, data['title'])),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          TutorialOverlay(
            step: 34,
            text: "Edit or remove products from here. Ready to see your orders?",
            alignment: Alignment.bottomCenter,
            onNext: () { tutorialService.nextStep(); Navigator.pop(context); Navigator.pushNamed(context, '/ViewOrders'); },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/AddProduct'),
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id, String? name) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Confirm Deletion", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("Delete '$name'? This cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("CANCEL")),
          ElevatedButton(
            onPressed: () { FirebaseFirestore.instance.collection('products').doc(id).delete(); Navigator.pop(c); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text("DELETE", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
