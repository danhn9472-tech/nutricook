import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StreakBadgeWidget extends StatelessWidget {
  final int streak;

  const StreakBadgeWidget({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    final hasStreak = streak > 0;

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: hasStreak
                ? AppTheme.primary.withValues(alpha: 0.4)
                : AppTheme.borderHighlight,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: hasStreak
                    ? AppTheme.primary.withValues(alpha: 0.16)
                    : AppTheme.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department_rounded,
                size: 20,
                color: hasStreak ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasStreak
                        ? 'Chuỗi $streak ngày liên tục'
                        : 'Chưa có chuỗi ngày ăn',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasStreak
                        ? 'Duy trì chụp bữa ăn mỗi ngày để giữ chuỗi'
                        : 'Chụp bữa ăn hôm nay để bắt đầu chuỗi mới',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
