import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_validators.dart';
import '../../widgets/auth/form_error_banner.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/primary_button.dart';

/// Change password (re-authenticates first) or email a reset link.
class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});

  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _change() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context
          .read<AuthProvider>()
          .changePassword(_current.text, _next.text);
      if (!mounted) return;
      _current.clear();
      _next.clear();
      _confirm.clear();
      showAppSnackBar(context, 'Password updated');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendReset() async {
    final email = context.read<AppProvider>().user.email;
    try {
      await context.read<AuthProvider>().sendPasswordReset(email);
      if (mounted) showAppSnackBar(context, 'Reset link sent to $email');
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Account security')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Change password', style: AppTextStyles.sectionTitle),
              const SizedBox(height: 4),
              const Text(
                  'This also changes the password you use on your Quest.',
                  style: AppTextStyles.body),
              const SizedBox(height: 20),
              AuthTextField(
                label: 'Current password',
                hint: '••••••',
                icon: Icons.lock_outline_rounded,
                controller: _current,
                isPassword: true,
                validator: AuthValidators.required,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                label: 'New password',
                hint: 'At least 6 characters',
                icon: Icons.lock_reset_rounded,
                controller: _next,
                isPassword: true,
                validator: AuthValidators.password,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                label: 'Confirm new password',
                hint: 'Repeat new password',
                icon: Icons.lock_reset_rounded,
                controller: _confirm,
                isPassword: true,
                textInputAction: TextInputAction.done,
                validator: (v) =>
                    v == _next.text ? null : 'Passwords do not match',
              ),
              const SizedBox(height: 24),
              FormErrorBanner(message: _error),
              PrimaryButton(
                  label: 'Update password',
                  loading: _loading,
                  onPressed: _change),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              const Text('Forgot your password?',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _sendReset,
                icon: const Icon(Icons.mail_outline_rounded),
                label: const Text('Email me a reset link'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
