import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/forest_art.dart';
import '../../viewmodels/auth_viewmodel.dart';
import 'forgot_password_view.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  final VoidCallback? onSwitchRole;

  const LoginView({super.key, this.onSwitchRole});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVM, _) {
        final roleLabel = authVM.selectedRole == 'fasilitator'
            ? 'Fasilitator'
            : 'Peserta';

        return Scaffold(
          backgroundColor: AppTheme.creamBackground,
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: (MediaQuery.sizeOf(context).height * .24).clamp(
                      110,
                      230,
                    ),
                    width: double.infinity,
                    child: const ForestScene(),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Log Masuk $roleLabel',
                              style: const TextStyle(
                                fontSize: AppTheme.fontSizeTitle,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.darkGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Rompin Forest Explorer',
                              style: TextStyle(
                                fontSize: AppTheme.fontSizeBody,
                                color: AppTheme.secondaryText,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // ── Error message ──
                            if (authVM.errorMessage != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.gentleCoral.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppTheme.gentleCoral,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        authVM.errorMessage!,
                                        style: const TextStyle(
                                          fontSize: AppTheme.fontSizeCaption,
                                          color: AppTheme.gentleCoral,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // ── Email ──
                            const Text(
                              'E-mel',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                hintText: 'Masukkan e-mel',
                              ),
                              onChanged: (_) => authVM.clearError(),
                            ),
                            const SizedBox(height: 16),

                            // ── Password ──
                            const Text(
                              'Kata Laluan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _handleLogin(authVM),
                              decoration: InputDecoration(
                                hintText: 'Masukkan kata laluan',
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: AppTheme.secondaryText,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              onChanged: (_) => authVM.clearError(),
                            ),
                            const SizedBox(height: 24),

                            // ── Login button ──
                            RoundedButton(
                              text: 'Log Masuk',
                              icon: Icons.login,
                              isLoading: authVM.isLoading,
                              onPressed: authVM.isLoading
                                  ? null
                                  : () => _handleLogin(authVM),
                            ),
                            const SizedBox(height: 20),

                            // ── Forgot password ──
                            Center(
                              child: TextButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const ForgotPasswordView(),
                                  ),
                                ),
                                child: const Text('Lupa Kata Laluan?'),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // ── Divider ──
                            Row(
                              children: [
                                const Expanded(
                                  child: Divider(color: AppTheme.dividerColor),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    'atau',
                                    style: TextStyle(
                                      fontSize: AppTheme.fontSizeCaption,
                                      color: AppTheme.secondaryText,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(color: AppTheme.dividerColor),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // ── Register button ──
                            SecondaryButton(
                              text: 'Daftar Akaun Baru',
                              icon: Icons.person_add_outlined,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RegisterView(),
                                ),
                              ),
                            ),

                            // ── Switch role ──
                            if (widget.onSwitchRole != null) ...[
                              const SizedBox(height: 16),
                              Center(
                                child: TextButton(
                                  onPressed: widget.onSwitchRole,
                                  child: const Text('Tukar Peranan'),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleLogin(AuthViewModel authVM) {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      authVM.setValidationError('Sila masukkan alamat e-mel.');
      return;
    }
    if (password.isEmpty) {
      authVM.setValidationError('Sila masukkan kata laluan.');
      return;
    }

    authVM.signIn(email, password);
  }
}
