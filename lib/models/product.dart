import 'dart:io';

class Product {
  final String title;
  final String description;
  final double price;
  final String category;
  final File? image;

  Product({
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    this.image,
  });
}

class ProductData {
  static List<Product> products = [];
}
