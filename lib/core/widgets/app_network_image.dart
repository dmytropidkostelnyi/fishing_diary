import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Зображення з мережі (Firebase Storage). На Web, якщо сервер не дозволяє
/// CORS для canvas, Flutter відображає його звичайним елементом <img>.
class AppNetworkImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget? fallback;

  const AppNetworkImage(this.url, {super.key, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(
              color: AppTheme.background,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
      errorBuilder: (_, _, _) =>
          fallback ??
          const ColoredBox(
            color: AppTheme.background,
            child: Center(
                child: Icon(Icons.broken_image_outlined, color: AppTheme.textMuted)),
          ),
    );
  }
}
