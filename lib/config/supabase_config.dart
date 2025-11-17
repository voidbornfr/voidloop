import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://hdpamrpcnqxccxlekont.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhkcGFtcnBjbnF4Y2N4bGVrb250Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI2NjEyNTMsImV4cCI6MjA3ODIzNzI1M30.QFUG7tod-yjk0Hh88b9Mu6VpZziWL28vGlLITp_l6xg';
  
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }
  
  static SupabaseClient get client => Supabase.instance.client;
}
