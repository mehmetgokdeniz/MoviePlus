import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_icons.dart';

/// Canonical Bottom Navigation Shell shared between Ana Sayfa & Profil.
/// Matches Stitch HTML: `bg-surface-container-low border-t border-outline-variant`
/// with center floating 56x56 `#5CE66D` play button (`-mt-6`).
class MovieBottomNav extends StatelessWidget {
  const MovieBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onCenterPlayTap,
  });

  final int currentIndex; // 0 = Ana Sayfa, 1 = Profil
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCenterPlayTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return SizedBox(
      height: 76 + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 64 + bottomInset,
            padding: EdgeInsets.only(
              left: AppSpacing.gutterXl,
              right: AppSpacing.gutterXl,
              top: AppSpacing.gutterSm,
              bottom: AppSpacing.gutterSm + bottomInset,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainerLow,
              border: Border(
                top: BorderSide(color: AppColors.outlineVariant, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavTab(
                  label: 'Ana Sayfa',
                  active: currentIndex == 0,
                  icon: AppIcons.home(
                    size: 20,
                    active: currentIndex == 0,
                    color: currentIndex == 0
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                  onTap: () => onTabSelected(0),
                ),
                const SizedBox(width: 64),
                _NavTab(
                  label: 'Profil',
                  active: currentIndex == 1,
                  icon: AppIcons.user(
                    size: 20,
                    active: currentIndex == 1,
                    color: currentIndex == 1
                        ? AppColors.primary
                        : AppColors.onSurfaceVariant,
                  ),
                  onTap: () => onTabSelected(1),
                ),
              ],
            ),
          ),
          // Center Floating Play/Discover Action (-mt-6)
          Positioned(
            top: 0,
            child: Semantics(
              button: true,
              label: 'Hemen İzle',
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                elevation: 8,
                shadowColor: AppColors.scrim.withValues(alpha: 0.55),
                child: InkWell(
                  onTap: onCenterPlayTap,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 2),
                        child: AppIcons.playFilled(
                          size: 24,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.active,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutterMd,
          vertical: AppSpacing.gutterXs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: AppSpacing.gutterXs),
            Text(
              label,
              style: AppTypography.labelSm(
                color: active ? AppColors.primary : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
