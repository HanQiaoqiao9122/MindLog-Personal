import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/capture_view_model.dart';
import 'capture_reflection.dart';
import 'capture_mood.dart';
import 'capture_processing.dart';
import 'capture_result.dart';
import '../../../data/repositories/diary_repository.dart';

class CapturePage extends StatelessWidget {
  final VoidCallback onSaved;
  final VoidCallback onCancel;

  const CapturePage({
    super.key,
    required this.onSaved,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => CaptureViewModel(
        repository: context.read<IDiaryRepository>(),
      ),
      child: Consumer<CaptureViewModel>(
        builder: (context, vm, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;

            final msg = vm.consumeUiMessage();
            if (msg != null && msg.isNotEmpty) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text(msg)),
                );
            }

            final shouldExit = vm.consumeShouldExitToTimeline();
            if (shouldExit) {
              onSaved();
            }
          });

          return Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    top: 60,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _buildStep(vm, onSaved),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    top: 10,
                    child: _BackButton(
                      onTap: () {
                        if (vm.step == CaptureStep.reflection) {
                          onCancel();
                        } else {
                          vm.back();
                        }
                      },
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: 12,
                    child: _StepChip(step: vm.step),
                  ),
                  if (vm.step == CaptureStep.reflection && vm.isListening)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Center(
                          child: _ListeningIndicator(
                            showCountdown: vm.showSpeechCountdown,
                            countdownText: vm.buildSpeechCountdownText(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            bottomNavigationBar: _buildBottomBar(context, vm),
          );
        },
      ),
    );
  }

  Widget _buildStep(CaptureViewModel vm, VoidCallback onSaved) {
    switch (vm.step) {
      case CaptureStep.reflection:
        return const CaptureReflection(key: ValueKey('reflection'));
      case CaptureStep.mood:
        return const CaptureMood(key: ValueKey('mood'));
      case CaptureStep.processing:
        return CaptureProcessing(
          key: const ValueKey('processing'),
          onStart: () => vm.runPendingProcessing(onSaved: onSaved),
        );
      case CaptureStep.result:
        return CaptureResult(
          key: const ValueKey('result'),
          onSaved: onSaved,
        );
    }
  }

  Widget _buildBottomBar(BuildContext context, CaptureViewModel vm) {
    if (vm.step == CaptureStep.reflection) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Row(
          children: [
            _VoiceRecordButton(
              isListening: vm.isListening,
              onTap: () => vm.toggleVoiceInput(context),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 72,
                child: ElevatedButton(
                  onPressed: vm.canGoNext ? vm.next : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF155DFC),
                    disabledBackgroundColor:
                        const Color(0xFF155DFC).withOpacity(0.15),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Next',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (vm.step == CaptureStep.mood) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: vm.canGoNext ? vm.next : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF155DFC),
              disabledBackgroundColor:
                  const Color(0xFF155DFC).withOpacity(0.15),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Next',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3F6FB),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  final CaptureStep step;
  const _StepChip({required this.step});

  @override
  Widget build(BuildContext context) {
    final text = switch (step) {
      CaptureStep.reflection => 'REFLECTION',
      CaptureStep.mood => 'MOOD',
      CaptureStep.processing => 'MINDLOG AI ENGINE',
      CaptureStep.result => 'AI TRANSFORMATION READY',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          color: Color(0xFF1E3A8A),
        ),
      ),
    );
  }
}

class _VoiceRecordButton extends StatelessWidget {
  final bool isListening;
  final VoidCallback onTap;

  const _VoiceRecordButton({
    required this.isListening,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isListening ? const Color(0xFFFFF1F3) : const Color(0xFFF1F5FF);
    final borderColor =
        isListening ? const Color(0xFFFBCFE8) : const Color(0xFFE2E8F0);
    final iconColor =
        isListening ? const Color(0xFFE11D48) : const Color(0xFF2563EB);
    final icon = isListening ? Icons.close_rounded : Icons.mic_none_rounded;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: Icon(
            icon,
            size: 32,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}

class _ListeningIndicator extends StatelessWidget {
  final bool showCountdown;
  final String countdownText;

  const _ListeningIndicator({
    required this.showCountdown,
    required this.countdownText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _ListeningBars(),
        const SizedBox(height: 10),
        Text(
          showCountdown ? 'LISTENING...  $countdownText' : 'LISTENING...',
          style: const TextStyle(
            fontSize: 16,
            letterSpacing: 2,
            fontWeight: FontWeight.w900,
            color: Color(0xFF2563EB),
          ),
        ),
      ],
    );
  }
}

class _ListeningBars extends StatefulWidget {
  const _ListeningBars();

  @override
  State<_ListeningBars> createState() => _ListeningBarsState();
}

class _ListeningBarsState extends State<_ListeningBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _h(double base, double wave) => base + wave * _controller.value;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _bar(_h(20, 18)),
            const SizedBox(width: 8),
            _bar(_h(10, 12)),
            const SizedBox(width: 8),
            _bar(_h(14, 16)),
            const SizedBox(width: 8),
            _dot(),
            const SizedBox(width: 8),
            _bar(_h(12, 14)),
            const SizedBox(width: 8),
            _bar(_h(22, 20)),
          ],
        );
      },
    );
  }

  Widget _bar(double height) {
    return Container(
      width: 5,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  Widget _dot() {
    return Container(
      width: 8,
      height: 3,
      decoration: BoxDecoration(
        color: const Color(0xFF93C5FD),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}