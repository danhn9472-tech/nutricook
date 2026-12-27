import 'package:flutter/material.dart';
import '../models/place_model.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';

class VenueSuggestionChips extends StatelessWidget {
  final List<PlaceSuggestionModel> suggestions;
  final String? selectedPlaceId;
  final bool isLoading;
  final ValueChanged<PlaceSuggestionModel?> onSelected;

  const VenueSuggestionChips({
    super.key,
    required this.suggestions,
    required this.selectedPlaceId,
    required this.isLoading,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        height: 40,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primary,
            ),
          ),
        ),
      );
    }

    if (suggestions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Text(
          'Chưa có quán gợi ý trong bán kính 100m. Bạn có thể nhập tên quán mới bên dưới.',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final place = suggestions[index];
          final isSelected = place.id == selectedPlaceId;
          final distanceText = LocationService.formatDistance(place.distanceMeters);
          final visitNote = place.userVisitCount > 0
              ? ' • ${place.userVisitCount}x'
              : '';

          return GestureDetector(
            onTap: () => onSelected(isSelected ? null : place),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: AppTheme.fluidCurve,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary.withValues(alpha: 0.16)
                    : AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.borderHighlight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${place.name} ($distanceText$visitNote)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
