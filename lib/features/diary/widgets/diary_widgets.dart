import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_network_image.dart';
import '../models/diary_models.dart';

BoxDecoration cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.border),
    );

/// Заголовок розділу з кнопкою дії праворуч.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: const TextStyle(color: AppTheme.textMuted)),
              ],
            ],
          ),
        ),
        if (actionLabel != null)
          FilledButton.icon(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add),
            label: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Повідомлення для порожнього списку або помилки.
class EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyMessage({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppTheme.textMuted.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppTheme.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Рядок «назва — значення» на екранах перегляду.
class DetailRow extends StatelessWidget {
  final String label;
  final String? value;
  final IconData? icon;

  const DetailRow({super.key, required this.label, this.value, this.icon});

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppTheme.primary),
            const SizedBox(width: 8),
          ],
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: AppTheme.textMuted)),
          ),
          Expanded(
            child: Text(value!,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

IconData waterbodyIcon(WaterbodyType type) => switch (type) {
      WaterbodyType.lake => Icons.water,
      WaterbodyType.river => Icons.waves,
      WaterbodyType.pond => Icons.water_drop_outlined,
      WaterbodyType.reservoir => Icons.landscape_outlined,
      WaterbodyType.paid => Icons.payments_outlined,
      WaterbodyType.sea => Icons.sailing_outlined,
    };

List<Color> _waterbodyColors(WaterbodyType type) => switch (type) {
      WaterbodyType.lake => const [Color(0xFF26A69A), Color(0xFF00695C)],
      WaterbodyType.river => const [Color(0xFF4FC3F7), Color(0xFF0277BD)],
      WaterbodyType.pond => const [Color(0xFF9CCC65), Color(0xFF33691E)],
      WaterbodyType.reservoir => const [Color(0xFF7986CB), Color(0xFF283593)],
      WaterbodyType.paid => const [Color(0xFFFFB74D), Color(0xFFE65100)],
      WaterbodyType.sea => const [Color(0xFF4DD0E1), Color(0xFF006064)],
    };

/// Обкладинка водойми: фото за посиланням або градієнт за типом.
class WaterbodyCover extends StatelessWidget {
  final Waterbody waterbody;
  final double iconSize;

  const WaterbodyCover({super.key, required this.waterbody, this.iconSize = 48});

  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _waterbodyColors(waterbody.type),
        ),
      ),
      child: Center(
        child: Icon(waterbodyIcon(waterbody.type),
            size: iconSize, color: Colors.white.withValues(alpha: 0.9)),
      ),
    );
    final url = waterbody.photoUrl;
    if (url == null || url.isEmpty) return placeholder;
    return AppNetworkImage(url, fallback: placeholder);
  }
}

IconData weatherIcon(WeatherCondition c) => switch (c) {
      WeatherCondition.sunny => Icons.wb_sunny_outlined,
      WeatherCondition.cloudy => Icons.cloud_outlined,
      WeatherCondition.rainy => Icons.umbrella_outlined,
      WeatherCondition.windy => Icons.air,
      WeatherCondition.foggy => Icons.foggy,
      WeatherCondition.snowy => Icons.ac_unit,
    };

IconData gearIcon(GearType t) => switch (t) {
      GearType.rod => Icons.phishing,
      GearType.reel => Icons.motion_photos_on_outlined,
      GearType.lure => Icons.set_meal_outlined,
      GearType.line => Icons.linear_scale,
      GearType.bait => Icons.bug_report_outlined,
      GearType.other => Icons.backpack_outlined,
    };

/// Оцінка виїзду зірочками (1–5).
class RatingStars extends StatelessWidget {
  final int rating;
  final double size;
  final ValueChanged<int>? onChanged;

  const RatingStars({super.key, required this.rating, this.size = 18, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: onChanged == null ? null : () => onChanged!(i),
            child: Icon(
              i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: const Color(0xFFFFB300),
            ),
          ),
      ],
    );
  }
}

/// Невелика «пігулка» з іконкою й текстом.
class InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const InfoChip({
    super.key,
    required this.icon,
    required this.label,
    this.color = AppTheme.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Випадний список-фільтр у вигляді «пігулки».
class FilterDropdown<T> extends StatelessWidget {
  final String hint;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;
  final double width;

  const FilterDropdown({
    super.key,
    required this.hint,
    required this.value,
    required this.options,
    required this.onChanged,
    this.width = 200,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: value == null
            ? Colors.white
            : AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: value == null ? AppTheme.border : AppTheme.primary),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: Text(hint),
          borderRadius: BorderRadius.circular(12),
          onChanged: onChanged,
          items: [
            DropdownMenuItem<T>(value: null, child: Text('$hint: all')),
            for (final entry in options.entries)
              DropdownMenuItem<T>(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }
}
