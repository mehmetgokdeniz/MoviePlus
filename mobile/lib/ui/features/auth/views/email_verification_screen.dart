import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icons.dart';
import '../../app/view_models/app_state_view_model.dart';

/// Email activation gate shown after registration until the user verifies their Gmail/email.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _checking = false;
  bool _resending = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      final ok = await context.read<AppStateViewModel>().checkEmailVerified();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'E-posta henüz doğrulanmamış. Gelen kutunu (ve Spam klasörünü) kontrol et.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await context.read<AppStateViewModel>().resendVerificationEmail();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktivasyon e-postası tekrar gönderildi.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateViewModel>();
    final email = appState.user?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: AppIcons.mail(size: 34, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterXl),
              Text(
                'Hesabını Aktive Et',
                textAlign: TextAlign.center,
                style: AppTypography.headlineLgMobile(),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(
                '$email adresine doğrulama bağlantısı gönderdik. E-postandaki bağlantıya tıkladıktan sonra devam edebilirsin.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.section),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _checking ? null : _check,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                  child: _checking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Text(
                          'Doğruladım, Devam Et',
                          style: AppTypography.labelLg(
                            color: AppColors.onPrimary,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterMd),
              OutlinedButton(
                onPressed: _resending ? null : _resend,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.outline),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                child: Text(
                  _resending ? 'Gönderiliyor...' : 'Doğrulama E-postasını Tekrar Gönder',
                  style: AppTypography.labelLg(color: AppColors.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterLg),
              TextButton(
                onPressed: appState.signOut,
                child: Text(
                  'Farklı Hesapla Giriş Yap',
                  style: AppTypography.labelMd(color: AppColors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
