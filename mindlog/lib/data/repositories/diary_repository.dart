import 'package:flutter/foundation.dart';
import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';
import '../model/diary_entry.dart';
import '../services/network_service.dart';
import '../services/local_storage_service.dart';

abstract class IDiaryRepository {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);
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

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    final isConnected = await _networkService.isConnected;
    List<DiaryEntry> entries;

    if (isConnected) {
      try {
        entries = await _remoteDataSource.fetchEntries();
        // Sync to local
        await _localDataSource.clearEntries();
        await _localDataSource.saveEntries(entries);
        await _localStorageService.setLastSyncTime(DateTime.now());
      } catch (e) {
        debugPrint('Error fetching from remote, falling back to local: $e');
        entries = await _localDataSource.getEntries();
      }
    } else {
      // Offline, fetch from local
      entries = await _localDataSource.getEntries();
    }

    _entriesNotifier.value = entries;
    return entries;
  }

  @override
  Future<DiaryEntry> saveEntry(String content) async {
    final isConnected = await _networkService.isConnected;

    if (isConnected) {
      try {
        final entry = await _remoteDataSource.saveEntry(content);
        await _localDataSource.saveEntry(entry);

        // Update notifier
        final currentEntries = List<DiaryEntry>.from(_entriesNotifier.value);
        currentEntries.insert(0, entry);
        _entriesNotifier.value = currentEntries;

        return entry;
      } catch (e) {
        debugPrint('Error saving to remote: $e');
        rethrow;
      }
    } else {
      throw Exception('Network disconnected. Cannot save entry to Supabase.');
    }
  }

  @override
  Future<void> syncData() async {
    final isConnected = await _networkService.isConnected;
    if (!isConnected) return;

    try {
      final entries = await _remoteDataSource.fetchEntries();
      await _localDataSource.clearEntries();
      await _localDataSource.saveEntries(entries);
      await _localStorageService.setLastSyncTime(DateTime.now());

      _entriesNotifier.value = entries;
      debugPrint('Sync completed successfully');
    } catch (e) {
      debugPrint('Sync failed: $e');
    }
  }
}
