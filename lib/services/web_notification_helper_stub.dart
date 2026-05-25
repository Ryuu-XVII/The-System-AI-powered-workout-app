class WebNotificationHelper {
  static bool get isSupported => false;
  static Future<bool> requestPermission() async => false;
  static void showNotification(String title, String body) {}
}
