import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/premium_service.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  PremiumState _state = PremiumState();
  bool _loading = true;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _load() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;
      final s = await PremiumService().getState(uid);
      if (!mounted) return;
      setState(() {
        _state = s;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    if (h > 0) return '${h}j ${two(m)}m ${two(s)}d';
    return '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final active = _state.isActive;
    final remaining = _state.remaining;

    return Scaffold(
      appBar: AppBar(title: const Text('Lovers Style VIP')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: active
                              ? [
                                  const Color(0xFFFFC857),
                                  const Color(0xFFFF5C8A),
                                ]
                              : [
                                  const Color(0xFF2A2D3A),
                                  const Color(0xFF1F2130),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            active
                                ? Icons.workspace_premium
                                : Icons.lock_outline,
                            size: 56,
                            color: active ? Colors.black : Colors.white70,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            active ? 'VIP AKTIF' : 'VIP TIDAK AKTIF',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: active ? Colors.black : Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (active)
                            Text(
                              'Sisa ${_fmt(remaining)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            )
                          else
                            const Text(
                              'Trial 1 jam sudah dipakai atau kadaluarsa.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70),
                            ),
                          const SizedBox(height: 12),
                          if (_state.startedAt != null)
                            Text(
                              'Mulai ${_state.startedAt!.toLocal().toString().split('.').first}',
                              style: TextStyle(
                                fontSize: 12,
                                color: active
                                    ? Colors.black87
                                    : Colors.white54,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Yang kamu dapat sebagai VIP:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _feature(
                      Icons.camera_alt,
                      'Live Check-in kamera',
                      'Minta lihat kamera pasangan (dengan persetujuan '
                          'mereka). Durasi panjang + kualitas HD.',
                    ),
                    _feature(
                      Icons.hd,
                      'Kualitas foto HD',
                      'Check-in yang dikirim pasangan jadi HD, bukan versi '
                          'kompresi rendah.',
                    ),
                    _feature(
                      Icons.history,
                      'Riwayat Check-in lengkap',
                      'Semua foto check-in tersimpan rapi dan bisa dilihat '
                          'ulang di aplikasi.',
                    ),
                    _feature(
                      Icons.notifications_active,
                      'Notifikasi prioritas',
                      'Peringatan ngebut dan SOS muncul lebih cepat di layar '
                          'kunci.',
                    ),
                    const SizedBox(height: 24),
                    if (!active)
                      FilledButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Pembelian VIP akan hadir di update berikutnya.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.shopping_bag),
                        label: const Text('Perpanjang VIP'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC857),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'Trial VIP 1 jam diberikan otomatis sekali saat kamu '
                      'pertama kali pairing dengan pasangan. Fitur dasar '
                      '(peta, baterai, kecepatan, teguran ngebut, SOS, '
                      'geofence) tetap jalan gratis selamanya.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _feature(IconData icon, String title, String desc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFFFC857)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(desc, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}