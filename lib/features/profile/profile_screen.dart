import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_pick.dart';
import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../auth/bloc/auth_bloc.dart';
import '../diary/bloc/diary_bloc.dart';
import '../diary/bloc/settings_cubit.dart';
import '../diary/data/settings_repository.dart';
import '../diary/widgets/diary_widgets.dart';
import 'avatar_picker_dialog.dart';
import 'bloc/profile_bloc.dart';

/// Профіль: дані користувача (ProfileBloc), налаштування (SettingsCubit),
/// вихід (AuthBloc).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<ProfileBloc>().state.user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveName() {
    final bloc = context.read<ProfileBloc>();
    if (bloc.state.status == ProfileStatus.inProgress) return;
    if (!_formKey.currentState!.validate()) return;
    bloc.add(ProfileNameSubmitted(_nameController.text.trim()));
  }

  Future<void> _pickPhoto(String name) async {
    final bloc = context.read<ProfileBloc>();
    final url = await showAvatarPicker(context, name);
    if (url == kUploadFromDevice) {
      // Власне фото завантажується у Firebase Storage через ProfileBloc.
      final image = await pickImage();
      if (image != null) {
        bloc.add(ProfilePhotoUploadRequested(image.bytes, image.name));
      }
    } else if (url != null) {
      bloc.add(ProfilePhotoSubmitted(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    final diary = context.watch<DiaryBloc>().state;
    final settings = context.watch<SettingsCubit>().state;

    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (p, c) =>
          p.user?.displayName != c.user?.displayName ||
          ProfileState.finished(p, c, ProfileAction.name) ||
          ProfileState.finished(p, c, ProfileAction.photo),
      listener: (context, state) {
        // Профіль завантажився пізніше за екран — заповнюємо поле імені.
        if (_nameController.text.isEmpty) {
          _nameController.text = state.user?.displayName ?? '';
        }
        if (state.message != null &&
            (state.status == ProfileStatus.success ||
                state.status == ProfileStatus.failure) &&
            state.action != ProfileAction.password) {
          showAppSnackBar(context, state.message!,
              isError: state.status == ProfileStatus.failure);
        }
      },
      builder: (context, state) {
        final user = state.user;
        final name = user?.name ?? 'Angler';

        final account = Container(
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        UserAvatar(url: user?.photoUrl, name: name, radius: 40),
                        if (state.isBusy(ProfileAction.photo))
                          const Positioned.fill(
                              child: CircularProgressIndicator(strokeWidth: 3)),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(user?.email ?? '',
                              style: const TextStyle(color: AppTheme.textMuted)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 6, children: [
                            InfoChip(
                                icon: Icons.directions_boat_outlined,
                                label: plural(diary.trips.length, 'trip')),
                            InfoChip(
                                icon: Icons.water_outlined,
                                label: plural(diary.waterbodies.length, 'water')),
                            InfoChip(
                                icon: Icons.backpack_outlined,
                                label: '${diary.gear.length} gear'),
                          ]),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: state.isBusy(ProfileAction.photo)
                          ? null
                          : () => _pickPhoto(name),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Change photo'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Display name',
                        controller: _nameController,
                        enabled: !state.isBusy(ProfileAction.name),
                        validator: AppValidators.name,
                        onFieldSubmitted: (_) => _saveName(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    AppButton(
                      label: 'Save',
                      expanded: false,
                      isLoading: state.isBusy(ProfileAction.name),
                      onPressed: _saveName,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final security = Container(
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Security',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Keep your account secure by regularly updating your password.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Change Password',
                icon: Icons.lock_outline,
                onPressed: () => Navigator.pushNamed(context, '/change-password'),
              ),
            ],
          ),
        );

        final preferences = Container(
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Settings and Preferences',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.scale_outlined, color: AppTheme.primary),
                  const SizedBox(width: 16),
                  const Expanded(child: Text('Weight units')),
                  SegmentedButton<WeightUnit>(
                    segments: const [
                      ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                      ButtonSegment(value: WeightUnit.lb, label: Text('lbs')),
                    ],
                    selected: {settings.weightUnit},
                    onSelectionChanged: (s) =>
                        context.read<SettingsCubit>().setWeightUnit(s.first),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              // Параметри поточного середовища (env/dev.json або env/prod.json).
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.dns_outlined, color: AppTheme.primary),
                title: const Text('Environment'),
                subtitle: Text(
                  '${AppConfig.env} · logging '
                  '${AppConfig.enableLogging ? 'on' : 'off'}',
                ),
                trailing: Chip(
                  label: Text(AppConfig.label),
                  backgroundColor: AppConfig.isProd
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                ),
              ),
              // Feature flag SHOW_DEBUG_TOOLS: лише у dev-середовищі.
              if (AppConfig.showDebugTools) ...[
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bug_report_outlined,
                      color: AppTheme.primary),
                  title: const Text('Send Test Sentry Error'),
                  onTap: () async {
                    await Sentry.captureException(
                      StateError('Test error: Sentry integration check'),
                      stackTrace: StackTrace.current,
                    );
                    if (context.mounted) {
                      showAppSnackBar(context, 'Test error sent to Sentry!');
                    }
                  },
                ),
              ],
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
                onTap: () => context.read<AuthBloc>().add(AuthSignOutRequested()),
              ),
            ],
          ),
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'My Profile'),
              const SizedBox(height: 20),
              account,
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, c) => c.maxWidth >= 760
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: security),
                          const SizedBox(width: 24),
                          Expanded(child: preferences),
                        ],
                      )
                    : Column(children: [
                        security,
                        const SizedBox(height: 16),
                        preferences,
                      ]),
              ),
            ],
          ),
        );
      },
    );
  }
}
