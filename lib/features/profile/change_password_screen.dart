import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_card.dart';
import 'bloc/profile_bloc.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<ProfileBloc>();
    if (bloc.state.status == ProfileStatus.inProgress) return;
    if (!_formKey.currentState!.validate()) return;
    bloc.add(ProfilePasswordSubmitted(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (p, c) => ProfileState.finished(p, c, ProfileAction.password),
      listener: (context, state) {
        if (state.status == ProfileStatus.success) {
          showAppSnackBar(context, state.message!);
          Navigator.pop(context);
        } else {
          showAppSnackBar(context, state.message!, isError: true);
        }
      },
      builder: (context, state) {
        final loading = state.isBusy(ProfileAction.password);
        return AuthCard(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(title: 'Change Password'),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Current Password',
                  controller: _currentCtrl,
                  isPassword: true,
                  enabled: !loading,
                  validator: AppValidators.requiredPassword,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'New Password',
                  controller: _newCtrl,
                  isPassword: true,
                  enabled: !loading,
                  validator: AppValidators.newPassword,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Confirm New Password',
                  controller: _confirmCtrl,
                  isPassword: true,
                  enabled: !loading,
                  onFieldSubmitted: (_) => _submit(),
                  validator: AppValidators.confirmPassword(_newCtrl),
                ),
                const SizedBox(height: 24),
                AppButton(label: 'Save Changes', isLoading: loading, onPressed: _submit),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Cancel',
                  outlined: true,
                  onPressed: loading ? null : () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
