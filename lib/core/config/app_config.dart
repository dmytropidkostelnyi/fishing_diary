/// Конфігурація середовища виконання (dev / prod).
///
/// Значення передаються під час запуску або збирання застосунку з окремих
/// конфігураційних файлів, без ручного редагування програмного коду:
///   flutter run -d chrome --dart-define-from-file=env/dev.json
///   flutter build web --release --dart-define-from-file=env/prod.json
///
/// Окремі параметри можна перевизначити через --dart-define, наприклад
///   --dart-define=ENABLE_LOGGING=true
/// За відсутності параметрів діють значення dev-середовища.
///
/// Усі ці значення потрапляють у клієнтську збірку і НЕ є секретами.
class AppConfig {
  AppConfig._();

  /// Назва середовища: development | production.
  static const env =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Назва застосунку (заголовок вкладки браузера).
  static const appName =
      String.fromEnvironment('APP_NAME', defaultValue: 'Fishing Diary (DEV)');

  /// Розширене логування в консоль.
  static const enableLogging =
      bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);

  /// Feature flag: інструменти розробника в профілі (тестова помилка Sentry).
  static const showDebugTools =
      bool.fromEnvironment('SHOW_DEBUG_TOOLS', defaultValue: true);

  /// Частка транзакцій, які Sentry записує для моніторингу продуктивності.
  static final double sentryTracesSampleRate = double.tryParse(
        const String.fromEnvironment(
          'SENTRY_TRACES_SAMPLE_RATE',
          defaultValue: '1.0',
        ),
      ) ??
      1.0;

  /// DSN Sentry — однаковий для обох середовищ (один проєкт Sentry,
  /// події розрізняються полем environment). Публічний за призначенням.
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');

  static bool get isProd => env == 'production';

  /// Короткий підпис середовища для інтерфейсу.
  static String get label => isProd ? 'PROD' : 'DEV';
}
