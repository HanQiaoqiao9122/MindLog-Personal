import 'package:flutter/foundation.dart';
import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';
import '../model/diary_entry.dart';
import '../services/network_service.dart';
import '../services/local_storage_service.dart';

abstract class IDiaryRepository {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);

  /// Sync: upload pending local drafts (if any) + refresh local cache from remote.
  Future<void> syncData();

  ValueNotifier<List<DiaryEntry>> get entriesNotifier;
}

class DiaryRepository implements IDiaryRepository {
  final IDiaryRemoteDataSource _remoteDataSource;
  final IDiaryLocalDataSource _localDataSource;
  final INetworkService _networkService;
  final ILocalStorageService _localStorageService;

  final ValueNotifier<List<DiaryEntry>> _entriesNotifier = ValueNotifier([]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entriesNotifier;

  DiaryRepository({
    IDiaryRemoteDataSource? remoteDataSource,
    IDiaryLocalDataSource? localDataSource,
    INetworkService? networkService,
    ILocalStorageService? localStorageService,
  }) : _remoteDataSource = remoteDataSource ?? SupabaseDiaryDataSource(),
       _localDataSource = localDataSource ?? SqliteDiaryDataSource(),
       _networkService = networkService ?? NetworkService(),
       _localStorageService = localStorageService ?? LocalStorageService();

  String _makeLocalId() => 'local_${DateTime.now().microsecondsSinceEpoch}';

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    final isConnected = await _networkService.isConnected;
    List<DiaryEntry> entries;

    if (isConnected) {
      try {
        // 1) refresh from remote
        entries = await _remoteDataSource.fetchEntries();

        // 2) overwrite local cache with remote (do NOT delete pending drafts!)
        // We keep offline pending drafts by doing:
        // - read pending first
        // - clear local
        // - save remote
        // - re-save pending
        final pending = await _localDataSource.getPendingEntries();
        await _localDataSource.clearEntries();
        await _localDataSource.saveEntries(entries);
        for (final p in pending) {
          await _localDataSource.saveEntry(p, isPending: true);
        }

        await _localStorageService.setLastSyncTime(DateTime.now());
      } catch (e) {
        debugPrint('Error fetching from remote, falling back to local: $e');
        entries = await _localDataSource.getEntries();
      }
    } else {
      entries = await _localDataSource.getEntries();
    }

    _entriesNotifier.value = entries;
    return entries;
  }

  @override
  Future<DiaryEntry> saveEntry(String content) async {
    final isConnected = await _networkService.isConnected;

    // OFFLINE: Save raw text locally as pending draft
    if (!isConnected) {
      final localDraft = DiaryEntry(
        id: _makeLocalId(),
        content: content,
        createdAt: DateTime.now(),
        structuredData: null,
      );

      await _localDataSource.saveEntry(localDraft, isPending: true);

      final currentEntries = List<DiaryEntry>.from(_entriesNotifier.value);
      currentEntries.insert(0, localDraft);
      _entriesNotifier.value = currentEntries;

      return localDraft;
    }

    // ONLINE: Try to upload to Supabase
    try {
      final entry = await _remoteDataSource.saveEntry(content);

      // also cache locally (not pending)
      await _localDataSource.saveEntry(entry, isPending: false);

      final currentEntries = List<DiaryEntry>.from(_entriesNotifier.value);
      currentEntries.insert(0, entry);
      _entriesNotifier.value = currentEntries;

      return entry;
    } catch (e) {
      debugPrint('Error saving to remote, fallback to local pending: $e');

      // If remote fails (temporary), still save locally as pending
      final localDraft = DiaryEntry(
        id: _makeLocalId(),
        content: content,
        createdAt: DateTime.now(),
        structuredData: null,
      );
      await _localDataSource.saveEntry(localDraft, isPending: true);

      final currentEntries = List<DiaryEntry>.from(_entriesNotifier.value);
      currentEntries.insert(0, localDraft);
      _entriesNotifier.value = currentEntries;

      return localDraft;
    }
  }

  @override
  Future<void> syncData() async {
    final isConnected = await _networkService.isConnected;
    if (!isConnected) return;

    try {
      // 1) upload pending drafts first
      final pending = await _localDataSource.getPendingEntries();
      for (final draft in pending) {
        try {
          final remoteEntry = await _remoteDataSource.saveEntry(draft.content);

          // Remove local pending draft (local id) and replace with server entry
          await _localDataSource.deleteEntryById(draft.id);
          await _localDataSource.saveEntry(remoteEntry, isPending: false);
        } catch (e) {
          debugPrint('Upload pending draft failed (will retry later): $e');
          // keep it pending
        }
      }

      // 2) refresh cache from remote
      final entries = await _remoteDataSource.fetchEntries();

      // keep any remaining pending drafts
      final stillPending = await _localDataSource.getPendingEntries();
      await _localDataSource.clearEntries();
      await _localDataSource.saveEntries(entries);
      for (final p in stillPending) {
        await _localDataSource.saveEntry(p, isPending: true);
      }

      await _localStorageService.setLastSyncTime(DateTime.now());
      _entriesNotifier.value = await _localDataSource.getEntries();

      debugPrint('Sync completed successfully');
    } catch (e) {
      debugPrint('Sync failed: $e');
    }
  }
}
