import 'dart:io' show Platform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Background message received: ${message.messageId}");
}

class ScheduledAlert {
  final String id;
  final String title;
  final DateTime scheduledDate;

  const ScheduledAlert({
    required this.id,
    required this.title,
    required this.scheduledDate,
  });
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
  FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  bool _isInitialized = false;
  bool _permissionsRequested = false;
  final Map<String, ScheduledAlert> _scheduledAlerts = {};

  static const String _channelId = 'maintenance_reminders_channel';
  static const String _channelName = 'Maintenance Reminders';
  static const String _channelDescription =
      'Notifications for bike maintenance tasks and scheduled service';

  static const AndroidNotificationDetails _androidNotificationDetails =
  AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDescription,
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
    icon: '@mipmap/ic_launcher',
  );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: _androidNotificationDetails,
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsDarwin =
      DarwinInitializationSettings();

      const InitializationSettings initializationSettings =
      InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsDarwin,
      );

      await _notificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Notification clicked: ${response.payload}');
        },
      );

      // Create Android Notification Channel
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
          ),
        );
      }

      // Handle Permissions and FCM Token
      await requestPermissions();
      await _initFCMListeners();

      _isInitialized = true;
      debugPrint('NotificationService initialized successfully');
    } catch (e) {
      debugPrint('Error initializing NotificationService: $e');
    }
  }

  // --- FCM Token & Listeners ---
  Future<void> _initFCMListeners() async {
    try {
      // Wait for APNS Token on iOS
      if (!kIsWeb && Platform.isIOS) {
        String? apnsToken = await _firebaseMessaging.getAPNSToken();
        if (apnsToken == null) {
          await Future.delayed(const Duration(seconds: 2));
        }
      }

      // Get FCM Token
      String? fcmToken = await _firebaseMessaging.getToken();
      debugPrint("🔥 MY_FCM_TOKEN: $fcmToken");

      // Save FCM token to Firestore if user is logged in
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && fcmToken != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'fcmToken': fcmToken,
        });
        debugPrint("FCM Token saved to Firestore for user: ${user.uid}");
      }

      // Foreground Message Listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Foreground message received: ${message.notification?.title}');
        if (message.notification != null) {
          _notificationsPlugin.show(
            message.hashCode,
            message.notification!.title ?? 'Green Throttle',
            message.notification!.body ?? '',
            _notificationDetails,
          );
        }
      });
    } catch (e) {
      debugPrint("Error initializing FCM listeners: $e");
    }
  }

  Future<bool> requestPermissions() async {
    if (_permissionsRequested) return true;

    try {
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint('User authorization status: ${settings.authorizationStatus}');

      if (!kIsWeb && Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

        await androidImplementation?.requestNotificationsPermission();
        try {
          await androidImplementation
              ?.requestExactAlarmsPermission()
              .timeout(const Duration(seconds: 2));
        } catch (_) {}
      }

      _permissionsRequested = true;
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      debugPrint('Error requesting notification permissions: $e');
    }
    return true;
  }

  int _generateNotificationId(String id) {
    int hash = 0x811C9DC5;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  Future<void> scheduleMaintenanceAlert({
    required String id,
    required String title,
    required DateTime scheduledDate,
    String? body,
  }) async {
    await init();

    _scheduledAlerts[id] = ScheduledAlert(
      id: id,
      title: title,
      scheduledDate: scheduledDate,
    );

    final notificationId = _generateNotificationId(id);
    final notificationBody = body ?? 'Maintenance task is due now!';

    // Also save for the in-app Notifications screen
    await _saveMaintenanceNotification(
      id: id,
      title: title,
      body: notificationBody,
      scheduledDate: scheduledDate,
    );

    if (scheduledDate.isBefore(DateTime.now())) {
      await _notificationsPlugin.show(
        notificationId,
        'Bike Maintenance: $title',
        notificationBody,
        _notificationDetails,
        payload: id,
      );
      return;
    }

    final scheduledTZ = tz.TZDateTime.from(scheduledDate, tz.local);
    await _zonedScheduleWithFallback(
      notificationId: notificationId,
      title: 'Bike Maintenance: $title',
      body: notificationBody,
      scheduledTZ: scheduledTZ,
      payload: id,
    );
  }

  Future<void> _zonedScheduleWithFallback({
    required int notificationId,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTZ,
    required String payload,
  }) async {
    Future<void> schedule(AndroidScheduleMode mode) {
      return _notificationsPlugin.zonedSchedule(
        notificationId,
        title,
        body,
        scheduledTZ,
        _notificationDetails,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (e) {
      try {
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (_) {}
    }
  }

  Future<void> showTestNow() async {
    await init();
    try {
      await _notificationsPlugin.show(
        998,
        'Bike Community',
        'Immediate test notification',
        _notificationDetails,
        payload: 'test_now',
      );
    } catch (e) {
      debugPrint('Error showing immediate test notification: $e');
    }
  }

  Future<void> scheduleTestNotification({int seconds = 10}) async {
    await init();
    final scheduledTZ = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));

    await _zonedScheduleWithFallback(
      notificationId: 999999,
      title: 'Bike Community Test Alert',
      body: 'Test notification fired successfully after ${seconds}s!',
      scheduledTZ: scheduledTZ,
      payload: 'test_notification',
    );
  }

  Future<void> cancelAlert(String id) async {
    await init();
    _scheduledAlerts.remove(id);
    await _notificationsPlugin.cancel(_generateNotificationId(id));
    await _removeUpcomingMaintenanceNotification(id);
  }

  // --- Save maintenance reminder to Firestore for the Notifications screen ---
  // 'timestamp' = reminder due time. The Notifications screen should only
  // show entries whose timestamp has already passed.
  String? _maintenanceDocId(String reminderId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return 'maint_${uid}_$reminderId';
  }

  Future<void> _saveMaintenanceNotification({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final docId = _maintenanceDocId(id);
    if (uid == null || docId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(docId)
          .set({
        'receiverId': uid,
        'senderId': uid,
        'title': 'Bike Maintenance: $title',
        'body': body,
        'type': 'maintenance',
        'postId': '',
        'reminderId': id,
        'isRead': false,
        'timestamp': Timestamp.fromDate(scheduledDate),
      });
    } catch (e) {
      debugPrint('Error saving maintenance notification: $e');
    }
  }

  // If a reminder is cancelled/deleted before it is due, remove its entry
  // (notifications that already fired stay in history)
  Future<void> _removeUpcomingMaintenanceNotification(String id) async {
    final docId = _maintenanceDocId(id);
    if (docId == null) return;

    try {
      final ref =
      FirebaseFirestore.instance.collection('notifications').doc(docId);
      final doc = await ref.get();
      if (!doc.exists) return;

      final ts = doc.data()?['timestamp'];
      if (ts is Timestamp && ts.toDate().isAfter(DateTime.now())) {
        await ref.delete();
      }
    } catch (e) {
      debugPrint('Error removing maintenance notification: $e');
    }
  }

  // --- Community Notifications (Likes, Comments, Rides) ---

  Future<void> sendCommunityNotification({
    required String receiverId,
    required String title,
    required String body,
    required String type,
    String? postId,
  }) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null || receiverId == currentUserId) return;

    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': receiverId,
        'senderId': currentUserId,
        'title': title,
        'body': body,
        'type': type,
        'postId': postId ?? '',
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving community notification: $e');
    }
  }

  // --- Like Notification (Post or Story) - English ---
  Future<void> sendLikeNotification({
    required String receiverId,
    required String senderName,
    required bool isStory,
    String? postId,
  }) {
    return sendCommunityNotification(
      receiverId: receiverId,
      title: 'New Like ❤️',
      body: isStory
          ? '$senderName liked your story.'
          : '$senderName liked your post.',
      type: 'like',
      postId: postId,
    );
  }

  // --- Comment Notification - English ---
  Future<void> sendCommentNotification({
    required String receiverId,
    required String senderName,
    required String commentText,
    required String postId,
  }) {
    return sendCommunityNotification(
      receiverId: receiverId,
      title: 'New Comment 💬',
      body: '$senderName commented: "$commentText"',
      type: 'comment',
      postId: postId,
    );
  }

  // --- Broadcast Ride Notification - English ---
  Future<void> broadcastRideNotification({
    required String rideTitle,
    required String organizerName,
    String? rideId,
  }) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      final firestore = FirebaseFirestore.instance;
      final usersSnapshot = await firestore.collection('users').get();

      WriteBatch batch = firestore.batch();
      int count = 0;

      for (final doc in usersSnapshot.docs) {
        if (doc.id == currentUserId) continue;

        batch.set(firestore.collection('notifications').doc(), {
          'receiverId': doc.id,
          'senderId': currentUserId,
          'title': 'New Ride Planned! 🏍️',
          'body': "$organizerName planned a new ride: '$rideTitle'. Tap to join!",
          'type': 'ride',
          'postId': rideId ?? '',
          'isRead': false,
          'timestamp': FieldValue.serverTimestamp(),
        });
        count++;

        if (count % 450 == 0) {
          await batch.commit();
          batch = firestore.batch();
        }
      }

      if (count % 450 != 0) await batch.commit();
      debugPrint('Ride notifications sent to $count members!');
    } catch (e) {
      debugPrint('Error broadcasting ride notification: $e');
    }
  }

  List<ScheduledAlert> getScheduledAlerts() {
    return _scheduledAlerts.values.toList();
  }
}