import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../config/api_config.dart';
import '../../models/food_post_model.dart';
import '../../services/calendar_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/streak_badge_widget.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.refreshTrigger});

  final ValueListenable<int>? refreshTrigger;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarService _calendarService = CalendarService();

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  int _currentStreak = 0;
  Map<String, CalendarDayModel> _daysMap = {};
  List<CalendarDayDetailModel> _dayDetails = [];
  bool _isLoadingDetails = false;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_onRefreshTriggered);
    _loadOverview(_focusedDay.month, _focusedDay.year);
    _loadDayDetails(_selectedDay);
  }

  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_onRefreshTriggered);
      widget.refreshTrigger?.addListener(_onRefreshTriggered);
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_onRefreshTriggered);
    super.dispose();
  }

  void _onRefreshTriggered() {
    _loadOverview(_focusedDay.month, _focusedDay.year);
    _loadDayDetails(_selectedDay);
  }

  String _dateKey(DateTime day) {
    return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadOverview(int month, int year) async {
    try {
      final overview = await _calendarService.getOverview(month, year);
      if (!mounted) return;
      setState(() {
        _currentStreak = overview.currentStreak;
        _daysMap = {for (final d in overview.days) d.date: d};
      });
    } catch (_) {}
  }

  Future<void> _loadDayDetails(DateTime day) async {
    setState(() => _isLoadingDetails = true);
    try {
      final list = await _calendarService.getDayDetails(day);
      if (!mounted) return;
      setState(() {
        _dayDetails = list;
        _isLoadingDetails = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.surface,
          onRefresh: () async {
            await _loadOverview(_focusedDay.month, _focusedDay.year);
            await _loadDayDetails(_selectedDay);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            children: [
              const Text(
                'Nhật ký bữa ăn',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              StreakBadgeWidget(streak: _currentStreak),
              const SizedBox(height: 16),

              // Double-Bezel Calendar Card
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.borderHairline),
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: AppTheme.borderHighlight),
                  ),
                  child: TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2035, 12, 31),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                      _loadDayDetails(selectedDay);
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                      _loadOverview(focusedDay.month, focusedDay.year);
                    },
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                      leftChevronIcon: Icon(
                        Icons.chevron_left_rounded,
                        color: AppTheme.textPrimary,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    daysOfWeekStyle: const DaysOfWeekStyle(
                      weekdayStyle: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                      weekendStyle: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, _) =>
                          _buildDayCell(day, isSelected: false, isToday: false),
                      todayBuilder: (context, day, _) =>
                          _buildDayCell(day, isSelected: false, isToday: true),
                      selectedBuilder: (context, day, _) =>
                          _buildDayCell(day, isSelected: true, isToday: false),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              Text(
                'Bữa ăn ngày ${_selectedDay.day.toString().padLeft(2, '0')}/${_selectedDay.month.toString().padLeft(2, '0')}/${_selectedDay.year}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _buildDayDetailsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayCell(
    DateTime day, {
    required bool isSelected,
    required bool isToday,
  }) {
    final entry = _daysMap[_dateKey(day)];
    final hasPhoto = entry != null && entry.thumbnailUrl.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isSelected
            ? AppTheme.primary.withValues(alpha: 0.2)
            : AppTheme.surfaceElevated.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? AppTheme.primary
              : (isToday ? AppTheme.borderHighlight : Colors.transparent),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPhoto)
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Opacity(
                opacity: 0.55,
                child: Image.network(
                  ApiConfig.resolveMediaUrl(entry.thumbnailUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: (isSelected || hasPhoto)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
              ),
            ),
          ),
          if (entry != null && entry.postCount > 1)
            Positioned(
              right: 3,
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${entry.postCount}',
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111113),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayDetailsSection() {
    if (_isLoadingDetails) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    if (_dayDetails.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderHairline),
        ),
        child: const Center(
          child: Text(
            'Không có ảnh bữa ăn nào trong ngày này.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return Column(
      children: _dayDetails.map((item) {
        final ratingColor = AppTheme.ratingColor(item.rating);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderHighlight),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  ApiConfig.resolveMediaUrl(item.imageUrl),
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 68,
                    height: 68,
                    color: AppTheme.surfaceElevated,
                    child: const Icon(Icons.fastfood_outlined, size: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.placeName ?? 'Cơm nhà',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ratingColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AppTheme.ratingLabel(item.rating),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: ratingColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatTime(item.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (item.caption != null && item.caption!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.caption!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
