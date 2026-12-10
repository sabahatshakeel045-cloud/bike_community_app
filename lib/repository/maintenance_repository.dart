import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/models/maintenance_model.dart';

class MaintenanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _maintenanceCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('maintenance');
  }

  Stream<List<MaintenanceModel>> getMaintenanceStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value([]);
    }
    return _maintenanceCollection(userId)
        .orderBy('dueDate', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return MaintenanceModel.fromFirestore(doc);
      }).toList();
    });
  }

  Future<String> addReminder(MaintenanceModel reminder, String userId) async {
    final docRef = await _maintenanceCollection(userId).add(reminder.toFirestore());
    return docRef.id;
  }

  Future<void> toggleComplete(String reminderId, String userId, bool currentStatus) async {
    await _maintenanceCollection(userId).doc(reminderId).update({
      'isCompleted': !currentStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteReminder(String reminderId, String userId) async {
    await _maintenanceCollection(userId).doc(reminderId).delete();
  }
}

