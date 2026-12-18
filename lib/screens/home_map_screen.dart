import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/premium_service.dart';
import '../widgets/partner_status_card.dart';
import '../widgets/speed_alert_dialog.dart';
import 'camera_checkin_screen.dart';
import 'geofence_screen.dart';
import 'premium_screen.dart';
import 'profile_screen.dart';

class HomeMapScreen extends StatefulWidget {
  final AppUser me;
  const HomeMapScreen({super.key, required this.me});

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  MaplibreMapController? _mapCtrl;
  bool _styleLoaded = false;
  Circle? _partnerCircle;
  Circle? _meCircle;

  AppUser? _partner;
  LocationPing? _lastPartnerPing;
  LocationPing? _lastMyPing;
  PremiumState _premium = PremiumState();

  StreamSubscription<LocationPing>? _locSub;
  StreamSubscription<List<SpeedWarning>>? _warnSub;
  StreamSubscription<List<CameraRequest>>? _camSub;
  StreamSubscription<List<SosEvent>>? _sosSub;
  StreamSubscription<List<Geofence>>? _geoSub;

  final Set<String> _shownWarningIds = {};
  final Set<String> _shownCameraIds = {};
  final Set<String> _shownSosIds = {};
  final Map<String, bool> _insideFence = {};
  Timer? _premiumTick;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final partnerId = widget.me.partnerId;
    if (partnerId == null) return;

    final partner = await SupabaseService.getUser(partnerId);
    final premium = await PremiumService().getState(widget.me.id);
    if (!mounted) return;
    setState(() {
      _partner = partner;
      _premium = premium;
    });

    _premiumTick = Timer.periodic(const Duration(seconds: 30), (_) async {
      final p = await PremiumService().getState(widget.me.id);
      if (mounted) setState(() => _premium = p);
    });

    // Subscribe lokasi partner
    _locSub = SupabaseService.watchLocation(partnerId).listen((ping) {
      if (!mounted) return;
      setState(() => _lastPartnerPing = ping);
      _updateCircle(ping, isPartner: true);
      _checkBatteryAlert(ping);
      _checkGeofences(ping);
    }, onError: (_) {});

    // Subscribe warning masuk
    _warnSub = SupabaseService.watchWarnings(widget.me.id).listen((list) {
      for (final w in list) {
        if (_shownWarningIds.contains(w.id) || w.readAt != null) continue;
        _shownWarningIds.add(w.id);
        if (!mounted) continue;
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (_) => SpeedAlertDialog(warning: w),
        );
        SupabaseService.markWarningRead(w.id);
      }
    });

    // Subscribe camera request
    _camSub = SupabaseService.watchCameraRequests(widget.me.id).listen((list) {
      for (final req in list) {
        if (req.status != 'pending') continue;
        if (_shownCameraIds.contains(req.id)) continue;
        _shownCameraIds.add(req.id);
        if (!mounted) continue;
        _handleCameraRequest(req);
      }
    });

    // Subscribe SOS
    _sosSub = SupabaseService.watchSos(widget.me.id).listen((list) {
      for (final s in list) {
        if (_shownSosIds.contains(s.id)) continue;
        _shownSosIds.add(s.id);
        NotificationService().showSos(
          fromUsername: _partner?.username ?? 'Pasangan',
          lat: s.lat,
          lng: s.lng,
        );
      }
    });

    // Load lokasi terakhir untuk pusat peta
    final lastPartner =
        await SupabaseService.getLastLocation(partnerId);
    final lastMe = await SupabaseService.getLastLocation(widget.me.id);
    if (mounted) {
      setState(() {
        _lastPartnerPing = lastPartner;
        _lastMyPing = lastMe;
      });
    }
  }

  Future<void> _handleCameraRequest(CameraRequest req) async {
    final from = await SupabaseService.getUser(req.fromUserId);
    final fromName = from?.username ?? 'Pasangan';
    final isPremium = await PremiumService().isPremium(req.fromUserId);

    if (!mounted) return;
    final accept = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Permintaan Live Check-in'),
        content: Text(
          '$fromName minta lihat kamera kamu.\n'
          '${isPremium ? '(Premium: kualitas HD)' : ''}\n'
          'Kamu bisa tolak. Kamera hanya menyala kalau kamu izinkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tolak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Izinkan'),
          ),
        ],
      ),
    );

    if (accept == true) {
      await SupabaseService.updateCameraRequest(req.id, status: 'accepted');
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CameraCheckinScreen(request: req),
        ),
      );
    } else {
      await SupabaseService.updateCameraRequest(req.id, status: 'rejected');
    }
  }

  void _checkBatteryAlert(LocationPing ping) {
    if (ping.battery <= AppConfig.batteryLowThreshold && !ping.charging) {
      NotificationService().showBatteryLow(
        partnerName: _partner?.username ?? 'Pasangan',
        level: ping.battery,
      );
    }
  }

  Future<void> _checkGeofences(LocationPing ping) async {
    try {
      final fences =
          await SupabaseService.listGeofences(widget.me.id);
      for (final g in fences) {
        final dist = LocationService.distanceMeters(
            ping.lat, ping.lng, g.lat, g.lng);
        final inside = dist <= g.radiusM;
        final prev = _insideFence[g.id];
        _insideFence[g.id] = inside;
        if (prev != null && prev != inside) {
          NotificationService().showGeofenceArrive(
            partnerName: _partner?.username ?? 'Pasangan',
            label: g.label,
            arrived: inside,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _updateCircle(LocationPing ping, {required bool isPartner}) async {
    if (!_styleLoaded || _mapCtrl == null) return;
    final opts = CircleOptions(
      circleColor: isPartner ? '#FF5C8A' : '#5C9CFF',
      circleRadius: isPartner ? 12 : 8,
      circleStrokeWidth: 2.0,
      circleStrokeColor: '#FFFFFF',
    );
    try {
      if (isPartner) {
        if (_partnerCircle == null) {
          _partnerCircle = await _mapCtrl!.addCircle(opts, LatLng(ping.lat, ping.lng));
        } else {
          await _mapCtrl!.updateCircle(_partnerCircle!, opts, LatLng(ping.lat, ping.lng));
        }
      } else {
        if (_meCircle == null) {
          _meCircle = await _mapCtrl!.addCircle(opts, LatLng(ping.lat, ping.lng));
        } else {
          await _mapCtrl!.updateCircle(_meCircle!, opts, LatLng(ping.lat, ping.lng));
        }
      }
    } catch (_) {}
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    if (_lastPartnerPing != null) {
      await _updateCircle(_lastPartnerPing!, isPartner: true);
      await _mapCtrl?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target:
                LatLng(_lastPartnerPing!.lat, _lastPartnerPing!.lng),
            zoom: 16.0,
            tilt: 60.0,
            bearing: 0.0,
          ),
        ),
      );
    }
    if (_lastMyPing != null) {
      await _updateCircle(_lastMyPing!, isPartner: false);
    }
  }

  Future<void> _sendSpeedWarning() async {
    final partner = _partner;
    final ping = _lastPartnerPing;
    if (partner == null || ping == null) {
      _toast('Lokasi pasangan belum masuk');
      return;
    }
    if (ping.speedKmh < AppConfig.defaultSpeedLimitKmh) {
      _toast('Kecepatan masih aman (${ping.speedKmh.toStringAsFixed(0)} km/j)');
      return;
    }

    final myName = widget.me.username.toUpperCase();
    final msg =
        'WOY KATA $myName JANGAN NGEBUT-NGEBUT BAWA NYA';

    try {
      await SupabaseService.sendSpeedWarning(
        fromId: widget.me.id,
        toId: partner.id,
        message: msg,
        speedKmh: ping.speedKmh,
      );
      if (!mounted) return;
      _toast('Teguran terkirim. HP pasangan bunyi + getar.');
    } catch (e) {
      _toast('Gagal kirim teguran: $e');
    }
  }

  Future<void> _sendCameraRequest() async {
    final partner = _partner;
    if (partner == null) return;
    final premium = await PremiumService().isPremium(widget.me.id);
    if (!premium) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      return;
    }
    try {
      await SupabaseService.createCameraRequest(
        fromId: widget.me.id,
        toId: partner.id,
      );
      NotificationService().showCameraRequest(
        fromUsername: partner.username,
      );
      if (!mounted) return;
      _toast('Permintaan check-in terkirim. Tunggu jawaban pasangan.');
    } catch (e) {
      _toast('Gagal kirim permintaan: $e');
    }
  }

  Future<void> _sendSos() async {
    final partner = _partner;
    if (partner == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kirim SOS?'),
        content: const Text(
          'Pasangan akan dapat notifikasi darurat + suara, dengan lokasi terakhir kamu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim SOS'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final ping =
          await LocationService().currentOnce(widget.me.id);
      if (ping == null) throw Exception('Lokasi tidak tersedia');
      final now = DateTime.now();
      await SupabaseService.sendSos(SosEvent(
        id: now.millisecondsSinceEpoch.toString(),
        userId: widget.me.id,
        partnerId: partner.id,
        lat: ping.lat,
        lng: ping.lng,
        createdAt: now,
      ));
      if (!mounted) return;
      _toast('SOS terkirim.');
    } catch (e) {
      _toast('Gagal kirim SOS: $e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _warnSub?.cancel();
    _camSub?.cancel();
    _sosSub?.cancel();
    _geoSub?.cancel();
    _premiumTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ping = _lastPartnerPing;
    final target = (ping != null)
        ? LatLng(ping.lat, ping.lng)
        : const LatLng(-6.2, 106.8166); // default Jakarta

    return Scaffold(
      body: Stack(
        children: [
          MaplibreMap(
            styleString: AppConfig.mapStyleUrl,
            initialCameraPosition: CameraPosition(
              target: target,
              zoom: 16.0,
              tilt: 60.0,
              bearing: 0.0,
            ),
            onMapCreated: (c) => _mapCtrl = c,
            onStyleLoadedCallback: _onStyleLoaded,
            myLocationEnabled: false,
            trackCameraPosition: true,
          ),

          // Top: partner status card
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PartnerStatusCard(
                      partner: _partner,
                      ping: ping,
                      myPing: _lastMyPing,
                      premium: _premium,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom action bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _actionBtn(
                      icon: Icons.campaign,
                      label: 'Tegur Ngebut',
                      color: Colors.orange,
                      onTap: _sendSpeedWarning,
                    ),
                    _actionBtn(
                      icon: Icons.photo_camera_front,
                      label: 'Check-in',
                      color: const Color(0xFFFF5C8A),
                      onTap: _sendCameraRequest,
                    ),
                    _actionBtn(
                      icon: Icons.fence,
                      label: 'Geofence',
                      color: Colors.cyan,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GeofenceScreen(
                              me: widget.me,
                              partner: _partner,
                            ),
                          ),
                        );
                      },
                    ),
                    _actionBtn(
                      icon: Icons.sos,
                      label: 'SOS',
                      color: Colors.redAccent,
                      onTap: _sendSos,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Top-right menu
          Positioned(
            top: 80,
            right: 12,
            child: SafeArea(
              child: Row(
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.person),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(me: widget.me),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xCC15161B),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}