import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/api_config.dart';
import '../../config/map_config.dart';
import '../../models/food_post_model.dart';
import '../../models/place_model.dart';
import '../../models/user_model.dart';
import '../../services/chat_service.dart';
import '../../services/location_service.dart';
import '../../services/map_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/food_marker_widget.dart';
import '../../widgets/map_search_bar.dart';
import '../../widgets/quick_filter_chips.dart';

class FoodieMapScreen extends StatefulWidget {
  const FoodieMapScreen({
    super.key,
    this.focusPlaceTarget,
  });

  final ValueListenable<FeedPlaceModel?>? focusPlaceTarget;

  @override
  State<FoodieMapScreen> createState() => _FoodieMapScreenState();
}

class _FoodieMapScreenState extends State<FoodieMapScreen> {
  final MapController _mapController = MapController();
  final MapService _mapService = MapService();

  double _currentLat = LocationService.defaultLat;
  double _currentLng = LocationService.defaultLng;

  List<MapMarkerModel> _markers = [];
  String _selectedRating = 'ALL';
  String? _activeTag;
  bool _isDarkMap = true;
  Timer? _moveDebounce;

  @override
  void initState() {
    super.initState();
    widget.focusPlaceTarget?.addListener(_onFocusPlaceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMarkers();
      _centerOnUserGps();
    });
  }

  @override
  void didUpdateWidget(covariant FoodieMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusPlaceTarget != widget.focusPlaceTarget) {
      oldWidget.focusPlaceTarget?.removeListener(_onFocusPlaceChanged);
      widget.focusPlaceTarget?.addListener(_onFocusPlaceChanged);
    }
  }

  void _onFocusPlaceChanged() {
    final place = widget.focusPlaceTarget?.value;
    if (place == null || place.latitude == null || place.longitude == null) {
      return;
    }
    _mapController.move(LatLng(place.latitude!, place.longitude!), 16.5);
    _loadMarkers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openPlaceDetail(place.id);
    });
  }

  Future<void> _centerOnUserGps() async {
    final loc = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _currentLat = loc.latitude;
      _currentLng = loc.longitude;
    });
    if (loc.isRealGps && widget.focusPlaceTarget?.value == null) {
      _mapController.move(LatLng(loc.latitude, loc.longitude), 15);
      _loadMarkers();
    }
  }

  @override
  void dispose() {
    widget.focusPlaceTarget?.removeListener(_onFocusPlaceChanged);
    _moveDebounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadMarkers() async {
    try {
      double minLat = _currentLat - 0.05;
      double maxLat = _currentLat + 0.05;
      double minLng = _currentLng - 0.05;
      double maxLng = _currentLng + 0.05;

      try {
        final bounds = _mapController.camera.visibleBounds;
        minLat = bounds.south;
        maxLat = bounds.north;
        minLng = bounds.west;
        maxLng = bounds.east;
      } catch (_) {}

      if (_activeTag != null) {
        final searchRes = await _mapService.search(
          keyword: _activeTag!,
          latitude: _currentLat,
          longitude: _currentLng,
        );
        if (!mounted) return;
        setState(() {
          _markers = searchRes.matchedPlaces
              .map(
                (p) => MapMarkerModel(
                  placeId: p.placeId,
                  name: p.name,
                  latitude: p.latitude,
                  longitude: p.longitude,
                  thumbnailUrl: p.thumbnailUrl,
                  latestRating: p.latestRating,
                  myVisitCount: 1,
                ),
              )
              .toList();
        });
        return;
      }

      final list = await _mapService.getMarkers(
        minLat: minLat,
        maxLat: maxLat,
        minLng: minLng,
        maxLng: maxLng,
        rating: _selectedRating,
      );
      if (!mounted) return;
      setState(() => _markers = list);
    } catch (_) {}
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd) {
      _moveDebounce?.cancel();
      _moveDebounce = Timer(const Duration(milliseconds: 350), _loadMarkers);
    }
  }

  void _openPlaceDetail(String placeId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlaceDetailSheet(
        placeId: placeId,
        currentLat: _currentLat,
        currentLng: _currentLng,
        onSavedChanged: _loadMarkers,
      ),
    );
  }

  String _resolveTileUrl() {
    if (MapConfig.hasValidKey) {
      return _isDarkMap ? MapConfig.darkTileUrl : MapConfig.lightTileUrl;
    }
    return _isDarkMap
        ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(_currentLat, _currentLng),
              initialZoom: 14.5,
              onMapEvent: _onMapEvent,
            ),
            children: [
              TileLayer(
                urlTemplate: _resolveTileUrl(),
                userAgentPackageName: 'com.foodie.locket',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(_currentLat, _currentLng),
                    width: 34,
                    height: 34,
                    child: const _UserLocationMarker(),
                  ),
                  ..._markers.map(
                    (m) => Marker(
                      point: LatLng(m.latitude, m.longitude),
                      width: 54,
                      height: 54,
                      child: FoodMarkerWidget(
                        marker: m,
                        onTap: () => _openPlaceDetail(m.placeId),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Top Universal Search Bar + Quick Filter Chips
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MapSearchBar(
                    currentLat: _currentLat,
                    currentLng: _currentLng,
                    onPlaceSelected: (place) {
                      _mapController.move(
                        LatLng(place.latitude, place.longitude),
                        16.0,
                      );
                      _openPlaceDetail(place.placeId);
                    },
                    onTagSelected: (tag) {
                      setState(() => _activeTag = tag);
                      _loadMarkers();
                    },
                  ),
                  const SizedBox(height: 10),
                  QuickFilterChips(
                    selectedRating: _selectedRating,
                    activeTag: _activeTag,
                    onRatingSelected: (rating) {
                      setState(() {
                        _activeTag = null;
                        _selectedRating = rating;
                      });
                      _loadMarkers();
                    },
                    onClearTag: () {
                      setState(() => _activeTag = null);
                      _loadMarkers();
                    },
                  ),
                ],
              ),
            ),
          ),

          // Right-side Map Controls (Theme Toggle + Recenter)
          Positioned(
            right: 16,
            bottom: 96,
            child: Column(
              children: [
                _mapActionButton(
                  icon: _isDarkMap
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  onTap: () => setState(() => _isDarkMap = !_isDarkMap),
                ),
                const SizedBox(height: 10),
                _mapActionButton(
                  icon: Icons.my_location_rounded,
                  onTap: () async {
                    final loc = await LocationService.getCurrentLocation();
                    if (!mounted) return;
                    setState(() {
                      _currentLat = loc.latitude;
                      _currentLng = loc.longitude;
                    });
                    _mapController.move(
                      LatLng(loc.latitude, loc.longitude),
                      15,
                    );
                    _loadMarkers();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapActionButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.borderHighlight),
        ),
        child: Icon(icon, size: 20, color: AppTheme.textPrimary),
      ),
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.22),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceDetailSheet extends StatefulWidget {
  final String placeId;
  final double currentLat;
  final double currentLng;
  final VoidCallback? onSavedChanged;

  const _PlaceDetailSheet({
    required this.placeId,
    required this.currentLat,
    required this.currentLng,
    this.onSavedChanged,
  });

  @override
  State<_PlaceDetailSheet> createState() => _PlaceDetailSheetState();
}

class _PlaceDetailSheetState extends State<_PlaceDetailSheet> {
  final MapService _mapService = MapService();
  late Future<PlaceTimelineModel> _future;
  bool? _isSavedOverride;
  bool _isTogglingSave = false;

  @override
  void initState() {
    super.initState();
    _future = _mapService.getPlaceTimeline(widget.placeId);
  }

  Future<void> _toggleSave(PlaceDetailModel place) async {
    if (_isTogglingSave) return;
    setState(() => _isTogglingSave = true);
    try {
      final saved = await _mapService.toggleSavePlace(place.id);
      if (!mounted) return;
      setState(() {
        _isSavedOverride = saved;
        _isTogglingSave = false;
      });
      widget.onSavedChanged?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Đã lưu "${place.name}" vào bản đồ của bạn'
                : 'Đã bỏ lưu "${place.name}"',
          ),
          backgroundColor: AppTheme.surfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingSave = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  void _openShareSheet(PlaceDetailModel place) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SharePlaceSheet(place: place),
    );
  }

  Future<void> _openDirections(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (_, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppTheme.borderHighlight)),
          ),
          child: FutureBuilder<PlaceTimelineModel>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary),
                );
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return Center(
                  child: Text(
                    snapshot.error?.toString() ?? 'Không tải được thông tin quán',
                    style: const TextStyle(color: AppTheme.ratingBad),
                  ),
                );
              }

              final data = snapshot.data!;
              final place = data.place;
              final distanceMeters = const Distance().as(
                LengthUnit.Meter,
                LatLng(widget.currentLat, widget.currentLng),
                LatLng(place.latitude, place.longitude),
              );
              final distanceLabel = LocationService.formatDistance(
                distanceMeters,
              );

              return DefaultTabController(
                length: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  place.name,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppTheme.borderHighlight,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.near_me_rounded,
                                      size: 13,
                                      color: AppTheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      distanceLabel,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (place.address != null &&
                              place.address!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              place.address!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _openDirections(
                                    place.latitude,
                                    place.longitude,
                                  ),
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentSky,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.directions_rounded,
                                          size: 17,
                                          color: Color(0xFF0A1018),
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Chỉ đường',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0A1018),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Builder(
                                builder: (_) {
                                  final isSaved =
                                      _isSavedOverride ?? place.isSavedByMe;
                                  return GestureDetector(
                                    onTap: () => _toggleSave(place),
                                    child: Container(
                                      height: 44,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSaved
                                            ? AppTheme.accentViolet
                                            : AppTheme.accentViolet
                                                .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: AppTheme.accentViolet
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isSaved
                                                ? Icons.bookmark_rounded
                                                : Icons.bookmark_border_rounded,
                                            size: 17,
                                            color: isSaved
                                                ? Colors.white
                                                : AppTheme.accentViolet,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            isSaved ? 'Đã lưu' : 'Lưu',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: isSaved
                                                  ? Colors.white
                                                  : AppTheme.accentViolet,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _openShareSheet(place),
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentCoral
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: AppTheme.accentCoral
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.send_rounded,
                                        size: 16,
                                        color: AppTheme.accentCoral,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Gửi',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.accentCoral,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    TabBar(
                      indicatorColor: AppTheme.primary,
                      labelColor: AppTheme.primary,
                      unselectedLabelColor: AppTheme.textSecondary,
                      dividerColor: AppTheme.borderHairline,
                      tabs: [
                        Tab(text: 'Của tôi (${data.myTimeline.length})'),
                        Tab(text: 'Bạn bè (${data.friendsPosts.length})'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildMyTimeline(data.myTimeline, scrollController),
                          _buildFriendsPosts(data.friendsPosts, scrollController),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMyTimeline(
    List<MyTimelinePostModel> items,
    ScrollController controller,
  ) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Bạn chưa check-in tại quán này.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }
    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final item = items[index];
        return _buildTimelineCard(
          imageUrl: item.imageUrl,
          rating: item.rating,
          caption: item.caption,
          subtitle: _formatDate(item.createdAt),
        );
      },
    );
  }

  Widget _buildFriendsPosts(
    List<FriendTimelinePostModel> items,
    ScrollController controller,
  ) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có bạn bè nào chia sẻ tại quán này.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      );
    }
    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final item = items[index];
        return _buildTimelineCard(
          imageUrl: item.imageUrl,
          rating: item.rating,
          caption: item.caption,
          subtitle: '${item.user.fullName} • ${_formatDate(item.createdAt)}',
        );
      },
    );
  }

  Widget _buildTimelineCard({
    required String imageUrl,
    required String rating,
    String? caption,
    required String subtitle,
  }) {
    final color = AppTheme.ratingColor(rating);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              ApiConfig.resolveMediaUrl(imageUrl),
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 64,
                height: 64,
                color: AppTheme.surface,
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
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppTheme.ratingLabel(rating),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (caption != null && caption.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    caption,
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
  }
}

class _SharePlaceSheet extends StatefulWidget {
  final PlaceDetailModel place;

  const _SharePlaceSheet({required this.place});

  @override
  State<_SharePlaceSheet> createState() => _SharePlaceSheetState();
}

class _SharePlaceSheetState extends State<_SharePlaceSheet> {
  final ChatService _chatService = ChatService();
  final TextEditingController _noteController = TextEditingController();
  List<FriendModel> _friends = [];
  bool _isLoading = true;
  String? _sendingToId;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    try {
      final list = await _chatService.getFriends();
      if (!mounted) return;
      setState(() {
        _friends = list;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendToFriend(FriendModel friend) async {
    if (_sendingToId != null) return;
    setState(() => _sendingToId = friend.id);
    try {
      final conv = await _chatService.getOrCreateDirectConversation(friend.id);
      final convId = conv['id'] as String;
      final note = _noteController.text.trim();
      final content = note.isNotEmpty
          ? note
          : 'Gợi ý bạn quán ${widget.place.name} nè!';
      await _chatService.sendMessage(
        convId,
        content,
        sharedPlaceId: widget.place.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã gửi "${widget.place.name}" cho ${friend.fullName}'),
          backgroundColor: AppTheme.accentCoral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingToId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: AppTheme.borderHighlight)),
      ),
      child: SafeArea(
        top: false,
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
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.accentCoral.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: AppTheme.accentCoral,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gửi quán cho bạn bè',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        widget.place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.accentSky,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Lời nhắn kèm theo (tuỳ chọn)...',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.accentCoral),
                ),
              )
            else if (_friends.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Bạn chưa có bạn bè nào để gửi quán.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _friends.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) {
                    final f = _friends[idx];
                    final avatarUrl = ApiConfig.resolveMediaUrl(f.avatarUrl);
                    final isSending = _sendingToId == f.id;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.surfaceElevated,
                        backgroundImage: avatarUrl.isNotEmpty
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: avatarUrl.isEmpty
                            ? Text(
                                f.fullName.isNotEmpty
                                    ? f.fullName[0].toUpperCase()
                                    : 'F',
                                style: const TextStyle(
                                  color: AppTheme.accentCoral,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : null,
                      ),
                      title: Text(
                        f.fullName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        f.friendCode,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      trailing: isSending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.accentCoral,
                              ),
                            )
                          : FilledButton(
                              onPressed: () => _sendToFriend(f),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.accentCoral,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                              ),
                              child: const Text(
                                'Gửi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
