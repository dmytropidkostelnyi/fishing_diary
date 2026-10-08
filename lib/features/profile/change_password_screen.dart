import 'package:flutter/material.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_card.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppLogo(title: 'Change Password'),
          const SizedBox(height: 24),
          const AppTextField(
            label: 'Current Password',
            isPassword: true,
          ),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'New Password',
            isPassword: true,
          ),
          const SizedBox(height: 16),
          const AppTextField(
            label: 'Confirm New Password',
            isPassword: true,
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Save Changes',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password updated successfully')),
              );
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Cancel',
            outlined: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}