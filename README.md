# Fishing Diary

Щоденник риболовлі: записи про виїзди, водойми, погодні умови, снасті та улов.
Цільова платформа — Web (Flutter, Firebase Auth / Firestore, Supabase Storage).

## Середовища (dev / prod)

Конфігурація передається з файлів `env/dev.json` та `env/prod.json`
(`lib/core/config/app_config.dart`), код редагувати не потрібно.

| Параметр | dev | prod |
|---|---|---|
| `APP_ENV` | development | production |
| `APP_NAME` | Fishing Diary (DEV) | Fishing Diary |
| `ENABLE_LOGGING` | true | false |
| `SHOW_DEBUG_TOOLS` | true | false |
| `SENTRY_TRACES_SAMPLE_RATE` | 1.0 | 0.2 |
| `SENTRY_DSN` | однаковий | однаковий |

```bash
flutter run -d chrome --dart-define-from-file=env/dev.json
flutter run -d chrome --release --dart-define-from-file=env/prod.json
flutter build web --release --dart-define-from-file=env/prod.json
flutter test --dart-define-from-file=env/dev.json
```

## CI/CD

`.github/workflows/ci_cd.yml` (GitHub Actions): `flutter analyze` → `flutter test`
→ `flutter build web` з `env/prod.json` → артефакт `build/web` → Firebase Hosting.

- push у `main` — prod-збірка і розгортання на основний сайт (канал `live`);
- pull request — лише перевірки та збірка;
- ручний запуск (Run workflow) — вибір `prod` або `dev` (dev іде в preview-канал).

Потрібен секрет репозиторію `FIREBASE_SERVICE_ACCOUNT_FISHING_DIARY_APP_1D2E8` — JSON-ключ сервісного
акаунта Firebase (`firebase init hosting:github` створює його автоматично).
