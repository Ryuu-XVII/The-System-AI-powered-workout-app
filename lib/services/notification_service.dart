import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Conditional import that safely handles dart:html vs native VM compilation
import 'web_notification_helper_stub.dart'
    if (dart.library.html) 'web_notification_helper_web.dart';

class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  bool _webPermissionGranted = false;
  bool get webPermissionGranted => _webPermissionGranted;

  // Stream controller to broadcast in-app floating notifications
  final _inAppNotificationStream = StreamController<SystemAlert>.broadcast();
  Stream<SystemAlert> get alertsStream => _inAppNotificationStream.stream;

  // Request system notification permissions (safe for all platforms)
  Future<void> requestPermissions() async {
    try {
      final granted = await WebNotificationHelper.requestPermission();
      _webPermissionGranted = granted;
      notifyListeners();
    } catch (e) {
      print("System notification permission error: $e");
    }
  }

  // Trigger cross-platform notification (System OS + In-App floating overlay)
  void showNotification({
    required String title,
    required String body,
    bool isWarning = false,
  }) {
    // 1. Native OS/Browser notification (if supported & permission granted)
    if (_webPermissionGranted) {
      WebNotificationHelper.showNotification(title, body);
    }

    // 2. In-App Floating Overlay broadcast
    _inAppNotificationStream.add(SystemAlert(
      title: title,
      body: body,
      isWarning: isWarning,
      timestamp: DateTime.now(),
    ));
  }

  // Periodic reminder scheduler for daily training consistency
  void startDailyReminderScheduler() {
    // Triggers a reminder check every 3 hours
    Timer.periodic(const Duration(hours: 3), (timer) {
      final now = DateTime.now();
      
      // Remind at 9:00 AM and 6:00 PM (18:00)
      if (now.hour == 9 || now.hour == 18) {
        showNotification(
          title: "THE SYSTEM REMINDER",
          body: "Player Adnaan, it is time to complete your daily conditioning quest. Do not neglect your training.",
        );
      }
    });
  }

  // Dev testing helper to verify sudden side quests and alerts
  void triggerMockSideQuest() {
    showNotification(
      title: "🚨 SUDDEN QUEST DETECTED",
      body: "Player Adnaan, a rare dungeon gate has opened! Clear the special quest before it closes.",
      isWarning: true,
    );
  }

  void triggerMockReminder() {
    showNotification(
      title: "THE SYSTEM INSTRUCTION",
      body: "Player Adnaan, do not neglect your daily conditioning. A weak body invites death.",
      isWarning: false,
    );
  }
}

class SystemAlert {
  final String title;
  final String body;
  final bool isWarning;
  final DateTime timestamp;

  SystemAlert({
    required this.title,
    required this.body,
    required this.isWarning,
    required this.timestamp,
  });
}
