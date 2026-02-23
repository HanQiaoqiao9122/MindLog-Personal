// lib/data/repositories/diary_repository.dart
import 'package:flutter/foundation.dart';

import '../model/diary_entry.dart';
import '../model/diary_image.dart';
import '../services/network_service.dart';
import '../services/local_storage_service.dart';

import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';

abstract class IDiaryRepository {
  Future<List<DiaryEntry>> fetchEntries();

  /// Save raw draft locally (pending).
  /// Online: DO NOT push to Supabase (online flow is raw -> AI -> upsert_with_ai)
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  });

  Future<DiaryEntry> upsertWithAI({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>?
    tags, // only used on first insert; AI regen won't overwrite tags (DB rule)
    Map<String, dynamic>? structuredData,
    required String title,
    required Map<String, dynamic> usedPreference,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  });

  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  });

  /// Tag plan B: user-only update tags
  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  });

  /// Images (DB enforces max 3)
  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  });

  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId});

  Future<void> deleteDiaryImage({required String imageId});

  /// Save user edits to AI draft WITHOUT consuming an AI count.
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  });

  Future<void> syncData();

  ValueNotifier<List<DiaryEntry>> get entriesNotifier;
}

class DiaryRepository implements IDiaryRepository {
  final IDiaryRemoteDataSource _remote;
  final IDiaryLocalDataSource _local;
  final INetworkService _network;
  final ILocalStorageService _storage;

  final ValueNotifier<List<DiaryEntry>> _entriesNotifier = ValueNotifier([]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entriesNotifier;

  DiaryRepository({
    IDiaryRemoteDataSource? remoteDataSource,
    IDiaryLocalDataSource? localDataSource,
    INetworkService? networkService,
    ILocalStorageService? localStorageService,
  }) : _remote = remoteDataSource ?? SupabaseDiaryDataSource(),
       _local = localDataSource ?? SqliteDiaryDataSource(),
       _network = networkService ?? NetworkService(),
       _storage = localStorageService ?? LocalStorageService();

  String _localId() => 'local_${DateTime.now().microsecondsSinceEpoch}';

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void _upsertIntoNotifier(DiaryEntry entry) {
    final list = List<DiaryEntry>.from(_entriesNotifier.value);

    final idx = list.indexWhere(
      (e) =>
          e.entryDate.year == entry.entryDate.year &&
          e.entryDate.month == entry.entryDate.month &&
          e.entryDate.day == entry.entryDate.day,
    );

    if (idx >= 0) {
      list[idx] = entry;
    } else {
      list.insert(0, entry);
    }

    list.sort((a, b) => b.entryDate.compareTo(a.entryDate));
    _entriesNotifier.value = list;
  }

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    final isConnected = await _network.isConnected;

    var localEntries = await _local.getEntries();
    _entriesNotifier.value = localEntries;

    if (!isConnected) return localEntries;

    try {
      final pending = await _local.getPendingEntries();
      final remoteEntries = await _remote.fetchEntries();

      await _local.clearNonPendingEntries();
      await _local.saveEntries(remoteEntries);

      for (final p in pending) {
        await _local.saveEntry(p, isPending: true);
      }

      await _storage.setLastSyncTime(DateTime.now());

      localEntries = await _local.getEntries();
      _entriesNotifier.value = localEntries;
      return localEntries;
    } catch (e) {
      debugPrint('fetchEntries remote failed, fallback to local: $e');
      return localEntries;
    }
  }

  /// Save raw draft locally (pending).
  /// Online: keep local pending; do NOT write raw_draft to Supabase.
  @override
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  }) async {
    final day = _dateOnly(entryDate);
    final isConnected = await _network.isConnected;

    final origin = isConnected ? 'online' : 'offline';

    final draft = DiaryEntry(
      id: _localId(),
      userId: null,
      entryDate: day,
      origin: origin,
      status: 'raw_draft',
      content: content,
      emoji: emoji,
      tags: tags,
      title: null,
      generatedBody: null,
      finalBody: null,
      usedPreference: null,
      structuredData: structuredData,
      aiCount: 0,
      createdAt: DateTime.now(),
      updatedAt: null,
    );

    await _local.saveEntry(draft, isPending: true);
    _upsertIntoNotifier(draft);

    // Online flow: raw -> AI -> upsert_with_ai (raw will be saved in diaries.content then)
    return draft;
  }

  @override
  Future<DiaryEntry> upsertWithAI({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
    required String title,
    required Map<String, dynamic> usedPreference,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    final day = _dateOnly(entryDate);
    final isConnected = await _network.isConnected;

    if (!isConnected) {
      throw Exception('No network: cannot run AI upsert.');
    }

    final saved = await _remote.upsertWithAI(
      entryDate: day,
      content: content, // raw always saved into diaries.content
      emoji: emoji,
      tags:
          tags, // only matters for first insert; DB prevents AI overwrite on updates
      structuredData: structuredData,
      title: title,
      usedPreference: usedPreference,
      generatedBody: generatedBody,
      structuredPatch: structuredPatch,
    );

    await _local.saveEntry(
      saved,
      isPending: false,
    ); // local is single-row-per-day
    _upsertIntoNotifier(saved);

    await _storage.setLastSyncTime(DateTime.now());
    return saved;
  }

  @override
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    final isConnected = await _network.isConnected;
    if (!isConnected) {
      throw Exception('No network: cannot save AI draft edits while offline');
    }

    final updated = await _remote.updateReviewEntry(
      entryDate: _dateOnly(entryDate),
      title: title,
      generatedBody: generatedBody,
      structuredPatch: structuredPatch,
    );

    await _local.saveEntry(updated, isPending: false);
    _upsertIntoNotifier(updated);
    return updated;
  }

  @override
  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  }) async {
    final day = _dateOnly(entryDate);
    final isConnected = await _network.isConnected;

    if (!isConnected) {
      throw Exception('No network: finalize requires network.');
    }

    final saved = await _remote.finalizeEntry(
      entryDate: day,
      title: title,
      finalBody: finalBody,
    );

    await _local.saveEntry(saved, isPending: false);
    _upsertIntoNotifier(saved);

    await _storage.setLastSyncTime(DateTime.now());
    return saved;
  }

  @override
  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  }) async {
    final day = _dateOnly(entryDate);
    final isConnected = await _network.isConnected;

    if (!isConnected) {
      // optional offline support: update local pending only
      final local = (await _local.getEntries()).firstWhere(
        (e) => _dateOnly(e.entryDate) == day,
        orElse: () => throw Exception('Local entry not found for this date'),
      );
      final updated = local.copyWith(tags: tags);
      await _local.saveEntry(updated, isPending: true);
      _upsertIntoNotifier(updated);
      return updated;
    }

    final saved = await _remote.updateTags(entryDate: day, tags: tags);

    await _local.saveEntry(saved, isPending: false);
    _upsertIntoNotifier(saved);
    await _storage.setLastSyncTime(DateTime.now());
    return saved;
  }

  @override
  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  }) async {
    final isConnected = await _network.isConnected;
    if (!isConnected) {
      throw Exception('No network: adding images requires network.');
    }

    try {
      return await _remote.insertDiaryImage(
        diaryId: diaryId,
        storagePath: storagePath,
      );
    } catch (e) {
      // DB trigger message: "Max 3 images per diary"
      rethrow;
    }
  }

  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) async {
    final isConnected = await _network.isConnected;
    if (!isConnected) return [];
    return _remote.fetchDiaryImages(diaryId: diaryId);
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) async {
    final isConnected = await _network.isConnected;
    if (!isConnected)
      throw Exception('No network: delete image requires network.');
    await _remote.deleteDiaryImage(imageId: imageId);
  }

  /// Sync pending drafts:
  /// - ONLY upload true offline drafts (origin='offline') via save_offline_draft
  /// - keep online pending drafts (origin='online') as safety copies until AI happens
  @override
  Future<void> syncData() async {
    final isConnected = await _network.isConnected;
    if (!isConnected) return;

    try {
      final pending = await _local.getPendingEntries();
      for (final draft in pending) {
        if (draft.origin != 'offline') continue;

        try {
          final remoteSaved = await _remote.saveOfflineDraft(
            entryDate: _dateOnly(draft.entryDate),
            content: draft.content,
            emoji: draft.emoji,
            tags: draft.tags,
            structuredData: draft.structuredData,
          );

          await _local.saveEntry(remoteSaved, isPending: false);
          _upsertIntoNotifier(remoteSaved);
        } catch (e) {
          debugPrint('offline pending upload failed (kept for retry): $e');
        }
      }

      final stillPending = await _local.getPendingEntries();
      final remoteEntries = await _remote.fetchEntries();

      await _local.clearNonPendingEntries();
      await _local.saveEntries(remoteEntries);

      for (final p in stillPending) {
        await _local.saveEntry(p, isPending: true);
      }

      await _storage.setLastSyncTime(DateTime.now());
      _entriesNotifier.value = await _local.getEntries();
    } catch (e) {
      debugPrint('syncData failed: $e');
    }
  }
}
