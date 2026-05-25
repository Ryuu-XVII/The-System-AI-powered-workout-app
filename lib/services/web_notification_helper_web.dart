import 'dart:html' as html;

class WebNotificationHelper {
  static bool get isSupported => html.Notification.supported;

  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    final permission = await html.Notification.requestPermission();
    return permission == 'granted';
  }

  static void showNotification(String title, String body) {
    if (!isSupported) return;
    try {
      html.Notification(
        title,
        body: body,
        icon: 'favicon.png',
      );
    } catch (e) {
      print("HTML5 Notification display failed: $e");
    }
  }
}
