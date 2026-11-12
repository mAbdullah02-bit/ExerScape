import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_config.dart';
import '../../core/app_dimens.dart';
import '../../core/app_strings.dart';
import '../../core/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/mock/mock_auth_repository.dart';
import '../../widgets/auth/auth_footer_link.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../widgets/auth/auth_validators.dart';
import '../../widgets/auth/brand_logo.dart';
import '../../widgets/auth/form_error_banner.dart';
import '../../widgets/common/primary_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (AppConfig.activeBackend == BackendMode.mock) {
      _emailCtrl.text = MockAuthRepository.demoEmail;
      _passCtrl.text = MockAuthRepository.demoPassword;
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await context
          .read<AuthProvider>()
          .signIn(_emailCtrl.text, _passCtrl.text);
      // The router redirects to /home when the auth state changes.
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
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  const BrandLogo(),
                  const SizedBox(height: 48),
                  const Text('Welcome back', style: AppTextStyles.display),
                  const SizedBox(height: 6),
                  const Text(
                      'Sign in with the same account you use on your Quest',
                      style: AppTextStyles.bodyLarge),
                  const SizedBox(height: 40),
                  AuthTextField(
                    label: AppStrings.email,
                    hint: 'Enter your email',
                    icon: Icons.email_outlined,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthValidators.email,
                    autofillHints: const [AutofillHints.email],
                  ),
                  const SizedBox(height: 20),
                  AuthTextField(
                    label: AppStrings.password,
                    hint: 'Enter your password',
                    icon: Icons.lock_outline_rounded,
                    controller: _passCtrl,
                    isPassword: true,
                    validator: AuthValidators.password,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _login(),
                    autofillHints: const [AutofillHints.password],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push('/forgot-password'),
                      child: const Text('Forgot password?',
                          style: AppTextStyles.link),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FormErrorBanner(message: _error),
                  PrimaryButton(
                    label: AppStrings.signIn,
                    loading: _isLoading,
                    onPressed: _login,
                  ),
                  const SizedBox(height: 24),
                  const Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or',
                            style: TextStyle(
                                color: AppColors.textFaint, fontSize: 13)),
                      ),
                      Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AuthFooterLink(
                    prompt: "Don't have an account?",
                    action: AppStrings.signUp,
                    onTap: () => context.push('/register'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }
}
