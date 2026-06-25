import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProductPage extends StatefulWidget {
  final Map<String, dynamic> product;
  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _priceController;
  late TextEditingController _descController;
  late String _selectedCategory;
  
  List<dynamic> _existingImageUrls = [];
  final List<XFile> _newImages = [];
  bool _isLoading = false;

  final String cloudName = "dv6pxf0hh";
  final String uploadPreset = "f4lxkbpv";

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.product['title']);
    _priceController = TextEditingController(text: widget.product['price'].toString());
    _descController = TextEditingController(text: widget.product['description']);
    _selectedCategory = widget.product['category'] ?? 'Electronics';
    _existingImageUrls = List.from(widget.product['imageUrls'] ?? [widget.product['imageUrl']]);
  }

  Future<void> _pickImages() async {
    if (_existingImageUrls.length + _newImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Max 5 images allowed")));
      return;
    }
    
    final ImagePicker picker = ImagePicker();
    final List<XFile> selected = await picker.pickMultiImage();
    
    setState(() {
      if (selected.isNotEmpty) {
        int remaining = 5 - (_existingImageUrls.length + _newImages.length);
        _newImages.addAll(selected.take(remaining));
      }
    });
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate() || (_existingImageUrls.isEmpty && _newImages.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields and add at least 1 image")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<String> updatedImageUrls = List<String>.from(_existingImageUrls);
      final cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);

      for (var image in _newImages) {
        CloudinaryResponse response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(image.path, resourceType: CloudinaryResourceType.Image),
        );
        updatedImageUrls.add(response.secureUrl);
      }

      await FirebaseFirestore.instance.collection('products').doc(widget.product['id']).update({
        'title': _titleController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'description': _descController.text.trim(),
        'category': _selectedCategory,
        'imageUrls': updatedImageUrls,
        'imageUrl': updatedImageUrls[0],
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Product Updated Successfully!"), backgroundColor: Colors.green));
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
        title: const Text("EDIT PRODUCT"),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Manage Images", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _existingImageUrls.length + _newImages.length + 1,
                              itemBuilder: (context, index) {
                                if (index == _existingImageUrls.length + _newImages.length) {
                                  return (_existingImageUrls.length + _newImages.length < 5) ? GestureDetector(
                                    onTap: _pickImages,
                                    child: Container(
                                      width: 120,
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
                                      ),
                                      child: const Icon(Icons.add_a_photo_outlined, size: 32),
                                    ),
                                  ) : const SizedBox.shrink();
                                }
                                
                                bool isExisting = index < _existingImageUrls.length;
                                
                                return Stack(
                                  children: [
                                    Container(
                                      width: 120,
                                      margin: const EdgeInsets.only(right: 12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        image: DecorationImage(
                                          image: isExisting 
                                            ? NetworkImage(_existingImageUrls[index]) as ImageProvider
                                            : FileImage(File(_newImages[index - _existingImageUrls.length].path)), 
                                          fit: BoxFit.cover
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 20,
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            if (isExisting) {
                                              _existingImageUrls.removeAt(index);
                                            } else {
                                              _newImages.removeAt(index - _existingImageUrls.length);
                                            }
                                          });
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                          child: const Icon(Icons.close, color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          
                          const SizedBox(height: 32),
                          TextFormField(
                            controller: _titleController,
                            decoration: const InputDecoration(labelText: "Product Title", prefixIcon: Icon(Icons.title)),
                            validator: (v) => v!.isEmpty ? "Required" : null,
                          ),
                          
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _priceController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: "Price (Rs.)", prefixIcon: Icon(Icons.payments_outlined)),
                                  validator: (v) => v!.isEmpty ? "Required" : null,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: StreamBuilder<QuerySnapshot>(
                                  stream: FirebaseFirestore.instance.collection('categories').snapshots(),
                                  builder: (context, snapshot) {
                                    List<String> categories = ['Electronics', 'Fashion', 'Home Decor', 'Others'];
                                    if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                                      categories = snapshot.data!.docs.map((doc) => doc['name'] as String).toList();
                                    }

                                    // Defensively check if current selection is valid
                                    String effectiveValue = categories.contains(_selectedCategory) 
                                        ? _selectedCategory 
                                        : categories.first;

                                    return DropdownButtonFormField<String>(
                                      value: effectiveValue,
                                      decoration: const InputDecoration(labelText: "Category"),
                                      items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                                      onChanged: (v) => setState(() => _selectedCategory = v!),
                                    );
                                  }
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _descController,
                            maxLines: 4,
                            decoration: const InputDecoration(labelText: "Description", prefixIcon: Icon(Icons.description_outlined), alignLabelWithHint: true),
                            validator: (v) => v!.isEmpty ? "Required" : null,
                          ),
                          
                          const Spacer(),
                          const SizedBox(height: 40),
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: _updateProduct,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueAccent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 4,
                              ),
                              child: const Text("UPDATE PRODUCT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }
}
