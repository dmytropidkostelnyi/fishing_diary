import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Стилізована кнопка дії (заповнена або контурна) зі станом завантаження.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final IconData? icon;
  final bool expanded;
  final bool isLoading;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.icon,
    this.expanded = true,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final callback = isLoading ? null : onPressed;
    final Widget content = isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: outlined ? AppTheme.primary : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Text(
                label,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          );

    final Widget button = outlined
        ? OutlinedButton(
            onPressed: callback,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: shape,
            ),
            child: content,
          )
        : ElevatedButton(
            onPressed: callback,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.6),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: shape,
              elevation: 0,
            ),
            child: content,
          );

    return SizedBox(
      width: expanded ? double.infinity : null,
      height: 48,
      child: button,
    );
  }
}
