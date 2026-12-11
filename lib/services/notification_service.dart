
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

class NotificationService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static String? _latestToken;

  static Future<void> initialize() async {
    debugPrint('NOTIFICATION: Starting initialization');

    try {
      // Listen for registration token BEFORE registering.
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

      // Listen for foreground notifications.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
          'NOTIFICATION: Received: ${message.notification?.title}',
        );

        debugPrint(
          'NOTIFICATION: Body: ${message.notification?.body}',
        );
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

      // Register device for FCM.
      await _messaging.register();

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

      debugPrint(
        'NOTIFICATION: FCM token saved in Firestore',
      );
    } catch (e) {
      debugPrint('NOTIFICATION: Token save failed: $e');
    }
  }
}

// Background message handler.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background notification: ${message.messageId}',
  );
}
