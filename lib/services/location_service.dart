import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';
import '../config.dart';
import '../models.dart';
import 'supabase_service.dart';

class LocationService {
  static final LocationService _inst = LocationService._();
  factory LocationService() => _inst;
  LocationService._();

  StreamSubscription<Position>? _sub;
  final Battery _battery = Battery();
  bool _batteryCharging = false;
  StreamSubscription<BatteryState>? _batterySub;

  Future<bool> ensurePermissions() async {
    final locEnabled = await Geolocator.isLocationServiceEnabled();
    if (!locEnabled) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) return false;
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<void> startTracking(String userId) async {
    await _batterySub?.cancel();
    _batterySub = _battery.onBatteryStateChanged.listen((state) {
      _batteryCharging = state == BatteryState.charging ||
          state == BatteryState.full;
    });

    await _sub?.cancel();
    final settings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );
    _sub = Geolocator.getPositionStream(locationSettings: settings)
        .listen((pos) async {
      final kmh = (pos.speed <= 0 ? 0.0 : pos.speed * 3.6);
      final battery = await _battery.batteryLevel;
      final ping = LocationPing(
        userId: userId,
        lat: pos.latitude,
        lng: pos.longitude,
        speedKmh: kmh,
        accuracy: pos.accuracy,
        battery: battery,
        charging: _batteryCharging,
        online: true,
        activity: LocationPing.classifySpeed(kmh),
        timestamp: DateTime.now(),
      );
      try {
        await SupabaseService.pushLocation(ping);
      } catch (_) {}
    });
  }

  Future<LocationPing?> currentOnce(String userId) async {
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    final kmh = (pos.speed <= 0 ? 0.0 : pos.speed * 3.6);
    final battery = await _battery.batteryLevel;
    return LocationPing(
      userId: userId,
      lat: pos.latitude,
      lng: pos.longitude,
      speedKmh: kmh,
      accuracy: pos.accuracy,
      battery: battery,
      charging: _batteryCharging,
      online: true,
      activity: LocationPing.classifySpeed(kmh),
      timestamp: DateTime.now(),
    );
  }

  Future<void> stop() async {
    await _sub?.cancel();
    await _batterySub?.cancel();
    _sub = null;
    _batterySub = null;
  }

  static double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  static Duration etaDuration(double distanceMeters, double speedKmh) {
    final kmh = speedKmh < 5 ? 5 : speedKmh;
    final hours = (distanceMeters / 1000) / kmh;
    return Duration(seconds: (hours * 3600).round());
  }

  int get defaultSpeedLimit => AppConfig.defaultSpeedLimitKmh.toInt();
}