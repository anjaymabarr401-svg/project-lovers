import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'models.dart';
import 'services/supabase_service.dart';
import 'services/notification_service.dart';
import 'services/location_service.dart';
import 'services/background_service.dart';
import 'screens/login_screen.dart';
import 'screens/pairing_screen.dart';
import 'screens/home_map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  await NotificationService().init();
  await NotificationService().requestPermission();
  await LocationService().ensurePermissions();

  final session = Supabase.instance.client.auth.currentSession;
  final app = LoversStyleApp(loggedIn: session != null);
  runApp(app);
}

class LoversStyleApp extends StatelessWidget {
  final bool loggedIn;
  const LoversStyleApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lovers Style',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFFF5C8A),
        scaffoldBackgroundColor: const Color(0xFF0E0F13),
        fontFamily: 'Roboto',
      ),
      home: loggedIn ? const _BootRouter() : const LoginScreen(),
    );
  }
}

class _BootRouter extends StatefulWidget {
  const _BootRouter();

  @override
  State<_BootRouter> createState() => _BootRouterState();
}

class _BootRouterState extends State<_BootRouter> {
  AppUser? _me;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) {
        setState(() {
          _loading = false;
          _error = 'Sesi berakhir. Silakan login ulang.';
        });
        return;
      }
      final me = await SupabaseService.getUser(uid);
      if (!mounted) return;
      setState(() {
        _me = me;
        _loading = false;
      });

      if (me != null && me.partnerId != null) {
        await _startBackground(uid);
        await LocationService().startTracking(uid);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat profil: $e';
      });
    }
  }

  Future<void> _startBackground(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('uid', uid);
    await prefs.setString('sb_url', AppConfig.supabaseUrl);
    await prefs.setString('sb_key', AppConfig.supabaseAnonKey);
    await startBackgroundService();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                      (_) => false,
                    );
                  },
                  child: const Text('Login Ulang'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_me == null) {
      return const LoginScreen();
    }

    if (_me!.partnerId == null) {
      return PairingScreen(me: _me!);
    }

    return HomeMapScreen(me: _me!);
  }
}