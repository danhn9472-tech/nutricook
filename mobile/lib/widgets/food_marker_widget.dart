import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/place_model.dart';
import '../theme/app_theme.dart';

class FoodMarkerWidget extends StatelessWidget {
  final MapMarkerModel marker;
  final VoidCallback onTap;

  const FoodMarkerWidget({
    super.key,
    required this.marker,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSavedOnly = marker.latestRating.toUpperCase() == 'SAVED';
    final borderColor = AppTheme.ratingColor(marker.latestRating);
    final thumbUrl = ApiConfig.resolveMediaUrl(marker.thumbnailUrl);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: isSavedOnly
                  ? AppTheme.accentViolet.withValues(alpha: 0.22)
                  : AppTheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 2.5),
            ),
            child: ClipOval(
              child: isSavedOnly || thumbUrl.isEmpty
                  ? Container(
                      color: AppTheme.surfaceElevated,
                      child: Icon(
                        isSavedOnly
                            ? Icons.bookmark_rounded
                            : Icons.restaurant_rounded,
                        size: 20,
                        color: isSavedOnly
                            ? AppTheme.accentViolet
                            : AppTheme.textSecondary,
                      ),
                    )
                  : Image.network(
                      thumbUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppTheme.surfaceElevated,
                        child: const Icon(
                          Icons.restaurant_rounded,
                          size: 18,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
            ),
          ),
          if (marker.isSaved && !isSavedOnly)
            Positioned(
              top: -4,
              left: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: AppTheme.accentViolet,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.background, width: 1.5),
                ),
                child: const Icon(
                  Icons.bookmark_rounded,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
          if (marker.myVisitCount > 1)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.accentCoral,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.background, width: 1.5),
                ),
                child: Text(
                  'x${marker.myVisitCount}',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
