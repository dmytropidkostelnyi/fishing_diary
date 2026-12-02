import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_network_image.dart';

/// Набір готових зображень профілю з HTTPS-посиланнями (з лабораторної №4).
const kAvatarUrls = [
  'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
  'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200',
  'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200',
  'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200',
];

/// Кругле фото користувача з літерою імені як запасним варіантом.
class UserAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double radius;

  const UserAvatar({super.key, this.url, required this.name, this.radius = 36});

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.primary,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'A',
        style: TextStyle(
            fontSize: radius * 0.8, color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
    if (url == null) return fallback;
    return ClipOval(
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: AppNetworkImage(url!, fallback: fallback),
      ),
    );
  }
}

/// Значення, яке повертає діалог, якщо користувач обрав «Upload from device».
const kUploadFromDevice = 'upload';

Future<String?> showAvatarPicker(BuildContext context, String name) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Choose Avatar Photo'),
      contentPadding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [
            for (final u in kAvatarUrls)
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(ctx, u),
                child: UserAvatar(url: u, name: name),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pop(ctx, kUploadFromDevice),
            icon: const Icon(Icons.upload_outlined),
            label: const Text('Upload from device'),
          ),
        ),
      ],
    ),
  );
}
