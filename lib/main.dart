import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/profile/change_password_screen.dart';
import 'features/shell/main_shell.dart';

void main() {
  runApp(const FishingDiaryApp());
}

class FishingDiaryApp extends StatelessWidget {
  const FishingDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fishing Diary',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Стартовий екран — авторизація
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/forgot': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const MainShell(),
        '/change-password': (context) => const ChangePasswordScreen(),
      },
    );
  }
}