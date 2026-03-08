import 'package:flutter/material.dart';
import 'signup_onboarding_insight.dart';
import 'signup_onboarding_scaffold.dart';

class SignupOnboardingAiEmphasizePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAiEmphasizePage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAiEmphasizePage> createState() =>
      _SignupOnboardingAiEmphasizePageState();
}

class _SignupOnboardingAiEmphasizePageState
    extends State<SignupOnboardingAiEmphasizePage> {
  late List<String> _selectedAreas;

  @override
  void initState() {
    super.initState();
    _selectedAreas = List<String>.from(widget.data.focusAreas);
  }

  void _toggle(String value) {
    setState(() {
      if (_selectedAreas.contains(value)) {
        _selectedAreas.remove(value);
      } else {
        _selectedAreas.add(value);
      }
    });
  }

  void _goNext() {
    final nextData = widget.data.copyWith(focusAreas: _selectedAreas);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingInsightPage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 6,
      icon: Icons.gps_fixed,
      title: 'What to emphasize?',
      subtitle: 'Select multiple focus areas for your journal.',
      onBack: () => Navigator.pop(context),
      onNext: _goNext,
      onSkip: _goNext,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'What happened',
            subtitle: 'Events and activities',
            selected: _selectedAreas.contains('what_happened'),
            onTap: () => _toggle('what_happened'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'How I felt',
            subtitle: 'Emotions and feelings',
            selected: _selectedAreas.contains('how_i_felt'),
            onTap: () => _toggle('how_i_felt'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Why I felt this way',
            subtitle: 'Reasons and context',
            selected: _selectedAreas.contains('why_i_felt_this_way'),
            onTap: () => _toggle('why_i_felt_this_way'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'What I want to do',
            subtitle: 'Actions and wishes',
            selected: _selectedAreas.contains('what_i_want_to_do'),
            onTap: () => _toggle('what_i_want_to_do'),
          ),
        ],
      ),
    );
  }
}