import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/capture_view_model.dart';

class CaptureResult extends StatelessWidget {
  final VoidCallback onSaved;
  const CaptureResult({super.key, required this.onSaved});

  @override
Widget build(BuildContext context) {
  final vm = context.watch<CaptureViewModel>();
  final bottomInset = MediaQuery.of(context).viewInsets.bottom;

  return SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 92, 24, 24 + bottomInset),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vm.aiEntry?.title ?? '',
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 18),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Generated',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                    color: Color(0xFF155DFC),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: vm.resultEditController,
                  onChanged: (_) => vm.notifyListeners(),
                  maxLines: null,
                  minLines: 10,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: vm.isLoading
                  ? null
                  : () => vm.finalizeEditedResult(onSaved),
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
              child: vm.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_rounded, size: 20),
                        SizedBox(width: 10),
                        Text(
                          'Save my diary',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 18),

          Center(
            child: TextButton(
              onPressed: vm.isLoading
                  ? null
                  : () {
                      final count = vm.aiEntry?.aiCount ?? 0;
                      if (count < 3) {
                        vm.regenerate(onSaved: onSaved);
                      }
                    },
              child: const Text(
                'Regenerate',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          Center(
            child: Text(
              '${vm.aiCount}/3 times',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}