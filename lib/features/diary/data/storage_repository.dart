import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'diary_failure.dart';

/// Контракт хмарного файлового сховища.
abstract interface class StorageRepository {
  /// Завантажує зображення у [folder] і повертає посилання на нього.
  Future<String> uploadImage({
    required String folder,
    required Uint8List bytes,
    required String fileName,
  });

  /// Видаляє файл за посиланням, отриманим з [uploadImage].
  Future<void> deleteByUrl(String url);
}

/// Реалізація на Supabase Storage (безкоштовний план, public bucket).
/// Авторизацію виконує Firebase, тому до Supabase застосунок звертається
/// з публічним anon-ключем, а доступ обмежують політики bucket'а.
/// Шляхи файлів: users/{uid}/...
class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository(
    SupabaseClient client, {
    this.bucket = 'fishing-diary',
  }) : _client = client;

  final SupabaseClient _client;
  final String bucket;

  static const _maxBytes = 5 * 1024 * 1024;

  StorageFileApi get _files => _client.storage.from(bucket);

  @override
  Future<String> uploadImage({
    required String folder,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (bytes.length > _maxBytes) {
      throw const DiaryFailure('The image is too large (max 5 MB).');
    }
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'jpg';
    final path = '$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
    try {
      await _files.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: _contentType(ext)),
      );
      // Bucket публічний — посилання постійне й не потребує токена.
      return _files.getPublicUrl(path);
    } on StorageException catch (e) {
      throw DiaryFailure(
        e.statusCode == '403'
            ? 'You are not allowed to upload this file.'
            : 'Failed to upload the image.',
      );
    } on Exception {
      throw const DiaryFailure(
        'Failed to upload the image. Check your connection.',
      );
    }
  }

  @override
  Future<void> deleteByUrl(String url) async {
    // .../storage/v1/object/public/<bucket>/<path>
    final marker = '/object/public/$bucket/';
    final i = url.indexOf(marker);
    if (i < 0) return;
    try {
      await _files.remove([
        Uri.decodeComponent(url.substring(i + marker.length)),
      ]);
    } on Exception {
      // Файл уже видалено — ігноруємо.
    }
  }

  static String _contentType(String ext) => switch (ext) {
    'png' => 'image/png',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
