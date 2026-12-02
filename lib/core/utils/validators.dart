import 'package:flutter/material.dart';

class AppValidators {
  AppValidators._();

  static final RegExp _emailRegExp =
      RegExp(r'^[\w.+-]+@([\w-]+\.)+[A-Za-z]{2,}$');

  static String? name(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your full name.';
    if (value.length < 2) return 'Name must be at least 2 characters long.';
    if (value.length > 50) return 'Name must be at most 50 characters long.';
    return null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your email address.';
    if (!_emailRegExp.hasMatch(value)) return 'Please enter a valid email.';
    return null;
  }

  static String? newPassword(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'Please enter a password.';
    if (value.length < 8) return 'Password must be at least 8 characters long.';
    if (!RegExp(r'[A-Za-z]').hasMatch(value)) {
      return 'Password must contain at least one letter.';
    }
    if (!RegExp(r'\d').hasMatch(value)) {
      return 'Password must contain at least one digit.';
    }
    return null;
  }

  static String? requiredPassword(String? v) =>
      (v == null || v.isEmpty) ? 'Please enter your password.' : null;

  static FormFieldValidator<String> confirmPassword(
    TextEditingController password,
  ) {
    return (v) {
      if (v == null || v.isEmpty) return 'Please confirm your password.';
      if (v != password.text) return 'Passwords do not match.';
      return null;
    };
  }

  /// Обов'язкове текстове поле обмеженої довжини.
  static FormFieldValidator<String> required(String field, {int max = 60}) {
    return (v) {
      final value = v?.trim() ?? '';
      if (value.isEmpty) return 'Please enter the $field.';
      if (value.length > max) return 'Must be at most $max characters long.';
      return null;
    };
  }

  /// Додатне число в діапазоні [min]..[max].
  static FormFieldValidator<String> number({
    required double min,
    required double max,
    bool optional = false,
  }) {
    return (v) {
      final value = v?.trim().replaceAll(',', '.') ?? '';
      if (value.isEmpty) return optional ? null : 'Required.';
      final n = double.tryParse(value);
      if (n == null) return 'Enter a number.';
      if (n < min || n > max) return 'From $min to $max.';
      return null;
    };
  }

  static String? optionalUrl(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Enter a valid https:// link.';
    }
    return null;
  }
}
