import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/detail_view_models.dart';

class DetailContent extends StatelessWidget {
  const DetailContent({super.key});

  @override
  Widget build(BuildContext context) {
    final error = context.watch<DetailViewModel>().error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _DateMoodRow(),
        const SizedBox(height: 16),

        const _TitleSection(),
        const SizedBox(height: 14),

        const _BodySection(),
        const SizedBox(height: 18),

        const _TagsSection(),
        const SizedBox(height: 18),

        const _ImagesSection(),
        const SizedBox(height: 18),

        if (error != null) ...[
          const SizedBox(height: 8),
          _ErrorBanner(text: error),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _DateMoodRow extends StatelessWidget {
  const _DateMoodRow();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          vm.bigDay,
          style: const TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
            height: 1.0,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              vm.dateLine,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                shape: BoxShape.circle,
              ),
              child: Text(
                vm.moodEmoji,
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              vm.moodLabel,
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w900,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TitleSection extends StatelessWidget {
  const _TitleSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();
    final isEditing = vm.isEditing;

    if (!isEditing) {
      return Text(
        vm.entry.title ?? '',
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          color: Color(0xFF0F172A),
          height: 1.15,
        ),
      );
    }

    return TextField(
      controller: vm.titleController,
      decoration: const InputDecoration(
        border: InputBorder.none,
        hintText: 'Title',
      ),
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w900,
        color: Color(0xFF0F172A),
        height: 1.15,
      ),
      maxLines: 2,
    );
  }
}

class _BodySection extends StatelessWidget {
  const _BodySection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();
    final isEditing = vm.isEditing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isEditing) ...[
          Text(
            vm.displayedBody,
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: vm.startEditing,
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 16, color: Color(0xFF94A3B8)),
                    SizedBox(width: 6),
                    Text(
                      'Edit',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] else ...[
          TextField(
            controller: vm.bodyController,
            maxLines: null,
            minLines: 6,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Write something...',
            ),
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: vm.isSaving ? null : vm.cancelEditing,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: vm.isSaving ? null : vm.saveEdits,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B7FFF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: vm.isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TagsSection extends StatelessWidget {
  const _TagsSection();

  @override
  Widget build(BuildContext context) {
    final tags = context.watch<DetailViewModel>().tags;
    if (tags.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 12,
      runSpacing: 10,
      children: tags.map((t) => _TagChip(text: t)).toList(),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  const _TagChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
<<<<<<< HEAD
        '#$text',
=======
        '#$text'.toUpperCase(),
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
        style: const TextStyle(
          color: Color(0xFF2563EB),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ImagesSection extends StatelessWidget {
  const _ImagesSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailViewModel>();

    if (vm.isLoadingImages) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final urls = vm.imageUrls;
    if (urls.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: urls.map((u) => _ImageTile(url: u)).toList(),
    );
  }
}

class _ImageTile extends StatelessWidget {
  final String url;
  const _ImageTile({required this.url});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: (MediaQuery.of(context).size.width - 24 * 2 - 12) / 2,
        height: 88,
        color: const Color(0xFFF1F5F9),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return const Center(
              child: Icon(Icons.image_not_supported_rounded, color: Color(0xFF94A3B8)),
            );
          },
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          },
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String text;
  const _ErrorBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFF9A3412)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF9A3412),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}