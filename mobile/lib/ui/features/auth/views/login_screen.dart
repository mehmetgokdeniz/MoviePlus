import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icons.dart';
import '../../app/view_models/app_state_view_model.dart';

/// 1-to-1 Flutter implementation of `stitch_movie_ticket_app_ui/giri_yap_movie/code.html`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onSignedIn});

  final VoidCallback? onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitGoogle() async {
    setState(() => _isSubmitting = true);
    try {
      await context.read<AppStateViewModel>().signInWithGoogle();
      if (!mounted) return;
      if (widget.onSignedIn != null) {
        widget.onSignedIn!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submit({String? quickEmail}) async {
    final email = (quickEmail ?? _emailController.text).trim();
    final password = _passwordController.text;
    final appState = context.read<AppStateViewModel>();

    if (quickEmail == null && email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen e-posta veya telefon numaranızı girin.')),
      );
      return;
    }

    if (quickEmail == null && appState.isCloudSyncActive && password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Şifre en az 6 karakter olmalıdır.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await appState.signIn(
        emailOrPhone: email.isEmpty ? 'emre.arslan@movieplus.app' : email,
        password: quickEmail == null ? password : null,
        displayName: _isRegisterMode ? _nameController.text : null,
        isRegister: _isRegisterMode,
      );
      if (!mounted) return;
      if (widget.onSignedIn != null) {
        widget.onSignedIn!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
                vertical: AppSpacing.section,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.section * 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Mark Header
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.gutterXl),
                      child: Column(
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadii.xl),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.goldMid.withValues(alpha: 0.25),
                                  blurRadius: 24,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadii.xl),
                              child: Image.asset(
                                'assets/branding/app_icon.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterMd),
                          Text(
                            'Movie+',
                            style: AppTypography.displayLgMobile(
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterXs),
                          Text(
                            _isRegisterMode
                                ? 'Yeni hesap oluştur ve izlemeye başla'
                                : 'Sınırsız film ve dizi keyfine giriş yap',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Login / Register Form
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.gutterXl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isRegisterMode) ...[
                            Text(
                              'Ad Soyad',
                              style: AppTypography.labelMd(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gutterXs),
                            _PillTextField(
                              controller: _nameController,
                              hintText: 'Emre Arslan',
                              keyboardType: TextInputType.name,
                            ),
                            const SizedBox(height: AppSpacing.gutterLg),
                          ],
                          Text(
                            'E-posta veya Telefon Numarası',
                            style: AppTypography.labelMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterXs),
                          _PillTextField(
                            controller: _emailController,
                            hintText: 'ornek@eposta.com',
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: AppSpacing.gutterLg),
                          Text(
                            'Şifre',
                            style: AppTypography.labelMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterXs),
                          _PillTextField(
                            controller: _passwordController,
                            hintText: '••••••••',
                            obscureText: _obscurePassword,
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              tooltip: _obscurePassword
                                  ? 'Şifreyi göster'
                                  : 'Şifreyi gizle',
                              icon: AppIcons.eye(
                                size: 20,
                                off: !_obscurePassword,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (!_isRegisterMode) ...[
                            const SizedBox(height: AppSpacing.gutterXs),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () async {
                                  final email = _emailController.text.trim();
                                  if (email.isEmpty || !email.contains('@')) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Şifre sıfırlamak için geçerli bir e-posta girin.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  try {
                                    await context
                                        .read<AppStateViewModel>()
                                        .sendPasswordReset(email);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi.',
                                        ),
                                      ),
                                    );
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          e.toString().replaceFirst('Exception: ', ''),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                ),
                                child: Text(
                                  'Şifremi unuttum?',
                                  style: AppTypography.labelMd(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ] else
                            const SizedBox(height: AppSpacing.gutterLg),

                          const SizedBox(height: AppSpacing.gutterSm),
                          // Primary CTA
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : () => _submit(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadii.md),
                                ),
                                elevation: 0,
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      _isRegisterMode ? 'Kayıt Ol' : 'Giriş Yap',
                                      style: AppTypography.labelLg(
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterXl),

                          // Divider
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: AppColors.outlineVariant,
                                  height: 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.gutterMd,
                                ),
                                child: Text(
                                  'veya şununla devam et',
                                  style: AppTypography.labelMd(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: AppColors.outlineVariant,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.gutterXl),

                          // Social Sign-In (Real Google Sign-In + Email Register/Login)
                          SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: _isSubmitting ? null : _submitGoogle,
                              icon: AppIcons.google(
                                size: 20,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                'Google ile Devam Et',
                                style: AppTypography.labelLg(
                                  color: AppColors.onSurface,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surfaceContainerHigh,
                                side: const BorderSide(
                                  color: AppColors.outlineVariant,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Bottom Sign Up Prompt
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.gutterMd),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isRegisterMode
                                ? 'Zaten hesabın var mı?'
                                : 'Hesabın yok mu?',
                            style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.gutterXs),
                          GestureDetector(
                            onTap: () => setState(
                              () => _isRegisterMode = !_isRegisterMode,
                            ),
                            child: Text(
                              _isRegisterMode ? 'Giriş Yap' : 'Kayıt Ol',
                              style: AppTypography.labelLg(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PillTextField extends StatelessWidget {
  const _PillTextField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: AppTypography.bodyMd(color: AppColors.onSurface),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
        filled: true,
        fillColor: AppColors.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutterXl,
          vertical: AppSpacing.gutterMd,
        ),
        suffixIcon: suffixIcon,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.full),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.full),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
