
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/stall.dart';

class StallService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // Retrieve all active stalls
  Stream<List<Stall>> getActiveStalls() {
    return _firestore
        .collection('stalls')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Stall.fromMap(
          doc.id,
          doc.data(),
        );
      }).toList();
    });
  }


  // Finds the stall assigned to a staff member.
  Future<Stall?> getManagedStall(String managerId) async {
    final snapshot = await _firestore
        .collection('stalls')
        .where('managerId', isEqualTo: managerId)
        .get();

    final activeStalls = snapshot.docs
        .map((doc) => Stall.fromMap(doc.id, doc.data()))
        .where((stall) => stall.isActive)
        .toList();

    if (activeStalls.isEmpty) return null;
    if (activeStalls.length > 1) {
      throw Exception(
        'More than one active stall is assigned to this account. Please contact the administrator.',
      );
    }

    return activeStalls.first;
  }

  // Retrieve one stall
  Future<Stall?> getStallById(String stallId) async {
    final document = await _firestore
        .collection('stalls')
        .doc(stallId)
        .get();

    if (!document.exists) {
      return null;
    }

    return Stall.fromMap(
      document.id,
      document.data()!,
    );
  }
}
