import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import 'login_screen.dart';
import 'premium_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppUser me;
  const ProfileScreen({super.key, required this.me});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  String? _avatarUrl;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.me.username);
    _avatarUrl = widget.me.avatarUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await SupabaseService.updateUsername(widget.me.id, name);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama diperbarui')),
      );
    } catch (e) {
      setState(() {
        _busy = false;
        _err = 'Gagal simpan nama: $e';
      });
    }
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final bytes = await File(file.path).readAsBytes();
      final path = 'avatars/${widget.me.id}.jpg';
      final url = await SupabaseService.uploadPhoto(
        bucket: 'avatars',
        path: path,
        bytes: bytes,
      );
      await SupabaseService.updateAvatar(widget.me.id, url);
      if (!mounted) return;
      setState(() {
        _avatarUrl = url;
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _err = 'Gagal upload avatar: $e';
      });
    }
  }

  Future<void> _unpair() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Putuskan pairing?'),
        content: const Text(
          'Kamu dan pasangan tidak akan bisa saling lihat lokasi lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await SupabaseService.unpair(widget.me.id);
    await LocationService().stop();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _logout() async {
    await SupabaseService.unpair(widget.me.id);
    await LocationService().stop();
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 56,
                      backgroundColor: const Color(0xFF1F2130),
                      backgroundImage: _avatarUrl != null
                          ? NetworkImage(_avatarUrl!)
                          : null,
                      child: _avatarUrl == null
                          ? const Icon(Icons.person, size: 56)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: IconButton.filled(
                        icon: const Icon(Icons.edit),
                        onPressed: _busy ? null : _pickAvatar,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              TextField(
                controller: _nameCtrl,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: 'Nama tampilan',
                  helperText:
                      'Dipakai di teguran, misal: Ola → "WOY KATA OLA ..."',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _saveName,
                child: Text(_busy ? 'Menyimpan…' : 'Simpan Nama'),
              ),

              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],

              const SizedBox(height: 24),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.workspace_premium),
                title: const Text('Status Premium'),
                subtitle: const Text(
                  'Kamera HD & durasi panjang. Cek di sini.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PremiumScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.link_off,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  'Putuskan Pairing',
                  style: TextStyle(color: Colors.redAccent),
                ),
                subtitle: const Text(
                  'Hentikan share lokasi & kamera berdua',
                ),
                onTap: _unpair,
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: _logout,
              ),
              const SizedBox(height: 24),
              const Text(
                'Lovers Style menghormati privasi berdua. Kamera hanya menyala '
                'kalau pemilik HP menyetujui. Lokasi dibagikan selama pairing aktif.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}