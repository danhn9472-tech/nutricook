import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/food_post_model.dart';
import '../../models/user_model.dart';
import '../../services/app_state.dart';
import '../../services/friend_service.dart';
import '../../theme/app_theme.dart';
import '../feed/feed_screen.dart';
import '../friends_profile/profile_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    this.refreshTrigger,
    this.onPlaceTap,
  });

  final ValueListenable<int>? refreshTrigger;
  final ValueChanged<FeedPlaceModel>? onPlaceTap;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final FriendService _friendService = FriendService();
  String? _selectedUserId;
  String _selectedLabel = 'Tất cả';

  Future<void> _openFilterSheet() async {
    final currentUser = AppState().currentUser;
    List<FriendModel> friends = const [];
    try {
      friends = await _friendService.getFriends();
    } catch (_) {}

    if (!mounted) return;

    final picked = await showModalBottomSheet<({String? id, String label})>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Lọc bảng tin theo người đăng',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _FilterOptionTile(
                      label: 'Tất cả',
                      subtitle: 'Bài viết của bạn và bạn bè',
                      icon: Icons.groups_outlined,
                      isSelected: _selectedUserId == null,
                      onTap: () => Navigator.of(ctx).pop((id: null, label: 'Tất cả')),
                    ),
                    if (currentUser != null)
                      _FilterOptionTile(
                        label: 'Của tôi',
                        subtitle: currentUser.fullName,
                        icon: Icons.person_outline_rounded,
                        isSelected: _selectedUserId == currentUser.id,
                        onTap: () => Navigator.of(ctx).pop(
                          (id: currentUser.id, label: 'Của tôi'),
                        ),
                      ),
                    if (friends.isNotEmpty) ...[
                      const Divider(color: AppTheme.borderHairline, height: 18),
                      ...friends.map(
                        (f) => _FilterOptionTile(
                          label: f.fullName,
                          subtitle: f.friendCode,
                          avatarUrl: f.avatarUrl,
                          isSelected: _selectedUserId == f.id,
                          onTap: () => Navigator.of(ctx).pop(
                            (id: f.id, label: f.fullName),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedUserId = picked.id;
        _selectedLabel = picked.label;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState(),
      builder: (context, _) {
        final user = AppState().currentUser;
        final avatarUrl = ApiConfig.resolveMediaUrl(user?.avatarUrl);
        final initial = (user?.fullName.isNotEmpty ?? false)
            ? user!.fullName[0].toUpperCase()
            : 'U';
        final isFiltered = _selectedUserId != null;

        return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Topbar: Avatar (Profile), Title, User Filter
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.borderHighlight),
                        image: avatarUrl.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(avatarUrl),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: avatarUrl.isEmpty
                          ? Center(
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                  const Text(
                    'Bảng tin',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openFilterSheet,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 136),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isFiltered
                            ? AppTheme.primary.withValues(alpha: 0.14)
                            : AppTheme.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isFiltered
                              ? AppTheme.primary
                              : AppTheme.borderHighlight,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.filter_list_rounded,
                            size: 16,
                            color: isFiltered
                                ? AppTheme.primary
                                : AppTheme.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _selectedLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isFiltered
                                    ? AppTheme.primary
                                    : AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: isFiltered
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Newsfeed
            Expanded(
              child: FeedScreen(
                embedded: true,
                refreshTrigger: widget.refreshTrigger,
                filterUserId: _selectedUserId,
                onPlaceTap: widget.onPlaceTap,
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

class _FilterOptionTile extends StatelessWidget {
  const _FilterOptionTile({
    required this.label,
    required this.subtitle,
    this.icon,
    this.avatarUrl,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData? icon;
  final String? avatarUrl;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(avatarUrl);
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'U';

    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: AppTheme.surfaceElevated,
        backgroundImage: resolved.isNotEmpty ? NetworkImage(resolved) : null,
        child: resolved.isEmpty
            ? (icon != null
                ? Icon(icon, size: 18, color: AppTheme.primary)
                : Text(
                    initial,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ))
            : null,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: AppTheme.primary, size: 20)
          : null,
    );
  }
}
