import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';
    DateTime dateTime = timestamp.toDate();
    DateTime now = DateTime.now();

    if (dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day) {
      int hour = dateTime.hour;
      String minute = dateTime.minute.toString().padLeft(2, '0');
      String period = hour >= 12 ? 'PM' : 'AM';
      hour = hour % 12;
      hour = hour == 0 ? 12 : hour;
      return '$hour:$minute $period';
    }

    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }

  // Maintenance reminders ka timestamp future me hota hai (due time).
  // Wo notification tabhi dikhani hai jab due time aa chuka ho.
  bool _isDue(Map<String, dynamic> data) {
    final ts = data['timestamp'];
    if (ts is! Timestamp) return true; // serverTimestamp abhi pending
    return !ts.toDate().isAfter(DateTime.now());
  }

  // --- Sare (due) notifications ek sath delete karne ka function ---
  Future<void> _clearAllNotifications(String userId, BuildContext context) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore
          .collection('notifications')
          .where('receiverId', isEqualTo: userId)
          .get();

      // Aane wale (abhi due na hue) maintenance reminders delete nahi karne
      final deletable = snapshot.docs
          .where((d) => _isDue(d.data()))
          .toList();

      if (deletable.isEmpty) return;

      WriteBatch batch = firestore.batch();
      for (var doc in deletable) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications cleared!')),
        );
      }
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 64, color: AppColors.textSecondary),
          SizedBox(height: 16),
          Text(
            'No notifications yet!',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Notifications',
              style: TextStyle(color: AppColors.textPrimary)),
        ),
        body: const Center(
          child: Text('Please login to view notifications',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: AppColors.primary),
        actions: [
          // --- Clear All Button (White Icon) ---
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
            tooltip: 'Clear All',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: const Text('Clear All Notifications',
                      style: TextStyle(color: AppColors.textPrimary)),
                  content: const Text(
                      'Are you sure you want to delete all notifications?',
                      style: TextStyle(color: AppColors.textSecondary)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _clearAllNotifications(currentUserId, context);
                      },
                      child: const Text('Delete All',
                          style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('receiverId', isEqualTo: currentUserId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading notifications: ${snapshot.error}',
                style: const TextStyle(color: AppColors.error),
              ),
            );
          }

          if (!snapshot.hasData) {
            return _buildEmptyState();
          }

          // Sirf wo notifications jo due ho chuki hain
          final docs = snapshot.data!.docs
              .where((d) => _isDue(d.data() as Map<String, dynamic>))
              .toList();

          if (docs.isEmpty) {
            return _buildEmptyState();
          }

          // Client-side sorting
          docs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTime = aData['timestamp'] as Timestamp?;
            final bTime = bData['timestamp'] as Timestamp?;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return -1;
            if (bTime == null) return 1;
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            itemCount: docs.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final notificationId = doc.id;
              final type = data['type'] ?? '';
              final title = data['title'] ?? '';
              final body = data['body'] ?? '';

              String timeString =
              _formatTimestamp(data['timestamp'] as Timestamp?);

              IconData iconData = Icons.notifications;
              Color iconColor = AppColors.primary;

              if (type.contains('like')) {
                iconData = Icons.favorite;
                iconColor = AppColors.error;
              } else if (type == 'comment') {
                iconData = Icons.comment;
                iconColor = AppColors.primaryLight;
              } else if (type == 'ride') {
                iconData = Icons.directions_bike;
                iconColor = AppColors.primary;
              } else if (type == 'maintenance') {
                iconData = Icons.build_rounded;
                iconColor = AppColors.primary;
              }

              return Dismissible(
                key: Key(notificationId),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Deleting...',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.delete_outline, color: Colors.white),
                    ],
                  ),
                ),
                onDismissed: (direction) async {
                  await FirebaseFirestore.instance
                      .collection('notifications')
                      .doc(notificationId)
                      .delete();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: ListTile(
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: iconColor.withOpacity(0.15),
                      child: Icon(iconData, color: iconColor, size: 22),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        body,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
                    trailing: Text(
                      timeString,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}