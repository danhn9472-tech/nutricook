import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../models/food_post_model.dart';
import '../../theme/app_theme.dart';
import '../calendar/calendar_screen.dart';
import '../camera/camera_screen.dart';
import '../camera/custom_camera_screen.dart';
import '../camera/review_post_screen.dart';
import '../chat/messages_screen.dart';
import '../map/map_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final ValueNotifier<int> _feedRefreshTrigger = ValueNotifier<int>(0);
  final ValueNotifier<int> _calendarRefreshTrigger = ValueNotifier<int>(0);
  final ValueNotifier<int> _chatRefreshTrigger = ValueNotifier<int>(0);
  final ValueNotifier<FeedPlaceModel?> _mapFocusTarget =
      ValueNotifier<FeedPlaceModel?>(null);
  int _currentIndex = 1; // 0: Map, 1: Newsfeed (Home), 2: Calendar, 3: Chat

  @override
  void dispose() {
    _feedRefreshTrigger.dispose();
    _calendarRefreshTrigger.dispose();
    _chatRefreshTrigger.dispose();
    _mapFocusTarget.dispose();
    super.dispose();
  }

  void _focusPlaceOnMap(FeedPlaceModel place) {
    setState(() => _currentIndex = 0);
    _mapFocusTarget.value = null;
    _mapFocusTarget.value = place;
  }

  Future<void> _openCameraAndReview() async {
    try {
      final file = await Navigator.of(context).push<XFile>(
        MaterialPageRoute(builder: (_) => const CustomCameraScreen()),
      );
      if (file == null || !mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReviewPostScreen(
            imageFile: file,
            onPostSuccess: () {
              _feedRefreshTrigger.value++;
              _calendarRefreshTrigger.value++;
              if (mounted) setState(() => _currentIndex = 1);
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể mở camera: $e'),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      FoodieMapScreen(focusPlaceTarget: _mapFocusTarget),
      CameraScreen(
        refreshTrigger: _feedRefreshTrigger,
        onPlaceTap: _focusPlaceOnMap,
      ),
      CalendarScreen(refreshTrigger: _calendarRefreshTrigger),
      MessagesScreen(
        refreshTrigger: _chatRefreshTrigger,
        onPlaceTap: _focusPlaceOnMap,
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: screens),

          // Fluid Island Floating Dock (Liquid Glass + Center Camera Button)
          Positioned(
            left: 0,
            right: 0,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      width: 332,
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.surface.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppTheme.borderHighlight,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDockItem(0, Icons.map_outlined, Icons.map_rounded),
                          _buildDockItem(1, Icons.dynamic_feed_outlined, Icons.dynamic_feed_rounded),
                          _buildCenterCameraButton(),
                          _buildDockItem(2, Icons.calendar_today_outlined, Icons.calendar_today_rounded),
                          _buildDockItem(3, Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
                        ],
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

  Widget _buildCenterCameraButton() {
    return GestureDetector(
      onTap: _openCameraAndReview,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.primary, width: 2.5),
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _buildDockItem(int index, IconData icon, IconData activeIcon) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        if (index == 2) {
          _calendarRefreshTrigger.value++;
        } else if (index == 3) {
          _chatRefreshTrigger.value++;
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: AppTheme.fluidCurve,
        width: isSelected ? 58 : 48,
        height: 46,
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? AppTheme.primary.withValues(alpha: 0.35)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Icon(
          isSelected ? activeIcon : icon,
          color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
          size: 22,
        ),
      ),
    );
  }
}
