import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/api_config.dart';

class FcmService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    // Request permission for iOS/Web (Android 13+ requires permission too)
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      debugPrint('User granted permission for notifications');
      
      // Set presentation options for foreground notifications
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final prefs = await SharedPreferences.getInstance();
      if (prefs.get('userId') != null) {
        if (!kIsWeb) {
          await _firebaseMessaging.setAutoInitEnabled(true);
        }
        await _setupToken();
      } else if (!kIsWeb) {
        try {
          await _firebaseMessaging.setAutoInitEnabled(false);
          await _firebaseMessaging.deleteToken();
        } catch (e) {
          debugPrint("Error disabling FCM while logged out: $e");
        }
      }

      // Listen for token refreshes
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        _sendTokenToServer(newToken);
      });

      // Handle background messages
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('Got a message whilst in the foreground!');
        debugPrint('Message data: ${message.data}');

        final p = await SharedPreferences.getInstance();
        if (p.get('userId') == null) {
          debugPrint('Ignoring foreground notification: user is logged out');
          return;
        }

        if (message.notification != null) {
          debugPrint('Message also contained a notification: ${message.notification}');
        }
        _onForegroundMessageHandler?.call(message);
      });
    } else {
      debugPrint('User declined or has not accepted permission');
    }
  }

  static Function(Map<String, dynamic> data)? _onNotificationClickedHandler;
  static Function(RemoteMessage message)? _onForegroundMessageHandler;

  static void listenForegroundMessages(Function(RemoteMessage message) handler) {
    _onForegroundMessageHandler = handler;
  }

  static void listenNotificationClicks(Function(Map<String, dynamic> data) handler) {
    _onNotificationClickedHandler = handler;

    // Background to Foreground tap
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("FCM Notification tapped from background: ${message.data}");
      _onNotificationClickedHandler?.call(message.data);
    });

    // App launched from terminated state via Notification tap
    _firebaseMessaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        debugPrint("FCM Notification tapped from terminated state: ${message.data}");
        _onNotificationClickedHandler?.call(message.data);
      }
    });
  }

  static Future<void> _setupToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        debugPrint("FCM Device Token: $token");
        await _sendTokenToServer(token);
      }
    } catch (e) {
      debugPrint("Error fetching FCM token: $e");
    }
  }

  static Future<void> updateTokenForUser([dynamic explicitUserId]) async {
    if (kIsWeb) return; // FCM push notifications token update is for Android/iOS mobile apps
    try {
      await _firebaseMessaging.setAutoInitEnabled(true);
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _sendTokenToServer(token, explicitUserId: explicitUserId);
      }
    } catch (e) {
      debugPrint("Error in updateTokenForUser: $e");
    }
  }

  static Future<void> _sendTokenToServer(String token, {dynamic explicitUserId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = explicitUserId ?? prefs.getInt('userId') ?? prefs.get('userId');
      if (userId == null) {
        debugPrint("FCM token update skipped: user_id is null");
        return;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/update-fcm-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'fcm_token': token,
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("Successfully updated FCM token on server for user $userId.");
      } else {
        debugPrint("Failed to update FCM token on server: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error sending FCM token to server: $e");
    }
  }

  static Future<void> clearTokenOnLogout(dynamic userId) async {
    try {
      if (userId != null) {
        await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/api/update-fcm-token'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'user_id': userId,
                'fcm_token': '',
              }),
            )
            .timeout(const Duration(seconds: 4));
      }
    } catch (e) {
      debugPrint("Error clearing FCM token on server: $e");
    }
    if (!kIsWeb) {
      try {
        await _firebaseMessaging.setAutoInitEnabled(false);
        await _firebaseMessaging.deleteToken();
      } catch (e) {
        debugPrint("Error deleting local FCM token: $e");
      }
    }
  }
}

// Background handler must be a top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Handling a background message: ${message.messageId}");
}
