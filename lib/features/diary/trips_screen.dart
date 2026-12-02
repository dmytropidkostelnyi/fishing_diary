import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import 'bloc/diary_bloc.dart';
import 'bloc/settings_cubit.dart';
import 'bloc/trips_filter_cubit.dart';
import 'data/settings_repository.dart';
import 'models/diary_models.dart';
import 'trip_details_screen.dart';
import 'trip_form_screen.dart';
import 'widgets/diary_widgets.dart';

/// Журнал виїздів: пошук, фільтри, сортування та список на сліверах.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<TripsFilterCubit>().state.query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _open(Trip trip) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => TripDetailsScreen(tripId: trip.id)),
  );

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<DiaryBloc>().state;
    final filter = context.watch<TripsFilterCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final trips = filter.apply(
      diary.trips,
      settings.tripSort,
      diary.waterbodyName,
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Fishing Trips Log',
                  subtitle: 'All your trips, weather and catch in one place',
                  actionLabel: 'New Trip',
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const TripFormScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _searchController,
                  onChanged: context.read<TripsFilterCubit>().setQuery,
                  decoration: const InputDecoration(
                    hintText: 'Search by title, waterbody or fish species...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                _TripFilters(
                  trips: diary.trips,
                  waterbodies: diary.waterbodies,
                  filter: filter,
                  sort: settings.tripSort,
                  onReset: () {
                    _searchController.clear();
                    context.read<TripsFilterCubit>().reset();
                  },
                ),
                const SizedBox(height: 16),
                _Summary(trips: trips, unit: settings.weightUnit),
              ],
            ),
          ),
        ),
        if (diary.status == DiaryStatus.loading ||
            diary.status == DiaryStatus.initial)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (diary.status == DiaryStatus.failure)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyMessage(
              icon: Icons.error_outline,
              message: diary.message ?? 'Failed to load trips',
            ),
          )
        else if (trips.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyMessage(
              icon: Icons.search_off,
              message: filter.hasFilters
                  ? 'No trips match these filters'
                  : 'Your log is empty. Add your first trip!',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
            sliver: SliverList.separated(
              itemCount: trips.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _TripCard(
                trip: trips[index],
                waterbody: diary.waterbodyById(trips[index].waterbodyId),
                unit: settings.weightUnit,
                onTap: () => _open(trips[index]),
              ),
            ),
          ),
      ],
    );
  }
}

class _TripFilters extends StatelessWidget {
  final List<Trip> trips;
  final List<Waterbody> waterbodies;
  final TripsFilterState filter;
  final TripSort sort;
  final VoidCallback onReset;

  const _TripFilters({
    required this.trips,
    required this.waterbodies,
    required this.filter,
    required this.sort,
    required this.onReset,
  });

  static const _sortLabels = {
    TripSort.newest: 'Newest first',
    TripSort.oldest: 'Oldest first',
    TripSort.heaviestCatch: 'Heaviest catch',
    TripSort.bestRating: 'Best rating',
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TripsFilterCubit>();
    final exists = waterbodies.any((e) => e.id == filter.waterbodyId);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilterDropdown<String>(
          hint: 'Waterbody',
          width: 230,
          value: exists ? filter.waterbodyId : null,
          options: {for (final w in waterbodies) w.id: w.name},
          onChanged: cubit.setWaterbody,
        ),
        FilterDropdown<String>(
          hint: 'Species',
          width: 180,
          value: filter.species,
          options: {
            for (final s in {
              for (final t in trips) ...t.catches.map((c) => c.species),
            }.toList()..sort())
              s: s,
          },
          onChanged: cubit.setSpecies,
        ),
        FilterDropdown<String>(
          hint: 'Month',
          width: 180,
          value: filter.month,
          options: {
            for (final m in {
              for (final t in trips) TripsFilterState.monthKey(t.date),
            }.toList()..sort((a, b) => b.compareTo(a)))
              m: formatMonth(m),
          },
          onChanged: cubit.setMonth,
        ),
        FilterDropdown<WeatherCondition>(
          hint: 'Weather',
          value: filter.weather,
          options: {for (final w in WeatherCondition.values) w: w.label},
          onChanged: cubit.setWeather,
        ),
        FilterChip(
          label: const Text('With catch only'),
          selected: filter.onlyWithCatch,
          onSelected: cubit.setOnlyWithCatch,
          selectedColor: AppTheme.primary.withValues(alpha: 0.15),
          checkmarkColor: AppTheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        ),
        PopupMenuButton<TripSort>(
          tooltip: 'Sort',
          initialValue: sort,
          onSelected: context.read<SettingsCubit>().setTripSort,
          itemBuilder: (_) => [
            for (final e in _sortLabels.entries)
              PopupMenuItem(value: e.key, child: Text(e.value)),
          ],
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(_sortLabels[sort]!),
              ],
            ),
          ),
        ),
        if (filter.hasFilters)
          TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.close),
            label: const Text('Reset'),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  final List<Trip> trips;
  final WeightUnit unit;

  const _Summary({required this.trips, required this.unit});

  @override
  Widget build(BuildContext context) {
    final fish = trips.fold<int>(0, (s, t) => s + t.fishCount);
    final weight = trips.fold<double>(0, (s, t) => s + t.totalWeightKg);
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        InfoChip(
          icon: Icons.directions_boat_outlined,
          label: plural(trips.length, 'trip'),
        ),
        InfoChip(icon: Icons.set_meal_outlined, label: '$fish fish caught'),
        InfoChip(icon: Icons.scale_outlined, label: formatWeight(weight, unit)),
      ],
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  final Waterbody? waterbody;
  final WeightUnit unit;
  final VoidCallback onTap;

  const _TripCard({
    required this.trip,
    required this.waterbody,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final species = {for (final c in trip.catches) c.species}.join(', ');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: trip.photoUrls.isNotEmpty
                      ? AppNetworkImage(trip.photoUrls.first)
                      : waterbody == null
                      ? const ColoredBox(color: AppTheme.border)
                      : WaterbodyCover(waterbody: waterbody!, iconSize: 30),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            trip.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        RatingStars(rating: trip.rating, size: 16),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${waterbody?.name ?? 'Unknown water'} • ${formatDate(trip.date)} • ${formatHours(trip.durationHours)}',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        InfoChip(
                          icon: weatherIcon(trip.weather.condition),
                          label:
                              '${trip.weather.condition.label}, ${trip.weather.temperatureC}°C',
                          color: const Color(0xFF0288D1),
                        ),
                        InfoChip(
                          icon: Icons.set_meal_outlined,
                          label: trip.fishCount == 0
                              ? 'No catch'
                              : '${trip.fishCount} fish • ${formatWeight(trip.totalWeightKg, unit)}',
                          color: trip.fishCount == 0
                              ? AppTheme.textMuted
                              : AppTheme.primary,
                        ),
                        if (trip.photoUrls.isNotEmpty)
                          InfoChip(
                            icon: Icons.photo_library_outlined,
                            label: '${trip.photoUrls.length} photos',
                            color: const Color(0xFF6D4C41),
                          ),
                        if (species.isNotEmpty)
                          InfoChip(
                            icon: Icons.label_outline,
                            label: species,
                            color: const Color(0xFFE65100),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
