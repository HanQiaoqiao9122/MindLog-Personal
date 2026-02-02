import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/diary_entry.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRemoteDataSource {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);
}

class SupabaseDiaryDataSource implements IDiaryRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    final response = await _client
        .from('diaries')
        .select()
        .order('created_at', ascending: false);

    return (response as List).map((data) => DiaryEntry.fromJson(data)).toList();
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
