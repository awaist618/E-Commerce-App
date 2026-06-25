import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageSalesPage extends StatefulWidget {
  const ManageSalesPage({super.key});

  @override
  State<ManageSalesPage> createState() => _ManageSalesPageState();
}

class _ManageSalesPageState extends State<ManageSalesPage> {
  bool isSuperAdmin = false;
  String? adminId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        isSuperAdmin = args['isSuperAdmin'] ?? false;
        adminId = args['adminId'];
      }
      _initialized = true;
    }
  }

  Future<void> _deleteSale(DocumentSnapshot saleDoc) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Sale?"),
        content: const Text("This will revert the prices of all associated products to their original values."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("REVERT & DELETE", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      var data = saleDoc.data() as Map<String, dynamic>;
      List productIds = data['productIds'] ?? [];

      WriteBatch batch = FirebaseFirestore.instance.batch();

      // Revert product prices
      for (String pid in productIds) {
        DocumentReference pRef = FirebaseFirestore.instance.collection('products').doc(pid);
        DocumentSnapshot pSnap = await pRef.get();
        if (pSnap.exists) {
          var pData = pSnap.data() as Map<String, dynamic>;
          if (pData.containsKey('oldPrice')) {
            batch.update(pRef, {
              'price': pData['oldPrice'],
              'onSale': false,
              'saleId': FieldValue.delete(),
              'oldPrice': FieldValue.delete(),
            });
          }
        }
      }

      // Delete Sale Record
      batch.delete(saleDoc.reference);

      await batch.commit();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sale removed and prices reverted!"), backgroundColor: Colors.blue));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("MANAGE SALE OFFERS"),
        centerTitle: true,
      ),
      body: StreamBuilder(
        stream: isSuperAdmin 
          ? FirebaseFirestore.instance.collection('sales').orderBy('createdAt', descending: true).snapshots()
          : FirebaseFirestore.instance.collection('sales')
              .where('adminId', isEqualTo: adminId)
              .snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          if (snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_offer_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text("No active sales", style: TextStyle(color: Colors.grey, fontSize: 18)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var sale = snapshot.data!.docs[index];
              var data = sale.data() as Map<String, dynamic>;
              int count = (data['productIds'] as List?)?.length ?? 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 4,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [Colors.blueAccent.withOpacity(0.1), Colors.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(20),
                    title: Text(data['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.blueAccent)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),
                        Text(data['subtitle'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                              child: Text("${data['discountPercentage']}% OFF", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                            const SizedBox(width: 10),
                            Text("$count Products affected", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_forever, color: Colors.red, size: 30),
                      onPressed: () => _deleteSale(sale),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/AddSale', arguments: {'isSuperAdmin': isSuperAdmin, 'adminId': adminId}),
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Launch New Sale", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
