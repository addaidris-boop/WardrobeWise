
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get the currently logged-in user's UID.
  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please log in to access your wardrobe.');
    }

    return user.uid;
  }

  // Firestore collections.
  CollectionReference<Map<String, dynamic>> get _clothesCollection =>
      _firestore.collection('clothes');

  CollectionReference<Map<String, dynamic>> get _savedOutfitsCollection =>
      _firestore.collection('saved_outfits');

  // ==========================================
  // CLOTHING CRUD
  // ==========================================

  // CREATE CLOTHING
  Future<String> addClothing({
    required String name,
    required String category,
    required String colour,
    required String size,
    required String style,
    String? imagePath,
    List<double>? embedding,
  }) async {
    final uid = _userId;

    final data = <String, dynamic>{
      'userId': uid,
      'name': name,
      'category': category,
      'colour': colour,
      'size': size,
      'style': style,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (imagePath != null) {
      data['imagePath'] = imagePath;
    }

    if (embedding != null) {
      data['embedding'] = embedding;
    }

    final docRef = await _clothesCollection.add(data);

    return docRef.id;
  }

  // READ CLOTHING - CURRENT USER ONLY
  Stream<QuerySnapshot<Map<String, dynamic>>> getClothes() {
    final uid = _userId;

    return _clothesCollection
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // UPDATE CLOTHING - OWNER ONLY
  Future<void> updateClothing({
    required String documentId,
    required String name,
    required String category,
    required String colour,
    required String size,
    required String style,
    String? imagePath,
    List<double>? embedding,
  }) async {
    final uid = _userId;

    final documentRef = _clothesCollection.doc(documentId);
    final existingDocument = await documentRef.get();

    if (!existingDocument.exists ||
        existingDocument.data()?['userId'] != uid) {
      throw StateError('Clothing item not found or access denied.');
    }

    final data = <String, dynamic>{
      'name': name,
      'category': category,
      'colour': colour,
      'size': size,
      'style': style,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (imagePath != null) {
      data['imagePath'] = imagePath;
    }

    if (embedding != null) {
      data['embedding'] = embedding;
    }

    await documentRef.update(data);
  }

  // DELETE CLOTHING - OWNER ONLY
  Future<void> deleteClothing(String documentId) async {
    final uid = _userId;

    final documentRef = _clothesCollection.doc(documentId);
    final existingDocument = await documentRef.get();

    if (!existingDocument.exists ||
        existingDocument.data()?['userId'] != uid) {
      throw StateError('Clothing item not found or access denied.');
    }

    await documentRef.delete();
  }

  // ==========================================
  // SAVED OUTFITS / FAVOURITES
  // ==========================================

  // SAVE INDIVIDUAL CLOTHING OR COMPLETE OUTFIT
  Future<String> saveOutfit({
    required String name,
    required List<String> clothingIds,
    required List<String> clothingNames,
    required List<String> categories,
    required List<String> colours,
  }) async {
    final uid = _userId;

    if (clothingIds.isEmpty) {
      throw ArgumentError('At least one clothing item is required.');
    }

    if (clothingIds.length != clothingNames.length ||
        clothingIds.length != categories.length ||
        clothingIds.length != colours.length) {
      throw ArgumentError('Clothing information does not match.');
    }

    // Verify that all selected clothes belong to this user.
    for (final clothingId in clothingIds) {
      final clothingDocument =
      await _clothesCollection.doc(clothingId).get();

      if (!clothingDocument.exists ||
          clothingDocument.data()?['userId'] != uid) {
        throw StateError(
          'One or more clothing items do not belong to this account.',
        );
      }
    }

    final docRef = await _savedOutfitsCollection.add({
      'userId': uid,
      'name': name,
      'clothingIds': clothingIds,
      'clothingNames': clothingNames,
      'categories': categories,
      'colours': colours,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // GET SAVED OUTFITS - CURRENT USER ONLY
  Stream<QuerySnapshot<Map<String, dynamic>>> getSavedOutfits() {
    final uid = _userId;

    return _savedOutfitsCollection
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // DELETE SAVED OUTFIT - OWNER ONLY
  Future<void> deleteSavedOutfit(String documentId) async {
    final uid = _userId;

    final documentRef = _savedOutfitsCollection.doc(documentId);
    final existingDocument = await documentRef.get();

    if (!existingDocument.exists ||
        existingDocument.data()?['userId'] != uid) {
      throw StateError('Saved outfit not found or access denied.');
    }

    await documentRef.delete();
  }

  // CHECK WHETHER AN OUTFIT IS ALREADY SAVED
  Future<bool> isOutfitSaved(List<String> clothingIds) async {
    final uid = _userId;

    if (clothingIds.isEmpty) return false;

    final sortedIds = [...clothingIds]..sort();

    final snapshot = await _savedOutfitsCollection
        .where('userId', isEqualTo: uid)
        .get();

    for (final document in snapshot.docs) {
      final savedIds = List<String>.from(
        document.data()['clothingIds'] ?? [],
      )..sort();

      if (savedIds.length == sortedIds.length &&
          List.generate(
            savedIds.length,
                (index) => savedIds[index] == sortedIds[index],
          ).every((matches) => matches)) {
        return true;
      }
    }

    return false;
  }
}
