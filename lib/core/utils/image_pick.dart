import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Обране користувачем зображення.
class PickedImage {
  final Uint8List bytes;
  final String name;
  const PickedImage(this.bytes, this.name);
}

/// Відкриває вибір зображення (на Web — системний діалог вибору файлу).
/// Зображення зменшується до 1600 px, щоб не перевищити ліміт сховища.
Future<PickedImage?> pickImage() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (file == null) return null;
  return PickedImage(await file.readAsBytes(), file.name);
}
