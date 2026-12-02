import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../auth/bloc/auth_bloc.dart';
import '../diary/bloc/diary_bloc.dart';
import '../diary/bloc/settings_cubit.dart';
import '../diary/data/settings_repository.dart';
import '../diary/models/diary_models.dart';
import '../diary/trip_details_screen.dart';
import '../diary/trip_form_screen.dart';
import '../diary/widgets/diary_widgets.dart';

const _chartColors = [
  Color(0xFF00796B),
  Color(0xFF0288D1),
  Color(0xFFFB8C00),
  Color(0xFF8E24AA),
];

/// Головна вкладка: останній виїзд, статистика, трофеї, снасті —
/// все обчислюється з поточного стану DiaryBloc.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiaryBloc>().state;
    final unit = context.watch<SettingsCubit>().state.weightUnit;
    final user = context.watch<AuthBloc>().state.user;

    if (state.status != DiaryStatus.ready) {
      return const Center(child: CircularProgressIndicator());
    }
    final trips = [...state.trips]..sort((a, b) => b.date.compareTo(a.date));
    final last = trips.isEmpty ? null : trips.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Welcome back, ${user?.name ?? 'Angler'}!',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute<void>(builder: (_) => const TripFormScreen())),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape:
                      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add),
                label: const Text('New Trip'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _LastTripBanner(trip: last, state: state, unit: unit),
          const SizedBox(height: 20),
          _SummaryTiles(trips: trips, unit: unit),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final statistics = _StatisticsCard(trips: trips);
              final side = Column(
                children: [
                  _TrophiesCard(trips: trips, unit: unit),
                  const SizedBox(height: 20),
                  _GearCard(gear: state.gear),
                ],
              );
              // На вузькому екрані картки розміщуються одна під одною.
              if (constraints.maxWidth < 860) {
                return Column(
                    children: [statistics, const SizedBox(height: 20), side]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: statistics),
                  const SizedBox(width: 24),
                  Expanded(flex: 5, child: side),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const Text('Recent trips',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: math.min(trips.length, 8),
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final t = trips[index];
                final w = state.waterbodyById(t.waterbodyId);
                return SizedBox(
                  width: 260,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (_) => TripDetailsScreen(tripId: t.id))),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              if (w != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: WaterbodyCover(waterbody: w, iconSize: 18)),
                                ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(t.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ]),
                            const Spacer(),
                            Text('${w?.name ?? ''} • ${formatDate(t.date)}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.textMuted)),
                            const SizedBox(height: 6),
                            Row(children: [
                              RatingStars(rating: t.rating, size: 14),
                              const Spacer(),
                              Text('${t.fishCount} fish',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.primary)),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Віджети «Всього виїздів», «Загальна вага улову», «Топ трофей» (FR5).
class _SummaryTiles extends StatelessWidget {
  final List<Trip> trips;
  final WeightUnit unit;

  const _SummaryTiles({required this.trips, required this.unit});

  @override
  Widget build(BuildContext context) {
    final weight = trips.fold<double>(0, (s, t) => s + t.totalWeightKg);
    Catch? top;
    for (final t in trips) {
      for (final c in t.catches) {
        if (top == null || c.weightKg > top.weightKg) top = c;
      }
    }
    final tiles = [
      _tile(Icons.directions_boat_outlined, 'Total trips', '${trips.length}'),
      _tile(Icons.scale_outlined, 'Total catch weight', formatWeight(weight, unit)),
      _tile(Icons.emoji_events_outlined, 'Top trophy',
          top == null ? '—' : '${top.species}, ${formatWeight(top.weightKg, unit)}'),
    ];
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 700
          ? Row(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(child: tiles[i]),
                ],
              ],
            )
          : Column(
              children: [
                for (final t in tiles)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: t),
              ],
            ),
    );
  }

  Widget _tile(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                  const SizedBox(height: 2),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _LastTripBanner extends StatelessWidget {
  final Trip? trip;
  final DiaryState state;
  final WeightUnit unit;

  const _LastTripBanner({required this.trip, required this.state, required this.unit});

  @override
  Widget build(BuildContext context) {
    final w = trip == null ? null : state.waterbodyById(trip!.waterbodyId);
    return Container(
      height: 170,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (w != null) WaterbodyCover(waterbody: w, iconSize: 0),
          Image.network(
            'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1400&q=80',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.1),
                  Colors.black.withValues(alpha: 0.6),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  w?.name ?? 'No trips yet',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  trip == null
                      ? 'Add your first fishing trip'
                      : 'Last trip: ${formatDate(trip!.date)} • '
                          '${trip!.weather.condition.label}, ${trip!.weather.temperatureC}°C • '
                          '${trip!.fishCount} fish, ${formatWeight(trip!.totalWeightKg, unit)}',
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatisticsCard extends StatelessWidget {
  final List<Trip> trips;
  const _StatisticsCard({required this.trips});

  @override
  Widget build(BuildContext context) {
    // Кількість риби за останні 6 місяців.
    final now = DateTime.now();
    final months = [
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i),
    ];
    final perMonth = [
      for (final m in months)
        trips
            .where((t) => t.date.year == m.year && t.date.month == m.month)
            .fold<int>(0, (s, t) => s + t.fishCount),
    ];
    // Улов за видами (топ-3 + інші).
    final bySpecies = <String, int>{};
    for (final t in trips) {
      for (final c in t.catches) {
        bySpecies[c.species] = (bySpecies[c.species] ?? 0) + c.count;
      }
    }
    final sorted = bySpecies.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(3).toList();
    final other = sorted.skip(3).fold<int>(0, (s, e) => s + e.value);
    final slices = [
      for (final e in top) MapEntry(e.key, e.value),
      if (other > 0) MapEntry('Other', other),
    ];
    final total = slices.fold<int>(0, (s, e) => s + e.value);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fish by Month',
                        style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 125,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < months.length; i++)
                            _ChartColumn(
                              ratio: perMonth[i] / math.max(1, perMonth.reduce(math.max)),
                              count: '${perMonth[i]}',
                              label: formatDate(months[i]).substring(0, 3),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Catch by Species',
                        style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                    const SizedBox(height: 14),
                    Center(
                      child: SizedBox(
                        width: 115,
                        height: 115,
                        child: CustomPaint(
                          painter: _DonutPainter([
                            for (final e in slices) e.value / math.max(1, total),
                          ]),
                          child: Center(
                            child: Text('$total\nfish',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, height: 1.1)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < slices.length; i++)
                _LegendItem(
                  color: _chartColors[i],
                  text: '${slices[i].key} '
                      '(${(slices[i].value * 100 / math.max(1, total)).round()}%)',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrophiesCard extends StatelessWidget {
  final List<Trip> trips;
  final WeightUnit unit;
  const _TrophiesCard({required this.trips, required this.unit});

  @override
  Widget build(BuildContext context) {
    // Найважча риба кожного виду, три найбільші трофеї.
    final best = <String, Catch>{};
    for (final t in trips) {
      for (final c in t.catches) {
        if ((best[c.species]?.weightKg ?? 0) < c.weightKg) best[c.species] = c;
      }
    }
    final trophies = best.values.toList()
      ..sort((a, b) => b.weightKg.compareTo(a.weightKg));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top Trophies',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: i < trophies.length
                      ? _MiniCard(
                          icon: Icons.emoji_events_outlined,
                          color: _chartColors[i],
                          title: 'Largest ${trophies[i].species}',
                          value: formatWeight(trophies[i].weightKg, unit),
                        )
                      : const _MiniCard(
                          icon: Icons.emoji_events_outlined,
                          color: AppTheme.textMuted,
                          title: '—',
                          value: 'no data'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GearCard extends StatelessWidget {
  final List<Gear> gear;
  const _GearCard({required this.gear});

  @override
  Widget build(BuildContext context) {
    int count(GearType t) => gear.where((g) => g.type == t).length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('My Gear',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, t) in [GearType.rod, GearType.reel, GearType.lure].indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _MiniCard(
                    icon: gearIcon(t),
                    color: AppTheme.primary,
                    title: '${t.label}s: ${count(t)}',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? value;

  const _MiniCard({required this.icon, required this.color, required this.title, this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 10),
          Text(title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          if (value != null) ...[
            const SizedBox(height: 2),
            Text(value!, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
          ],
        ],
      ),
    );
  }
}

class _ChartColumn extends StatelessWidget {
  final double ratio;
  final String count;
  final String label;

  const _ChartColumn({required this.ratio, required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.maxHeight - 38;
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(count,
                style: const TextStyle(
                    fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primary)),
            const SizedBox(height: 4),
            Container(
              width: 14,
              height: math.max(2, maxH * ratio),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppTheme.primaryLight, AppTheme.primary],
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
          ],
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> fractions;
  _DonutPainter(this.fractions);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2), radius: size.width / 2 - 8);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    if (fractions.isEmpty) {
      canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = AppTheme.border);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final sweep = fractions[i] * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, false, paint..color = _chartColors[i]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.fractions != fractions;
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
      ],
    );
  }
}
