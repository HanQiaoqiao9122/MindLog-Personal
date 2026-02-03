import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _url = 'https://dcqxyjhfghzqxgzdqvip.supabase.co';
  static const String _anonKey =
      'sb_publishable_-ASvUJnGF5-6Tz8Uc86XiA_8fZFYYoM';

  static Future<void> initialize() async {
    await Supabase.initialize(url: _url, anonKey: _anonKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}
