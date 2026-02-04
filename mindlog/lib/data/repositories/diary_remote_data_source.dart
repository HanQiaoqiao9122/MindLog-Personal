import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/diary_entry.dart';
import '../model/diary_schema.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRemoteDataSource {
  Future<List<DiaryEntry>> fetchEntries();

  Future<DiaryEntry> saveEntry({
    required String content,
    String? title,
    String? emoji,
    List<String>? tags,
  });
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
    }
  }

  @override
  Future<DiaryEntry> saveEntry({
    required String content,
    String? title,
    String? emoji,
    List<String>? tags,
  }) async {
    try {
      // NOTE: do NOT send user_id from client.
      // We'll set it in DB trigger by auth.uid().
      final payload = <String, dynamic>{
        'content': content,
        if (title != null) 'title': title,
        if (emoji != null) 'emoji': emoji,
        if (tags != null) 'tags': tags,
        // entry_date is also set by trigger (current_date) unless you decide to pass it.
      };

      final response = await _client
          .from(DiarySchema.table)
          .insert(payload)
          .select(DiarySchema.supabaseSelect)
          .single();

      return DiaryEntry.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('Supabase saveEntry failed: ${e.message}');
    }
  }
}
