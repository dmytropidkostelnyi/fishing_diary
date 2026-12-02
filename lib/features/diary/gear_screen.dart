import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/dialogs.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/snackbar.dart';
import 'bloc/diary_bloc.dart';
import 'gear_form_dialog.dart';
import 'models/diary_models.dart';
import 'widgets/diary_widgets.dart';

/// Список снастей, згрупований за типом (ListView.builder).
class GearScreen extends StatefulWidget {
  const GearScreen({super.key});

  @override
  State<GearScreen> createState() => _GearScreenState();
}

class _GearScreenState extends State<GearScreen> {
  GearType? _type;

  Future<void> _showDetails(Gear gear) async {
    final bloc = context.read<DiaryBloc>();
    final trips = bloc.state.tripsWithGear(gear.id);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(gearIcon(gear.type), color: AppTheme.primary, size: 36),
        title: Text(gear.name),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DetailRow(label: 'Type', value: gear.type.label),
              DetailRow(label: 'Notes', value: gear.notes),
              DetailRow(label: 'Used in trips', value: '${trips.length}'),
              if (trips.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final t in trips) Chip(label: Text(t.title))],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Delete'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, 'edit'), child: const Text('Edit')),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      final edited = await showGearFormDialog(context, initial: gear);
      if (edited != null) bloc.add(GearSaved(edited));
    } else if (action == 'delete') {
      final ok = await showConfirmDialog(
        context,
        title: 'Delete gear?',
        message: trips.isEmpty
            ? '«${gear.name}» will be deleted.'
            : '«${gear.name}» will be deleted and removed from ${trips.length} trip(s).',
      );
      if (ok) bloc.add(GearDeleted(gear.id));
    }
  }

  Future<void> _create() async {
    final bloc = context.read<DiaryBloc>();
    final gear = await showGearFormDialog(context);
    if (gear != null) bloc.add(GearSaved(gear));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DiaryBloc, DiaryState>(
      listenWhen: (p, c) =>
          DiaryState.finished(p, c, DiaryOperation.saveGear) ||
          DiaryState.finished(p, c, DiaryOperation.deleteGear),
      listener: (context, state) => showAppSnackBar(context, state.message!,
          isError: state.operationStatus == OperationStatus.failure),
      builder: (context, state) {
        final items = state.gear.where((g) => _type == null || g.type == _type).toList()
          ..sort((a, b) {
            final byType = a.type.index.compareTo(b.type.index);
            return byType != 0 ? byType : a.name.compareTo(b.name);
          });
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'My Gear',
                    subtitle: '${state.gear.length} items in your tackle box',
                    actionLabel: 'Add Gear',
                    onAction: _create,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _type == null,
                        onSelected: (_) => setState(() => _type = null),
                      ),
                      for (final t in GearType.values)
                        ChoiceChip(
                          avatar: Icon(gearIcon(t), size: 18),
                          label: Text(
                              '${t.label} (${state.gear.where((g) => g.type == t).length})'),
                          selected: _type == t,
                          onSelected: (_) => setState(() => _type = t),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.status != DiaryStatus.ready
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? const EmptyMessage(
                          icon: Icons.backpack_outlined, message: 'No gear yet')
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final g = items[index];
                            final firstOfType =
                                index == 0 || items[index - 1].type != g.type;
                            final used = state.tripsWithGear(g.id).length;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (firstOfType)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(4, 16, 0, 8),
                                    child: Text('${g.type.label}s'.toUpperCase(),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            letterSpacing: 1.2,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMuted)),
                                  ),
                                Card(
                                  elevation: 0,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  color: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: const BorderSide(color: AppTheme.border),
                                  ),
                                  child: ListTile(
                                    onTap: () => _showDetails(g),
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          AppTheme.primary.withValues(alpha: 0.1),
                                      child: Icon(gearIcon(g.type),
                                          color: AppTheme.primary),
                                    ),
                                    title: Text(g.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    subtitle: g.notes == null ? null : Text(g.notes!),
                                    trailing: Text('used in ${plural(used, 'trip')}',
                                        style: const TextStyle(
                                            color: AppTheme.textMuted)),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
