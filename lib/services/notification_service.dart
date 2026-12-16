import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_routes.dart';
import 'database_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Handle background FCM message
  debugPrint("Handling background FCM message: ${message.messageId}");
}

class NotificationService with WidgetsBindingObserver {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Persisted Settings > Notification > Push Notifications switch.
  // Owned here so AuthProvider (which already imports this service)
  // and the display guard below share a single key definition.
  static const String pushNotificationsKey = 'push_notifications_enabled';

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();
  StreamSubscription? _notifSubscription;
  String? _currentUserId;

  GlobalKey<NavigatorState>? navigatorKey;

  Future<void> init(GlobalKey<NavigatorState> navKey) async {
    navigatorKey = navKey;
    WidgetsBinding.instance.addObserver(this);

    // 1. Request FCM permissions
    try {
      await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint('FCM permission error: $e');
    }

    // 2. Initialize local notifications plugin
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleNotificationPayload(response.payload);
      },
    );

    // Create notification channel for Android
    const androidChannel = AndroidNotificationChannel(
      'propertio_channel',
      'Propertio Notifications',
      description: 'Notifications for bookings, messages, and property alerts',
      importance: Importance.high,
    );

    await _localPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // 3. Foreground message listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showNotification(
          title: notification.title ?? 'Propertio Alert',
          body: notification.body ?? '',
          payload: message.data['screen'],
        );
      }
    });

    // 4. Background notification opened app listener
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationPayload(message.data['screen']);
    });

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    // Respect Settings > Notification > Push Notifications. Every display
    // path (foreground FCM, RTDB notification listener, local alerts)
    // funnels through here, so this single guard enforces the toggle.
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(pushNotificationsKey) ?? true)) return;
    } catch (_) {
      // Preference unavailable: fall through and show the notification.
    }

    const androidDetails = AndroidNotificationDetails(
      'propertio_channel',
      'Propertio Notifications',
      channelDescription:
          'Notifications for bookings, messages, and property alerts',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  void _handleNotificationPayload(String? payload) {
    if (payload == null || navigatorKey?.currentState == null) return;
    if (payload == 'messages') {
      navigatorKey!.currentState?.pushNamed(AppRoutes.messages);
    } else if (payload == 'home') {
      navigatorKey!.currentState?.pushNamed(AppRoutes.clientHome);
    } else if (payload == 'dashboard' || payload == 'owner_dashboard') {
      navigatorKey!.currentState?.pushNamed(AppRoutes.ownerDashboard);
    } else if (payload == 'my_tours') {
      navigatorKey!.currentState?.pushNamed(AppRoutes.myTours);
    } else if (payload == 'tour_requests') {
      navigatorKey!.currentState?.pushNamed(AppRoutes.tourRequests);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _currentUserId != null) {
      checkUnreadNotifications(_currentUserId!);
    }
  }

  Future<void> checkUnreadNotifications(String uid) async {
    try {
      final dbRef = FirebaseDatabase.instance.ref();
      final snapshot = await dbRef.child('notifications').child(uid).get();
      if (snapshot.exists && snapshot.value != null) {
        final map = Map<String, dynamic>.from(snapshot.value as Map);
        map.forEach((key, value) {
          final notif = Map<String, dynamic>.from(value as Map);
          final read = notif['read'] ?? false;
          if (!read) {
            final title = notif['title'] ?? 'New Tour Booked!';
            final body = notif['body'] ?? '';
            final screen = notif['screen'] ?? 'owner_dashboard';

            showNotification(
              title: title,
              body: body,
              payload: screen,
            );

            dbRef.child('notifications').child(uid).child(key).update({'read': true});
          }
        });
      }
    } catch (e) {
      debugPrint('Error checking unread notifications: $e');
    }
  }

  void startListeningToNotifications(String uid) {
    _currentUserId = uid;
    _notifSubscription?.cancel();
    try {
      final dbRef = FirebaseDatabase.instance.ref();
      _notifSubscription = dbRef.child('notifications').child(uid).onChildAdded.listen((event) {
        if (event.snapshot.exists && event.snapshot.value != null) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          final title = data['title'] ?? 'New Tour Booked!';
          final body = data['body'] ?? 'You have a new booking.';
          final screen = data['screen'] ?? 'owner_dashboard';
          final read = data['read'] ?? false;

          if (!read) {
            showNotification(
              title: title,
              body: body,
              payload: screen,
            );
            dbRef.child('notifications').child(uid).child(event.snapshot.key!).update({'read': true});
          }
        }
      });
    } catch (e) {
      debugPrint('Error listening to notifications: $e');
    }
  }

  void stopListeningToNotifications() {
    _currentUserId = null;
    _notifSubscription?.cancel();
    _notifSubscription = null;
  }

  Future<void> saveTokenForUser(String uid) async {
    try {
      String? token = await _fcm.getToken();
      if (token != null) {
        await DatabaseService().saveUserFcmToken(uid, token);
      }
    } catch (e) {
      debugPrint('Error saving FCM token: $e');
    }
  }
}
