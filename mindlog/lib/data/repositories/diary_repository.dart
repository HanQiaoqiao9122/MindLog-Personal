import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/diary_entry.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRepository {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);
}

class DiaryRepository implements IDiaryRepository {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    // For now, fetching from Supabase 'diaries' table
    // In the future, this will include SQLite sync logic
    try {
      final response = await _client
          .from('diaries')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => DiaryEntry.fromJson(data))
          .toList();
    } catch (e) {
      // Return empty list on error for now, should handle properly later
      debugPrint('Error fetching entries: $e');
      return [];
    }
  }

  @override
  Future<DiaryEntry> saveEntry(String content) async {
    final response = await _client
        .from('diaries')
        .insert({'content': content})
        .select()
        .single();

    return DiaryEntry.fromJson(response);
  }
}
