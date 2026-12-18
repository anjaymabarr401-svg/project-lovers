class AppUser {
  final String id;
  final String username; // mis. "Ola"
  final String? avatarUrl;
  final String? partnerId;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.partnerId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'avatar_url': avatarUrl,
        'partner_id': partnerId,
        'created_at': createdAt.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        username: m['username'] as String? ?? 'Anonim',
        avatarUrl: m['avatar_url'] as String?,
        partnerId: m['partner_id'] as String?,
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

enum ActivityType { idle, walking, motorbike, car }

class LocationPing {
  final String userId;
  final double lat;
  final double lng;
  final double speedKmh;
  final double accuracy;
  final int battery;
  final bool charging;
  final bool online;
  final ActivityType activity;
  final DateTime timestamp;

  LocationPing({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.speedKmh,
    required this.accuracy,
    required this.battery,
    required this.charging,
    required this.online,
    required this.activity,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'lat': lat,
        'lng': lng,
        'speed_kmh': speedKmh,
        'accuracy': accuracy,
        'battery': battery,
        'charging': charging,
        'online': online,
        'activity': activity.name,
        'ts': timestamp.toIso8601String(),
      };

  factory LocationPing.fromMap(Map<String, dynamic> m) => LocationPing(
        userId: m['user_id'] as String,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        speedKmh: (m['speed_kmh'] as num?)?.toDouble() ?? 0,
        accuracy: (m['accuracy'] as num?)?.toDouble() ?? 0,
        battery: (m['battery'] as num?)?.toInt() ?? 0,
        charging: m['charging'] as bool? ?? false,
        online: m['online'] as bool? ?? true,
        activity: ActivityType.values.firstWhere(
          (e) => e.name == m['activity'],
          orElse: () => ActivityType.idle,
        ),
        timestamp: DateTime.tryParse(m['ts']?.toString() ?? '') ??
            DateTime.now(),
      );

  static ActivityType classifySpeed(double kmh) {
    if (kmh < 1.5) return ActivityType.idle;
    if (kmh < 6) return ActivityType.walking;
    if (kmh < 90) return ActivityType.motorbike;
    return ActivityType.car;
  }
}

class SpeedWarning {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String message;
  final double speedKmh;
  final DateTime createdAt;
  final DateTime? readAt;

  SpeedWarning({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.message,
    required this.speedKmh,
    required this.createdAt,
    this.readAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'from_user_id': fromUserId,
        'to_user_id': toUserId,
        'message': message,
        'speed_kmh': speedKmh,
        'created_at': createdAt.toIso8601String(),
        'read_at': readAt?.toIso8601String(),
      };

  factory SpeedWarning.fromMap(Map<String, dynamic> m) => SpeedWarning(
        id: m['id'] as String,
        fromUserId: m['from_user_id'] as String,
        toUserId: m['to_user_id'] as String,
        message: m['message'] as String,
        speedKmh: (m['speed_kmh'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
        readAt: m['read_at'] == null
            ? null
            : DateTime.tryParse(m['read_at'].toString()),
      );
}

class CameraRequest {
  final String id;
  final String fromUserId;
  final String toUserId;
  final String status; // pending | accepted | rejected | taken
  final String? photoUrl;
  final DateTime createdAt;

  CameraRequest({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.status,
    this.photoUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'from_user_id': fromUserId,
        'to_user_id': toUserId,
        'status': status,
        'photo_url': photoUrl,
        'created_at': createdAt.toIso8601String(),
      };

  factory CameraRequest.fromMap(Map<String, dynamic> m) => CameraRequest(
        id: m['id'] as String,
        fromUserId: m['from_user_id'] as String,
        toUserId: m['to_user_id'] as String,
        status: m['status'] as String,
        photoUrl: m['photo_url'] as String?,
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class Geofence {
  final String id;
  final String ownerId;
  final String targetId;
  final String label;
  final double lat;
  final double lng;
  final double radiusM;
  final DateTime createdAt;

  Geofence({
    required this.id,
    required this.ownerId,
    required this.targetId,
    required this.label,
    required this.lat,
    required this.lng,
    required this.radiusM,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'owner_id': ownerId,
        'target_id': targetId,
        'label': label,
        'lat': lat,
        'lng': lng,
        'radius_m': radiusM,
        'created_at': createdAt.toIso8601String(),
      };

  factory Geofence.fromMap(Map<String, dynamic> m) => Geofence(
        id: m['id'] as String,
        ownerId: m['owner_id'] as String,
        targetId: m['target_id'] as String,
        label: m['label'] as String,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        radiusM: (m['radius_m'] as num).toDouble(),
        createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class SosEvent {
  final String id;
  final String userId;
  final String partnerId;
  final double lat;
  final double lng;
  final DateTime createdAt;

  SosEvent({
    required this.id,
    required this.userId,
    required this.partnerId,
    required this.lat,
    required this.lng,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'partner_id': partnerId,
        'lat': lat,
        'lng': lng,
        'created_at': createdAt.toIso8601String(),
      };
}

class PremiumState {
  final DateTime? startedAt;
  final DateTime? expiresAt;

  PremiumState({this.startedAt, this.expiresAt});

  bool get isActive {
    if (expiresAt == null) return false;
    return DateTime.now().isBefore(expiresAt!);
  }

  Duration get remaining {
    if (expiresAt == null) return Duration.zero;
    final d = expiresAt!.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }
}