import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_pick.dart';
import '../auth/bloc/auth_bloc.dart';
import 'bloc/waterbody_editor_bloc.dart';
import 'data/storage_repository.dart';
import 'data/waterbodies_repository.dart';
import 'models/diary_models.dart';
import 'widgets/diary_widgets.dart';

/// Створення та редагування водойми (WaterbodyEditorBloc).
class WaterbodyFormScreen extends StatelessWidget {
  final Waterbody? waterbody;

  const WaterbodyFormScreen({super.key, this.waterbody});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WaterbodyEditorBloc(
        waterbodies: context.read<WaterbodiesRepository>(),
        storage: context.read<StorageRepository>(),
        uid: context.read<AuthBloc>().state.user!.id,
        initial: waterbody,
      ),
      child: _WaterbodyFormView(waterbody: waterbody),
    );
  }
}

class _WaterbodyFormView extends StatefulWidget {
  final Waterbody? waterbody;

  const _WaterbodyFormView({this.waterbody});

  @override
  State<_WaterbodyFormView> createState() => _WaterbodyFormViewState();
}

class _WaterbodyFormViewState extends State<_WaterbodyFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _region;
  late final TextEditingController _description;
  late final TextEditingController _lat;
  late final TextEditingController _lon;
  late WaterbodyType _type;

  bool get _isEdit => widget.waterbody != null;

  @override
  void initState() {
    super.initState();
    final w = widget.waterbody;
    _name = TextEditingController(text: w?.name ?? '');
    _region = TextEditingController(text: w?.region ?? '');
    _description = TextEditingController(text: w?.description ?? '');
    _lat = TextEditingController(text: w?.latitude?.toString() ?? '');
    _lon = TextEditingController(text: w?.longitude?.toString() ?? '');
    _type = w?.type ?? WaterbodyType.lake;
  }

  @override
  void dispose() {
    for (final c in [_name, _region, _description, _lat, _lon]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _orNull(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickCover() async {
    final bloc = context.read<WaterbodyEditorBloc>();
    final image = await pickImage();
    if (image != null) bloc.add(WaterbodyCoverPicked(image.bytes, image.name));
  }

  void _save() {
    final bloc = context.read<WaterbodyEditorBloc>();
    if (bloc.state.isBusy) return;
    if (!_formKey.currentState!.validate()) return;
    final waterbody = Waterbody(
      id: widget.waterbody?.id ?? '',
      name: _name.text.trim(),
      type: _type,
      region: _region.text.trim(),
      description: _orNull(_description),
      latitude: parseNumber(_lat.text),
      longitude: parseNumber(_lon.text),
    );
    bloc.add(
      _isEdit
          ? WaterbodyUpdateRequested(waterbody)
          : WaterbodyCreateRequested(waterbody),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WaterbodyEditorBloc, WaterbodyEditorState>(
      listener: (context, state) {
        if (state.status == WaterbodyEditorStatus.success) {
          showAppSnackBar(context, state.message!);
          Navigator.pop(context);
        } else if (state.message != null) {
          showAppSnackBar(context, state.message!, isError: true);
        }
      },
      builder: (context, state) {
        final preview = Waterbody(
          id: '',
          name: _name.text,
          type: _type,
          region: _region.text,
          photoUrl: state.coverUrl,
        );
        final saving = state.isBusy;
        final uploading = state.status == WaterbodyEditorStatus.uploading;
        return Scaffold(
          appBar: AppBar(
            title: Text(_isEdit ? 'Edit Waterbody' : 'New Waterbody'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Container(
                  decoration: cardDecoration(),
                  clipBehavior: Clip.antiAlias,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 180,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              WaterbodyCover(waterbody: preview, iconSize: 56),
                              if (uploading)
                                const ColoredBox(
                                  color: Colors.black38,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: Row(
                                  children: [
                                    if (state.coverUrl != null)
                                      IconButton.filledTonal(
                                        tooltip: 'Remove cover',
                                        onPressed: saving
                                            ? null
                                            : () => context
                                                  .read<WaterbodyEditorBloc>()
                                                  .add(WaterbodyCoverRemoved()),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: AppTheme.primary,
                                      ),
                                      onPressed: saving ? null : _pickCover,
                                      icon: const Icon(
                                        Icons.photo_camera_outlined,
                                      ),
                                      label: const Text('Upload cover'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppTextField(
                                label: 'Name',
                                controller: _name,
                                enabled: !saving,
                                validator: AppValidators.required('name'),
                              ),
                              const SizedBox(height: 16),
                              const Text('Type'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final t in WaterbodyType.values)
                                    ChoiceChip(
                                      avatar: Icon(waterbodyIcon(t), size: 18),
                                      label: Text(t.label),
                                      selected: _type == t,
                                      onSelected: saving
                                          ? null
                                          : (_) => setState(() => _type = t),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Region',
                                controller: _region,
                                enabled: !saving,
                                validator: AppValidators.required('region'),
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Description',
                                controller: _description,
                                enabled: !saving,
                                maxLines: 3,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: AppTextField(
                                      label: 'Latitude',
                                      hint: '49.84',
                                      controller: _lat,
                                      enabled: !saving,
                                      validator: AppValidators.number(
                                        min: -90,
                                        max: 90,
                                        optional: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: AppTextField(
                                      label: 'Longitude',
                                      hint: '24.03',
                                      controller: _lon,
                                      enabled: !saving,
                                      validator: AppValidators.number(
                                        min: -180,
                                        max: 180,
                                        optional: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Coordinates are used to load weather from Open-Meteo.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AppButton(
                                    label: 'Cancel',
                                    outlined: true,
                                    expanded: false,
                                    onPressed: saving
                                        ? null
                                        : () => Navigator.pop(context),
                                  ),
                                  const SizedBox(width: 12),
                                  AppButton(
                                    label: _isEdit ? 'Save Changes' : 'Create',
                                    icon: Icons.check,
                                    expanded: false,
                                    isLoading:
                                        state.status ==
                                        WaterbodyEditorStatus.saving,
                                    onPressed: uploading ? null : _save,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
