import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/models/event_model.dart';
import '../core/services/notification_service.dart'; // NotificationService import karein

class RidesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  Stream<List<EventModel>> getRidesStream({String? currentUserId}) {
    return _firestore
        .collection('rides')
        .orderBy('dateTime', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return EventModel.fromFirestore(doc, currentUserId: currentUserId);
      }).toList();
    });
  }

  Stream<EventModel?> getRideStream(String rideId, {String? currentUserId}) {
    return _firestore.collection('rides').doc(rideId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return EventModel.fromFirestore(doc, currentUserId: currentUserId);
    });
  }

  // --- Create Ride + Broadcast Notification Trigger ---
  Future<String> createRide(EventModel ride) async {
    // 1. Ride Firestore me save karein
    final docRef = await _firestore.collection('rides').add(ride.toFirestore());
    final String rideId = docRef.id;

    // 2. Tamam members ko Ride Created ka notification bhejein
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId != null) {
        // Organizer ka naam fetch karein
        final userDoc = await _firestore.collection('users').doc(currentUserId).get();
        final organizerName = userDoc.data()?['name'] ?? 'A Biker';

        // Ride ki title / name nikalें (EventModel ke field name ke mutabiq, maslan title ya name)
        // Yahan 'ride.title' ya jo bhi field aapke EventModel me ho wo use karein:
        final rideTitle = ride.title ?? 'Group Ride';

        await _notificationService.broadcastRideNotification(
          rideTitle: rideTitle,
          organizerName: organizerName,
          rideId: rideId,
        );
      }
    } catch (e) {
      debugPrint("Error broadcasting ride notification: $e");
    }

    return rideId;
  }

  Future<void> toggleRideJoin(String rideId, String userId) async {
    if (userId.isEmpty) return;
    final rideRef = _firestore.collection('rides').doc(rideId);
    final doc = await rideRef.get();
    if (doc.exists) {
      final List attendees = (doc.data()?['attendees'] as List?) ?? [];
      if (attendees.contains(userId)) {
        await rideRef.update({
          'attendees': FieldValue.arrayRemove([userId]),
          'attendeeCount': FieldValue.increment(-1),
        });
      } else {
        await rideRef.update({
          'attendees': FieldValue.arrayUnion([userId]),
          'attendeeCount': FieldValue.increment(1),
        });
      }
    }
  }

  Future<void> deleteRide(String rideId) async {
    await _firestore.collection('rides').doc(rideId).delete();
  }
}