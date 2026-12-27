import 'dart:async';
import 'package:flutter/material.dart';
import '../models/place_model.dart';
import '../services/location_service.dart';
import '../services/map_service.dart';
import '../theme/app_theme.dart';

class MapSearchBar extends StatefulWidget {
  final double currentLat;
  final double currentLng;
  final ValueChanged<MatchedPlaceModel> onPlaceSelected;
  final ValueChanged<String> onTagSelected;

  const MapSearchBar({
    super.key,
    required this.currentLat,
    required this.currentLng,
    required this.onPlaceSelected,
    required this.onTagSelected,
  });

  @override
  State<MapSearchBar> createState() => _MapSearchBarState();
}

class _MapSearchBarState extends State<MapSearchBar> {
  final _mapService = MapService();
  final _controller = TextEditingController();
  Timer? _debounce;
  MapSearchResponseModel? _results;
  bool _isSearching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final kw = value.trim();
    if (kw.isEmpty) {
      setState(() {
        _results = null;
        _isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _isSearching = true);
      try {
        final res = await _mapService.search(
          keyword: kw,
          latitude: widget.currentLat,
          longitude: widget.currentLng,
        );
        if (!mounted) return;
        setState(() {
          _results = res;
          _isSearching = false;
        });
      } catch (_) {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  void _clear() {
    _controller.clear();
    setState(() {
      _results = null;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasResults = _results != null &&
        (_results!.matchedTags.isNotEmpty || _results!.matchedPlaces.isNotEmpty);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.borderHighlight),
          ),
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              hintText: 'Tìm quán, món ăn hoặc #tag...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppTheme.textSecondary,
              ),
              suffixIcon: _isSearching
                  ? const Padding(
                      padding: EdgeInsets.all(13),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primary,
                        ),
                      ),
                    )
                  : (_controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppTheme.textSecondary,
                          ),
                          onPressed: _clear,
                        )
                      : null),
            ),
          ),
        ),
        if (hasResults) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              color: AppTheme.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderHighlight),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(12),
              children: [
                if (_results!.matchedTags.isNotEmpty) ...[
                  const Text(
                    'MÓN ĂN & TAG',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._results!.matchedTags.map(
                    (t) => ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: const Icon(
                        Icons.tag_rounded,
                        size: 18,
                        color: AppTheme.primary,
                      ),
                      title: Text(
                        t.tag,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      trailing: Text(
                        '${t.matchingPlacesCount} quán',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      onTap: () {
                        widget.onTagSelected(t.tag);
                        _clear();
                      },
                    ),
                  ),
                  if (_results!.matchedPlaces.isNotEmpty)
                    const Divider(color: AppTheme.borderHairline, height: 16),
                ],
                if (_results!.matchedPlaces.isNotEmpty) ...[
                  const Text(
                    'QUÁN ĂN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._results!.matchedPlaces.map(
                    (p) => ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: AppTheme.ratingColor(p.latestRating),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      subtitle: p.address != null
                          ? Text(
                              p.address!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            )
                          : null,
                      trailing: p.distanceMeters != null
                          ? Text(
                              LocationService.formatDistance(p.distanceMeters!),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            )
                          : null,
                      onTap: () {
                        widget.onPlaceSelected(p);
                        _clear();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
