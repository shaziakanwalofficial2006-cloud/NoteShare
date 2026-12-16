
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

class NotificationService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  static String? _latestToken;
  static bool _initialized = false;

  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'noteshare_high_importance',
    'NoteShare Notifications',
    description: 'Notifications from NoteShare.',
    importance: Importance.max,
  );

  static Future<void> initialize() async {
    if (_initialized) return;

    debugPrint('NOTIFICATION: Starting initialization');

    try {
      // Initialize local notifications.
      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        ),
      );

      await _localNotifications.initialize(
        settings: initializationSettings,
      );

      // Create Android notification channel.
      await _localNotifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      // Listen for registration tokens.
      _messaging.onRegistered.listen((token) async {
        _latestToken = token;

        debugPrint('NOTIFICATION: FCM token received');

        await _saveToken(token);
      });

      // Listen for login/logout changes.
      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user != null) {
          debugPrint('NOTIFICATION: User signed in');

          if (_latestToken != null) {
            await _saveToken(_latestToken!);
          }
        }
      });

      // Display notifications while NoteShare is open.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('NOTIFICATION: Foreground message received');

        final notification = message.notification;

        final title = notification?.title ??
            message.data['title']?.toString() ??
            'NoteShare';

        final body = notification?.body ??
            message.data['body']?.toString() ??
            'You have a new notification.';

        try {
          await _localNotifications.show(
            id: message.hashCode,
            title: title,
            body: body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                _channel.id,
                _channel.name,
                channelDescription: _channel.description,
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
                playSound: true,
              ),
            ),
          );

          debugPrint('NOTIFICATION: Local notification displayed');
        } catch (e) {
          debugPrint('NOTIFICATION: Display failed: $e');
        }
      });

      // Request notification permission.
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        'NOTIFICATION: Permission = ${settings.authorizationStatus}',
      );

      // Enable foreground presentation on Apple devices.
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Register device for FCM.
      await _messaging.register();

      _initialized = true;

      debugPrint('NOTIFICATION: Device registration requested');
      debugPrint('NOTIFICATION: Initialization completed');
    } catch (e) {
      debugPrint('NOTIFICATION ERROR: $e');
    }
  }

  // Save device token in Firestore.
  static Future<void> _saveToken(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('NOTIFICATION: No signed-in user yet');
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('NOTIFICATION: FCM token saved in Firestore');
    } catch (e) {
      debugPrint('NOTIFICATION: Token save failed: $e');
    }
  }
}

// Background message handler.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
    ) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background notification: ${message.messageId}',
  );
}
