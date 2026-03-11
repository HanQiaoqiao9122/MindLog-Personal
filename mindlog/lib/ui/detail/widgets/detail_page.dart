import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/repositories/diary_repository.dart';
import '../view_models/detail_view_models.dart';

import 'detail_content.dart';
import 'detail_header.dart';
import 'detail_operate.dart';

class DetailPage extends StatefulWidget {
  final DiaryEntry entry;
  final VoidCallback onBack;

  const DetailPage({
    super.key,
    required this.entry,
    required this.onBack,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  DetailViewModel? vm;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final repo = context.read<IDiaryRepository>();
      final created = DetailViewModel(
        entry: widget.entry,
        repository: repo,
      );
      created.addListener(_onVmChanged);

      if (!mounted) return;
      setState(() => vm = created);
    });
  }

  void _onVmChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    vm?.removeListener(_onVmChanged);
    vm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentVm = vm;

    if (currentVm == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return ChangeNotifierProvider.value(
      value: currentVm,
      child: Builder(
        builder: (context) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetailHeader(onBack: widget.onBack),
                          const SizedBox(height: 18),
                          const DetailContent(),
                          const Divider(height: 24),
                          DetailOperate(
                            onRegenerate: () async {
                              final vm = context.read<DetailViewModel>();

                              await vm.regenerateWithAI();

                              if (!mounted) return;

                              final err = vm.error;
                              if (err != null && err.isNotEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(err)),
                                );
                              }
                            },
                            onViewOriginal: () =>
                                _showOriginalBottomSheet(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 18,
                    child: Center(
                      child: DetailPlusFab(
                        onTap: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showOriginalBottomSheet(BuildContext context) {
    final vm = context.read<DetailViewModel>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Original input',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  vm.originalInput,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}