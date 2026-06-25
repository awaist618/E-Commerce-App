import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddSalePage extends StatefulWidget {
  const AddSalePage({super.key});

  @override
  State<AddSalePage> createState() => _AddSalePageState();
}

class _AddSalePageState extends State<AddSalePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subtitleController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  
  List<String> _selectedProductIds = [];
  bool _isLoading = false;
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

  Future<void> _submitSale() async {
    if (!_formKey.currentState!.validate() || _selectedProductIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields and select at least one product"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      int discount = int.parse(_discountController.text.trim());
      
      // 1. Create Sale Record
      DocumentReference saleRef = await FirebaseFirestore.instance.collection('sales').add({
        'title': _titleController.text.trim(),
        'subtitle': _subtitleController.text.trim(),
        'discountPercentage': discount,
        'productIds': _selectedProductIds,
        'createdAt': Timestamp.now(),
        'adminId': adminId ?? 'SUPER_ADMIN',
      });

      // 2. Update Products
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (String productId in _selectedProductIds) {
        DocumentReference productRef = FirebaseFirestore.instance.collection('products').doc(productId);
        
        // We need to fetch current price to store it as oldPrice
        DocumentSnapshot productSnap = await productRef.get();
        if (productSnap.exists) {
          double currentPrice = (productSnap.data() as Map<String, dynamic>)['price'].toDouble();
          double newPrice = currentPrice * (1 - (discount / 100));
          
          batch.update(productRef, {
            'oldPrice': currentPrice,
            'price': newPrice,
            'onSale': true,
            'saleId': saleRef.id,
          });
        }
      }
      
      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sale Offer Created & Products Updated!"), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("CREATE SALE OFFER"),
        centerTitle: true,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : LayoutBuilder(
            builder: (context, constraints) {
              return Form(
                key: _formKey,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: constraints.maxHeight - 100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Sale Banner Info", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: _titleController,
                                decoration: const InputDecoration(labelText: "Main Title (e.g. FLASH SALE)", prefixIcon: Icon(Icons.flash_on)),
                                validator: (v) => v!.isEmpty ? "Required" : null,
                              ),
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: _subtitleController,
                                decoration: const InputDecoration(labelText: "Subtitle (e.g. Up to 50% Off)", prefixIcon: Icon(Icons.subtitles)),
                                validator: (v) => v!.isEmpty ? "Required" : null,
                              ),
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: _discountController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: "Discount Percentage (%)", prefixIcon: Icon(Icons.percent)),
                                validator: (v) => v!.isEmpty ? "Required" : null,
                              ),
                              
                              const SizedBox(height: 35),
                              const Text("Select Products", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                              const SizedBox(height: 10),
                              
                              StreamBuilder<QuerySnapshot>(
                                stream: isSuperAdmin 
                                  ? FirebaseFirestore.instance.collection('products').snapshots()
                                  : FirebaseFirestore.instance.collection('products').where('adminId', isEqualTo: adminId).snapshots(),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                                  var products = snapshot.data!.docs;
                                  
                                  if (products.isEmpty) {
                                    return const Center(child: Padding(
                                      padding: EdgeInsets.all(20.0),
                                      child: Text("No products found to apply sale"),
                                    ));
                                  }
                                  
                                  return ListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: products.length,
                                    itemBuilder: (context, index) {
                                      var product = products[index];
                                      bool isSelected = _selectedProductIds.contains(product.id);
                                      
                                      return CheckboxListTile(
                                        value: isSelected,
                                        title: Text(product['title']),
                                        subtitle: Text("Current Price: Rs. ${product['price']}"),
                                        secondary: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(product['imageUrl'], width: 50, height: 50, fit: BoxFit.cover),
                                        ),
                                        onChanged: (val) {
                                          setState(() {
                                            if (val!) {
                                              _selectedProductIds.add(product.id);
                                            } else {
                                              _selectedProductIds.remove(product.id);
                                            }
                                          });
                                        },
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
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
                      ),
                      child: SafeArea(
                        child: SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: _submitSale,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: const Text("LAUNCH SALE NOW", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
          ),
    );
  }
}
