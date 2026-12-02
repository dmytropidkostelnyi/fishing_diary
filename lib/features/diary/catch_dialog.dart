import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_pick.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/app_text_field.dart';
import 'bloc/trip_editor_bloc.dart';
import 'models/diary_models.dart';

/// Діалог додавання або редагування улову (трофея) з фотографією.
/// Фото завантажується у сховище через TripEditorBloc форми виїзду.
Future<Catch?> showCatchDialog(BuildContext context, {Catch? initial}) {
  final bloc = context.read<TripEditorBloc>()..add(CatchPhotoReset(initial?.photoUrl));
  return showDialog<Catch>(
    context: context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _CatchDialog(initial: initial),
    ),
  );
}

class _CatchDialog extends StatefulWidget {
  final Catch? initial;
  const _CatchDialog({this.initial});

  @override
  State<_CatchDialog> createState() => _CatchDialogState();
}

class _CatchDialogState extends State<_CatchDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _species;
  late final TextEditingController _weight;
  late final TextEditingController _length;
  late final TextEditingController _count;
  late final TextEditingController _bait;
  late bool _released;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _species = TextEditingController(text: c?.species ?? '');
    _weight = TextEditingController(text: c?.weightKg.toString() ?? '');
    _length = TextEditingController(text: c?.lengthCm?.toString() ?? '');
    _count = TextEditingController(text: (c?.count ?? 1).toString());
    _bait = TextEditingController(text: c?.bait ?? '');
    _released = c?.released ?? false;
  }

  @override
  void dispose() {
    for (final c in [_species, _weight, _length, _count, _bait]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final bloc = context.read<TripEditorBloc>();
    final image = await pickImage();
    if (image != null) bloc.add(CatchPhotoAdded(image.bytes, image.name));
  }

  void _submit(String? photoUrl) {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      Catch(
        species: _species.text.trim(),
        weightKg: parseNumber(_weight.text)!,
        lengthCm: parseNumber(_length.text),
        count: parseNumber(_count.text)!.round(),
        released: _released,
        bait: _bait.text.trim().isEmpty ? null : _bait.text.trim(),
        photoUrl: photoUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<TripEditorBloc>().state;
    final photoUrl = editor.catchPhotoUrl;
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Catch' : 'Edit Catch'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Фото трофея
                InkWell(
                  onTap: editor.catchUploading ? null : _pickPhoto,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: editor.catchUploading
                        ? const Center(child: CircularProgressIndicator())
                        : photoUrl != null
                            ? AppNetworkImage(photoUrl)
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined,
                                      color: AppTheme.primary, size: 32),
                                  SizedBox(height: 6),
                                  Text('Upload trophy photo',
                                      style: TextStyle(color: AppTheme.primary)),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Species',
                  hint: 'e.g. Pike',
                  controller: _species,
                  validator: AppValidators.required('species', max: 40),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Weight',
                        suffixText: 'kg',
                        controller: _weight,
                        validator: AppValidators.number(min: 0.01, max: 200),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        label: 'Length',
                        suffixText: 'cm',
                        controller: _length,
                        validator:
                            AppValidators.number(min: 1, max: 400, optional: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(label: 'Bait', hint: 'e.g. Spinner', controller: _bait),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: AppTextField(
                        label: 'Count',
                        controller: _count,
                        validator: AppValidators.number(min: 1, max: 999),
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _released,
                  title: const Text('Released (catch & release)'),
                  onChanged: (v) => setState(() => _released = v ?? false),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: editor.catchUploading ? null : () => _submit(photoUrl),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
