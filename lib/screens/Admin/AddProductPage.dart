import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/tutorial_service.dart';
import '../../widgets/tutorial_overlay.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? _selectedCategory;
  
  final List<XFile> _images = [];
  bool _isLoading = false;

  final String cloudName = AppConfig.cloudinaryCloudName;
  final String uploadPreset = AppConfig.cloudinaryUploadPreset;

  @override
  void initState() {
    super.initState();
    if (tutorialService.currentStep.value == 32) {
      tutorialService.nextStep();
    }
  }

  Future<void> _pickImages() async {
    if (_images.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Maximum 3 images allowed")));
      return;
    }
    final ImagePicker picker = ImagePicker();
    final List<XFile> selected = await picker.pickMultiImage();
    setState(() {
      if (selected.isNotEmpty) {
        int remaining = 3 - _images.length;
        _images.addAll(selected.take(remaining));
      }
    });
  }

  Future<void> _uploadAndSave() async {
    if (!_formKey.currentState!.validate() || _images.isEmpty || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields, select a category and add at least 1 image")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<String> imageUrls = [];
      final cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);

      for (var image in _images) {
        CloudinaryResponse response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(image.path, resourceType: CloudinaryResourceType.Image),
        );
        imageUrls.add(response.secureUrl);
      }

      final prefs = await SharedPreferences.getInstance();
      final String adminId = prefs.getString('adminDocId') ?? 'SUPER_ADMIN';

      await FirebaseFirestore.instance.collection('products').add({
        'title': _titleController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'description': _descController.text.trim(),
        'category': _selectedCategory,
        'imageUrls': imageUrls, 
        'imageUrl': imageUrls[0], 
        'adminId': adminId,
        'onSale': false,
        'createdAt': Timestamp.now(),
      });

      if (mounted) {
        if (tutorialService.currentStep.value == 33) tutorialService.nextStep();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Success! Product is now live."), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text("NEW LISTING", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Stack(
          children: [
            LayoutBuilder(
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
                            const Text("Product Gallery", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const Text("Upload up to 3 high-quality images", style: TextStyle(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 16),
                            
                            SizedBox(
                              height: 120,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _images.length + 1,
                                itemBuilder: (context, index) {
                                  if (index == _images.length) {
                                    return _images.length < 3 ? GestureDetector(
                                      onTap: _pickImages,
                                      child: Container(
                                        width: 120,
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: Colors.blueAccent.withOpacity(0.2), style: BorderStyle.solid),
                                        ),
                                        child: const Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.add_photo_alternate_rounded, size: 30, color: Colors.blueAccent),
                                            SizedBox(height: 4),
                                            Text("Add Image", style: TextStyle(fontSize: 10, color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ) : const SizedBox.shrink();
                                  }
                                  return Container(
                                    width: 120,
                                    margin: const EdgeInsets.only(right: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      image: DecorationImage(image: FileImage(File(_images[index].path)), fit: BoxFit.cover),
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 5)],
                                    ),
                                    child: Align(
                                      alignment: Alignment.topRight,
                                      child: GestureDetector(
                                        onTap: () => setState(() => _images.removeAt(index)),
                                        child: Container(
                                          margin: const EdgeInsets.all(6),
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                          child: const Icon(Icons.close, color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            
                            const SizedBox(height: 32),
                            const Text("General Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _titleController,
                              decoration: const InputDecoration(labelText: "Product Title", prefixIcon: Icon(Icons.shopping_bag_outlined)),
                              validator: (v) => v!.isEmpty ? "Title is required" : null,
                            ),
                            
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _priceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: "Price (Rs.)", prefixIcon: Icon(Icons.sell_outlined)),
                                    validator: (v) => v!.isEmpty ? "Required" : null,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore.instance.collection('categories').snapshots(),
                                    builder: (context, snapshot) {
                                      List<String> categories = ['Electronics', 'Fashion', 'Home Decor'];
                                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                                        categories = snapshot.data!.docs.map((doc) => doc['name'] as String).toList();
                                      }
                                      return DropdownButtonFormField<String>(
                                        value: _selectedCategory != null && categories.contains(_selectedCategory) ? _selectedCategory : null,
                                        isExpanded: true,
                                        hint: const Text("Category"),
                                        decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
                                        items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
                                        onChanged: (v) => setState(() => _selectedCategory = v!),
                                        validator: (v) => v == null ? "Select one" : null,
                                      );
                                    }
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _descController,
                              maxLines: 5,
                              decoration: const InputDecoration(labelText: "Description", prefixIcon: Icon(Icons.description_outlined), alignLabelWithHint: true),
                              validator: (v) => v!.isEmpty ? "Description is required" : null,
                            ),
                            
                            const Spacer(),
                            const SizedBox(height: 40),
                            SizedBox(
                              width: double.infinity,
                              height: 58,
                              child: ElevatedButton(
                                onPressed: _uploadAndSave,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                  elevation: 4,
                                  shadowColor: Colors.blueAccent.withOpacity(0.5),
                                ),
                                child: const Text("PUBLISH PRODUCT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1)),
                              ),
                            ),
                            const SizedBox(height: 50),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
            ),
          const TutorialOverlay(
            step: 33,
            text: "Complete all fields and upload images to launch your product!",
            alignment: Alignment.center,
          ),
          ],
        ),
    );
  }
}
