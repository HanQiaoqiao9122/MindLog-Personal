import 'package:flutter/foundation.dart';

import '../model/diary_entry.dart';
import '../services/network_service.dart';
import '../services/local_storage_service.dart';

import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';

abstract class IDiaryRepository {
  Future<List<DiaryEntry>> fetchEntries();

  Future<DiaryEntry> saveEntry({
    required String content,
    String? title,
    String? emoji,
    List<String>? tags,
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
       _storage = localDataSource == null
           ? (localStorageService ?? LocalStorageService())
           : (localStorageService ?? LocalStorageService());

  String _localId() => 'local_${DateTime.now().microsecondsSinceEpoch}';

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    final isConnected = await _network.isConnected;

    // Always show local first (so offline drafts appear immediately)
    var localEntries = await _local.getEntries();
    _entriesNotifier.value = localEntries;

    if (!isConnected) {
      return localEntries;
    }

    // Online: refresh from remote, keep pending local drafts
    try {
      final pending = await _local.getPendingEntries();
      final remoteEntries = await _remote.fetchEntries();

      // IMPORTANT: do NOT wipe pending
      await _local.clearNonPendingEntries();
      await _local.saveEntries(remoteEntries);

      // re-attach pending drafts that haven't been uploaded yet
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

  @override
  Future<DiaryEntry> saveEntry({
    required String content,
    String? title,
    String? emoji,
    List<String>? tags,
  }) async {
    final isConnected = await _network.isConnected;

    if (!isConnected) {
      // Offline: save raw text locally as pending
      final draft = DiaryEntry(
        id: _localId(),
        content: content,
        title: title,
        emoji: emoji,
        tags: tags,
        createdAt: DateTime.now(),
        structuredData: null,
      );

      await _local.saveEntry(draft, isPending: true);

      final list = List<DiaryEntry>.from(_entriesNotifier.value);
      list.insert(0, draft);
      _entriesNotifier.value = list;

      return draft;
    }

    // Online: try remote first
    try {
      final saved = await _remote.saveEntry(
        content: content,
        title: title,
        emoji: emoji,
        tags: tags,
      );

      await _local.saveEntry(saved, isPending: false);

      final list = List<DiaryEntry>.from(_entriesNotifier.value);
      list.insert(0, saved);
      _entriesNotifier.value = list;

      // optional: also try sync pending in background style (still same method)
      await syncData();

      return saved;
    } catch (e) {
      // Remote failed (temporary): still keep user's input locally
      debugPrint('saveEntry remote failed, store pending locally: $e');

      final draft = DiaryEntry(
        id: _localId(),
        content: content,
        title: title,
        emoji: emoji,
        tags: tags,
        createdAt: DateTime.now(),
        structuredData: null,
      );

      await _local.saveEntry(draft, isPending: true);

      final list = List<DiaryEntry>.from(_entriesNotifier.value);
      list.insert(0, draft);
      _entriesNotifier.value = list;

      return draft;
    }
  }

  @override
  Future<void> syncData() async {
    final isConnected = await _network.isConnected;
    if (!isConnected) return;

    try {
      // 1) upload pending drafts
      final pending = await _local.getPendingEntries();
      for (final draft in pending) {
        try {
          final remoteSaved = await _remote.saveEntry(
            content: draft.content,
            title: draft.title,
            emoji: draft.emoji,
            tags: draft.tags,
          );

          // Replace local pending with server record
          await _local.deleteEntryById(draft.id);
          await _local.saveEntry(remoteSaved, isPending: false);
        } catch (e) {
          // keep it pending for retry next time
          debugPrint('pending upload failed (kept for retry): $e');
        }
      }

      // 2) refresh cache from remote, keep any remaining pending
      final stillPending = await _local.getPendingEntries();
      final remoteEntries = await _remote.fetchEntries();

      await _local.clearNonPendingEntries();
      await _local.saveEntries(remoteEntries);

      for (final p in stillPending) {
        await _local.saveEntry(p, isPending: true);
      }

      await _storage.setLastSyncTime(DateTime.now());

      _entriesNotifier.value = await _local.getEntries();
      debugPrint('syncData completed');
    } catch (e) {
      debugPrint('syncData failed: $e');
    }
  }
}
