import 'dart:convert';
import 'dart:io';

import 'package:fishing_diary/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

/// Перевіряє, що AppConfig отримує значення з конфігураційного файлу
/// середовища. Запуск:
///   flutter test --dart-define-from-file=env/dev.json
///   flutter test --dart-define-from-file=env/prod.json
/// Без параметрів діють значення за замовчуванням (dev).
void main() {
  Map<String, dynamic> readEnv(String name) =>
      jsonDecode(File('env/$name.json').readAsStringSync())
          as Map<String, dynamic>;

  test('env files define the same set of keys', () {
    final dev = readEnv('dev');
    final prod = readEnv('prod');
    expect(dev.keys.toSet(), prod.keys.toSet());
    // Щонайменше один параметр відрізняється між середовищами.
    expect(dev['APP_ENV'], isNot(prod['APP_ENV']));
    expect(dev['ENABLE_LOGGING'], isNot(prod['ENABLE_LOGGING']));
  });

  test('AppConfig matches the active environment file', () {
    final file = readEnv(AppConfig.isProd ? 'prod' : 'dev');
    expect(AppConfig.env, file['APP_ENV']);
    expect(AppConfig.appName, file['APP_NAME']);
    expect(AppConfig.enableLogging, file['ENABLE_LOGGING']);
    expect(AppConfig.showDebugTools, file['SHOW_DEBUG_TOOLS']);
    expect(AppConfig.sentryTracesSampleRate,
        double.parse(file['SENTRY_TRACES_SAMPLE_RATE'] as String));
    expect(AppConfig.label, AppConfig.isProd ? 'PROD' : 'DEV');
  });
}
