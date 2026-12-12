import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../domain/models/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../app/view_models/app_state_view_model.dart';

/// First-login onboarding screen asking the user which genres/universes they enjoy.
class GenreOnboardingScreen extends StatefulWidget {
  const GenreOnboardingScreen({
    super.key,
    this.popOnSave = false,
  });

  final bool popOnSave;

  @override
  State<GenreOnboardingScreen> createState() => _GenreOnboardingScreenState();
}

class _GenreOnboardingScreenState extends State<GenreOnboardingScreen> {
  final Set<String> _selected = <String>{};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = context.read<AppStateViewModel>().user?.favoriteGenres;
    if (existing != null && existing.isNotEmpty) {
      _selected.addAll(existing);
    }
  }

  static const _options = [
    ('marvel', 'Marvel'),
    ('anime', 'Anime'),
    ('disney', 'Disney'),
    ('dc', 'DC'),
    ('aksiyon-izle-1', 'Aksiyon'),
    ('bilim-kurgu-izle', 'Bilim Kurgu'),
    ('komedi-izle-2', 'Komedi'),
    ('korku-izle-2', 'Korku'),
    ('gerilim-izle-1', 'Gerilim'),
    ('dram-izle-2', 'Dram'),
    ('romantik-izle-1', 'Romantik'),
    ('fantastik-izle', 'Fantastik'),
    ('macera-izle', 'Macera'),
    ('suc-izle', 'Suç'),
    ('animasyon-izle', 'Animasyon'),
  ];

  Future<void> _continue() async {
    setState(() => _saving = true);
    try {
      final picks = _selected.isEmpty
          ? const ['aksiyon-izle-1', 'bilim-kurgu-izle']
          : _selected.toList();
      await context.read<AppStateViewModel>().saveFavoriteGenres(picks);
      if (mounted && widget.popOnSave) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AppStateViewModel>().user?.name ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.gutterLg),
              Text(
                name.isNotEmpty ? 'Hoş geldin, $name' : 'Hoş geldin!',
                style: AppTypography.labelLg(color: AppColors.primary),
              ),
              const SizedBox(height: AppSpacing.gutterXs),
              Text(
                'Hangi film ve dizi türlerinden hoşlanıyorsun?',
                style: AppTypography.headlineLgMobile(),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(
                'En az 2 tür seç; ana sayfanı zevkine göre kişiselleştirelim.',
                style: AppTypography.bodyMd(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.gutterXl),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: AppSpacing.gutterSm,
                    runSpacing: AppSpacing.gutterSm,
                    children: _options.map((opt) {
                      final active = _selected.contains(opt.$1);
                      return InkWell(
                        onTap: () {
                          setState(() {
                            if (active) {
                              _selected.remove(opt.$1);
                            } else {
                              _selected.add(opt.$1);
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterLg,
                            vertical: AppSpacing.gutterMd,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(
                              color: active
                                  ? AppColors.primary
                                  : AppColors.outlineVariant,
                            ),
                          ),
                          child: Text(
                            opt.$2,
                            style: AppTypography.labelLg(
                              color: active
                                  ? AppColors.onPrimary
                                  : AppColors.onSurface,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterLg),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _saving ? null : _continue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                  child: Text(
                    _selected.length >= 2
                        ? 'Keşfetmeye Başla (${_selected.length} Tür)'
                        : 'Devam Et',
                    style: AppTypography.labelLg(color: AppColors.onPrimary),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              if (GenreItem.featured.isNotEmpty)
                TextButton(
                  onPressed: _saving ? null : _continue,
                  child: Text(
                    'Şimdilik Atla',
                    style: AppTypography.labelMd(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
