import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_config.dart';
import '../../models/food_post_model.dart';
import '../../services/app_state.dart';
import '../../services/feed_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/private_reply_modal.dart';
import '../../widgets/reaction_sheet.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    this.embedded = false,
    this.refreshTrigger,
    this.filterUserId,
    this.onPlaceTap,
  });

  final bool embedded;
  final ValueListenable<int>? refreshTrigger;
  final String? filterUserId;
  final ValueChanged<FeedPlaceModel>? onPlaceTap;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final FeedService _feedService = FeedService();
  final List<FoodPostModel> _posts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_onRefreshTriggered);
    AppState().addListener(_onAppStateChanged);
    _loadFeed();
  }

  @override
  void didUpdateWidget(covariant FeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_onRefreshTriggered);
      widget.refreshTrigger?.addListener(_onRefreshTriggered);
    }
    if (oldWidget.filterUserId != widget.filterUserId) {
      _loadFeed();
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_onRefreshTriggered);
    AppState().removeListener(_onAppStateChanged);
    super.dispose();
  }

  void _onAppStateChanged() {
    final user = AppState().currentUser;
    if (user == null || !mounted) return;
    bool changed = false;
    for (int i = 0; i < _posts.length; i++) {
      final p = _posts[i];
      if (p.user.id == user.id &&
          (p.user.avatarUrl != user.avatarUrl ||
              p.user.fullName != user.fullName)) {
        _posts[i] = FoodPostModel(
          id: p.id,
          user: FeedUserModel(
            id: p.user.id,
            fullName: user.fullName,
            avatarUrl: user.avatarUrl,
          ),
          place: p.place,
          isPrivateLocation: p.isPrivateLocation,
          imageUrl: p.imageUrl,
          thumbnailUrl: p.thumbnailUrl,
          rating: p.rating,
          caption: p.caption,
          tags: p.tags,
          createdAt: p.createdAt,
          myReaction: p.myReaction,
        );
        changed = true;
      }
    }
    if (changed) setState(() {});
  }

  void _onRefreshTriggered() {
    _loadFeed();
  }

  Future<void> _loadFeed() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _feedService.getFeed(
        page: 1,
        pageSize: 20,
        targetUserId: widget.filterUserId,
      );
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(list);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _sendReaction(int index, String reactionType) async {
    final post = _posts[index];
    if (post.myReaction != null) return;

    try {
      await _feedService.addReaction(post.id, reactionType);
      if (!mounted) return;
      setState(() {
        _posts[index] = FoodPostModel(
          id: post.id,
          user: post.user,
          place: post.place,
          isPrivateLocation: post.isPrivateLocation,
          imageUrl: post.imageUrl,
          thumbnailUrl: post.thumbnailUrl,
          rating: post.rating,
          caption: post.caption,
          tags: post.tags,
          createdAt: post.createdAt,
          myReaction: reactionType,
        );
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  Future<void> _downloadImage(String imageUrl, String postId) async {
    if (imageUrl.isEmpty) return;
    try {
      if (!kIsWeb && Platform.isAndroid) {
        final res = await http
            .get(Uri.parse(imageUrl))
            .timeout(const Duration(seconds: 20));
        if (res.statusCode == 200) {
          try {
            final dir = Directory('/storage/emulated/0/Download');
            if (await dir.exists()) {
              final file = File('${dir.path}/foodie_$postId.jpg');
              await file.writeAsBytes(res.bodyBytes);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Đã tải ảnh vào Download/foodie_$postId.jpg'),
                  backgroundColor: AppTheme.surfaceElevated,
                ),
              );
              return;
            }
          } catch (_) {
            // Fallback to opening in browser/downloader below
          }
        }
      }

      final uri = Uri.parse(imageUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể tải ảnh: $e'),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  Future<void> _confirmAndDeletePost(FoodPostModel post, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.borderHighlight),
        ),
        title: const Text(
          'Xóa bài viết?',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 17),
        ),
        content: const Text(
          'Bài viết này sẽ bị xóa vĩnh viễn khỏi bảng tin và bản đồ.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Huỷ',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.ratingBad,
              foregroundColor: Colors.white,
              minimumSize: const Size(88, 38),
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _feedService.deletePost(post.id);
      if (!mounted) return;
      setState(() {
        _posts.removeWhere((p) => p.id == post.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa bài viết'),
          backgroundColor: AppTheme.surfaceElevated,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  void _openPostOptions(FoodPostModel post, int index, bool isOwner) {
    final imageUrl = ApiConfig.resolveMediaUrl(post.imageUrl);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.download_rounded,
                  color: AppTheme.textPrimary,
                ),
                title: const Text(
                  'Tải ảnh xuống',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _downloadImage(imageUrl, post.id);
                },
              ),
              if (isOwner)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTheme.ratingBad,
                  ),
                  title: const Text(
                    'Xóa bài viết',
                    style: TextStyle(
                      color: AppTheme.ratingBad,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _confirmAndDeletePost(post, index);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AppState().currentUser?.id;

    final feedBody = RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: AppTheme.surface,
      onRefresh: _loadFeed,
      child: _buildBody(currentUserId),
    );

    if (widget.embedded) {
      return feedBody;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bảng tin bạn bè'),
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: feedBody,
    );
  }

  Widget _buildBody(String? currentUserId) {
    if (_isLoading && _posts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_error != null && _posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.ratingBad),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: _loadFeed,
              child: const Text('Thử lại'),
            ),
          ),
        ],
      );
    }

    if (_posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 100),
          Icon(Icons.restaurant_outlined, size: 48, color: AppTheme.textSecondary),
          SizedBox(height: 12),
          Center(
            child: Text(
              'Chưa có bài viết nào',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          SizedBox(height: 6),
          Center(
            child: Text(
              'Hãy chụp bữa ăn đầu tiên hoặc kết bạn để xem bảng tin.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 8, 16, widget.embedded ? 100 : 32),
      itemCount: _posts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 18),
      itemBuilder: (context, index) {
        final post = _posts[index];
        final isOwner = currentUserId != null && post.user.id == currentUserId;
        return _buildPostCard(post, index, isOwner);
      },
    );
  }

  Widget _buildPostCard(FoodPostModel post, int index, bool isOwner) {
    final initial = post.user.fullName.isNotEmpty
        ? post.user.fullName[0].toUpperCase()
        : 'U';
    final ratingColor = AppTheme.ratingColor(post.rating);
    final imageUrl = ApiConfig.resolveMediaUrl(post.imageUrl);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.borderHighlight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.user.fullName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        _formatTimeAgo(post.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!post.isPrivateLocation)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ratingColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ratingColor.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      AppTheme.ratingLabel(post.rating),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ratingColor,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => _openPostOptions(post, index, isOwner),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Photo with Location Pill Overlay
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppTheme.surfaceElevated,
                        child: const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!post.isPrivateLocation && post.place != null)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () {
                          final place = post.place!;
                          if (place.latitude != null &&
                              place.longitude != null &&
                              widget.onPlaceTap != null) {
                            widget.onPlaceTap!(place);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.background.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppTheme.borderHighlight),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  (post.place!.address?.isNotEmpty ?? false)
                                      ? '${post.place!.name} • ${post.place!.address}'
                                      : post.place!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              if (post.place!.latitude != null &&
                                  post.place!.longitude != null &&
                                  widget.onPlaceTap != null) ...[
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 14,
                                  color: AppTheme.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // Caption & Tags
            if (post.caption != null && post.caption!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                post.caption!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textPrimary,
                  height: 1.4,
                ),
              ),
            ],
            if (post.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: post.tags
                    .map(
                      (t) => Text(
                        t,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: 14),
            const Divider(color: AppTheme.borderHairline, height: 1),
            const SizedBox(height: 12),

            // Action Bar (Strict Single Reaction, NO count + Private Reply)
            Row(
              children: [
                if (isOwner)
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ReactionSheet(postId: post.id),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.borderHighlight),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_border_rounded,
                            size: 16,
                            color: AppTheme.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Xem biểu cảm',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  _buildReactionControl(post, index),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => PrivateReplyModal(post: post),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.borderHighlight),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 15,
                            color: AppTheme.textPrimary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Nhắn riêng',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionControl(FoodPostModel post, int index) {
    final reacted = post.myReaction != null;
    if (reacted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.45)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_rounded, size: 15, color: AppTheme.primary),
            SizedBox(width: 6),
            Text(
              'Đã thả biểu cảm',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _reactionIconButton(index, 'HEART', Icons.favorite_border_rounded),
        const SizedBox(width: 8),
        _reactionIconButton(index, 'YUMMY', Icons.restaurant_outlined),
        const SizedBox(width: 8),
        _reactionIconButton(index, 'LIKE', Icons.thumb_up_outlined),
      ],
    );
  }

  Widget _reactionIconButton(int index, String type, IconData icon) {
    return GestureDetector(
      onTap: () => _sendReaction(index, type),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.borderHighlight),
        ),
        child: Icon(icon, size: 16, color: AppTheme.textPrimary),
      ),
    );
  }
}
