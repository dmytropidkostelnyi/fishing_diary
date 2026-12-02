import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/utils/image_pick.dart';
import '../../core/widgets/app_network_image.dart';
import '../auth/bloc/auth_bloc.dart';
import 'bloc/diary_bloc.dart';
import 'bloc/trip_editor_bloc.dart';
import 'bloc/weather_cubit.dart';
import 'catch_dialog.dart';
import 'data/storage_repository.dart';
import 'data/trips_repository.dart';
import 'data/weather_repository.dart';
import 'models/diary_models.dart';
import 'widgets/diary_widgets.dart';

/// Створення нового або редагування наявного виїзду.
/// Збереження та фото керуються TripEditorBloc, погода — WeatherCubit.
class TripFormScreen extends StatelessWidget {
  final Trip? trip;

  const TripFormScreen({super.key, this.trip});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => TripEditorBloc(
            trips: context.read<TripsRepository>(),
            storage: context.read<StorageRepository>(),
            uid: context.read<AuthBloc>().state.user!.id,
            initial: trip,
          ),
        ),
        BlocProvider(
          create: (context) => WeatherCubit(context.read<WeatherRepository>()),
        ),
      ],
      child: _TripFormView(trip: trip),
    );
  }
}

class _TripFormView extends StatefulWidget {
  final Trip? trip;

  const _TripFormView({this.trip});

  @override
  State<_TripFormView> createState() => _TripFormViewState();
}

class _TripFormViewState extends State<_TripFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _duration;
  late final TextEditingController _temperature;
  late final TextEditingController _wind;
  late final TextEditingController _pressure;
  late final TextEditingController _notes;

  // Значення полів форми — ефемерний стан цього екрана.
  String? _waterbodyId;
  late DateTime _date;
  late WeatherCondition _condition;
  late Set<String> _gearIds;
  late List<Catch> _catches;
  late int _rating;

  bool get _isEdit => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    _title = TextEditingController(text: t?.title ?? '');
    _duration = TextEditingController(
      text: t == null ? '4' : t.durationHours.toString().replaceAll('.0', ''),
    );
    _temperature = TextEditingController(
      text: (t?.weather.temperatureC ?? 15).toString(),
    );
    _wind = TextEditingController(text: (t?.weather.windMs ?? 2).toString());
    _pressure = TextEditingController(
      text: t?.weather.pressureHpa?.toString() ?? '',
    );
    _notes = TextEditingController(text: t?.notes ?? '');
    _waterbodyId = t?.waterbodyId;
    _date = t?.date ?? DateTime.now();
    _condition = t?.weather.condition ?? WeatherCondition.sunny;
    _gearIds = {...?t?.gearIds};
    _catches = [...?t?.catches];
    _rating = t?.rating ?? 3;
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _duration,
      _temperature,
      _wind,
      _pressure,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    setState(() {
      _date = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _date.hour,
        time?.minute ?? _date.minute,
      );
    });
  }

  Future<void> _editCatch([int? index]) async {
    final result = await showCatchDialog(
      context,
      initial: index == null ? null : _catches[index],
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _catches.add(result);
      } else {
        _catches[index] = result;
      }
    });
  }

  Future<void> _addPhoto() async {
    final bloc = context.read<TripEditorBloc>();
    final image = await pickImage();
    if (image != null) bloc.add(TripPhotoAdded(image.bytes, image.name));
  }

  void _fetchWeather(DiaryState diary) {
    final waterbody = diary.waterbodyById(_waterbodyId ?? '');
    if (waterbody == null) {
      showAppSnackBar(context, 'Select a waterbody first.', isError: true);
      return;
    }
    context.read<WeatherCubit>().fetch(waterbody, _date);
  }

  /// Підставляє погоду, отриману з Open-Meteo, у поля форми.
  void _applyWeather(Weather w) {
    setState(() => _condition = w.condition);
    _temperature.text = '${w.temperatureC}';
    _wind.text = '${w.windMs}';
    _pressure.text = w.pressureHpa?.toString() ?? '';
    showAppSnackBar(
      context,
      'Weather loaded: ${w.condition.label}, ${w.temperatureC}°C, '
      '${w.windMs} m/s${w.pressureHpa == null ? '' : ', ${w.pressureHpa} hPa'}',
    );
  }

  void _save() {
    final bloc = context.read<TripEditorBloc>();
    if (bloc.state is TripSaving || bloc.state.isUploading) return;
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final base = widget.trip;
    final trip = Trip(
      id: base?.id ?? '',
      title: _title.text.trim(),
      waterbodyId: _waterbodyId!,
      date: _date,
      durationHours: parseNumber(_duration.text)!,
      weather: Weather(
        condition: _condition,
        temperatureC: parseNumber(_temperature.text)!.round(),
        windMs: parseNumber(_wind.text)!.round(),
        pressureHpa: parseNumber(_pressure.text)?.round(),
      ),
      gearIds: _gearIds.toList(),
      catches: _catches,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      rating: _rating,
      createdAt: base?.createdAt ?? now,
      modifiedAt: now,
    );
    bloc.add(_isEdit ? TripUpdateRequested(trip) : TripCreateRequested(trip));
  }

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(24),
    decoration: cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiaryBloc>().state;
    final weatherState = context.watch<WeatherCubit>().state;
    return MultiBlocListener(
      listeners: [
        BlocListener<TripEditorBloc, TripEditorState>(
          listener: (context, editor) {
            if (editor is TripSaveSuccess) {
              showAppSnackBar(context, editor.message);
              Navigator.pop(context);
            } else if (editor is TripSaveError) {
              showAppSnackBar(context, editor.message, isError: true);
            } else if (editor is TripEditing && editor.photoError != null) {
              showAppSnackBar(context, editor.photoError!, isError: true);
            }
          },
        ),
        BlocListener<WeatherCubit, WeatherState>(
          listener: (context, weather) {
            if (weather.status == WeatherStatus.loaded) {
              _applyWeather(weather.weather!);
            } else if (weather.status == WeatherStatus.failure) {
              showAppSnackBar(context, weather.message!, isError: true);
            }
          },
        ),
      ],
      child: BlocBuilder<TripEditorBloc, TripEditorState>(
        builder: (context, editor) {
          final saving = editor is TripSaving;
          final waterbodyExists = state.waterbodies.any(
            (e) => e.id == _waterbodyId,
          );

          final general = _section('General', [
            AppTextField(
              label: 'Trip title',
              controller: _title,
              enabled: !saving,
              validator: AppValidators.required('trip title'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: waterbodyExists ? _waterbodyId : null,
              decoration: const InputDecoration(labelText: 'Waterbody'),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (v) => v == null ? 'Please select a waterbody.' : null,
              items: [
                for (final w in state.waterbodies)
                  DropdownMenuItem(value: w.id, child: Text(w.name)),
              ],
              onChanged: saving
                  ? null
                  : (v) => setState(() => _waterbodyId = v),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: saving ? null : _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date and time',
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                      child: Text('${formatDate(_date)}, ${formatTime(_date)}'),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 160,
                  child: AppTextField(
                    label: 'Duration',
                    suffixText: 'h',
                    controller: _duration,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    validator: AppValidators.number(min: 0.5, max: 72),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Rating',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(width: 12),
                RatingStars(
                  rating: _rating,
                  size: 28,
                  onChanged: saving ? null : (v) => setState(() => _rating = v),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Notes',
              controller: _notes,
              enabled: !saving,
              maxLines: 3,
            ),
          ]);

          final weather = _section('Weather conditions', [
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed:
                    saving || weatherState.status == WeatherStatus.loading
                    ? null
                    : () => _fetchWeather(state),
                icon: weatherState.status == WeatherStatus.loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_download_outlined),
                label: const Text('Fill from Open-Meteo'),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in WeatherCondition.values)
                  ChoiceChip(
                    avatar: Icon(weatherIcon(c), size: 18),
                    label: Text(c.label),
                    selected: _condition == c,
                    onSelected: saving
                        ? null
                        : (_) => setState(() => _condition = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Air temperature',
                    suffixText: '°C',
                    controller: _temperature,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    validator: AppValidators.number(min: -40, max: 50),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: AppTextField(
                    label: 'Wind',
                    suffixText: 'm/s',
                    controller: _wind,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    validator: AppValidators.number(min: 0, max: 40),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: AppTextField(
                    label: 'Pressure',
                    suffixText: 'hPa',
                    controller: _pressure,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    validator: AppValidators.number(
                      min: 900,
                      max: 1100,
                      optional: true,
                    ),
                  ),
                ),
              ],
            ),
          ]);

          final gear = _section('Gear', [
            if (state.gear.isEmpty)
              const Text(
                'Add gear on the Gear tab first.',
                style: TextStyle(color: AppTheme.textMuted),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in state.gear)
                    FilterChip(
                      avatar: Icon(gearIcon(g.type), size: 18),
                      label: Text(g.name),
                      selected: _gearIds.contains(g.id),
                      onSelected: saving
                          ? null
                          : (v) => setState(
                              () => v
                                  ? _gearIds.add(g.id)
                                  : _gearIds.remove(g.id),
                            ),
                    ),
                ],
              ),
          ]);

          final catches = _section('Catch', [
            if (_catches.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'No fish added yet.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            for (var i = 0; i < _catches.length; i++)
              Card(
                elevation: 0,
                color: AppTheme.background,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: _catches[i].photoUrl == null
                      ? const Icon(Icons.set_meal, color: AppTheme.primary)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: AppNetworkImage(_catches[i].photoUrl!),
                          ),
                        ),
                  title: Text(
                    '${_catches[i].species}'
                    '${_catches[i].count > 1 ? ' × ${_catches[i].count}' : ''}',
                  ),
                  subtitle: Text(
                    [
                      '${_catches[i].weightKg} kg',
                      if (_catches[i].lengthCm != null)
                        '${_catches[i].lengthCm} cm',
                      if (_catches[i].bait != null) 'bait: ${_catches[i].bait}',
                      if (_catches[i].released) 'released',
                    ].join(' • '),
                  ),
                  onTap: saving ? null : () => _editCatch(i),
                  trailing: IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.close),
                    onPressed: saving
                        ? null
                        : () => setState(() => _catches.removeAt(i)),
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: saving ? null : () => _editCatch(),
              icon: const Icon(Icons.add),
              label: const Text('Add catch'),
            ),
          ]);

          final photos = _section('Photos', [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final url in editor.photoUrls)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 120,
                          height: 120,
                          child: AppNetworkImage(url),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton.filledTonal(
                          tooltip: 'Remove photo',
                          iconSize: 18,
                          onPressed: saving
                              ? null
                              : () => context.read<TripEditorBloc>().add(
                                  TripPhotoRemoved(url),
                                ),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                for (var i = 0; i < editor.uploading; i++)
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                InkWell(
                  onTap: saving ? null : _addPhoto,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.primary),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          color: AppTheme.primary,
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Add photo',
                          style: TextStyle(color: AppTheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ]);

          return Scaffold(
            appBar: AppBar(title: Text(_isEdit ? 'Edit Trip' : 'New Trip')),
            body: Form(
              key: _formKey,
              child: LayoutBuilder(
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
                                  Expanded(child: general),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        weather,
                                        const SizedBox(height: 20),
                                        catches,
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              general,
                              const SizedBox(height: 16),
                              weather,
                              const SizedBox(height: 16),
                              catches,
                            ],
                            const SizedBox(height: 20),
                            gear,
                            const SizedBox(height: 20),
                            photos,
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
                                  label: _isEdit
                                      ? 'Save Changes'
                                      : 'Create Trip',
                                  icon: Icons.check,
                                  expanded: false,
                                  isLoading: saving || editor.isUploading,
                                  onPressed: _save,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
