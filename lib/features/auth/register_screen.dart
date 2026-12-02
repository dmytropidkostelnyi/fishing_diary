import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_card.dart';
import 'bloc/auth_form_bloc.dart';
import 'data/auth_repository.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final bloc = context.read<AuthFormBloc>();
    if (bloc.state.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    bloc.add(RegisterSubmitted(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormBloc(context.read<AuthRepository>()),
      child: BlocConsumer<AuthFormBloc, AuthFormState>(
        listener: (context, state) {
          if (state.status == AuthFormStatus.success) {
            // AuthGate сам покаже головний екран — закриваємо форму.
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else if (state.status == AuthFormStatus.failure) {
            showAppSnackBar(context, state.message!, isError: true);
          }
        },
        builder: (context, state) {
          final loading = state.isLoading;
          return AuthCard(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(title: 'Create Account'),
                  const SizedBox(height: 24),
                  AppTextField(
                    label: 'Full Name',
                    controller: _nameCtrl,
                    enabled: !loading,
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.name,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Email',
                    controller: _emailCtrl,
                    enabled: !loading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.email,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Password',
                    controller: _passwordCtrl,
                    isPassword: true,
                    enabled: !loading,
                    textInputAction: TextInputAction.next,
                    validator: AppValidators.newPassword,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Confirm Password',
                    controller: _confirmCtrl,
                    isPassword: true,
                    enabled: !loading,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(context),
                    validator: AppValidators.confirmPassword(_passwordCtrl),
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Sign Up',
                    isLoading: loading,
                    onPressed: () => _submit(context),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: loading ? null : () => Navigator.pop(context),
                    child: const Text('Already have an account? Login'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
