import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models.dart';
import '../services/supabase_service.dart';

class CameraCheckinScreen extends StatefulWidget {
  final CameraRequest request;
  const CameraCheckinScreen({super.key, required this.request});

  @override
  State<CameraCheckinScreen> createState() => _CameraCheckinScreenState();
}

class _CameraCheckinScreenState extends State<CameraCheckinScreen> {
  File? _photo;
  bool _uploading = false;
  String? _err;
  String _fromName = 'Pasangan';

  @override
  void initState() {
    super.initState();
    _loadSenderName();
  }

  Future<void> _loadSenderName() async {
    try {
      final u = await SupabaseService.getUser(widget.request.fromUserId);
      if (mounted && u != null) {
        setState(() => _fromName = u.username);
      }
    } catch (_) {}
  }

  Future<void> _capture() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      if (!mounted) return;
      setState(() => _photo = File(file.path));
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = 'Gagal buka kamera: $e');
    }
  }

  Future<void> _send() async {
    final photo = _photo;
    if (photo == null) return;
    setState(() {
      _uploading = true;
      _err = null;
    });
    try {
      final bytes = await photo.readAsBytes();
      final path = 'camera_checkin/${widget.request.id}.jpg';
      final url = await SupabaseService.uploadPhoto(
        bucket: 'camera_checkin',
        path: path,
        bytes: bytes,
      );
      await SupabaseService.updateCameraRequest(
        widget.request.id,
        status: 'taken',
        photoUrl: url,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _err = 'Gagal kirim: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Check-in untuk $_fromName')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2130),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.camera_alt, color: Color(0xFFFF5C8A)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ambil satu foto sekarang. Foto hanya dikirim kalau '
                        'kamu tekan Kirim.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _photo == null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.camera_front,
                                size: 64,
                                color: Colors.white38,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Belum ada foto',
                                style: TextStyle(color: Colors.white54),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _uploading ? null : _capture,
                                icon: const Icon(Icons.camera_alt),
                                label: const Text('Ambil Foto'),
                              ),
                            ],
                          ),
                        )
                      : Image.file(_photo!, fit: BoxFit.cover),
                ),
              ),
              if (_err != null) ...[
                const SizedBox(height: 8),
                Text(_err!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _uploading ? null : _capture,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Ulangi'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed:
                          _photo == null || _uploading ? null : _send,
                      icon: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      label: Text(_uploading ? 'Mengirim…' : 'Kirim'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
