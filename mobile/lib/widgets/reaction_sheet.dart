import 'package:flutter/material.dart';
import '../models/reaction_model.dart';
import '../services/feed_service.dart';
import '../theme/app_theme.dart';

class ReactionSheet extends StatefulWidget {
  final String postId;

  const ReactionSheet({super.key, required this.postId});

  @override
  State<ReactionSheet> createState() => _ReactionSheetState();
}

class _ReactionSheetState extends State<ReactionSheet> {
  final FeedService _feedService = FeedService();
  late Future<List<PostReactionModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _feedService.getReactions(widget.postId);
  }

  IconData _reactionIcon(String type) {
    switch (type.toUpperCase()) {
      case 'HEART':
        return Icons.favorite_rounded;
      case 'YUMMY':
        return Icons.restaurant_rounded;
      default:
        return Icons.thumb_up_rounded;
    }
  }

  String _reactionLabel(String type) {
    switch (type.toUpperCase()) {
      case 'HEART':
        return 'Yêu thích';
      case 'YUMMY':
        return 'Quá ngon';
      default:
        return 'Thích';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: AppTheme.borderHighlight)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderHighlight,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Bạn bè đã thả biểu cảm',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Chỉ bạn mới xem được danh sách này',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<PostReactionModel>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    snapshot.error.toString(),
                    style: const TextStyle(color: AppTheme.ratingBad, fontSize: 13),
                  ),
                );
              }
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Chưa có ai thả biểu cảm cho bài viết này.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ),
                );
              }
              return ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const Divider(color: AppTheme.borderHairline, height: 16),
                  itemBuilder: (context, index) {
                    final r = items[index];
                    final initial = r.fullName.isNotEmpty
                        ? r.fullName[0].toUpperCase()
                        : 'U';
                    return Row(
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
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            r.fullName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _reactionIcon(r.reactionType),
                                size: 14,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _reactionLabel(r.reactionType),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
