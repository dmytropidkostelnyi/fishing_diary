import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/env_caption.dart';
import 'bloc/auth_form_bloc.dart';
import 'data/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final bloc = context.read<AuthFormBloc>();
    if (bloc.state.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    bloc.add(LoginSubmitted(email: _emailCtrl.text, password: _passwordCtrl.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormBloc(context.read<AuthRepository>()),
      child: BlocConsumer<AuthFormBloc, AuthFormState>(
        listener: (context, state) {
          if (state.status == AuthFormStatus.failure) {
            showAppSnackBar(context, state.message!, isError: true);
          }
        },
        builder: (context, state) {
          final loading = state.isLoading;
          return Scaffold(
            backgroundColor: AppTheme.background,
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 780),
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLogo(title: 'Fishing Diary'),
                        const SizedBox(height: 32),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppTextField(
                                      label: 'Email',
                                      controller: _emailCtrl,
                                      enabled: !loading,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      validator: AppValidators.email,
                                    ),
                                    const SizedBox(height: 16),
                                    AppTextField(
                                      label: 'Password',
                                      controller: _passwordCtrl,
                                      isPassword: true,
                                      enabled: !loading,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(context),
                                      validator: AppValidators.requiredPassword,
                                    ),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: loading
                                            ? null
                                            : () => Navigator.pushNamed(context, '/forgot'),
                                        child: const Text('Forgot Password?'),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    AppButton(
                                      label: 'Login',
                                      isLoading: loading,
                                      onPressed: () => _submit(context),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 32),
                              Expanded(
                                flex: 4,
                                child: Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CircleAvatar(
                                        radius: 40,
                                        backgroundColor:
                                            AppTheme.primary.withValues(alpha: 0.12),
                                        child: const Icon(Icons.person_outline,
                                            size: 48, color: AppTheme.primary),
                                      ),
                                      const SizedBox(height: 16),
                                      const Text('Welcome to User',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.textPrimary)),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Welcome to Fishing Diary, with your personal catch statistics!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textMuted,
                                            height: 1.4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextButton(
                          onPressed: loading
                              ? null
                              : () => Navigator.pushNamed(context, '/register'),
                          child: const Text("Don't have an account? Sign up"),
                        ),
                        const SizedBox(height: 8),
                        const EnvCaption(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
