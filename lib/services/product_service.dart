import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/outfit.dart';

class ProductService {
  ProductService._();
  static final ProductService instance = ProductService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

  Stream<List<Outfit>> watchProducts() {
    return _products.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => Outfit.fromFirestore(doc.data(), doc.id))
        .toList());
  }
}
