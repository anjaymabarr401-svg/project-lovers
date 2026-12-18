import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/location_service.dart';
import '../screens/camera_history_sheet.dart';

class PartnerStatusCard extends StatefulWidget {
  final AppUser? partner;
  final LocationPing? ping;
  final LocationPing? myPing;
  final PremiumState premium;

  const PartnerStatusCard({
    super.key,
    required this.partner,
    required this.ping,
    required this.myPing,
    required this.premium,
  });

  @override
  State<PartnerStatusCard> createState() => _PartnerStatusCardState();
}

class _PartnerStatusCardState extends State<PartnerStatusCard> {
  StreamSubscription<List<Map<String, dynamic>>>? _photoSub;
  final Set<String> _shownPhotos = {};
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();
  bool _notifReady = false;
  int _unreadPhotos = 0;

  @override
  void initState() {
    super.initState();
    _listenOutgoingPhotos();
  }

  Future<void> _ensureNotif() async {
    if (_notifReady) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotif
        .initialize(const InitializationSettings(android: android));
    _notifReady = true;
  }

  Future<void> _listenOutgoingPhotos() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    _photoSub = Supabase.instance.client
        .from('camera_requests')
        .stream(primaryKey: ['id'])
        .eq('from_user_id', uid)
        .listen((rows) async {
      for (final row in rows) {
        final req = CameraRequest.fromMap(row);
        if (req.status == 'taken' &&
            req.photoUrl != null &&
            !_shownPhotos.contains(req.id)) {
          _shownPhotos.add(req.id);
          if (mounted) {
            setState(() => _unreadPhotos++);
          }
          await _firePhotoNotif();
        }
      }
    });
  }

  Future<void> _firePhotoNotif() async {
    await _ensureNotif();
    const details = AndroidNotificationDetails(
      'camera_photo_channel',
      'Foto Check-in',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _localNotif.show(
      DateTime.now().millisecondsSinceEpoch % 1000000,
      'Foto Check-in Baru',
      '${widget.partner?.username ?? "Pasangan"} mengirim foto check-in.',
      const NotificationDetails(android: details),
    );
  }

  @override
  void dispose() {
    _photoSub?.cancel();
    super.dispose();
  }

  String _activityLabel(ActivityType a) {
    switch (a) {
      case ActivityType.idle:
        return 'Diam';
      case ActivityType.walking:
        return 'Jalan kaki';
      case ActivityType.motorbike:
        return 'Motor';
      case ActivityType.car:
        return 'Mobil';
    }
  }

  IconData _activityIcon(ActivityType a) {
    switch (a) {
      case ActivityType.idle:
        return Icons.pause_circle_outline;
      case ActivityType.walking:
        return Icons.directions_walk;
      case ActivityType.motorbike:
        return Icons.two_wheeler;
      case ActivityType.car:
        return Icons.directions_car;
    }
  }

  String _fmtDuration(Duration d) {
    if (d.inHours > 0) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return '${h}j ${m.toString().padLeft(2, '0')}m';
    }
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _fmtDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  String _fmtAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 30) return 'baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
    if (d.inHours < 24) return '${d.inHours} jam lalu';
    return '${d.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final partner = widget.partner;
    final ping = widget.ping;
    final myPing = widget.myPing;

    double? distance;
    Duration? eta;
    if (ping != null && myPing != null) {
      distance = LocationService.distanceMeters(
        myPing.lat,
        myPing.lng,
        ping.lat,
        ping.lng,
      );
      eta = LocationService.etaDuration(distance, ping.speedKmh);
    }

    return Material(
      color: const Color(0xDD15161B),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFF1F2130),
                      backgroundImage: partner?.avatarUrl != null
                          ? NetworkImage(partner!.avatarUrl!)
                          : null,
                      child: partner?.avatarUrl == null
                          ? const Icon(Icons.person, size: 26)
                          : null,
                    ),
                    if (ping != null)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ping.online
                                ? const Color(0xFF3DDC84)
                                : Colors.grey,
                            border: Border.all(
                              color: const Color(0xFF15161B),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partner?.username ?? 'Pasangan',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (ping != null)
                        Row(
                          children: [
                            Icon(
                              _activityIcon(ping.activity),
                              size: 16,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_activityLabel(ping.activity)} · ${ping.speedKmh.toStringAsFixed(0)} km/j',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (ping != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ping.charging
                                ? Icons.battery_charging_full
                                : Icons.battery_full,
                            size: 16,
                            color: ping.battery <= 15 && !ping.charging
                                ? Colors.redAccent
                                : Colors.white70,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${ping.battery}%',
                            style: TextStyle(
                              fontSize: 13,
                              color: ping.battery <= 15 && !ping.charging
                                  ? Colors.redAccent
                                  : Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    if (widget.premium.isActive)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFC857),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'VIP ${_fmtDuration(widget.premium.remaining)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            if (ping != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (distance != null)
                    _chip(
                      icon: Icons.near_me,
                      label: _fmtDistance(distance),
                    ),
                  if (eta != null)
                    _chip(
                      icon: Icons.timer,
                      label: 'ETA ${eta.inMinutes} mnt',
                    ),
                  _chip(
                    icon: Icons.update,
                    label: _fmtAgo(ping.timestamp),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.history, size: 18),
                      label: Text(
                        _unreadPhotos > 0
                            ? 'Riwayat Check-in ($_unreadPhotos)'
                            : 'Riwayat Check-in',
                      ),
                      onPressed: () async {
                        setState(() => _unreadPhotos = 0);
                        await showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: const Color(0xFF15161B),
                          builder: (_) => CameraHistorySheet(
                            myId: Supabase.instance.client.auth.currentUser
                                    ?.id ??
                                '',
                            partnerName: partner?.username ?? 'Pasangan',
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2130),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
