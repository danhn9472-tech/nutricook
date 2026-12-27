import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../../config/map_config.dart';
import '../../models/place_model.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../services/post_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/venue_suggestion_chips.dart';

class ReviewPostScreen extends StatefulWidget {
  final XFile imageFile;
  final VoidCallback? onPostSuccess;

  const ReviewPostScreen({
    super.key,
    required this.imageFile,
    this.onPostSuccess,
  });

  @override
  State<ReviewPostScreen> createState() => _ReviewPostScreenState();
}

class _ReviewPostScreenState extends State<ReviewPostScreen> {
  final _postService = PostService();
  final _captionController = TextEditingController();
  final _newPlaceController = TextEditingController();
  final _addressController = TextEditingController();
  final _tagController = TextEditingController();

  double _latitude = LocationService.defaultLat;
  double _longitude = LocationService.defaultLng;
  bool _hasRealGps = false;
  bool _isFetchingGps = true;
  bool _hasManualCoords = false;

  String _rating = 'GOOD';
  bool _shareLocation = false;
  bool _isLoadingSuggestions = true;
  bool _isSubmitting = false;
  bool _isPressed = false;

  List<PlaceSuggestionModel> _suggestions = [];
  List<PlaceAutocompleteItem> _autocompleteResults = const [];
  Timer? _searchDebounce;
  bool _isSearchingPlace = false;
  String? _selectedPlaceId;
  double _selectedLatitude = LocationService.defaultLat;
  double _selectedLongitude = LocationService.defaultLng;
  final List<String> _tags = [];
  bool _isPredictingTags = false;
  bool _hasPredictedTags = false;
  String? _predictedFoodLabel;
  String? _predictTagsStatus;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _captionController.dispose();
    _newPlaceController.dispose();
    _addressController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _initLocation({bool forceUpdateSelected = false}) async {
    setState(() => _isFetchingGps = true);
    final loc = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _latitude = loc.latitude;
      _longitude = loc.longitude;
      _hasRealGps = loc.isRealGps;
      _isFetchingGps = false;
      if (forceUpdateSelected || !_hasManualCoords) {
        _selectedLatitude = loc.latitude;
        _selectedLongitude = loc.longitude;
        if (forceUpdateSelected) _hasManualCoords = false;
      }
    });
    _loadNearbySuggestions();
    if (forceUpdateSelected || _addressController.text.trim().isEmpty) {
      _fillReverseGeocode(_selectedLatitude, _selectedLongitude);
    }
  }

  Future<void> _fillReverseGeocode(double lat, double lng) async {
    final addr = await _postService.reverseGeocode(lat, lng);
    if (!mounted || addr == null) return;
    setState(() {
      _addressController.text = addr;
    });
  }

  Future<void> _openMapPicker() async {
    final picked = await showModalBottomSheet<LatLng>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MapPinPickerSheet(
        initialCenter: LatLng(_selectedLatitude, _selectedLongitude),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedLatitude = picked.latitude;
      _selectedLongitude = picked.longitude;
      _hasManualCoords = true;
    });
    await _fillReverseGeocode(picked.latitude, picked.longitude);
  }

  void _onPlaceQueryChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _autocompleteResults = const [];
        _isSearchingPlace = false;
      });
      return;
    }

    setState(() => _isSearchingPlace = true);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      final results = await _postService.searchPlacesAutocomplete(
        query: trimmed,
        latitude: _latitude,
        longitude: _longitude,
      );
      if (!mounted || _newPlaceController.text.trim() != trimmed) return;
      setState(() {
        _autocompleteResults = results;
        _isSearchingPlace = false;
      });
    });
  }

  void _selectAutocompleteItem(PlaceAutocompleteItem item) {
    _searchDebounce?.cancel();
    if (item.isFromDb && item.id != null) {
      final existsInSuggestions = _suggestions.any((s) => s.id == item.id);
      setState(() {
        if (!existsInSuggestions) {
          _suggestions = [
            PlaceSuggestionModel(
              id: item.id!,
              name: item.name,
              address: item.address,
              latitude: item.latitude,
              longitude: item.longitude,
              distanceMeters: item.distanceMeters ?? 0,
              userVisitCount: 0,
              friendsVisited: const [],
            ),
            ..._suggestions,
          ];
        }
        _selectedPlaceId = item.id;
        _newPlaceController.clear();
        _autocompleteResults = const [];
        _isSearchingPlace = false;
      });
    } else {
      setState(() {
        _selectedPlaceId = null;
        _newPlaceController.text = item.name;
        _newPlaceController.selection = TextSelection.collapsed(
          offset: item.name.length,
        );
        if (item.address != null && item.address!.isNotEmpty) {
          _addressController.text = item.address!;
        }
        _selectedLatitude = item.latitude;
        _selectedLongitude = item.longitude;
        _hasManualCoords = true;
        _autocompleteResults = const [];
        _isSearchingPlace = false;
      });
      if (item.address == null || item.address!.isEmpty) {
        _fillReverseGeocode(item.latitude, item.longitude);
      }
    }
    FocusScope.of(context).unfocus();
  }

  Future<void> _loadNearbySuggestions() async {
    try {
      final list = await _postService.getNearbySuggestions(
        latitude: _latitude,
        longitude: _longitude,
      );
      if (!mounted) return;
      setState(() {
        _suggestions = list;
        _isLoadingSuggestions = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingSuggestions = false);
    }
  }

  Future<void> _predictFoodTags() async {
    if (kIsWeb || !_shareLocation || _isPredictingTags) return;
    setState(() {
      _isPredictingTags = true;
      _predictTagsStatus = null;
    });

    try {
      final result = await _postService.predictFoodTags(widget.imageFile.path);
      if (!mounted) return;
      setState(() {
        _isPredictingTags = false;
        _hasPredictedTags = true;
        if (result.isFood && result.tags.isNotEmpty) {
          _predictedFoodLabel = result.label;
          for (final tag in result.tags) {
            if (!_tags.contains(tag) && _tags.length < 5) {
              _tags.add(tag);
            }
          }
          _predictTagsStatus = result.label != null
              ? 'AI nhận diện: ${result.label} (${(result.confidence * 100).round()}%)'
              : 'Đã gợi ý thẻ theo món ăn';
        } else {
          _predictedFoodLabel = null;
          _predictTagsStatus = 'Không nhận diện được món ăn rõ ràng';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isPredictingTags = false;
        _predictTagsStatus = 'Chưa kết nối được AI gợi ý thẻ';
      });
    }
  }

  void _addTag(String raw) {
    var clean = raw.trim().replaceAll(' ', '_').toLowerCase();
    if (clean.isEmpty) return;
    if (!clean.startsWith('#')) clean = '#$clean';
    if (!_tags.contains(clean) && _tags.length < 5) {
      setState(() => _tags.add(clean));
    }
    _tagController.clear();
  }

  Future<void> _submit() async {
    if (_shareLocation &&
        _selectedPlaceId == null &&
        _newPlaceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn quán gợi ý hoặc nhập tên quán mới.'),
          backgroundColor: AppTheme.ratingOk,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final res = await _postService.createPost(
        imagePath: widget.imageFile.path,
        rating: _shareLocation ? _rating : 'GOOD',
        caption: _captionController.text,
        isPrivateLocation: !_shareLocation,
        placeId: _shareLocation ? _selectedPlaceId : null,
        newPlaceName: _shareLocation && _selectedPlaceId == null
            ? _newPlaceController.text
            : null,
        newPlaceAddress: _shareLocation && _selectedPlaceId == null
            ? _addressController.text
            : null,
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        tags: _shareLocation ? _tags : const [],
      );

      final streak = (res['currentStreak'] as num?)?.toInt();
      if (streak != null) {
        AppState().updateStreak(streak);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onPostSuccess?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.ratingBad,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng khoảnh khắc')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Double-Bezel Image Preview
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppTheme.borderHairline),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: kIsWeb
                        ? Image.network(
                            widget.imageFile.path,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(widget.imageFile.path),
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Caption (max 100 chars) - mặc định chỉ cần ghi chú là đăng được bài
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ghi chú ngắn',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    '${_captionController.text.length}/100',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _captionController,
                maxLength: 100,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Cảm nhận nhanh về bữa ăn này...',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 18),

              // Location & Review Toggle Section (Double-Bezel Card)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.borderHairline),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderHighlight),
                  ),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: AppTheme.fluidCurve,
                    alignment: Alignment.topCenter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _shareLocation
                                      ? Icons.location_on_rounded
                                      : Icons.location_off_outlined,
                                  size: 18,
                                  color: _shareLocation
                                      ? AppTheme.primary
                                      : AppTheme.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Vị trí',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _shareLocation,
                              activeThumbColor: AppTheme.primary,
                              onChanged: (val) {
                                setState(() {
                                  _shareLocation = val;
                                  if (!val) _selectedPlaceId = null;
                                });
                                if (val && !_hasPredictedTags) {
                                  _predictFoodTags();
                                }
                              },
                            ),
                          ],
                        ),
                        if (_shareLocation) ...[
                          const Divider(
                            color: AppTheme.borderHairline,
                            height: 22,
                          ),
                          const Text(
                            'Quán ăn gần bạn (100m)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          VenueSuggestionChips(
                            suggestions: _suggestions,
                            selectedPlaceId: _selectedPlaceId,
                            isLoading: _isLoadingSuggestions,
                            onSelected: (place) {
                              setState(() {
                                _selectedPlaceId = place?.id;
                                if (place != null) _newPlaceController.clear();
                              });
                            },
                          ),
                          if (_selectedPlaceId == null) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _newPlaceController,
                              onChanged: _onPlaceQueryChanged,
                              decoration: InputDecoration(
                                hintText: 'Hoặc nhập tên quán mới...',
                                prefixIcon: const Icon(
                                  Icons.storefront_outlined,
                                  size: 18,
                                ),
                                suffixIcon: _isSearchingPlace
                                    ? const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      )
                                    : (_newPlaceController.text.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                              ),
                                              onPressed: () {
                                                _newPlaceController.clear();
                                                _onPlaceQueryChanged('');
                                              },
                                            )
                                          : null),
                              ),
                            ),
                            if (_autocompleteResults.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                constraints: const BoxConstraints(
                                  maxHeight: 210,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.borderHighlight,
                                  ),
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  itemCount: _autocompleteResults.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    color: AppTheme.borderHairline,
                                    height: 1,
                                  ),
                                  itemBuilder: (context, idx) {
                                    final item = _autocompleteResults[idx];
                                    return ListTile(
                                      dense: true,
                                      visualDensity: VisualDensity.compact,
                                      onTap: () =>
                                          _selectAutocompleteItem(item),
                                      leading: Icon(
                                        item.isFromDb
                                            ? Icons.verified_rounded
                                            : Icons.place_outlined,
                                        size: 18,
                                        color: item.isFromDb
                                            ? AppTheme.primary
                                            : AppTheme.textSecondary,
                                      ),
                                      title: Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: item.address != null
                                          ? Text(
                                              item.address!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppTheme.textSecondary,
                                                fontSize: 11,
                                              ),
                                            )
                                          : null,
                                      trailing: Text(
                                        item.isFromDb ? 'Đã có' : 'OSM',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: item.isFromDb
                                              ? AppTheme.primary
                                              : AppTheme.textSecondary,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            TextField(
                              controller: _addressController,
                              decoration: const InputDecoration(
                                hintText: 'Địa chỉ quán (tự động hoặc nhập tay)...',
                                prefixIcon: Icon(
                                  Icons.place_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _isFetchingGps
                                        ? 'Đang lấy GPS...'
                                        : '${_hasManualCoords ? "Vị trí đã chọn" : (_hasRealGps ? "GPS thật" : "Mặc định")}: ${_selectedLatitude.toStringAsFixed(4)}, ${_selectedLongitude.toStringAsFixed(4)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: _isFetchingGps
                                      ? null
                                      : () => _initLocation(
                                            forceUpdateSelected: true,
                                          ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.my_location_rounded,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    'GPS',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                TextButton.icon(
                                  onPressed: _openMapPicker,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.textPrimary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    'Bản đồ',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 20),

                          // 3-Level Rating Selector
                          const Text(
                            'Đánh giá nhanh',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _buildRatingChip(
                                'GOOD',
                                'Ngon',
                                Icons.thumb_up_alt_outlined,
                                AppTheme.ratingGood,
                              ),
                              const SizedBox(width: 10),
                              _buildRatingChip(
                                'OK',
                                'Ổn',
                                Icons.thumbs_up_down_outlined,
                                AppTheme.ratingOk,
                              ),
                              const SizedBox(width: 10),
                              _buildRatingChip(
                                'BAD',
                                'Né',
                                Icons.thumb_down_alt_outlined,
                                AppTheme.ratingBad,
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Tags Input + AI Auto-Tags
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Thẻ món ăn (#tag)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              if (_isPredictingTags)
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'AI đang nhận diện...',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                GestureDetector(
                                  onTap: _predictFoodTags,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 13,
                                        color: AppTheme.primary,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'AI gợi ý',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          if (_predictTagsStatus != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _predictTagsStatus!,
                              style: TextStyle(
                                fontSize: 11,
                                color: _predictedFoodLabel != null
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _tagController,
                                  onSubmitted: _addTag,
                                  decoration: const InputDecoration(
                                    hintText: 'Ví dụ: phở_bò, ăn_sáng',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                onPressed: () => _addTag(_tagController.text),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppTheme.surfaceElevated,
                                  foregroundColor: AppTheme.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: const BorderSide(
                                      color: AppTheme.borderHighlight,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                          if (_tags.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: _tags
                                  .map(
                                    (tag) => Chip(
                                      label: Text(
                                        tag,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      backgroundColor: AppTheme.surfaceElevated,
                                      side: const BorderSide(
                                        color: AppTheme.borderHairline,
                                      ),
                                      deleteIcon: const Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                      ),
                                      onDeleted: () =>
                                          setState(() => _tags.remove(tag)),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),

              // Tactile Pill Submit CTA
              GestureDetector(
                onTapDown: (_) => setState(() => _isPressed = true),
                onTapUp: (_) => setState(() => _isPressed = false),
                onTapCancel: () => setState(() => _isPressed = false),
                onTap: _isSubmitting ? null : _submit,
                child: AnimatedScale(
                  scale: _isPressed ? 0.98 : 1.0,
                  duration: const Duration(milliseconds: 140),
                  curve: AppTheme.fluidCurve,
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.only(left: 22, right: 8),
                    decoration: BoxDecoration(
                      color: _isSubmitting
                          ? AppTheme.primary.withValues(alpha: 0.7)
                          : AppTheme.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isSubmitting
                              ? 'Đang đăng bài...'
                              : 'Đăng khoảnh khắc',
                          style: const TextStyle(
                            color: Color(0xFF111113),
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: _isSubmitting
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF111113),
                                  ),
                                )
                              : const Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                  color: Color(0xFF111113),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingChip(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    final isSelected = _rating == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _rating = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: AppTheme.fluidCurve,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.14)
                : AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : AppTheme.borderHairline,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? color : AppTheme.textSecondary,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? color : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPinPickerSheet extends StatefulWidget {
  const _MapPinPickerSheet({required this.initialCenter});

  final LatLng initialCenter;

  @override
  State<_MapPinPickerSheet> createState() => _MapPinPickerSheetState();
}

class _MapPinPickerSheetState extends State<_MapPinPickerSheet> {
  final MapController _mapController = MapController();
  late LatLng _pickedCenter = widget.initialCenter;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tileUrl = MapConfig.hasValidKey
        ? MapConfig.darkTileUrl
        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kéo bản đồ để chọn vị trí quán',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: widget.initialCenter,
                      initialZoom: 16,
                      onPositionChanged: (camera, _) {
                        setState(() {
                          _pickedCenter = camera.center;
                        });
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: tileUrl,
                        userAgentPackageName: 'com.example.mobile',
                      ),
                    ],
                  ),
                  const IgnorePointer(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 28),
                      child: Icon(
                        Icons.location_pin,
                        size: 42,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_pickedCenter),
                child: Text(
                  'Chọn vị trí (${_pickedCenter.latitude.toStringAsFixed(4)}, ${_pickedCenter.longitude.toStringAsFixed(4)})',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
