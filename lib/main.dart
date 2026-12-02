import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_scope.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/diary/data/gear_repository.dart';
import 'features/diary/data/settings_repository.dart';
import 'features/diary/data/storage_repository.dart';
import 'features/diary/data/trips_repository.dart';
import 'features/diary/data/user_data_repository.dart';
import 'features/diary/data/waterbodies_repository.dart';
import 'features/diary/data/weather_repository.dart';
import 'features/profile/change_password_screen.dart';
import 'firebase_options.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Логування середовища (вмикається параметром ENABLE_LOGGING).
  if (AppConfig.enableLogging) {
    debugPrint(
      'Fishing Diary started: env=${AppConfig.env}, '
      'app="${AppConfig.appName}", '
      'debugTools=${AppConfig.showDebugTools}, '
      'sentryTraces=${AppConfig.sentryTracesSampleRate}',
    );
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Supabase використовується лише як файлове сховище (Storage).
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  // Cloud Firestore з локальним кешем: дані доступні й без мережі.
  final db = FirebaseFirestore.instance
    ..settings = const Settings(persistenceEnabled: true);
  // SharedPreferences лишається для налаштувань застосунку на пристрої.
  final prefs = await SharedPreferences.getInstance();

  await SentryFlutter.init(
    (options) {
      options.dsn = AppConfig.sentryDsn;
      options.environment = AppConfig.env;
      options.tracesSampleRate = AppConfig.sentryTracesSampleRate;
    },
    appRunner: () => runApp(
      AppScope(
        repositories: AppRepositories(
          auth: FirebaseAuthRepository(),
          trips: FirestoreTripsRepository(db),
          waterbodies: FirestoreWaterbodiesRepository(db),
          gear: FirestoreGearRepository(db),
          userData: FirestoreUserDataRepository(db),
          storage: SupabaseStorageRepository(
            Supabase.instance.client,
            bucket: SupabaseConfig.bucket,
          ),
          weather: OpenMeteoWeatherRepository(),
          settings: PrefsSettingsRepository(prefs),
        ),
        child: const FishingDiaryApp(),
      ),
    ),
  );
}

class FishingDiaryApp extends StatelessWidget {
  const FishingDiaryApp({super.key, this.observers});

  /// Можна передати власні спостерігачі (наприклад, у тестах).
  final List<NavigatorObserver>? observers;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Назва береться з конфігурації середовища (dev/prod).
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // У не-production середовищі показуємо банер DEV.
      builder: (context, child) => AppConfig.isProd
          ? child!
          : Banner(
              message: AppConfig.label,
              location: BannerLocation.topEnd,
              child: child!,
            ),
      home: const AuthGate(),
      routes: {
        '/register': (_) => const RegisterScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/change-password': (_) => const ChangePasswordScreen(),
      },
      navigatorObservers:
          observers ??
          [FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance)],
    );
  }
}