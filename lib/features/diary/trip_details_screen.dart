import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/dialogs.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/snackbar.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_network_image.dart';
import 'bloc/diary_bloc.dart';
import 'bloc/settings_cubit.dart';
import 'models/diary_models.dart';
import 'trip_form_screen.dart';
import 'waterbody_details_screen.dart';
import 'widgets/diary_widgets.dart';

/// Перегляд усієї інформації про виїзд: водойма, погода, снасті, улов.
class TripDetailsScreen extends StatelessWidget {
  final String tripId;

  const TripDetailsScreen({super.key, required this.tripId});

  Future<void> _delete(BuildContext context, Trip trip) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete trip?',
      message: '«${trip.title}» and its ${trip.catches.length} catch '
          'record(s) will be removed from your diary.',
    );
    if (confirmed && context.mounted) {
      context.read<DiaryBloc>().add(TripDeleted(trip.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = context.watch<SettingsCubit>().state.weightUnit;
    return BlocConsumer<DiaryBloc, DiaryState>(
      listenWhen: (previous, current) =>
          DiaryState.finished(previous, current, DiaryOperation.deleteTrip),
      listener: (context, state) {
        if (state.operationStatus == OperationStatus.success) {
          showAppSnackBar(context, state.message!);
          Navigator.pop(context);
        } else {
          showAppSnackBar(context, state.message!, isError: true);
        }
      },
      builder: (context, state) {
        final trip = state.tripById(tripId);
        if (trip == null) return const Scaffold();
        final waterbody = state.waterbodyById(trip.waterbodyId);
        final gear = state.gearOf(trip);

        final header = Container(
          decoration: cardDecoration(),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 180,
                width: double.infinity,
                child: trip.photoUrls.isNotEmpty
                    ? AppNetworkImage(trip.photoUrls.first)
                    : waterbody == null
                        ? const ColoredBox(color: AppTheme.border)
                        : WaterbodyCover(waterbody: waterbody, iconSize: 72),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(trip.title,
                              style: const TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.bold)),
                        ),
                        RatingStars(rating: trip.rating, size: 24),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DetailRow(
                        icon: Icons.place_outlined,
                        label: 'Waterbody',
                        value: waterbody?.name),
                    DetailRow(
                        icon: Icons.event_outlined,
                        label: 'Date',
                        value: '${formatDate(trip.date)}, ${formatTime(trip.date)}'),
                    DetailRow(
                        icon: Icons.timer_outlined,
                        label: 'Duration',
                        value: formatHours(trip.durationHours)),
                    DetailRow(
                        icon: weatherIcon(trip.weather.condition),
                        label: 'Weather',
                        value: '${trip.weather.condition.label}, '
                            '${trip.weather.temperatureC}°C, '
                            'wind ${trip.weather.windMs} m/s'
                            '${trip.weather.pressureHpa == null ? '' : ', ${trip.weather.pressureHpa} hPa'}'),
                    DetailRow(
                        icon: Icons.notes_outlined,
                        label: 'Notes',
                        value: trip.notes),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        AppButton(
                          label: 'Edit',
                          icon: Icons.edit_outlined,
                          expanded: false,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                                builder: (_) => TripFormScreen(trip: trip)),
                          ),
                        ),
                        AppButton(
                          label: 'Delete',
                          icon: Icons.delete_outline,
                          outlined: true,
                          expanded: false,
                          isLoading: state.isBusyWith(DiaryOperation.deleteTrip),
                          onPressed: () => _delete(context, trip),
                        ),
                        if (waterbody != null)
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => WaterbodyDetailsScreen(
                                    waterbodyId: waterbody.id),
                              ),
                            ),
                            icon: const Icon(Icons.water),
                            label: const Text('Open waterbody'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        final catchCard = Container(
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Catch',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  InfoChip(
                    icon: Icons.scale_outlined,
                    label: '${trip.fishCount} fish • '
                        '${formatWeight(trip.totalWeightKg, unit)}',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (trip.catches.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No fish caught on this trip.',
                      style: TextStyle(color: AppTheme.textMuted)),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: trip.catches.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = trip.catches[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: c.photoUrl == null
                          ? CircleAvatar(
                              backgroundColor:
                                  AppTheme.primary.withValues(alpha: 0.1),
                              child: const Icon(Icons.set_meal,
                                  color: AppTheme.primary),
                            )
                          : InkWell(
                              onTap: () => showDialog<void>(
                                context: context,
                                builder: (_) => Dialog(
                                  clipBehavior: Clip.antiAlias,
                                  child: AppNetworkImage(c.photoUrl!,
                                      fit: BoxFit.contain),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                    width: 56,
                                    height: 56,
                                    child: AppNetworkImage(c.photoUrl!)),
                              ),
                            ),
                      title: Text('${c.species}${c.count > 1 ? ' × ${c.count}' : ''}'),
                      subtitle: Text([
                        formatWeight(c.weightKg, unit),
                        if (c.lengthCm != null) '${c.lengthCm!.toStringAsFixed(0)} cm',
                        if (c.bait != null) 'bait: ${c.bait}',
                        if (c.released) 'released',
                      ].join(' • ')),
                    );
                  },
                ),
              const SizedBox(height: 16),
              const Text('Gear used',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (gear.isEmpty)
                const Text('Not specified', style: TextStyle(color: AppTheme.textMuted))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in gear)
                      Chip(
                        avatar: Icon(gearIcon(g.type), size: 18, color: AppTheme.primary),
                        label: Text(g.name),
                        backgroundColor: AppTheme.background,
                        side: const BorderSide(color: AppTheme.border),
                      ),
                  ],
                ),
            ],
          ),
        );

        // Фото з Firebase Storage — сітка GridView з посиланнями з документа.
        final photos = Container(
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Photos (${trip.photoUrls.length})',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (trip.photoUrls.isEmpty)
                const Text('No photos for this trip yet. Add them in Edit.',
                    style: TextStyle(color: AppTheme.textMuted))
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: trip.photoUrls.length,
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => Dialog(
                          clipBehavior: Clip.antiAlias,
                          child: AppNetworkImage(trip.photoUrls[index],
                              fit: BoxFit.contain),
                        ),
                      ),
                      child: AppNetworkImage(trip.photoUrls[index]),
                    ),
                  ),
                ),
            ],
          ),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Trip Details')),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      children: [
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: header),
                              const SizedBox(width: 24),
                              Expanded(flex: 5, child: catchCard),
                            ],
                          )
                        else ...[
                          header,
                          const SizedBox(height: 16),
                          catchCard,
                        ],
                        const SizedBox(height: 24),
                        photos,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
