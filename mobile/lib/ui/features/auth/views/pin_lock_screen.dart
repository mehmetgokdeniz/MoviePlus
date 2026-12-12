import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../app/view_models/app_state_view_model.dart';

/// Disney+-style 4-digit Profile PIN lock screen in Obsidian & Metallic Gold.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({
    super.key,
    this.isSetupMode = false,
    this.onPinCreated,
  });

  final bool isSetupMode;
  final ValueChanged<String>? onPinCreated;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _pin = '';
  String? _error;

  void _onDigit(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length == 4) {
      Future<void>.delayed(const Duration(milliseconds: 140), _submitPin);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _error = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  void _submitPin() {
    if (!mounted) return;
    if (widget.isSetupMode) {
      widget.onPinCreated?.call(_pin);
      Navigator.of(context).pop(_pin);
      return;
    }

    final ok = context.read<AppStateViewModel>().verifyPin(_pin);
    if (!ok) {
      setState(() {
        _error = 'Hatalı PIN. Lütfen tekrar dene.';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppStateViewModel>().user;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (widget.isSetupMode)
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: AppColors.onSurface),
                    )
                  else
                    const SizedBox(width: 48),
                  Text('Profil PIN', style: AppTypography.titleLg()),
                  const SizedBox(width: 48),
                ],
              ),

              Column(
                children: [
                  ProfileAvatar(
                    avatarId: user?.avatarId ?? 'hero',
                    initials: user?.initials ?? 'M+',
                    size: 96,
                    showLockBadge: !widget.isSetupMode,
                    highlighted: true,
                  ),
                  const SizedBox(height: AppSpacing.gutterMd),
                  Text(
                    widget.isSetupMode
                        ? '4 Haneli Profil PIN Belirle'
                        : '${user?.name ?? "Profil"} PIN Kodunu Gir',
                    style: AppTypography.titleLg(),
                  ),
                  const SizedBox(height: AppSpacing.gutterXl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (i) {
                      final filled = i < _pin.length;
                      return Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled
                              ? AppColors.primary
                              : AppColors.surfaceContainerHigh,
                          border: Border.all(
                            color: filled
                                ? AppColors.primary
                                : AppColors.outline,
                            width: 1.5,
                          ),
                        ),
                      );
                    }),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.gutterMd),
                    Text(
                      _error!,
                      style: AppTypography.labelMd(color: AppColors.error),
                    ),
                  ],
                ],
              ),

              // Numeric Keypad
              Column(
                children: [
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['', '0', '⌫'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((key) {
                          if (key.isEmpty) {
                            return const SizedBox(width: 72, height: 64);
                          }
                          return Material(
                            color: AppColors.surfaceContainer,
                            shape: const CircleBorder(
                              side: BorderSide(color: AppColors.outlineVariant),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: key == '⌫'
                                  ? _onBackspace
                                  : () => _onDigit(key),
                              child: SizedBox(
                                width: 72,
                                height: 64,
                                child: Center(
                                  child: Text(
                                    key,
                                    style: AppTypography.headlineMd(
                                      color: key == '⌫'
                                          ? AppColors.primary
                                          : AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  if (!widget.isSetupMode)
                    TextButton(
                      onPressed: () => context.read<AppStateViewModel>().signOut(),
                      child: Text(
                        'PIN Kodunu Unuttum (Çıkış Yap)',
                        style: AppTypography.labelMd(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
