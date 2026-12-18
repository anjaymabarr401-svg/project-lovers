import 'package:flutter/material.dart';
import '../models.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';

class GeofenceScreen extends StatefulWidget {
  final AppUser me;
  final AppUser? partner;
  const GeofenceScreen({super.key, required this.me, this.partner});

  @override
  State<GeofenceScreen> createState() => _GeofenceScreenState();
}

class _GeofenceScreenState extends State<GeofenceScreen> {
  List<Geofence> _fences = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final list = await SupabaseService.listGeofences(widget.me.id);
      if (!mounted) return;
      setState(() {
        _fences = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = 'Gagal muat: $e';
      });
    }
  }

  Future<void> _addFence() async {
    final partnerId = widget.partner?.id;
    if (partnerId == null) {
      _toast('Pasangan belum tersambung');
      return;
    }

    final labelCtrl = TextEditingController();
    double radius = 150;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tambah Geofence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Lokasi sekarang kamu dipakai sebagai titik pusat.',
                style: TextStyle(fontSize: 12, color: Colors.white60),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama tempat',
                  hintText: 'Rumah / Kampus / Kos',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Radius'),
                  Expanded(
                    child: Slider(
                      min: 50,
                      max: 1000,
                      divisions: 19,
                      value: radius,
                      label: '${radius.round()} m',
                      onChanged: (v) => setLocal(() => radius = v),
                    ),
                  ),
                  Text('${radius.round()} m'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final label = labelCtrl.text.trim();
    if (label.isEmpty) {
      _toast('Nama tempat tidak boleh kosong');
      return;
    }

    try {
      final ping = await LocationService().currentOnce(widget.me.id);
      if (ping == null) throw Exception('Lokasi tidak tersedia');
      final g = Geofence(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        ownerId: widget.me.id,
        targetId: partnerId,
        label: label,
        lat: ping.lat,
        lng: ping.lng,
        radiusM: radius,
        createdAt: DateTime.now(),
      );
      await SupabaseService.addGeofence(g);
      await _load();
    } catch (e) {
      _toast('Gagal simpan: $e');
    }
  }

  Future<void> _delete(Geofence g) async {
    try {
      await SupabaseService.deleteGeofence(g.id);
      await _load();
    } catch (e) {
      _toast('Gagal hapus: $e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geofence')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addFence,
        icon: const Icon(Icons.add_location_alt),
        label: const Text('Tambah'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _err != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_err!, textAlign: TextAlign.center),
                    ),
                  )
                : _fences.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Belum ada geofence.\n'
                            'Tambah titik untuk dapat notif kalau pasangan '
                            'sampai / keluar area.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _fences.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final g = _fences[i];
                          return Card(
                            child: ListTile(
                              leading: const Icon(
                                Icons.location_on,
                                color: Colors.cyan,
                              ),
                              title: Text(g.label),
                              subtitle: Text(
                                'Radius ${g.radiusM.round()} m\n'
                                '${g.lat.toStringAsFixed(5)}, ${g.lng.toStringAsFixed(5)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () => _delete(g),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}