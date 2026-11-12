import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_validators.dart';
import '../../widgets/auth/form_error_banner.dart';
import '../../widgets/common/primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _sent = false;
  bool _loading = false;
  String? _error;

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimens.authPadding),
            child: _sent
                ? _Success(email: _email.text.trim())
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 28),
                        const Text('Reset password',
                            style: AppTextStyles.display),
                        const SizedBox(height: 8),
                        const Text(
                            'Enter your email and we’ll send a secure reset link.',
                            style: AppTextStyles.bodyLarge),
                        const SizedBox(height: 36),
                        AuthTextField(
                          label: AppStrings.email,
                          hint: AppStrings.emailHint,
                          icon: Icons.email_outlined,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          validator: AuthValidators.email,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _send(),
                        ),
                        const SizedBox(height: 28),
                        FormErrorBanner(message: _error),
                        PrimaryButton(
                          label: 'Send reset link',
                          loading: _loading,
                          onPressed: _send,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }
}

class _Success extends StatelessWidget {
  final String email;
  const _Success({required this.email});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 56),
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
                color: AppColors.accentSoft, shape: BoxShape.circle),
            child: const Icon(Icons.mark_email_read_outlined,
                color: AppColors.accent, size: 28),
          ),
          const SizedBox(height: 24),
          const Text('Check your inbox',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
              'If an account exists for $email, a password-reset link is on its way.',
              style: AppTextStyles.bodyLarge),
          const SizedBox(height: 32),
          PrimaryButton(
            label: 'Back to sign in',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
}
