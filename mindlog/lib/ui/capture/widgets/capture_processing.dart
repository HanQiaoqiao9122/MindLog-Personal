import 'package:flutter/material.dart';

class CaptureProcessing extends StatefulWidget {
  final Future<void> Function() onStart;
  const CaptureProcessing({super.key, required this.onStart});

  @override
  State<CaptureProcessing> createState() => _CaptureProcessingState();
}

class _CaptureProcessingState extends State<CaptureProcessing> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
       try {
    await widget.onStart();
  } catch (e, st) {
    debugPrint('CaptureProcessing onStart failed: $e\n$st');
  }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 120, 24, 24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFF155DFC),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF155DFC).withOpacity(0.25),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 44),
          ),
          const SizedBox(height: 26),
          const Text(
            'Analyzing tone…',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Polishing your thoughts while keeping your unique voice.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 26),
          const LinearProgressIndicator(minHeight: 4),
        ],
      ),
    );
  }
}