import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_icons.dart';

/// Reusable network poster with dark placeholder, HD URL upgrade, and fallback icon.
class PosterImage extends StatelessWidget {
  const PosterImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final BoxFit fit;

  static String? upgradeToHd(String? raw) {
    final clean = raw?.trim();
    if (clean == null || clean.isEmpty) return null;
    return clean
        .replaceFirst(RegExp(r'/thumb_/[^/]+/', caseSensitive: false), '/')
        .replaceFirst(
          RegExp(r'-\d{2,4}x\d{2,4}(?=\.(?:webp|jpe?g|png)(?:\?|$))',
              caseSensitive: false),
          '',
        );
  }

  @override
  Widget build(BuildContext context) {
    final cleanUrl = upgradeToHd(url);
    if (cleanUrl == null || cleanUrl.isEmpty) {
      return _fallback();
    }
    return CachedNetworkImage(
      imageUrl: cleanUrl,
      fit: fit,
      filterQuality: FilterQuality.high,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (_, __) => Container(
        color: AppColors.surfaceContainerHigh,
      ),
      errorWidget: (_, __, ___) {
        final original = url?.trim();
        if (original != null && original != cleanUrl) {
          return CachedNetworkImage(
            imageUrl: original,
            fit: fit,
            filterQuality: FilterQuality.high,
            errorWidget: (_, __, ___) => _fallback(),
          );
        }
        return _fallback();
      },
    );
  }

  Widget _fallback() {
    return Container(
      color: AppColors.surfaceContainerHigh,
      alignment: Alignment.center,
      child: AppIcons.brandMark(
        size: 30,
        color: AppColors.outline,
      ),
    );
  }
}

/// Canonical `card-interactive` 2:3 poster card from Ana Sayfa & Profil.
class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.posterUrl,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String? posterUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadii.lg - 1),
                  ),
                  child: PosterImage(url: posterUrl),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.gutterSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.gutterXs),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd(
                        color: AppColors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
