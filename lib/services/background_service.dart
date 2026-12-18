import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String kBgChannel = 'lovers_bg';
const int kBgNotifId = 888;

Future<void> startBackgroundService() async {
  final service = FlutterBackgroundService();
  final running = await service.isRunning();
  if (running) return;

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: _onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: kBgChannel,
      initialNotificationTitle: 'Lovers Style',
      initialNotificationContent: 'Lokasi sedang dibagikan ke pasangan',
      foregroundServiceNotificationId: kBgNotifId,
      foregroundServiceTypes: [AndroidForegroundType.location],
    ),
    iosConfiguration: IosConfiguration(autoStart: false),
  );

  await service.startService();
}

@pragma('vm:entry-point')
Future<void> _onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final uid = prefs.getString('uid');
  final url = prefs.getString('sb_url');
  final key = prefs.getString('sb_key');
  if (uid == null || url == null || key == null) return;

  await Supabase.initialize(url: url, anonKey: key);
  final client = Supabase.instance.client;

  final localNotif = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await localNotif.initialize(
    const InitializationSettings(android: androidInit),
  );

  Future<void> pushLocal(String title, String body, {bool alarm = false}) async {
    final details = AndroidNotificationDetails(
      alarm ? 'speed_channel' : 'lovers_bg_events',
      alarm ? 'Peringatan Ngebut' : 'Aktivitas Pasangan',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: alarm,
      category: alarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.message,
    );
    await localNotif.show(
      DateTime.now().millisecondsSinceEpoch % 1000000,
      title,
      body,
      NotificationDetails(android: details),
    );
  }

  // Channel subscription via Supabase Realtime
  final channel = client.channel('lovers_$uid');

  channel
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'speed_warnings',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'to_user_id',
          value: uid,
        ),
        callback: (payload) async {
          final msg = payload.newRecord['message']?.toString() ?? '';
          if (msg.isNotEmpty) {
            await pushLocal('Peringatan Ngebut', msg, alarm: true);
          }
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'camera_requests',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'to_user_id',
          value: uid,
        ),
        callback: (payload) async {
          await pushLocal(
            'Permintaan Live Check-in',
            'Pasangan minta lihat kamera kamu. Buka aplikasi untuk menjawab.',
            alarm: true,
          );
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'sos_events',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'partner_id',
          value: uid,
        ),
        callback: (payload) async {
          await pushLocal(
            'SOS DARURAT',
            'Pasangan mengirim sinyal darurat. Segera buka aplikasi.',
            alarm: true,
          );
        },
      )
      .subscribe();

  service.on('stopService').listen((_) async {
    await channel.unsubscribe();
    await service.stopSelf();
  });
}
