import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../models/chat_model.dart';
import '../../models/food_post_model.dart';
import '../../models/user_model.dart';
import '../../services/chat_service.dart';
import '../../theme/app_theme.dart';
import 'chat_detail_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    this.refreshTrigger,
    this.onPlaceTap,
  });

  final ValueListenable<int>? refreshTrigger;
  final ValueChanged<FeedPlaceModel>? onPlaceTap;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final ChatService _chatService = ChatService();
  List<ConversationModel> _conversations = [];
  List<FriendModel> _friends = [];
  bool _isLoading = true;
  bool _isOpeningDirect = false;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_onRefreshTriggered);
    _loadConversations();
  }

  @override
  void didUpdateWidget(covariant MessagesScreen oldWidget) {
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
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _chatService.getConversations(),
        _chatService.getFriends(),
      ]);
      if (!mounted) return;
      setState(() {
        _conversations = results[0] as List<ConversationModel>;
        _friends = results[1] as List<FriendModel>;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openDirectChat(FriendModel friend) async {
    if (_isOpeningDirect) return;
    setState(() => _isOpeningDirect = true);
    try {
      final data = await _chatService.getOrCreateDirectConversation(friend.id);
      if (!mounted) return;
      final convId = data['id'] as String;
      final title = data['title'] as String? ?? friend.fullName;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            conversationId: convId,
            title: title,
            onPlaceTap: widget.onPlaceTap,
          ),
        ),
      );
      if (mounted) _loadConversations();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    } finally {
      if (mounted) setState(() => _isOpeningDirect = false);
    }
  }

  void _openCreateGroup() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateGroupSheet(
        chatService: _chatService,
        onCreated: (id, title) {
          _loadConversations();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: id,
                title: title,
                onPlaceTap: widget.onPlaceTap,
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes}p';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: AppTheme.surface,
          onRefresh: _loadConversations,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Trò chuyện',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: _openCreateGroup,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.borderHighlight),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.group_add_outlined,
                              size: 16,
                              color: AppTheme.primary,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Tạo nhóm',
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
                ),
              ),
              if (_friends.isNotEmpty) _buildFriendsStrip(),
              Expanded(child: _buildList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFriendsStrip() {
    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        itemCount: _friends.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final friend = _friends[index];
          final avatarUrl = ApiConfig.resolveMediaUrl(friend.avatarUrl);
          final initial = friend.fullName.isNotEmpty
              ? friend.fullName[0].toUpperCase()
              : 'U';

          return GestureDetector(
            onTap: () => _openDirectChat(friend),
            child: SizedBox(
              width: 56,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.surfaceElevated,
                    backgroundImage: avatarUrl.isNotEmpty
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: avatarUrl.isEmpty
                        ? Text(
                            initial,
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    friend.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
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

  Widget _buildList() {
    if (_isLoading && _conversations.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_conversations.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 80),
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 48,
            color: AppTheme.textSecondary,
          ),
          SizedBox(height: 12),
          Center(
            child: Text(
              'Chưa có cuộc hội thoại nào',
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
              'Nhắn riêng từ bài viết trên Bảng tin hoặc tạo nhóm chat mới.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: _conversations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final conv = _conversations[index];
        final initial = conv.title.isNotEmpty
            ? conv.title[0].toUpperCase()
            : 'C';

        return GestureDetector(
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatDetailScreen(
                  conversationId: conv.id,
                  title: conv.title,
                  onPlaceTap: widget.onPlaceTap,
                ),
              ),
            );
            _loadConversations();
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderHairline),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.surfaceElevated,
                  child: conv.isGroup
                      ? const Icon(
                          Icons.groups_outlined,
                          color: AppTheme.primary,
                          size: 20,
                        )
                      : Text(
                          initial,
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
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
                              conv.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (conv.lastMessage != null)
                            Text(
                              _formatTime(conv.lastMessage!.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        conv.lastMessage?.content ?? 'Bắt đầu cuộc trò chuyện',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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

class _CreateGroupSheet extends StatefulWidget {
  final ChatService chatService;
  final void Function(String id, String title) onCreated;

  const _CreateGroupSheet({
    required this.chatService,
    required this.onCreated,
  });

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _titleController = TextEditingController();
  List<FriendModel> _friends = [];
  final Set<String> _selectedIds = {};
  bool _isLoading = true;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    try {
      final list = await widget.chatService.getFriends();
      if (mounted) {
        setState(() {
          _friends = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _create() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nhập tên nhóm và chọn ít nhất 1 người bạn.'),
          backgroundColor: AppTheme.ratingOk,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);
    try {
      final res = await widget.chatService.createGroup(
        title: title,
        memberIds: _selectedIds.toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated(res['id'] as String, res['title'] as String);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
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
              'Tạo nhóm chat mới',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Tên nhóm (VD: Hội Phở)'),
            ),
            const SizedBox(height: 14),
            const Text(
              'Chọn thành viên',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    )
                  : (_friends.isEmpty
                      ? const Text(
                          'Bạn chưa có bạn bè nào để thêm vào nhóm.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _friends.length,
                          itemBuilder: (_, idx) {
                            final f = _friends[idx];
                            final checked = _selectedIds.contains(f.id);
                            return CheckboxListTile(
                              value: checked,
                              activeColor: AppTheme.primary,
                              checkColor: const Color(0xFF111113),
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                f.fullName,
                                style: const TextStyle(fontSize: 14),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedIds.add(f.id);
                                  } else {
                                    _selectedIds.remove(f.id);
                                  }
                                });
                              },
                            );
                          },
                        )),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isCreating ? null : _create,
              child: Text(_isCreating ? 'Đang tạo...' : 'Tạo nhóm'),
            ),
          ],
        ),
      ),
    );
  }
}
