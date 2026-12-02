import 'package:flutter/material.dart';

import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import 'models/diary_models.dart';
import 'widgets/diary_widgets.dart';

/// Діалог створення або редагування снасті. Повертає заповнений об'єкт.
Future<Gear?> showGearFormDialog(BuildContext context, {Gear? initial}) {
  return showDialog<Gear>(
    context: context,
    builder: (_) => _GearFormDialog(initial: initial),
  );
}

class _GearFormDialog extends StatefulWidget {
  final Gear? initial;
  const _GearFormDialog({this.initial});

  @override
  State<_GearFormDialog> createState() => _GearFormDialogState();
}

class _GearFormDialogState extends State<_GearFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _notes =
      TextEditingController(text: widget.initial?.notes ?? '');
  late GearType _type = widget.initial?.type ?? GearType.rod;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      Gear(
        id: widget.initial?.id ?? '',
        name: _name.text.trim(),
        type: _type,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Gear' : 'Edit Gear'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Name',
                controller: _name,
                validator: AppValidators.required('gear name'),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in GearType.values)
                    ChoiceChip(
                      avatar: Icon(gearIcon(t), size: 18),
                      label: Text(t.label),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              AppTextField(label: 'Notes', controller: _notes, maxLines: 2),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
