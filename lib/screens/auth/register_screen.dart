import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_footer_link.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_validators.dart';
import '../../widgets/auth/form_error_banner.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/square_icon_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  String? _error;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().register(
            firstName: _firstCtrl.text,
            lastName: _lastCtrl.text,
            email: _emailCtrl.text,
            password: _passCtrl.text,
          );
      // Router redirects to /home once the account is ready.
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.authPadding, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SquareIconButton.back(context, size: 40),
                const SizedBox(height: 32),
                const Text(AppStrings.createAccount,
                    style: AppTextStyles.display),
                const SizedBox(height: 6),
                const Text('Join ExerScape and start your journey',
                    style: AppTextStyles.bodyLarge),
                const SizedBox(height: 40),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AuthTextField(
                        label: 'First name',
                        hint: 'Alex',
                        icon: Icons.person_outline_rounded,
                        controller: _firstCtrl,
                        validator: AuthValidators.required,
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AuthTextField(
                        label: 'Last name',
                        hint: 'Johnson',
                        icon: Icons.person_outline_rounded,
                        controller: _lastCtrl,
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AuthTextField(
                  label: AppStrings.email,
                  hint: AppStrings.emailHint,
                  icon: Icons.email_outlined,
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: AuthValidators.email,
                ),
                const SizedBox(height: 20),
                AuthTextField(
                  label: AppStrings.password,
                  hint: 'At least 6 characters',
                  icon: Icons.lock_outline_rounded,
                  controller: _passCtrl,
                  isPassword: true,
                  validator: AuthValidators.password,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _register(),
                ),
                const SizedBox(height: 32),
                FormErrorBanner(message: _error),
                PrimaryButton(
                  label: AppStrings.createAccount,
                  loading: _isLoading,
                  onPressed: _register,
                ),
                const SizedBox(height: 24),
                AuthFooterLink(
                  prompt: 'Already have an account?',
                  action: AppStrings.signIn,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }
}
