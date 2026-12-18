import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models.dart';
import '../services/tts_service.dart';

class SpeedAlertDialog extends StatefulWidget {
  final SpeedWarning warning;
  const SpeedAlertDialog({super.key, required this.warning});

  @override
  State<SpeedAlertDialog> createState() => _SpeedAlertDialogState();
}

class _SpeedAlertDialogState extends State<SpeedAlertDialog> {
  Timer? _autoDismiss;
  bool _vibrating = true;

  @override
  void initState() {
    super.initState();
    _fireAlert();
    _autoDismiss = Timer(const Duration(seconds: 8), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  Future<void> _fireAlert() async {
    try {
      await TtsService().speak(widget.warning.message);
    } catch (_) {}
    for (int i = 0; i < 8 && _vibrating; i++) {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 280));
    }
  }

  @override
  void dispose() {
    _vibrating = false;
    _autoDismiss?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: const Color(0xFF1A0000),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 120,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 24),
              const Text(
                'PERINGATAN NGEBUT',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: Colors.redAccent,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                widget.warning.speedKmh > 0
                    ? '${widget.warning.speedKmh.toStringAsFixed(0)} km/j'
                    : '',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF330000),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  widget.warning.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                ),
                onPressed: () {
                  _vibrating = false;
                  Navigator.of(context).maybePop();
                },
                icon: const Icon(Icons.check),
                label: const Text(
                  'Oke, Pelan-pelan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}