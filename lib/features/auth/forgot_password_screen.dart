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

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final bloc = context.read<AuthFormBloc>();
    if (bloc.state.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    bloc.add(PasswordResetSubmitted(_emailCtrl.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormBloc(context.read<AuthRepository>()),
      child: BlocConsumer<AuthFormBloc, AuthFormState>(
        listener: (context, state) {
          if (state.status == AuthFormStatus.success) {
            showAppSnackBar(context, state.message!);
            Navigator.pop(context);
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
                  const AppLogo(title: 'Password Recovery'),
                  const SizedBox(height: 16),
                  const Text(
                    'Enter the email address associated with your account, and we will send you a link to reset your password.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    label: 'Email',
                    controller: _emailCtrl,
                    enabled: !loading,
                    keyboardType: TextInputType.emailAddress,
                    onFieldSubmitted: (_) => _submit(context),
                    validator: AppValidators.email,
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Send Instructions',
                    isLoading: loading,
                    onPressed: () => _submit(context),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: loading ? null : () => Navigator.pop(context),
                    child: const Text('Back to Login'),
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
