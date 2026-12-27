import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class QuickFilterChips extends StatelessWidget {
  final String selectedRating;
  final String? activeTag;
  final ValueChanged<String> onRatingSelected;
  final VoidCallback onClearTag;

  const QuickFilterChips({
    super.key,
    required this.selectedRating,
    this.activeTag,
    required this.onRatingSelected,
    required this.onClearTag,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('ALL', 'Tất cả', null),
      ('GOOD', 'Ngon', AppTheme.ratingGood),
      ('OK', 'Ổn', AppTheme.ratingOk),
      ('BAD', 'Né', AppTheme.ratingBad),
    ];

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (activeTag != null) ...[
            GestureDetector(
              onTap: onClearTag,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.primary),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activeTag!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: AppTheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          ...items.map((item) {
            final value = item.$1;
            final label = item.$2;
            final dotColor = item.$3;
            final isSelected = selectedRating == value && activeTag == null;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onRatingSelected(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: AppTheme.fluidCurve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.surfaceElevated
                        : AppTheme.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected
                          ? (dotColor ?? AppTheme.primary)
                          : AppTheme.borderHighlight,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (dotColor != null) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
