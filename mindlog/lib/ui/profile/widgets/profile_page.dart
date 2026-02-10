import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/profile_view_model.dart';

class ProfilePage extends StatelessWidget {
  final VoidCallback onBack;

  const ProfilePage({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProfileViewModel(
        nickname: '123',
        email: '123@q.cd',
      ),
      child: _ProfileView(onBack: onBack),
    );
  }
}

class _ProfileView extends StatelessWidget {
  final VoidCallback onBack;
  const _ProfileView({
    required this.onBack,
    }
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(onPressed: onBack),
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _ProfileCard(vm),
            const SizedBox(height: 24),
            _PreferencesSection(vm),
          ],
        ),
      ),
    );
  }
}


class _ProfileCard extends StatelessWidget {
  final ProfileViewModel vm;

  const _ProfileCard(this.vm);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Colors.blue.shade100,
                child: const Icon(Icons.person, size: 48, color: Colors.blue),
              ),
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.blue,
                child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
              )
            ],
          ),
          const SizedBox(height: 24),

          _Label('NICKNAME'),
          TextField(
            controller: vm.nicknameController,
            decoration: _inputDecoration(),
          ),

          const SizedBox(height: 16),

          _Label('EMAIL (READ ONLY)'),
          TextField(
            readOnly: true,
            decoration: _inputDecoration(hint: vm.email),
          ),
        ],
      ),
    );
  }
}


class _PreferencesSection extends StatelessWidget {
  final ProfileViewModel vm;

  const _PreferencesSection(this.vm);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '✨ AI JOURNAL PREFERENCES',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF3B82F6),
          ),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Writing Tone',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: WritingTone.values.map((tone) {
                  final selected = vm.writingTone == tone;
                  return ChoiceChip(
                    label: Text(_toneLabel(tone)),
                    selected: selected,
                    onSelected: (_) => vm.setWritingTone(tone),
                    selectedColor: Colors.blue,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black,
                    ),
                  );
                }).toList(),
              )
            ],
          ),
        ),
      ],
    );
  }

  String _toneLabel(WritingTone tone) {
    switch (tone) {
      case WritingTone.neutral:
        return 'Neutral';
      case WritingTone.empathetic:
        return 'Empathetic';
      case WritingTone.analytical:
        return 'Analytical';
      case WritingTone.enthusiastic:
        return 'Enthusiastic';
    }
  }
}


class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF94A3B8),
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration({String? hint}) {
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFFF1F5F9),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  );
}
