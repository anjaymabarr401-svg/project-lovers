import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'tts_service.dart';

class NotificationService {
  static final NotificationService _inst = NotificationService._();
  factory NotificationService() => _inst;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _inited = false;

  Future<void> init() async {
    if (_inited) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);
    _inited = true;
  }

  Future<void> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    Importance importance = Importance.max,
    Priority priority = Priority.high,
    bool fullScreen = false,
  }) async {
    await init();
    final details = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: importance,
      priority: priority,
      fullScreenIntent: fullScreen,
      category: fullScreen
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.message,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
    );
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: details),
    );
  }

  Future<void> showSpeedingAlert({
    required String fromUsername,
    required String message,
    bool speak = true,
  }) async {
    await _show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: 'Peringatan Ngebut',
      body: message,
      channelId: 'speed_channel',
      channelName: 'Peringatan Ngebut',
      fullScreen: true,
    );
    if (speak) {
      await TtsService().speak(message);
    }
  }

  Future<void> showCameraRequest({
    required String fromUsername,
  }) async {
    await _show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: 'Permintaan Live Check-in',
      body: '$fromUsername minta lihat kamera kamu. Buka aplikasi untuk jawab.',
      channelId: 'camera_channel',
      channelName: 'Live Check-in',
      fullScreen: true,
    );
  }

  Future<void> showBatteryLow({
    required String partnerName,
    required int level,
  }) async {
    await _show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: 'Baterai $partnerName Lemah',
      body: 'Baterai $partnerName tinggal $level%.',
      channelId: 'battery_channel',
      channelName: 'Baterai Lemah',
      importance: Importance.high,
      priority: Priority.high,
    );
  }

  Future<void> showGeofenceArrive({
    required String partnerName,
    required String label,
    required bool arrived,
  }) async {
    await _show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: 'Lokasi $partnerName',
      body: arrived
          ? '$partnerName sampai di $label'
          : '$partnerName keluar dari $label',
      channelId: 'geofence_channel',
      channelName: 'Geofence',
    );
  }

  Future<void> showSos({
    required String fromUsername,
    required double lat,
    required double lng,
  }) async {
    await _show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: 'SOS dari $fromUsername',
      body:
          '$fromUsername mengirim sinyal darurat di $lat, $lng. Segera hubungi.',
      channelId: 'sos_channel',
      channelName: 'SOS',
      fullScreen: true,
    );
    await TtsService().speak('S O S dari $fromUsername');
  }
}