import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import 'bloc/diary_bloc.dart';
import 'bloc/settings_cubit.dart';
import 'models/diary_models.dart';
import 'waterbody_details_screen.dart';
import 'waterbody_form_screen.dart';
import 'widgets/diary_widgets.dart';

/// Каталог водойм: сітка (GridView.builder) або список (ListView.separated).
class WaterbodiesScreen extends StatefulWidget {
  const WaterbodiesScreen({super.key});

  @override
  State<WaterbodiesScreen> createState() => _WaterbodiesScreenState();
}

class _WaterbodiesScreenState extends State<WaterbodiesScreen> {
  // Пошук і фільтр типу — ефемерний стан цього екрана (setState).
  String _query = '';
  WaterbodyType? _type;

  void _open(Waterbody w) => Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => WaterbodyDetailsScreen(waterbodyId: w.id)),
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiaryBloc>().state;
    final isGrid = context.watch<SettingsCubit>().state.waterbodiesGrid;
    final text = _query.trim().toLowerCase();
    final items = state.waterbodies
        .where((w) =>
            (_type == null || w.type == _type) &&
            (text.isEmpty ||
                w.name.toLowerCase().contains(text) ||
                w.region.toLowerCase().contains(text)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    Widget body;
    if (state.status != DiaryStatus.ready) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items.isEmpty) {
      body = const EmptyMessage(
          icon: Icons.water_outlined, message: 'No waterbodies found');
    } else if (isGrid) {
      body = GridView.builder(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 300,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.95,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) => _WaterbodyTile(
          waterbody: items[index],
          trips: state.tripsAt(items[index].id).length,
          onTap: () => _open(items[index]),
        ),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final w = items[index];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: ListTile(
              onTap: () => _open(w),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                    width: 52, height: 52, child: WaterbodyCover(waterbody: w, iconSize: 24)),
              ),
              title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${w.type.label} • ${w.region}'),
              trailing: Text(plural(state.tripsAt(w.id).length, 'trip'),
                  style: const TextStyle(color: AppTheme.textMuted)),
            ),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Waterbodies Catalog',
                subtitle: 'Lakes, rivers and ponds you fish at',
                actionLabel: 'Add Waterbody',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => const WaterbodyFormScreen()),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search by name or region...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    tooltip: isGrid ? 'Show as list' : 'Show as grid',
                    onPressed: context.read<SettingsCubit>().toggleWaterbodiesView,
                    icon: Icon(isGrid
                        ? Icons.view_list_outlined
                        : Icons.grid_view_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _type == null,
                    onSelected: (_) => setState(() => _type = null),
                  ),
                  for (final t in WaterbodyType.values)
                    ChoiceChip(
                      avatar: Icon(waterbodyIcon(t), size: 18),
                      label: Text(t.label),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}

class _WaterbodyTile extends StatelessWidget {
  final Waterbody waterbody;
  final int trips;
  final VoidCallback onTap;

  const _WaterbodyTile({
    required this.waterbody,
    required this.trips,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: SizedBox(width: double.infinity, child: WaterbodyCover(waterbody: waterbody))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(waterbody.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${waterbody.type.label} • ${waterbody.region}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
                  const SizedBox(height: 8),
                  InfoChip(icon: Icons.directions_boat_outlined, label: plural(trips, 'trip')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
