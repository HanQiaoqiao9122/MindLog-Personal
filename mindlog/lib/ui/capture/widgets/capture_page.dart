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
          return Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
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
                ],
              ),
            ),

            bottomNavigationBar: (vm.step == CaptureStep.reflection ||
                    vm.step == CaptureStep.mood)
                ? Padding(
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
                  )
                : const SizedBox.shrink(),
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
          onStart: () => vm.submitAndWaitAI(onSaved: onSaved),
        );
      case CaptureStep.result:
        return CaptureResult(
          key: const ValueKey('result'),
          onSaved: onSaved,
        );
    }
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