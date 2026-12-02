import '../../features/diary/data/settings_repository.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String formatHours(double h) =>
    h == h.roundToDouble() ? '${h.toInt()} h' : '${h.toStringAsFixed(1)} h';

/// Вага з урахуванням обраних у налаштуваннях одиниць.
String formatWeight(double kg, WeightUnit unit) => switch (unit) {
      WeightUnit.kg => '${kg.toStringAsFixed(kg >= 10 ? 1 : 2)} kg',
      WeightUnit.lb => '${(kg * 2.20462).toStringAsFixed(1)} lbs',
    };

double? parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// «1 trip», «3 trips».
String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

/// «2026-10» → «Oct 2026».
String formatMonth(String key) {
  final parts = key.split('-');
  return '${_months[int.parse(parts[1]) - 1]} ${parts[0]}';
}
