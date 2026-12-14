import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../screens/admin_screen.dart';
import '../screens/reservations_screen.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {}

class PushService {
  PushService._();

  static final PushService instance = PushService._();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _started = false;
  String? _token;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_backgroundHandler);
      await FirebaseMessaging.instance.requestPermission();
      await _initLocalNotifications();
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      FirebaseMessaging.instance.onTokenRefresh.listen(_register);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleOpened);
    } catch (_) {
      // Firebase is unavailable on this platform; notifications stay off.
    }
  }

  Future<void> _initLocalNotifications() async {
    const android = AndroidInitializationSettings('@drawable/ic_stat_uniride');
    await _local.initialize(const InitializationSettings(android: android));
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // FCM does not show notification-payload messages while the app is in the
  // foreground, so display them ourselves to keep the tray behaviour intact.
  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    try {
      await _local.show(
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        notification.title ?? 'UniRide',
        notification.body ?? '',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'uniride_updates',
            'UniRide updates',
            channelDescription: 'Reservation and payment updates',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@drawable/ic_stat_uniride',
          ),
        ),
      );
    } catch (_) {
      // Display is best-effort; the in-app refresh still shows the change.
    }
  }

  Future<void> syncToken() async {
    try {
      await start();
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      _token = token;
      await _register(token);
    } catch (_) {
      // Registration is best-effort; the app works without push.
    }
  }

  Future<void> unregister() async {
    final token = _token ?? await _currentToken();
    if (token == null) return;
    try {
      await ApiClient.instance.unregisterDevice(token);
    } catch (_) {
      // Leaving a stale token is harmless; it only affects this account.
    }
  }

  Future<String?> _currentToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _register(String token) async {
    _token = token;
    try {
      await ApiClient.instance.registerDevice(token);
    } catch (_) {
      // Best-effort; retried on the next login or token refresh.
    }
  }

  void _handleOpened(RemoteMessage message) {
    final navigator = navigatorKey.currentState;
    final role = ApiClient.instance.currentUser?.role;
    if (navigator == null || role == null) return;
    if (role == 'admin') {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const AdminScreen()),
      );
      return;
    }
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ReservationsScreen()),
    );
  }
}
