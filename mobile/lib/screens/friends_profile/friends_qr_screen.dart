import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../config/api_config.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../services/app_state.dart';
import '../../services/friend_service.dart';
import '../../theme/app_theme.dart';

class FriendsQrScreen extends StatefulWidget {
  const FriendsQrScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<FriendsQrScreen> createState() => _FriendsQrScreenState();
}

class _FriendsQrScreenState extends State<FriendsQrScreen>
    with SingleTickerProviderStateMixin {
  final FriendService _friendService = FriendService();
  late final TabController _tabController;
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  List<FriendModel> _friends = const [];
  List<FriendModel> _pendingRequests = const [];
  bool _isLoadingFriends = true;
  bool _isProcessingScan = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _loadFriends();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    setState(() => _isLoadingFriends = true);
    try {
      final results = await Future.wait([
        _friendService.getFriends(),
        _friendService.getPendingRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _friends = results[0];
        _pendingRequests = results[1];
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoadingFriends = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.ratingBad : AppTheme.surfaceElevated,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    _showSnack('Đã sao chép mã $code');
  }

  Future<void> _connectWithCode(String code) async {
    try {
      final friend = await _friendService.connectByCode(code);
      if (!mounted) return;
      _showSnack('Đã gửi lời mời kết bạn tới ${friend.fullName}');
      await _loadFriends();
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Không thể kết nối bạn bè, vui lòng thử lại.', isError: true);
    }
  }

  Future<void> _acceptRequest(FriendModel req) async {
    try {
      await _friendService.acceptRequest(req.id);
      if (!mounted) return;
      _showSnack('Đã trở thành bạn bè với ${req.fullName}');
      await _loadFriends();
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _declineRequest(FriendModel req) async {
    try {
      await _friendService.declineRequest(req.id);
      if (!mounted) return;
      _showSnack('Đã từ chối lời mời của ${req.fullName}');
      await _loadFriends();
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _onBarcodeDetect(BarcodeCapture capture) async {
    if (_isProcessingScan || _tabController.index != 1) return;

    String? detectedCode;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      final parsed = FriendService.extractFriendCode(raw);
      if (parsed != null) {
        detectedCode = parsed;
        break;
      }
    }
    if (detectedCode == null) return;

    setState(() => _isProcessingScan = true);
    await HapticFeedback.mediumImpact();
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.borderHighlight),
        ),
        title: const Text(
          'Tìm thấy mã kết bạn',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18),
        ),
        content: RichText(
          text: TextSpan(
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            children: [
              const TextSpan(text: 'Xác nhận kết bạn với mã '),
              TextSpan(
                text: detectedCode,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const TextSpan(text: '?'),
            ],
          ),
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
              minimumSize: const Size(120, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Kết Bạn Ngay'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _connectWithCode(detectedCode);
    }

    if (mounted) {
      setState(() => _isProcessingScan = false);
    }
  }

  Future<void> _openManualCodeSheet() async {
    final submitted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ManualCodeSheet(),
    );

    if (submitted != null && submitted.isNotEmpty && mounted) {
      await _connectWithCode(submitted);
    }
  }

  void _showFriendDetail(FriendModel friend) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _UserAvatar(
                name: friend.fullName,
                avatarUrl: friend.avatarUrl,
                radius: 34,
              ),
              const SizedBox(height: 12),
              Text(
                friend.fullName,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Mã bạn bè: ${friend.friendCode}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _copyCode(friend.friendCode);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textPrimary,
                  side: const BorderSide(color: AppTheme.borderHighlight),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Sao chép mã bạn bè'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bạn bè & Mã QR'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          dividerColor: AppTheme.borderHairline,
          tabs: [
            const Tab(text: 'Mã của tôi'),
            const Tab(text: 'Quét mã'),
            Tab(
              text: _pendingRequests.isEmpty
                  ? 'Bạn bè'
                  : 'Bạn bè (${_pendingRequests.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyQrTab(),
          _buildScanQrTab(),
          _buildFriendsListTab(),
        ],
      ),
    );
  }

  Widget _buildMyQrTab() {
    final user = AppState().currentUser;
    final friendCode = user?.friendCode ?? '';
    final qrPayload = '${FriendService.qrPrefix}$friendCode';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppTheme.borderHairline),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.borderHighlight),
              ),
              child: Column(
                children: [
                  _UserAvatar(
                    name: user?.fullName ?? 'U',
                    avatarUrl: user?.avatarUrl,
                    radius: 28,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.fullName ?? 'Người dùng',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${user?.username ?? ''}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: QrImageView(
                      data: qrPayload,
                      version: QrVersions.auto,
                      size: 200,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Color(0xFF111113),
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Color(0xFF111113),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderHairline),
                    ),
                    child: Text(
                      friendCode.isEmpty ? '---' : friendCode,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: friendCode.isEmpty
                              ? null
                              : () => _copyCode(friendCode),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Sao chép mã'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _openManualCodeSheet,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              side: const BorderSide(color: AppTheme.borderHighlight),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.keyboard_rounded, size: 18),
            label: const Text('Nhập mã kết bạn thủ công'),
          ),
        ],
      ),
    );
  }

  Widget _buildScanQrTab() {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _scannerController,
          onDetect: _onBarcodeDetect,
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.primary, width: 2.5),
              ),
            ),
          ),
        ),
        Positioned(
          top: 20,
          right: 20,
          child: IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.55),
              foregroundColor: AppTheme.textPrimary,
            ),
            onPressed: () async {
              await _scannerController.toggleTorch();
              if (mounted) setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 32,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderHighlight),
            ),
            child: const Text(
              'Đưa mã QR Foodie của bạn bè vào khung ngắm để kết nối.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFriendsListTab() {
    if (_isLoadingFriends) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_friends.isEmpty && _pendingRequests.isEmpty) {
      return RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: _loadFriends,
        child: ListView(
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 80),
            const Icon(
              Icons.group_add_rounded,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có bạn bè nào',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chia sẻ mã QR của bạn hoặc quét mã của bạn bè để cùng khám phá quán ngon.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _tabController.animateTo(1),
              child: const Text('Quét mã ngay'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _loadFriends,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_pendingRequests.isNotEmpty) ...[
            Text(
              'Lời mời kết bạn (${_pendingRequests.length})',
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ..._pendingRequests.map(
              (req) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      _UserAvatar(
                        name: req.fullName,
                        avatarUrl: req.avatarUrl,
                        radius: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              req.fullName,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              req.friendCode,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Từ chối',
                        onPressed: () => _declineRequest(req),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surfaceElevated,
                          foregroundColor: AppTheme.ratingBad,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Chấp nhận',
                        onPressed: () => _acceptRequest(req),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: const Color(0xFF111113),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_friends.isNotEmpty) ...[
            const Text(
              'Bạn bè đã kết nối',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ..._friends.map(
              (friend) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _showFriendDetail(friend),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderHairline),
                    ),
                    child: Row(
                      children: [
                        _UserAvatar(
                          name: friend.fullName,
                          avatarUrl: friend.avatarUrl,
                          radius: 22,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                friend.fullName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                friend.friendCode,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({
    required this.name,
    required this.avatarUrl,
    required this.radius,
  });

  final String name;
  final String? avatarUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(avatarUrl);
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.surfaceElevated,
      backgroundImage: resolved.isNotEmpty ? NetworkImage(resolved) : null,
      child: resolved.isEmpty
          ? Text(
              initial,
              style: TextStyle(
                fontSize: radius * 0.72,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            )
          : null,
    );
  }
}

class _ManualCodeSheet extends StatefulWidget {
  const _ManualCodeSheet();

  @override
  State<_ManualCodeSheet> createState() => _ManualCodeSheetState();
}

class _ManualCodeSheetState extends State<_ManualCodeSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nhập mã kết bạn',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Dán mã dạng FOOD-XXXX hoặc liên kết QR từ bạn bè.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'VD: FOOD-8X9A'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
            child: const Text('Kết Bạn Ngay'),
          ),
        ],
      ),
    );
  }
}
