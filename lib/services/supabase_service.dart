import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> upsertUser({
    required String id,
    required String username,
    String? avatarUrl,
  }) async {
    await client.from('users').upsert({
      'id': id,
      'username': username,
      'avatar_url': avatarUrl,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'id');
  }

  static Future<AppUser?> getUser(String id) async {
    final data =
        await client.from('users').select().eq('id', id).maybeSingle();
    if (data == null) return null;
    return AppUser.fromMap(data);
  }

  static Future<void> updateAvatar(String id, String url) async {
    await client.from('users').update({'avatar_url': url}).eq('id', id);
  }

  static Future<void> updateUsername(String id, String username) async {
    await client.from('users').update({'username': username}).eq('id', id);
  }

  static Future<void> createPairingCode(String code, String ownerId) async {
    await client.from('pairing_codes').upsert({
      'code': code,
      'owner_id': ownerId,
      'expires_at':
          DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
    });
  }

  static Future<String?> consumePairingCode(String code, String joinerId) async {
    final data = await client
        .from('pairing_codes')
        .select()
        .eq('code', code)
        .maybeSingle();
    if (data == null) return null;

    final ownerId = data['owner_id'] as String;
    if (ownerId == joinerId) return null;
    final expires = DateTime.tryParse(data['expires_at']?.toString() ?? '');
    if (expires == null || DateTime.now().isAfter(expires)) return null;

    await client.from('users').update({'partner_id': joinerId}).eq('id', ownerId);
    await client.from('users').update({'partner_id': ownerId}).eq('id', joinerId);
    await client.from('pairing_codes').delete().eq('code', code);
    return ownerId;
  }

  static Future<void> unpair(String userId) async {
    final me = await getUser(userId);
    final partnerId = me?.partnerId;
    await client.from('users').update({'partner_id': null}).eq('id', userId);
    if (partnerId != null) {
      await client
          .from('users')
          .update({'partner_id': null})
          .eq('id', partnerId);
    }
  }

  // Location
  static Future<void> pushLocation(LocationPing ping) async {
    await client.from('location_pings').upsert(
          ping.toMap()..['id'] = ping.userId,
          onConflict: 'id',
        );
  }

  static Stream<LocationPing> watchLocation(String userId) {
    return client
        .from('location_pings')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .map((rows) {
          if (rows.isEmpty) {
            throw StateError('no ping yet');
          }
          return LocationPing.fromMap(rows.first);
        });
  }

  static Future<LocationPing?> getLastLocation(String userId) async {
    final data = await client
        .from('location_pings')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return LocationPing.fromMap(data);
  }

  // Speed warning
  static Future<void> sendSpeedWarning({
    required String fromId,
    required String toId,
    required String message,
    required double speedKmh,
  }) async {
    await client.from('speed_warnings').insert({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'from_user_id': fromId,
      'to_user_id': toId,
      'message': message,
      'speed_kmh': speedKmh,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Stream<List<SpeedWarning>> watchWarnings(String toUserId) {
    return client
        .from('speed_warnings')
        .stream(primaryKey: ['id'])
        .eq('to_user_id', toUserId)
        .map((rows) => rows.map(SpeedWarning.fromMap).toList());
  }

  static Future<void> markWarningRead(String id) async {
    await client
        .from('speed_warnings')
        .update({'read_at': DateTime.now().toIso8601String()}).eq('id', id);
  }

  // Camera request
  static Future<String> createCameraRequest({
    required String fromId,
    required String toId,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await client.from('camera_requests').insert({
      'id': id,
      'from_user_id': fromId,
      'to_user_id': toId,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
    return id;
  }

  static Stream<List<CameraRequest>> watchCameraRequests(String toUserId) {
    return client
        .from('camera_requests')
        .stream(primaryKey: ['id'])
        .eq('to_user_id', toUserId)
        .map((rows) => rows.map(CameraRequest.fromMap).toList());
  }

  static Future<void> updateCameraRequest(
    String id, {
    required String status,
    String? photoUrl,
  }) async {
    await client.from('camera_requests').update({
      'status': status,
      if (photoUrl != null) 'photo_url': photoUrl,
    }).eq('id', id);
  }

  // Storage
  static Future<String> uploadPhoto({
    required String bucket,
    required String path,
    required List<int> bytes,
  }) async {
    await client.storage.from(bucket).uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(upsert: true),
        );
    return client.storage.from(bucket).getPublicUrl(path);
  }

  // Geofence
  static Future<void> addGeofence(Geofence g) async {
    await client.from('geofences').insert(g.toMap());
  }

  static Future<List<Geofence>> listGeofences(String ownerId) async {
    final rows = await client
        .from('geofences')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at');
    return rows.map((e) => Geofence.fromMap(e)).toList();
  }

  static Future<void> deleteGeofence(String id) async {
    await client.from('geofences').delete().eq('id', id);
  }

  // SOS
  static Future<void> sendSos(SosEvent e) async {
    await client.from('sos_events').insert(e.toMap());
  }

  static Stream<List<SosEvent>> watchSos(String partnerId) {
    return client
        .from('sos_events')
        .stream(primaryKey: ['id'])
        .eq('partner_id', partnerId)
        .map((rows) => rows.map((m) => SosEvent(
              id: m['id'] as String,
              userId: m['user_id'] as String,
              partnerId: m['partner_id'] as String,
              lat: (m['lat'] as num).toDouble(),
              lng: (m['lng'] as num).toDouble(),
              createdAt:
                  DateTime.tryParse(m['created_at']?.toString() ?? '') ??
                      DateTime.now(),
            )).toList());
  }
}
