import 'package:flutter/material.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_card.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppLogo(title: 'Create Account'),
          const SizedBox(height: 24),
          const AppTextField(
            label: 'Full Name',
          ),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'Password',
            isPassword: true,
          ),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'Confirm Password',
            isPassword: true,
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Sign Up',
            onPressed: () => Navigator.pushReplacementNamed(context, '/home'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Already have an account? Login'),
          ),
        ],
      ),
    );
  }
}