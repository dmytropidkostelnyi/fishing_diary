/// Параметри проєкту Supabase (Project Settings → API Keys).
/// Publishable-ключ (або legacy anon-ключ) публічний за призначенням:
/// доступ до файлів обмежують політики Storage.
class SupabaseConfig {
  SupabaseConfig._();

  static const url = 'https://ujmvrshglueeavtjqvyb.supabase.co';
  static const publishableKey = 'sb_publishable_uJwt0gAZiMjDRcFc0fYQwA_ScNkkih0';

  /// Назва bucket'а з фото застосунку.
  static const bucket = 'fishing-diary';
}
