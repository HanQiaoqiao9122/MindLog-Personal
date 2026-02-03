import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/diary_entry.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRemoteDataSource {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);
}

//Remote data source directly uses SupabaseService.
class SupabaseDiaryDataSource implements IDiaryRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    try {
      final response = await _client
          .from('diaries')
          .select(
            'id, user_id, content, structured_data, created_at, updated_at, entry_date',
          )
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => DiaryEntry.fromJson(data as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      // Supabase database error (RLS, constraint, etc.)
      throw Exception('Supabase fetchEntries failed: ${e.message}');
    } catch (e) {
      throw Exception('fetchEntries unexpected error: $e');
    }
  }

  @override
  Future<DiaryEntry> saveEntry(String content) async {
    try {
      final response = await _client
          .from('diaries')
          .insert({'content': content})
          .select(
            'id, user_id, content, structured_data, created_at, updated_at, entry_date',
          )
          .single();

      return DiaryEntry.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      // Here you may hit:
      // - one-per-day unique violation
      // - RLS violations
      throw Exception('Supabase saveEntry failed: ${e.message}');
    } catch (e) {
      throw Exception('saveEntry unexpected error: $e');
    }
  }
}
