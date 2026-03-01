import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/model/diary_entry.dart';
import '../view_models/detail_view_models.dart';

import 'detail_header.dart';
import 'detail_content.dart';
import 'detail_operate.dart';

class DetailPage extends StatefulWidget {
  final DiaryEntry entry;

  // ✅ 和 ProfilePage 一样：通过回调控制返回行为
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
  late final DetailViewModel vm;

  @override
  void initState() {
    super.initState();
    vm = DetailViewModel(entry: widget.entry);
    vm.addListener(_onVmChanged);
  }

  void _onVmChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    vm.removeListener(_onVmChanged);
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: vm,

      // ✅ 关键：必须让下面的 UI 用 Provider “之下”的 context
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
                            onRegenerate: () =>
                                context.read<DetailViewModel>().regenerateWithAI(),
                            onViewOriginal: () => _showOriginalBottomSheet(context),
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
                        onTap: () {
                          // 你这里可接：跳转 Capture 页面
                          // context.push('/capture');
                        },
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2B7FFF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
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