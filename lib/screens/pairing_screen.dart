import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/premium_service.dart';
import 'home_map_screen.dart';

class PairingScreen extends StatefulWidget {
  final AppUser me;
  const PairingScreen({super.key, required this.me});

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  final _codeCtrl = TextEditingController();
  String? _myCode;
  String? _err;
  bool _busy = false;
  bool _generating = false;

  static String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _err = null;
    });
    try {
      final code = _genCode();
      await SupabaseService.createPairingCode(code, widget.me.id);
      if (!mounted) return;
      setState(() {
        _myCode = code;
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _err = 'Gagal membuat kode: $e';
      });
    }
  }

  Future<void> _join() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _err = 'Kode harus 6 karakter');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final partnerId =
          await SupabaseService.consumePairingCode(code, widget.me.id);
      if (partnerId == null) {
        setState(() {
          _busy = false;
          _err = 'Kode salah atau kadaluarsa';
        });
        return;
      }

      // Grant trial premium sekali untuk kedua user
      await PremiumService().grantTrialIfAbsent(widget.me.id);
      await PremiumService().grantTrialIfAbsent(partnerId);

      final refreshed = await SupabaseService.getUser(widget.me.id);
      if (!mounted) return;
      if (refreshed == null) throw Exception('User hilang');

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeMapScreen(me: refreshed)),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal pairing: $e';
      });
    }
  }

  Future<void> _pollPartner() async {
    try {
      final me = await SupabaseService.getUser(widget.me.id);
      if (me?.partnerId != null) {
        await PremiumService().grantTrialIfAbsent(widget.me.id);
        await PremiumService().grantTrialIfAbsent(me!.partnerId!);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => HomeMapScreen(me: me)),
          (_) => false,
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pairing Pasangan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Sambungkan dengan pasangan',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Satu orang buat kode, satu orang masukin kode. Cukup sekali.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 24),

              // Bagian A: bikin kode
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'A. Buat kode untuk pasangan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      if (_myCode != null)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F2130),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _myCode!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 8,
                              color: Color(0xFFFF5C8A),
                            ),
                          ),
                        )
                      else
                        FilledButton.tonal(
                          onPressed: _generating ? null : _generate,
                          child: Text(
                            _generating ? 'Membuat…' : 'Buat Kode',
                          ),
                        ),
                      if (_myCode != null) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _pollPartner,
                          child: const Text(
                            'Pasangan sudah masukin kode? Tap untuk cek',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              const Center(child: Text('— ATAU —')),
              const SizedBox(height: 16),

              // Bagian B: masukin kode
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'B. Masukin kode dari pasangan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        style: const TextStyle(
                          fontSize: 22,
                          letterSpacing: 6,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'ABCDEF',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy ? null : _join,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.link),
                        label: Text(_busy ? 'Menyambung…' : 'Sambungkan'),
                      ),
                    ],
                  ),
                ),
              ),

              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}