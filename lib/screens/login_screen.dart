import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import 'pairing_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _err = 'Nama tidak boleh kosong');
      return;
    }
    if (name.length > 20) {
      setState(() => _err = 'Nama maksimal 20 karakter');
      return;
    }

    setState(() {
      _busy = true;
      _err = null;
    });

    try {
      final client = Supabase.instance.client;
      UserResponse res;
      if (client.auth.currentUser == null) {
        res = await client.auth.signInAnonymously();
      } else {
        res = UserResponse.fromJson(client.auth.currentUser!.toJson());
      }

      final uid = res.user?.id;
      if (uid == null) throw Exception('Gagal membuat sesi anonim');

      await SupabaseService.upsertUser(id: uid, username: name);
      final me = await SupabaseService.getUser(uid);
      if (!mounted) return;
      if (me == null) throw Exception('User tidak ditemukan setelah dibuat');

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => PairingScreen(me: me)),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'Gagal login: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Lovers Style',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: Color(0xFFFF5C8A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Couple tracker — dengan izin berdua.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama kamu (dipakai di teguran)',
                      hintText: 'Contoh: Ola',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    maxLength: 20,
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_err != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _err!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.favorite),
                    label: Text(_busy ? 'Memproses…' : 'Mulai'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Dengan lanjut, kamu setuju lokasi & baterai HP ini dibagikan ke pasangan yang tersambung.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}