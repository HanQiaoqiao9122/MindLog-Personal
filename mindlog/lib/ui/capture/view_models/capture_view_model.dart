import 'package:flutter/material.dart';

class CaptureViewModel extends ChangeNotifier {
  final textController = TextEditingController();

  void save(VoidCallback onSaved) {
    onSaved();
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }
}
