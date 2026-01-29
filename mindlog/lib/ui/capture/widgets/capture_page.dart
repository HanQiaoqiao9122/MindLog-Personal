import 'package:flutter/material.dart';
import '../view_models/capture_view_model.dart';

class CapturePage extends StatefulWidget {
  final VoidCallback onSaved;

  const CapturePage({super.key, required this.onSaved});

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  late final CaptureViewModel viewModel;

  @override
  void initState() {
    super.initState();
    viewModel = CaptureViewModel();
  }

  @override
  void dispose() {
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Entry')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: viewModel.textController,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'Write your thoughts...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => viewModel.save(widget.onSaved),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
