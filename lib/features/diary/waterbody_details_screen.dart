import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/dialogs.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/snackbar.dart';
import '../../core/widgets/app_button.dart';
import 'bloc/diary_bloc.dart';
import 'bloc/settings_cubit.dart';
import 'models/diary_models.dart';
import 'trip_details_screen.dart';
import 'waterbody_form_screen.dart';
import 'widgets/diary_widgets.dart';

/// Перегляд водойми зі статистикою та списком виїздів на неї.
class WaterbodyDetailsScreen extends StatelessWidget {
  final String waterbodyId;

  const WaterbodyDetailsScreen({super.key, required this.waterbodyId});

  Future<void> _delete(BuildContext context, Waterbody w, int trips) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete waterbody?',
      message: trips == 0
          ? '«${w.name}» will be removed from your catalog.'
          : '«${w.name}» is used in $trips trip(s). '
              'It can be deleted only after those trips are removed.',
    );
    if (confirmed && context.mounted) {
      context.read<DiaryBloc>().add(WaterbodyDeleted(w.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = context.watch<SettingsCubit>().state.weightUnit;
    return BlocConsumer<DiaryBloc, DiaryState>(
      listenWhen: (previous, current) =>
          DiaryState.finished(previous, current, DiaryOperation.deleteWaterbody),
      listener: (context, state) {
        if (state.operationStatus == OperationStatus.success) {
          showAppSnackBar(context, state.message!);
          Navigator.pop(context);
        } else {
          showAppSnackBar(context, state.message!, isError: true);
        }
      },
      builder: (context, state) {
        final w = state.waterbodyById(waterbodyId);
        if (w == null) return const Scaffold();
        final trips = state.tripsAt(w.id)..sort((a, b) => b.date.compareTo(a.date));
        final fish = trips.fold<int>(0, (s, t) => s + t.fishCount);
        final weight = trips.fold<double>(0, (s, t) => s + t.totalWeightKg);

        return Scaffold(
          appBar: AppBar(title: const Text('Waterbody')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: cardDecoration(),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 200,
                            width: double.infinity,
                            child: WaterbodyCover(waterbody: w, iconSize: 80),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(w.name,
                                    style: const TextStyle(
                                        fontSize: 28, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 12),
                                DetailRow(
                                    icon: waterbodyIcon(w.type),
                                    label: 'Type',
                                    value: w.type.label),
                                DetailRow(
                                    icon: Icons.place_outlined,
                                    label: 'Region',
                                    value: w.region),
                                DetailRow(
                                    icon: Icons.notes_outlined,
                                    label: 'Description',
                                    value: w.description),
                                DetailRow(
                                    icon: Icons.my_location_outlined,
                                    label: 'Coordinates',
                                    value: w.hasLocation
                                        ? '${w.latitude!.toStringAsFixed(4)}, '
                                            '${w.longitude!.toStringAsFixed(4)}'
                                        : null),
                                const SizedBox(height: 12),
                                Wrap(spacing: 10, runSpacing: 8, children: [
                                  InfoChip(
                                      icon: Icons.directions_boat_outlined,
                                      label: plural(trips.length, 'trip')),
                                  InfoChip(
                                      icon: Icons.set_meal_outlined,
                                      label: '$fish fish'),
                                  InfoChip(
                                      icon: Icons.scale_outlined,
                                      label: formatWeight(weight, unit)),
                                ]),
                                const SizedBox(height: 20),
                                Wrap(spacing: 12, runSpacing: 12, children: [
                                  AppButton(
                                    label: 'Edit',
                                    icon: Icons.edit_outlined,
                                    expanded: false,
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                          builder: (_) =>
                                              WaterbodyFormScreen(waterbody: w)),
                                    ),
                                  ),
                                  AppButton(
                                    label: 'Delete',
                                    icon: Icons.delete_outline,
                                    outlined: true,
                                    expanded: false,
                                    isLoading: state
                                        .isBusyWith(DiaryOperation.deleteWaterbody),
                                    onPressed: () =>
                                        _delete(context, w, trips.length),
                                  ),
                                ]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Trips to this waterbody',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (trips.isEmpty)
                      const Text('No trips yet.',
                          style: TextStyle(color: AppTheme.textMuted))
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: trips.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final t = trips[index];
                          return Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            child: ListTile(
                              leading: Icon(weatherIcon(t.weather.condition),
                                  color: AppTheme.primary),
                              title: Text(t.title),
                              subtitle: Text('${formatDate(t.date)} • '
                                  '${t.fishCount} fish • '
                                  '${formatWeight(t.totalWeightKg, unit)}'),
                              trailing: RatingStars(rating: t.rating, size: 16),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                    builder: (_) => TripDetailsScreen(tripId: t.id)),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
