import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';

/// What the map picker returns: the chosen point, the picked
/// location's area name (reverse-geocoded), because the user
/// needs to know WHERE the place is — not its raw coordinates —
/// and the geocoder's raw city/district names as a SUGGESTION
/// for the pickup city/district dropdowns. The suggestion only
/// pre-fills when it matches our catalog; the user's dropdown
/// choice is authoritative (Yemen's OpenStreetMap district
/// coverage is incomplete).
class MapPickResult {
  const MapPickResult({
    required this.point,
    this.areaName,
    this.cityName,
    this.districtName,
  });

  final LatLng point;
  final String? areaName;

  /// Raw Nominatim city/governorate name, e.g. «محافظة تعز».
  final String? cityName;

  /// Raw Nominatim district name, e.g. «مديرية المعافر».
  final String? districtName;
}

/// Full-screen map picker in the Google Maps style Ahmed asked
/// for: Google road-map tiles first (the same look as the
/// courier's Google Maps), OpenStreetMap-based sources as
/// fallback, a pin fixed at the screen centre — drag the map
/// under the pin (or tap to jump there) and the selected point
/// is always the map centre. The bottom card names the area
/// (reverse-geocoded after movement stops) and confirming pops
/// with a [MapPickResult]; confirming is never blocked waiting
/// for the area name.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAreaName,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAreaName;

  /// Taiz — the default branch's city — used until the user picks.
  static const defaultCenter = LatLng(13.5782, 44.0216);

  /// Tile sources in order: Google road map first (fast CDN,
  /// the look Ahmed asked for), then the public OSM-based
  /// sources if Google is unreachable on his network.
  static const tileTemplates = [
    'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
    'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
    // Esri World Street Map (note the {z}/{y}/{x} order).
    'https://server.arcgisonline.com/ArcGIS/rest/services/'
        'World_Street_Map/MapServer/tile/{z}/{y}/{x}',
  ];

  static const tileSubdomains = [
    ['0', '1', '2', '3'],
    ['a', 'b', 'c', 'd'],
    ['a', 'b', 'c', 'd'],
    ['a', 'b', 'c', 'd'],
    ['a', 'b', 'c', 'd'],
  ];

  /// Area name resolves this long after the map stops moving,
  /// never on every drag frame.
  static const resolveDebounce = Duration(milliseconds: 600);

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _dio = Dio();
  final _mapController = MapController();
  Timer? _resolveDebounce;
  CancelToken? _resolveCancel;
  late LatLng _selected;
  String? _areaName;
  String? _cityName;
  String? _districtName;
  bool _resolving = false;
  int _requestId = 0;

  /// Tile source state: OpenStreetMap first; if its tiles fail
  /// or none arrive (blocked/slow on the user's network — the
  /// map showed blank white, Ahmed item 27), fall through the
  /// other public OSM-based sources, and only then tell the
  /// user plainly in Arabic with a retry. The marker and tap
  /// selection keep working throughout.
  int _tileSource = 0;
  int _tileErrors = 0;
  bool _tilesFailed = false;
  bool _anyTileLoaded = false;
  int _tileGeneration = 0;
  Timer? _tileWatchdog;

  void _armTileWatchdog() {
    _tileWatchdog?.cancel();
    // Blank-but-no-error tiles (a blocked host answering empty)
    // never fire the error callback, so time is the only signal.
    // The wait is generous on purpose: on a slow connection the
    // first source (the same one the courier map uses) is still
    // loading at 9s, and switching sources discards those
    // in-flight tiles — the customer map then never finished
    // loading while the courier's plain map did (Ahmed item 12).
    _tileWatchdog = Timer(const Duration(seconds: 25), () {
      if (!mounted || _anyTileLoaded || _tilesFailed) return;
      _advanceTileSource();
    });
  }

  void _advanceTileSource() {
    _tileErrors = 0;
    if (_tileSource + 1 < MapPickerScreen.tileTemplates.length) {
      setState(() {
        _tileSource++;
        _tileGeneration++;
      });
      _armTileWatchdog();
    } else if (!_tilesFailed) {
      setState(() => _tilesFailed = true);
    }
  }

  void _onTileError() {
    if (_anyTileLoaded) return;
    _tileErrors++;
    // A few failed edge tiles are normal; only a sustained
    // failure means this source is unreachable.
    if (_tileErrors < 8 || !mounted) return;
    _advanceTileSource();
  }

  void _onTileLoaded() {
    if (_anyTileLoaded || !mounted) return;
    _tileWatchdog?.cancel();
    // Called during build (tileBuilder): defer the setState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_anyTileLoaded) {
        setState(() {
          _anyTileLoaded = true;
          _tilesFailed = false;
        });
      }
    });
  }

  void _retryTiles() {
    setState(() {
      _tileSource = 0;
      _tileErrors = 0;
      _tilesFailed = false;
      _anyTileLoaded = false;
      _tileGeneration++;
    });
    _armTileWatchdog();
  }

  @override
  void initState() {
    super.initState();
    _selected =
        (widget.initialLatitude != null && widget.initialLongitude != null)
        ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
        : MapPickerScreen.defaultCenter;
    _areaName = widget.initialAreaName;
    if (_areaName == null) _resolveArea(_selected);
    _armTileWatchdog();
  }

  @override
  void dispose() {
    _tileWatchdog?.cancel();
    _resolveDebounce?.cancel();
    _resolveCancel?.cancel();
    _mapController.dispose();
    _dio.close();
    super.dispose();
  }

  /// Reverse-geocodes [point] via Nominatim and keeps the area
  /// name (neighbourhood/district + city) for display. The last
  /// known name stays on screen while resolving — clearing it
  /// made the card flicker to «جارٍ تحديد المنطقة…» on every
  /// move (Ahmed's screenshot). A newer request cancels and
  /// supersedes any stale one.
  Future<void> _resolveArea(LatLng point) async {
    final id = ++_requestId;
    _resolveCancel?.cancel();
    final cancel = CancelToken();
    _resolveCancel = cancel;
    if (mounted) setState(() => _resolving = true);
    String? name;
    String? cityName;
    String? districtName;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': point.latitude,
          'lon': point.longitude,
          'accept-language': 'ar',
          'zoom': 16,
        },
        cancelToken: cancel,
        options: Options(
          headers: {'User-Agent': 'ydan_biad/1.0 (hand-in-hand delivery app)'},
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      name = _areaNameFrom(response.data);
      final suggestion = _cityDistrictFrom(response.data);
      cityName = suggestion.$1;
      districtName = suggestion.$2;
    } catch (_) {
      name = null; // Offline or service error — the pick still works.
    }
    if (!mounted || id != _requestId) return;
    setState(() {
      _resolving = false;
      // Keep the last known name/suggestion if this lookup
      // failed; a successful one replaces them.
      if (name != null) {
        _areaName = name;
        _cityName = cityName;
        _districtName = districtName;
      }
    });
  }

  /// Map moved: the selected point is the centre under the
  /// fixed pin. Resolve the area name only once movement has
  /// stopped for [MapPickerScreen.resolveDebounce].
  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _selected = camera.center;
    _resolveDebounce?.cancel();
    _resolveDebounce = Timer(
      MapPickerScreen.resolveDebounce,
      () => _resolveArea(_selected),
    );
  }

  String? _areaNameFrom(Map<String, dynamic>? data) {
    if (data == null) return null;
    final address = data['address'];
    if (address is Map<String, dynamic>) {
      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = address[k];
          if (v is String && v.isNotEmpty) return v;
        }
        return null;
      }

      final area = pick([
        'neighbourhood',
        'suburb',
        'quarter',
        'village',
        'road',
      ]);
      final city = pick(['city', 'town', 'county', 'state_district', 'state']);
      final parts = <String>[?area, if (city != null && city != area) city];
      if (parts.isNotEmpty) return parts.join('، ');
    }
    final display = data['display_name'];
    if (display is String && display.isNotEmpty) {
      return display.split('،').take(2).join('،').trim();
    }
    return null;
  }

  /// Raw (city, district) names from the Nominatim address
  /// components, for matching against our catalog. Governorate
  /// comes back as `state`, the district usually as `county` or
  /// `state_district` in Yemen.
  (String?, String?) _cityDistrictFrom(Map<String, dynamic>? data) {
    final address = data?['address'];
    if (address is! Map<String, dynamic>) return (null, null);
    String? pick(List<String> keys) {
      for (final k in keys) {
        final v = address[k];
        if (v is String && v.isNotEmpty) return v;
      }
      return null;
    }

    final city = pick(['state', 'city', 'town', 'county']);
    var district = pick(['state_district', 'county', 'district']);
    if (district == city) district = null;
    return (city, district);
  }

  void _onTap(LatLng point) {
    // Tap-to-move: jump the centre (and the fixed pin) to the
    // tapped point; onPositionChanged debounces the lookup.
    _mapController.move(point, _mapController.camera.zoom);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppHeader(title: context.l10n.mapPick),
      body: Stack(
        children: [
          // Maps are LTR surfaces: inside the app's RTL directionality
          // flutter_map offsets its tile layer and leaves part of the
          // screen white, so the map is pinned to LTR here.
          Positioned.fill(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _selected,
                  // Street level when reopening on a saved pin,
                  // city level for a first pick in Taiz.
                  initialZoom:
                      (widget.initialLatitude != null &&
                          widget.initialLongitude != null)
                      ? 16
                      : 14,
                  // A calm placeholder colour instead of blank
                  // white while tiles load or if they fail.
                  backgroundColor: const Color(0xFFE6EBE6),
                  onTap: (tapPosition, point) => _onTap(point),
                  onPositionChanged: _onPositionChanged,
                ),
                children: [
                  TileLayer(
                    // Keyed by source so a fallback/retry rebuilds
                    // the layer instead of keeping failed tiles.
                    key: ValueKey('tiles-$_tileSource-$_tileGeneration'),
                    urlTemplate: MapPickerScreen.tileTemplates[_tileSource],
                    subdomains: MapPickerScreen.tileSubdomains[_tileSource],
                    // Failed tiles are evicted, never kept as
                    // permanent blank squares after a retry.
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                    tileBuilder: (context, tileWidget, tile) {
                      if (tile.loadFinishedAt != null && !tile.loadError) {
                        _onTileLoaded();
                      }
                      return tileWidget;
                    },
                    // The real applicationId: tile servers reject
                    // generic/unknown user agents with blank tiles.
                    userAgentPackageName: 'com.ydanbiad.app',
                    maxNativeZoom: 19,
                    // Prefetch a ring around the viewport and
                    // keep recent tiles, so dragging under the
                    // centre pin does not chase blank squares;
                    // short fade so loaded tiles appear fast.
                    keepBuffer: 3,
                    panBuffer: 2,
                    tileDisplay: const TileDisplay.fadeIn(
                      duration: Duration(milliseconds: 150),
                    ),
                    errorTileCallback: (tile, error, stackTrace) =>
                        _onTileError(),
                  ),
                ],
              ),
            ),
          ),
          // Fixed centre pin (Google Maps picking style): the
          // map drags under it, its tip marks the centre.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: Offset(0, -22),
                child: Icon(
                  Icons.location_on,
                  color: AppColors.primary,
                  size: 44,
                ),
              ),
            ),
          ),
          if (!_anyTileLoaded && !_tilesFailed)
            PositionedDirectional(
              start: AppSpacing.page,
              end: AppSpacing.page,
              top: AppSpacing.page,
              child: IgnorePointer(
                child: Card(
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Row(
                      children: const [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text('جارٍ تحميل الخريطة…')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_tilesFailed)
            PositionedDirectional(
              start: AppSpacing.page,
              end: AppSpacing.page,
              top: AppSpacing.page,
              child: Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.wifi_off_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Expanded(
                        child: Text(
                          'تعذر تحميل الخريطة، تحقق من الاتصال بالإنترنت ثم حاول مجدداً',
                        ),
                      ),
                      TextButton(
                        onPressed: _retryTiles,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          PositionedDirectional(
            start: AppSpacing.page,
            end: AppSpacing.page,
            bottom: AppSpacing.page,
            child: Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          context.l10n.mapSelectedArea,
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (_resolving)
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _areaName ?? context.l10n.mapLocating,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _areaName ?? context.l10n.mapAreaFailed,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          if (_areaName == null)
                            TextButton(
                              onPressed: () => _resolveArea(_selected),
                              child: const Text('إعادة المحاولة'),
                            ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: context.l10n.mapConfirm,
                      icon: Icons.check,
                      onPressed: () => Navigator.of(context).pop(
                        MapPickResult(
                          point: _selected,
                          areaName: _areaName,
                          cityName: _cityName,
                          districtName: _districtName,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
