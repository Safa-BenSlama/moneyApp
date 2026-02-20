import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class FirestoreService {

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<QueryDocumentSnapshot?> getProduit(String barcode) async {
    var query = await FirebaseFirestore.instance
        .collection("products")
        .where("barecode", isEqualTo: barcode)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first;
    } else {
      return null;
    }
  }


  Future<DocumentSnapshot> getMagasin(String storeId) async {
    return await _db.collection('Store').doc(storeId).get();
  }
  Future<QuerySnapshot> getStock(String barcode) async {
    // Transforme le barcode en référence du produit
    DocumentReference produitRef = FirebaseFirestore.instance.doc('products/$barcode');

    // Cherche dans stock avec productId = référence
    return await FirebaseFirestore.instance
        .collection('stock')
        .where('productId', isEqualTo: produitRef)
        .where('available', isEqualTo: true)
        .get();
  }

}
