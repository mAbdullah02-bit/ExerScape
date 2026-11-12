import '../../core/app_strings.dart';

/// Form validators shared by login, register, reset and account screens.
class AuthValidators {
  AuthValidators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? v) =>
      _email.hasMatch(v?.trim() ?? '') ? null : AppStrings.invalidEmail;

  static String? password(String? v) =>
      (v ?? '').length >= 6 ? null : AppStrings.passwordTooShort;

  static String? required(String? v) =>
      (v?.trim().isNotEmpty ?? false) ? null : AppStrings.requiredField;
}
