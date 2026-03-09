// lib/data/repositories/diary_remote_data_source.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/diary_ai_generation.dart';
import '../model/diary_entry.dart';
import '../model/diary_image.dart';
import '../model/diary_schema.dart';
import '../services/supabase_service.dart';

abstract class IDiaryRemoteDataSource {
  Future<List<DiaryEntry>> fetchEntries();

  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  });

  /// (Legacy) App-driven AI generation (should NOT be used in new flow).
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
  });

  /// Save user edits to AI draft (title/generatedBody) WITHOUT consuming an AI count.
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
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

  /// Update emoji without degrading status (AI entry stays AI entry)
  Future<DiaryEntry> updateEmoji({
    required DateTime entryDate,
    required String emoji,
  });

  /// Internally sets diaries.status = 'need_regenerate' for current auth.uid()
  /// p_clear_previous decides whether to clear title/generated_body before generation.
  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  });

  /// AI / webhook / edge function completion entrypoint.
  Future<DiaryEntry> completeAIGeneration({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? usedPreference,
    Map<String, dynamic>? structuredPatch,

    /// Only needed when backend uses service_role flow.
    String? userId,
  });

  /// UI helper: query whether AI content is ready.
  Future<Map<String, dynamic>?> getAIGenerationStatus({
    required DateTime entryDate,
  });

  /// Images table operations (DB enforces max 3 per diary)
  Future<DiaryImage> insertDiaryImage({
    required String diaryId,
    required String storagePath,
  });

  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId});

  Future<void> deleteDiaryImage({required String imageId});

  /// Delete diary row by entry_date (recommend RPC for auth.uid() safety)
  Future<void> deleteDiary({required DateTime entryDate});

  /// AI generation history (read)
  Future<List<DiaryAIGeneration>> fetchAIGenerations({required String diaryId});

  /// Recommended tags ordered by usage_count desc
  Future<List<String>> fetchRecommendedTags();
}

class SupabaseDiaryDataSource implements IDiaryRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  String _dateOnly(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data == null) {
      throw Exception('RPC returned null');
    }

    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);

    if (data is List) {
      if (data.isEmpty) {
        throw Exception('RPC returned empty list');
      }
      final first = data.first;
      if (first is Map<String, dynamic>) return first;
      if (first is Map) return Map<String, dynamic>.from(first);
    }

    throw Exception('Unexpected RPC response type: ${data.runtimeType}');
  }

  List<Map<String, dynamic>> _asMapList(dynamic data) {
    if (data == null) return <Map<String, dynamic>>[];

    if (data is List) {
      return data.map<Map<String, dynamic>>((e) {
        if (e is Map<String, dynamic>) return e;
        if (e is Map) return Map<String, dynamic>.from(e);
        throw Exception(
          'Unexpected list item type in RPC response: ${e.runtimeType}',
        );
      }).toList();
    }

    throw Exception('Unexpected RPC list response type: ${data.runtimeType}');
  }

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    try {
      final response = await _client
          .from(DiarySchema.table)
          .select(DiarySchema.supabaseSelect)
          .order('entry_date', ascending: false)
          .order('updated_at', ascending: false);

      return (response as List)
          .map((e) => DiaryEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Supabase fetchEntries failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  }) async {
    try {
      final res = await _client.rpc(
        'save_offline_draft',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_content': content,
          'p_emoji': emoji,
          'p_tags': tags,
          'p_structured_data': structuredData,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC save_offline_draft failed: ${e.message}');
    }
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
    try {
      final res = await _client.rpc(
        'upsert_with_ai',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_content': content,
          'p_emoji': emoji,
          'p_title': title,
          'p_used_preference': usedPreference,
          'p_generated_body': generatedBody,
          'p_tags': tags,
          'p_structured_data': structuredData,
          'p_structured_patch': structuredPatch,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC upsert_with_ai failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    try {
      final res = await _client.rpc(
        'update_review_entry',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_title': title,
          'p_generated_body': generatedBody,
          'p_structured_patch': structuredPatch,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC update_review_entry failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  }) async {
    try {
      final res = await _client.rpc(
        'finalize_entry',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_title': title,
          'p_final_body': finalBody,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC finalize_entry failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  }) async {
    try {
      final res = await _client.rpc(
        'update_tags',
        params: {'p_entry_date': _dateOnly(entryDate), 'p_tags': tags},
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC update_tags failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> updateEmoji({
    required DateTime entryDate,
    required String emoji,
  }) async {
    try {
      final res = await _client.rpc(
        'update_emoji',
        params: {'p_entry_date': _dateOnly(entryDate), 'p_emoji': emoji},
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC update_emoji failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  }) async {
    try {
      final res = await _client.rpc(
        'request_regenerate',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_clear_previous': clearPrevious,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC request_regenerate failed: ${e.message}');
    }
  }

  @override
  Future<DiaryEntry> completeAIGeneration({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? usedPreference,
    Map<String, dynamic>? structuredPatch,
    String? userId,
  }) async {
    try {
      final res = await _client.rpc(
        'complete_ai_generation',
        params: {
          'p_entry_date': _dateOnly(entryDate),
          'p_title': title,
          'p_generated_body': generatedBody,
          'p_used_preference': usedPreference,
          'p_structured_patch': structuredPatch,
          'p_user_id': userId,
        },
      );

      final row = _asMap(res);
      return DiaryEntry.fromJson(row);
    } on PostgrestException catch (e) {
      throw Exception('RPC complete_ai_generation failed: ${e.message}');
    }
  }

  @override
  Future<Map<String, dynamic>?> getAIGenerationStatus({
    required DateTime entryDate,
  }) async {
    try {
      final res = await _client.rpc(
        'get_ai_generation_status',
        params: {'p_entry_date': _dateOnly(entryDate)},
      );

      final rows = _asMapList(res);
      if (rows.isEmpty) return null;
      return rows.first;
    } on PostgrestException catch (e) {
      throw Exception('RPC get_ai_generation_status failed: ${e.message}');
    }
  }

  @override
  Future<DiaryImage> insertDiaryImage({
    required String diaryId,
    required String storagePath,
  }) async {
    try {
      final res = await _client
          .from('diary_images')
          .insert({'diary_id': diaryId, 'storage_path': storagePath})
          .select('id,user_id,diary_id,storage_path,created_at')
          .single();

      return DiaryImage.fromJson(Map<String, dynamic>.from(res));
    } on PostgrestException catch (e) {
      throw Exception('Insert diary image failed: ${e.message}');
    }
  }

  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) async {
    try {
      final res = await _client
          .from('diary_images')
          .select('id,user_id,diary_id,storage_path,created_at')
          .eq('diary_id', diaryId)
          .order('created_at', ascending: true);

      return (res as List)
          .map((e) => DiaryImage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Fetch diary images failed: ${e.message}');
    }
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) async {
    try {
      await _client.from('diary_images').delete().eq('id', imageId);
    } on PostgrestException catch (e) {
      throw Exception('Delete diary image failed: ${e.message}');
    }
  }

  @override
  Future<void> deleteDiary({required DateTime entryDate}) async {
    try {
      await _client.rpc(
        'delete_diary',
        params: {'p_entry_date': _dateOnly(entryDate)},
      );
    } on PostgrestException catch (e) {
      throw Exception('RPC delete_diary failed: ${e.message}');
    }
  }

  @override
  Future<List<DiaryAIGeneration>> fetchAIGenerations({
    required String diaryId,
  }) async {
    try {
      final res = await _client
          .from('diary_ai_generations')
          .select(
            'id,user_id,diary_id,entry_date,'
            'raw_content,raw_emoji,raw_tags,raw_structured_data,'
            'title,generated_body,used_preference,structured_patch,'
            'source_status_before,ai_count_after,created_at',
          )
          .eq('diary_id', diaryId)
          .order('created_at', ascending: false);

      return (res as List)
          .map(
            (e) =>
                DiaryAIGeneration.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Fetch AI generations failed: ${e.message}');
    }
  }

  @override
  Future<List<String>> fetchRecommendedTags() async {
    try {
      final res = await _client.rpc('get_my_tag_stats');

      return (res as List).map<String>((e) {
        final row = Map<String, dynamic>.from(e as Map);
        return row['tag'] as String;
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception('RPC get_my_tag_stats failed: ${e.message}');
    }
  }
}
