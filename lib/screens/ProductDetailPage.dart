import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:dots_indicator/dots_indicator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/tutorial_service.dart';
import '../widgets/tutorial_overlay.dart';

class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  int _quantity = 1;
  int _currentImageIndex = 0;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
    if (tutorialService.currentStep.value == 20) {
      tutorialService.nextStep();
    }
  }

  Future<void> _checkFavoriteStatus() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      var doc = await FirebaseFirestore.instance
          .collection('wishlist')
          .where('userId', isEqualTo: user.uid)
          .where('productId', isEqualTo: widget.product['id'])
          .get();

      if (mounted) {
        setState(() {
          _isFavorite = doc.docs.isNotEmpty;
        });
      }
    } catch (e) {
      debugPrint("Error checking favorite status: $e");
    }
  }

  Future<void> _toggleFavorite() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login to add favorites")));
      return;
    }

    try {
      if (_isFavorite) {
        var doc = await FirebaseFirestore.instance
            .collection('wishlist')
            .where('userId', isEqualTo: user.uid)
            .where('productId', isEqualTo: widget.product['id'])
            .get();
        for (var d in doc.docs) {
          await d.reference.delete();
        }
      } else {
        await FirebaseFirestore.instance.collection('wishlist').add({
          'userId': user.uid,
          'productId': widget.product['id'],
          'title': widget.product['title'],
          'price': widget.product['price'],
          'imageUrl': widget.product['imageUrl'],
          'addedAt': Timestamp.now(),
        });
      }

      if (mounted) {
        setState(() {
          _isFavorite = !_isFavorite;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isFavorite ? "Added to wishlist" : "Removed from wishlist"),
            backgroundColor: Colors.blueAccent,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _addToCart() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('carts').add({
        'userId': user.uid,
        'productId': widget.product['id'] ?? '',
        'title': widget.product['title'],
        'price': widget.product['price'],
        'imageUrl': widget.product['imageUrl'], // Keep primary image for cart
        'quantity': _quantity,
        'addedAt': Timestamp.now(),
      });

      // Handle Tutorial step
      if (tutorialService.currentStep.value == 21) {
        tutorialService.nextStep();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Added to cart successfully!"),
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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final product = widget.product;
    final Size size = MediaQuery.of(context).size;
    
    // Support for both single image and multiple images
    List<dynamic> images = product['imageUrls'] ?? [product['imageUrl']];

    return Stack(
      children: [
        Scaffold(
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: 500,
                pinned: true,
                stretch: true,
                backgroundColor: Colors.blueAccent,
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [StretchMode.zoomBackground],
                  background: Stack(
                    children: [
                      CarouselSlider(
                        options: CarouselOptions(
                          height: 550,
                          viewportFraction: 1.0,
                          enlargeCenterPage: false,
                          onPageChanged: (index, reason) => setState(() => _currentImageIndex = index),
                        ),
                        items: images.asMap().entries.map((entry) {
                          int index = entry.key;
                          String url = entry.value;
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context, 
                              MaterialPageRoute(
                                builder: (_) => FullScreenGallery(
                                  images: images.cast<String>(), 
                                  initialIndex: index,
                                  heroTagPrefix: 'product_detail_${product['id']}',
                                ),
                              ),
                            ),
                            child: Hero(
                              tag: 'product_detail_${product['id']}_$index',
                              child: CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                placeholder: (context, url) => Container(color: Colors.grey[100]),
                                errorWidget: (context, url, error) => const Icon(Icons.error),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 50,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: DotsIndicator(
                              dotsCount: images.length,
                              position: _currentImageIndex,
                              decorator: DotsDecorator(
                                activeColor: Colors.blueAccent,
                                color: Colors.white.withOpacity(0.5),
                                size: const Size.square(8.0),
                                activeSize: const Size(20.0, 8.0),
                                activeShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5.0)),
                              ),
                            ),
                          ),
                        ),
                      // Decorative overlay
                      Positioned(
                        bottom: -1,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 30,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : Colors.white,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withOpacity(0.9),
                    child: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black, size: 18), onPressed: () => Navigator.pop(context)),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircleAvatar(
                      backgroundColor: Colors.white.withOpacity(0.9),
                      child: IconButton(
                        icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border, color: Colors.redAccent, size: 20), 
                        onPressed: _toggleFavorite,
                      ),
                    ),
                  ),
                ],
              ),

              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F172A) : Colors.white,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text(product['category'].toString().toUpperCase(), style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Colors.amber, size: 22),
                              const SizedBox(width: 4),
                              Text("4.8", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                              const Text(" (120 reviews)", style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(product['title'], style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text("Rs. ${product['price']}", style: const TextStyle(color: Colors.blueAccent, fontSize: 26, fontWeight: FontWeight.w900)),
                            const SizedBox(width: 10),
                            if (product.containsKey('oldPrice'))
                              Text(
                                "Rs. ${product['oldPrice']}", 
                                style: const TextStyle(color: Colors.grey, fontSize: 16, decoration: TextDecoration.lineThrough),
                              ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 30),
                      const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(
                        product['description'],
                        style: TextStyle(fontSize: 15, color: isDark ? Colors.grey[400] : Colors.grey[600], height: 1.6),
                      ),
                      
                      const SizedBox(height: 35),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.grey[50],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("Quantity", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text("Standard Delivery", style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                              ],
                            ),
                            const Spacer(),
                            Container(
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
                              ),
                              child: Row(
                                children: [
                                  _buildQuantityBtn(Icons.remove_rounded, () { if(_quantity > 1) setState(() => _quantity--); }, isDark),
                                  Container(
                                    constraints: const BoxConstraints(minWidth: 40),
                                    alignment: Alignment.center,
                                    child: Text("$_quantity", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  ),
                                  _buildQuantityBtn(Icons.add_rounded, () => setState(() => _quantity++), isDark),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomSheet: Container(
            height: 110,
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 25),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Total Price", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "Rs. ${(double.tryParse(product['price'].toString()) ?? 0) * _quantity}", 
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.blueAccent),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _addToCart,
                      icon: const Icon(Icons.shopping_bag_rounded, size: 20),
                      label: const Text("ADD TO CART", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent, 
                        foregroundColor: Colors.white, 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 5,
                        shadowColor: Colors.blueAccent.withOpacity(0.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        TutorialOverlay(
          step: 21,
          text: "This is the product detail page. Adjust the quantity if needed and click 'ADD TO CART' to continue.",
          alignment: Alignment.topCenter,
          pointerOffset: Offset(size.width * 2 / 3, size.height - 55),
        ),
      ],
    );
  }

  Widget _buildQuantityBtn(IconData icon, VoidCallback onTap, bool isDark) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: Colors.blueAccent),
        ),
      ),
    );
  }
}

class FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String heroTagPrefix;

  const FullScreenGallery({
    super.key, 
    required this.images, 
    required this.initialIndex,
    required this.heroTagPrefix,
  });

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background dismiss layer
          GestureDetector(
            onVerticalDragUpdate: (details) {
              if (details.delta.dy > 10) Navigator.pop(context);
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, index) {
                return Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Hero(
                      tag: '${widget.heroTagPrefix}_$index',
                      child: CachedNetworkImage(
                        imageUrl: widget.images[index], 
                        fit: BoxFit.contain,
                        width: MediaQuery.of(context).size.width,
                        placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                        errorWidget: (context, url, error) => const Icon(Icons.error, color: Colors.white),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Custom Header
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  if (widget.images.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${_currentIndex + 1} / ${widget.images.length}",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  const SizedBox(width: 40), // Balance the close button
                ],
              ),
            ),
          ),
          
          // Swipe down hint (Optional)
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: Opacity(
                opacity: 0.6,
                child: Column(
                  children: [
                    const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 24),
                    Text(
                      "Swipe down to close", 
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10, letterSpacing: 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
