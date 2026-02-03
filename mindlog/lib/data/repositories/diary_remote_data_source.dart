import 'package:supabase_flutter/supabase_flutter.dart';
import '../model/diary_entry.dart';
import '../model/diary_schema.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRemoteDataSource {
  Future<List<DiaryEntry>> fetchEntries();
  Future<DiaryEntry> saveEntry(String content);
}

class SupabaseDiaryDataSource implements IDiaryRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    try {
      final response = await _client
          .from(DiarySchema.table)
          .select(DiarySchema.supabaseSelect)
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => DiaryEntry.fromJson(data as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Supabase fetchEntries failed: ${e.message}');
    } catch (e) {
      throw Exception('fetchEntries unexpected error: $e');
    }
  }

  @override
  Future<DiaryEntry> saveEntry(String content) async {
    try {
      final response = await _client
          .from(DiarySchema.table)
          .insert({'content': content})
          .select(DiarySchema.supabaseSelect)
          .single();

      return DiaryEntry.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('Supabase saveEntry failed: ${e.message}');
    } catch (e) {
      throw Exception('saveEntry unexpected error: $e');
    }
  }
}
