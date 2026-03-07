import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ISignupGuardRepository {
  Future<bool> checkEmailExists(String email);
}

class SignupGuardRepository implements ISignupGuardRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  @override
  Future<bool> checkEmailExists(String email) async {
    final res = await _supabase.functions.invoke(
      'check-email-exists',
      body: {'email': email},
    );

    if (res.data == null) {
      throw Exception('Failed to check email.');
    }

    final data = res.data as Map<String, dynamic>;
    return data['exists'] == true;
  }
}