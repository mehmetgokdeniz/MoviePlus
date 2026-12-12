import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class AvatarOption {
  const AvatarOption({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;

  String get assetPath => 'assets/avatars/$id.jpg';

  static const List<AvatarOption> all = [
    AvatarOption(id: 'samurai', label: 'Anime Ronin'),
    AvatarOption(id: 'cyber', label: 'Cyberpunk'),
    AvatarOption(id: 'wizard', label: 'Büyücü'),
    AvatarOption(id: 'crown', label: 'Movie+ VIP'),
    AvatarOption(id: 'hero', label: 'Marvel'),
    AvatarOption(id: 'galaxy', label: 'DC'),
  ];
}

/// Circular Disney+-style profile avatar with metallic gold ring and optional PIN lock badge.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.avatarId,
    required this.initials,
    this.size = 64,
    this.showLockBadge = false,
    this.highlighted = true,
  });

  final String avatarId;
  final String initials;
  final double size;
  final bool showLockBadge;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final safeId = AvatarOption.all.any((a) => a.id == avatarId)
        ? avatarId
        : 'hero';
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryContainer,
              border: Border.all(
                color: highlighted ? AppColors.primary : AppColors.outline,
                width: highlighted ? 2.4 : 1.5,
              ),
              boxShadow: highlighted
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/avatars/$safeId.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    initials,
                    style: AppTypography.headlineMd(color: AppColors.primary)
                        .copyWith(fontSize: size * 0.34),
                  ),
                ),
              ),
            ),
          ),
          if (showLockBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.28,
                height: size * 0.28,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.lock_rounded,
                  size: size * 0.16,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom sheet allowing the user to pick their favorite Disney+-style circular avatar.
Future<void> showAvatarPickerSheet({
  required BuildContext context,
  required String currentAvatarId,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surfaceContainer,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.gutterLg,
            AppSpacing.pageMargin,
            AppSpacing.gutterXl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outline,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.gutterLg),
              Text(
                'Profil Simgeni Seç',
                textAlign: TextAlign.center,
                style: AppTypography.headlineMd(),
              ),
              const SizedBox(height: AppSpacing.gutterLg),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppSpacing.gutterLg,
                  crossAxisSpacing: AppSpacing.gutterMd,
                  childAspectRatio: 0.85,
                ),
                itemCount: AvatarOption.all.length,
                itemBuilder: (_, index) {
                  final opt = AvatarOption.all[index];
                  final selected = opt.id == currentAvatarId;
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelected(opt.id);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ProfileAvatar(
                          avatarId: opt.id,
                          initials: opt.label.substring(0, 1),
                          size: 76,
                          highlighted: selected,
                        ),
                        const SizedBox(height: AppSpacing.gutterXs),
                        Text(
                          opt.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMd(
                            color: selected
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
