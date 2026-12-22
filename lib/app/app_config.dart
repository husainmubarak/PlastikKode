import 'package:flutter/material.dart';

abstract final class AppConfig {
  static const appName = 'PlastikKode';
  static const tagline = 'Kenali plastik, mulai dari kodenya.';

  // Supabase publishable key is intended for client applications.
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://vvisdpvukdubzezexthd.supabase.co',
  );
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_s5z6dhGVvk5ZzwLG8xG_tA_tdY2517T',
  );
}

abstract final class AppColors {
  static const forest = Color(0xFF145A3A);
  static const primary = Color(0xFF1F8A5B);
  static const emerald = Color(0xFF2DBE83);
  static const mint = Color(0xFFDDF5E8);
  static const background = Color(0xFFF6FBF7);
  static const text = Color(0xFF183126);
  static const secondary = Color(0xFF718279);
  static const white = Colors.white;
  static const border = Color(0xFFE5EEE8);
}
