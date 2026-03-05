import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/model/diary_entry.dart';
import '../../../data/model/diary_image.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../core/models/mood.dart';

class DetailViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
  DiaryEntry _entry;
  DiaryEntry get entry => _entry;

  DetailViewModel({
    required DiaryEntry entry,
    IDiaryRepository? repository,
  })  : _entry = entry,
        _repository = repository ?? DiaryRepository() {
    _initControllers();
    fetchImagesIfNeeded();
  }

  // ---------------------------
  // Controllers
  // ---------------------------
  late final TextEditingController titleController;
  late final TextEditingController bodyController;

  void _initControllers() {
    titleController = TextEditingController(text: _entry.title ?? '');
    bodyController = TextEditingController(
      text: _entry.generatedBody ?? _entry.finalBody ?? _entry.content,
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    bodyController.dispose();
    super.dispose();
  }

  // ---------------------------
  // UI State
  // ---------------------------
  bool _isEditing = false;
  bool get isEditing => _isEditing;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _showOriginal = false;
  bool get showOriginal => _showOriginal;

  String? _error;
  String? get error => _error;

  // ---------------------------
  // Images State
  // ---------------------------
  bool _isLoadingImages = false;
  bool get isLoadingImages => _isLoadingImages;

  final List<String> _imageUrls = [];
  List<String> get imageUrls => List.unmodifiable(_imageUrls);

  // ---------------------------
  // Derived values for UI
  // ---------------------------
  DateTime get date => _entry.entryDate;

  String get bigDay => date.day.toString();

  String get monthShort {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[date.month - 1];
  }

  String get weekdayName {
    const days = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[date.weekday - 1];
  }

  String get dateLine => '$monthShort ${date.year} / $weekdayName';

  // ✅ [修改] 现在 entry 里存的是 mood key，比如 "happy" / "tired"
  // 通过 MoodX.fromKey 转成 enum，再取 emoji
  String get moodEmoji {
    final moodKey = (_entry.emoji ?? '').trim(); // ⚠️ 如果字段名不同，这里改成你的字段
    return MoodX.fromKey(moodKey).emoji;
  }

  // ✅ [修改] moodLabel 直接用 key 大写即可（你说后期可 upperCase）
  String get moodLabel {
    final moodKey = (_entry.emoji ?? '').trim(); // ⚠️ 同上：字段名不同就改这里
    if (moodKey.isEmpty) return 'NEUTRAL';
    return moodKey.toUpperCase();
  }

  List<String> get tags => _entry.tags ?? const [];

  /// detail 主正文：默认显示 AI draft（generatedBody），其次 finalBody，否则 content
  String get displayedBody => _entry.generatedBody ?? _entry.finalBody ?? _entry.content;

  /// 原始输入：就是 content
  String get originalInput => _entry.content;

  /// 剩余 AI 次数（默认 max=3）
  int get remainingRegenerations {
    const max = 3;
    final left = max - _entry.aiCount;
    return left < 0 ? 0 : left;
  }

  // ---------------------------
  // Actions
  // ---------------------------
  void toggleOriginal() {
    _showOriginal = !_showOriginal;
    notifyListeners();
  }

  void startEditing() {
    _isEditing = true;
    _error = null;

    // 进入编辑时，用当前 entry 的内容填充
    titleController.text = _entry.title ?? '';
    bodyController.text = displayedBody;

    notifyListeners();
  }

  void cancelEditing() {
    _isEditing = false;
    _error = null;
    notifyListeners();
  }

  /// 保存用户对 AI draft 的编辑（使用你说的 updateReviewEntry）
  Future<void> saveEdits() async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final newTitle = titleController.text.trim();
      final newBody = bodyController.text.trim();

      if (newTitle.isEmpty) throw Exception('Title cannot be empty');
      if (newBody.isEmpty) throw Exception('Body cannot be empty');

      final updated = await _repository.updateReviewEntry(
        entryDate: _entry.entryDate,
        title: newTitle,
        generatedBody: newBody,
        structuredPatch: null,
      );

      // ✅ 关键：DiaryEntry 全 final -> 用 copyWith 替换
      _entry = _entry.copyWith(
        title: updated.title,
        generatedBody: updated.generatedBody,
        finalBody: updated.finalBody,
        tags: updated.tags,
        aiCount: updated.aiCount,
        status: updated.status,
        origin: updated.origin,
        updatedAt: updated.updatedAt,
        emoji: updated.emoji,
      );

      _isEditing = false;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// “Regenerate with AI”
  Future<void> regenerateWithAI() async {
    _error = 'Regenerate with AI is not wired yet (connect to your AI pipeline).';
    notifyListeners();
  }

  // ---------------------------
  // Images
  // ---------------------------
  Future<void> fetchImagesIfNeeded() async {
    // local_xxx 通常未同步到云端，取不到远程图片，直接跳过
    if (_entry.id.startsWith('local_')) return;

    _isLoadingImages = true;
    _error = null;
    notifyListeners();

    try {
      final imgs = await _repository.fetchDiaryImages(diaryId: _entry.id);
      final urls = imgs.map(_toPublicUrl).toList();

      _imageUrls
        ..clear()
        ..addAll(urls.take(3));
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingImages = false;
      notifyListeners();
    }
  }

  String _toPublicUrl(DiaryImage img) {
    const bucket = 'diary-images';
<<<<<<< HEAD
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(img.remotePath);
=======
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(img.storagePath);
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
  }
}