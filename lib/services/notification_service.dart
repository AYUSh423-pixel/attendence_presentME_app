import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'presentme_alerts';
  static const String _channelName = 'Attendance Alerts';

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  Future<void> showMissingProofAlert(String subjectName) async {
    if (kIsWeb) return;
    await init();
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Alerts when no campus proof is found after class',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      id: subjectName.hashCode & 0x7FFFFFFF,
      title: 'PresentMe Alert',
      body: 'No proof for $subjectName. You may be marked absent.',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }
}
