import 'dart:convert';
import 'dart:io' show File;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/services/notification_service.dart';

class PostRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  static const String _cloudName = 'h2izk0zy';
  static const String _uploadPreset = 'my_rider_preset';

  // --- Common Cloudinary Upload Helper ---
  Future<String> _uploadToCloudinary(File file, String resourceType) async {
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/$resourceType/upload');

    final request = http.MultipartRequest('POST', uri);
    request.fields['upload_preset'] = _uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final jsonMap = json.decode(response.body);
      return jsonMap['secure_url'] as String;
    } else {
      throw Exception(
          "Cloudinary $resourceType Error (${response.statusCode}): ${response.body}");
    }
  }

  // --- Image Upload ---
  Future<String> uploadImage(File imageFile) =>
      _uploadToCloudinary(imageFile, 'image');

  // --- Video Upload ---
  Future<String> uploadVideo(File videoFile) =>
      _uploadToCloudinary(videoFile, 'video');

  // --- Create Post ---
  Future<void> createPost({
    required String userId,
    required String username,
    required String city,
    required String caption,
    required String imageUrl,
    String? videoUrl,
    required String profileImageUrl,
  }) async {
    await _firestore.collection('posts').add({
      'userId': userId,
      'username': username,
      'city': city,
      'caption': caption,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl ?? '',
      'profileImageUrl': profileImageUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'likesCount': 0,
      'likedBy': [],
    });
  }

  // --- Posts Stream ---
  Stream<List<Map<String, dynamic>>> getPostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['postId'] = doc.id;
        return data;
      }).toList();
    });
  }

  // --- User Posts Stream (client-side sort, composite index ki zaroorat nahi) ---
  Stream<List<Map<String, dynamic>>> getUserPostsStream(String userId) {
    return _firestore
        .collection('posts')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        final data = doc.data();
        data['postId'] = doc.id;
        return data;
      }).toList();

      list.sort((a, b) {
        final aT = a['createdAt'] as Timestamp?;
        final bT = b['createdAt'] as Timestamp?;
        // Naya post (serverTimestamp abhi null) sabse upar
        if (aT == null && bT == null) return 0;
        if (aT == null) return -1;
        if (bT == null) return 1;
        return bT.compareTo(aT);
      });
      return list;
    });
  }

  Future<void> deletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).delete();
  }

  // --- Toggle Like (Transaction) + Notification Trigger ---
  Future<void> toggleLike(String postId, String userId) async {
    final postRef = _firestore.collection('posts').doc(postId);

    String? ownerToNotify;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(postRef);
      if (!snapshot.exists) return;

      final postData = snapshot.data()!;
      final postOwnerId = postData['userId'] ?? '';
      final List likedBy = List.from(postData['likedBy'] ?? []);

      if (likedBy.contains(userId)) {
        // Unlike (notification nahi bhejni)
        transaction.update(postRef, {
          'likedBy': FieldValue.arrayRemove([userId]),
          'likesCount': FieldValue.increment(-1),
        });
      } else {
        // Like
        transaction.update(postRef, {
          'likedBy': FieldValue.arrayUnion([userId]),
          'likesCount': FieldValue.increment(1),
        });

        if (postOwnerId != userId) {
          ownerToNotify = postOwnerId;
        }
      }
    });

    // Notification transaction ke bahar bhejte hain
    if (ownerToNotify != null) {
      try {
        final userDoc =
        await _firestore.collection('users').doc(userId).get();
        final userData = userDoc.data();
        // 'name' aur 'username' dono check kar rahe hain taake real name mil jaye
        final senderName =
            userData?['name'] ?? userData?['username'] ?? 'Someone';

        await _notificationService.sendLikeNotification(
          receiverId: ownerToNotify!,
          senderName: senderName,
          isStory: false,
          postId: postId,
        );
      } catch (e) {
        debugPrint("Error sending like notification: $e");
      }
    }
  }

  // --- Add Comment / Reply + Notification Trigger ---
  Future<void> addComment({
    required String postId,
    required String userId,
    required String username,
    required String commentText,
    String? parentCommentId, // reply hai to top-level comment ki ID
    String? replyToUserId, // jis user ko reply diya
    String? replyToUsername,
  }) async {
    // 1. Firestore me comment / reply save karein
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .add({
      'userId': userId,
      'username': username,
      'commentText': commentText,
      'parentId': parentCommentId ?? '',
      'replyToUserId': replyToUserId ?? '',
      'replyToUsername': replyToUsername ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 2. Notifications
    try {
      final postDoc = await _firestore.collection('posts').doc(postId).get();
      final postOwnerId = postDoc.data()?['userId'] ?? '';

      // Post owner ko notification
      if (postDoc.exists && postOwnerId != userId) {
        await _notificationService.sendCommentNotification(
          receiverId: postOwnerId,
          senderName: username,
          commentText: commentText,
          postId: postId,
        );
      }

      // Jis ke comment par reply kiya usko notification
      // (agar wo post owner nahi hai, warna usko pehle hi mil chuki hai)
      if (replyToUserId != null &&
          replyToUserId.isNotEmpty &&
          replyToUserId != userId &&
          replyToUserId != postOwnerId) {
        await _notificationService.sendCommunityNotification(
          receiverId: replyToUserId,
          title: 'New Reply 💬',
          body: '$username replied to your comment: "$commentText"',
          type: 'comment',
          postId: postId,
        );
      }
    } catch (e) {
      debugPrint("Error sending comment notification: $e");
    }
  }

  // --- Comments Stream ---
  Stream<List<Map<String, dynamic>>> getCommentsStream(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['commentId'] = doc.id;
        return data;
      }).toList();
    });
  }
}