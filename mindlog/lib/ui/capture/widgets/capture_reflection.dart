import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../view_models/capture_view_model.dart';
import 'package:provider/provider.dart';
import 'capture_tags.dart';

class CaptureReflection extends StatelessWidget {
  const CaptureReflection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CaptureViewModel>();
    final tagPreview = vm.selectedTags.isEmpty
    ? 'Tap to add topics and labels...'
    : vm.selectedTags.join(' ');
    final hasPhotos = vm.selectedImages.isNotEmpty;
    

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: vm.reflectionController,
            maxLines: null,
            minLines: 10,
            onChanged: (_) => vm.notifyListeners(),
            decoration: const InputDecoration(
              hintText: "What's on your mind? Just let it flow...",
              hintStyle: TextStyle(
                color: Color(0xFFCBD5E1),
                fontWeight: FontWeight.w500,
              ),
              border: InputBorder.none,
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.zero,
            ),
            style: const TextStyle(
              fontSize: 18,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),

          const SizedBox(height: 16),

          // ✅ 空状态：显示“Add photos (up to 9)”这一行
          // ✅ 非空：显示缩略图条 + 最后一格可继续添加
          if (!hasPhotos) ...[
            _RowTile(
              icon: Icons.image_outlined,
              title: 'Add photos (up to 9)',
              onTap: vm.pickMoreImages,
            ),
          ] else ...[
            _PhotosStrip(
              images: vm.selectedImages,
              onAdd: vm.pickMoreImages,
              onRemove: vm.removeImageAt, // 长按删除（可选）
            ),
          ],

          const SizedBox(height: 10),
          const Divider(height: 28, color: Color(0xFFF1F5F9)),

          _RowTile(
            icon: Icons.tag_outlined,
            title: 'Topic Tags',
            subtitle: tagPreview,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: context.read<CaptureViewModel>(),
                  child: const CaptureTagsPage(),
                ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PhotosStrip extends StatelessWidget {
  final List<XFile> images;
  final VoidCallback onAdd;
  final void Function(int index)? onRemove;

  const _PhotosStrip({
    required this.images,
    required this.onAdd,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    const tileSize = 86.0;
    const radius = 18.0;

    final canAddMore = images.length < 9;
    final itemCount = images.length + (canAddMore ? 1 : 0);

    return SizedBox(
      height: tileSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          // 最后一格：虚线添加按钮
          if (canAddMore && index == images.length) {
            return _AddPhotoTile(
              size: tileSize,
              radius: radius,
              onTap: onAdd,
            );
          }

          final xfile = images[index];
          return _PhotoThumb(
            path: xfile.path,
            size: tileSize,
            radius: radius,
            onLongPress: onRemove == null ? null : () => onRemove!(index),
          );
        },
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  final String path;
  final double size;
  final double radius;
  final VoidCallback? onLongPress;

  const _PhotoThumb({
    required this.path,
    required this.size,
    required this.radius,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Material(
        color: const Color(0xFFF8FAFC),
        child: InkWell(
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.file(File(path), fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

/// ✅ 虚线“继续添加”框（接近 Figma）
class _AddPhotoTile extends StatelessWidget {
  final double size;
  final double radius;
  final VoidCallback onTap;

  const _AddPhotoTile({
    required this.size,
    required this.radius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 不用第三方库也能画“虚线边框”：用 CustomPainter
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedBorderPainter(
            radius: radius,
            color: const Color(0xFFCBD5E1),
            strokeWidth: 2,
            dashWidth: 6,
            dashGap: 5,
          ),
          child: SizedBox(
            width: size,
            height: size,
            child: const Center(
              child: Icon(
                Icons.image_outlined,
                color: Color(0xFF94A3B8),
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _RowTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF94A3B8)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF334155),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFCBD5E1)),
            ],
          ),
        ),
      ),
    );
  }
}

/// ------- 虚线边框 painter -------
class _DashedBorderPainter extends CustomPainter {
  final double radius;
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  _DashedBorderPainter({
    required this.radius,
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final len = dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, distance + len),
          paint,
        );
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}