import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_spot_model.dart';
import '../logic/feeding_spot_provider.dart';

class SpotPhoto extends StatelessWidget {
  const SpotPhoto(
    this.spot, {
    super.key,
    required this.isDemo,
    this.height = 190,
    this.width,
    this.radius = 18,
  });
  final FeedingSpotModel spot;
  final bool isDemo;
  final double height;
  final double? width;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final resolvedWidth = width ?? double.infinity;
    final cacheW = width != null ? (width! * 2.5).round().clamp(160, 720) : 720;
    final fallback = Container(
      height: height,
      width: resolvedWidth,
      color: const Color(0xFFF3EBE1),
      alignment: Alignment.center,
      child: Icon(
        Icons.pets_rounded,
        size: height < 110 ? 28 : 44,
        color: const Color(0xFFB58C6A),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: isDemo
          ? Image.asset(
              spot.imageAsset,
              height: height,
              width: resolvedWidth,
              cacheWidth: cacheW,
              fit: BoxFit.cover,
            )
          : spot.imageUrl == null
          ? fallback
          : Image.network(
              spot.imageUrl!,
              height: height,
              width: resolvedWidth,
              cacheWidth: cacheW,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return SizedBox(
                  height: height,
                  width: resolvedWidth,
                  child: const LoadingIndicator(size: 64, compact: true),
                );
              },
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}

class SpotFoodStatusPill extends StatelessWidget {
  const SpotFoodStatusPill({
    super.key,
    required this.spot,
    this.compact = false,
  });

  final FeedingSpotModel spot;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color bg, Color fg, String label) = !spot.isActive
        ? (
            Icons.pause_circle_rounded,
            const Color(0xFFF0EBE4),
            const Color(0xFF5C4B40),
            'Tutup sementara',
          )
        : spot.isFresh
        ? (
            Icons.check_circle_rounded,
            const Color(0xFFE9F5EC),
            const Color(0xFF196A3B),
            'Baru dikasih makan',
          )
        : spot.isMediumActivity
        ? (
            Icons.schedule_rounded,
            const Color(0xFFFFF3DB),
            const Color(0xFF965406),
            compact ? 'Mungkin sedikit' : 'Tersedia, mungkin sedikit',
          )
        : (
            Icons.error_rounded,
            const Color(0xFFFDECEB),
            const Color(0xFFB72823),
            'Makanan kosong',
          );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 11.5,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 15, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void openFullScreenSpotMap(
  BuildContext context, {
  String? selectedId,
  bool Function(FeedingSpotModel)? filter,
}) {
  showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (dialog) => Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 60,
        titleSpacing: 12,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: MeowCircleButton(
              tooltip: 'Tutup peta',
              icon: Icons.close_rounded,
              onTap: () => Navigator.pop(dialog),
            ),
          ),
        ),
        title: const Text(
          'Peta Spot Makan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: Color(0xFF231914),
          ),
        ),
      ),
      body: Consumer<FeedingSpotProvider>(
        builder: (_, liveProvider, __) {
          final visibleSpots = filter == null
              ? liveProvider.spots
              : liveProvider.spots.where(filter).toList();
          return CampusSpotMap(
            spots: visibleSpots,
            selectedId: selectedId,
            isDemo: liveProvider.isDemo,
            isFullScreen: true,
            heatmapPoints: liveProvider.heatmapPoints,
            showHeatmap: liveProvider.showHeatmap,
            onToggleHeatmap: liveProvider.toggleHeatmap,
          );
        },
      ),
    ),
  );
}

class CampusSpotMap extends StatefulWidget {
  const CampusSpotMap({
    super.key,
    required this.spots,
    this.selectedId,
    required this.isDemo,
    this.isFullScreen = false,
    this.heatmapPoints = const [],
    this.showHeatmap = false,
    this.onToggleHeatmap,
    this.onOpenFullScreen,
    this.simulateTileError = false,
    this.height = 290,
    this.borderRadius = 20,
  });

  final List<FeedingSpotModel> spots;
  final String? selectedId;
  final bool isDemo;
  final bool isFullScreen;
  final List<FeedingHeatmapPoint> heatmapPoints;
  final bool showHeatmap;
  final VoidCallback? onToggleHeatmap;
  final VoidCallback? onOpenFullScreen;
  final bool simulateTileError;
  final double height;
  final double borderRadius;

  @override
  State<CampusSpotMap> createState() => _CampusSpotMapState();
}

class _CampusSpotMapState extends State<CampusSpotMap>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  AnimationController? _moveController;
  static LatLng? _cachedUserLocation;
  LatLng? _userLocation;
  String? _selectedSpotId;
  bool _showPopupCard = false;
  String? _lastFocusedSpotId;
  double _currentZoom = 15.6;
  bool _mapReady = false;
  bool _isOutOfCampus = false;
  bool _outOfCampusDismissed = false;
  bool _locating = false;
  bool _tileLoadFailed = false;
  bool _tileErrorDismissed = false;
  bool? _localShowHeatmap;
  int _tileLayerGeneration = 0;

  bool get _effectiveShowHeatmap => _localShowHeatmap ?? widget.showHeatmap;

  List<FeedingHeatmapPoint> get _effectiveHeatmapPoints {
    if (widget.spots.isEmpty) return const [];
    final visibleIds = {for (final s in widget.spots) s.id};
    if (widget.heatmapPoints.isNotEmpty) {
      return widget.heatmapPoints
          .where(
            (p) =>
                p.latitude != 0.0 &&
                p.longitude != 0.0 &&
                visibleIds.contains(p.spotId),
          )
          .toList();
    }
    return widget.spots
        .where((s) => s.latitude != 0.0 && s.longitude != 0.0)
        .map(FeedingHeatmapPoint.fromSpot)
        .toList();
  }

  // Telkom University Center (Gedung Bangkit / Danau Galau)
  static const LatLng campusCenter = LatLng(-6.9732, 107.6304);

  // Polygon Perimeter Resmi Wilayah Telkom University Bandung (76 titik presisi OSM Way 557649490 + Kantin Teknik)
  static const List<LatLng> telkomBoundary = [
    LatLng(-6.9697046, 107.6307312),
    LatLng(-6.9702850, 107.6309752),
    LatLng(-6.9703549, 107.6310401),
    LatLng(-6.9704453, 107.6311774),
    LatLng(-6.9709586, 107.6319851),
    LatLng(-6.9714512, 107.6326704),
    LatLng(-6.9720409, 107.6335066),
    LatLng(-6.9721221, 107.6334442),
    LatLng(-6.9721713, 107.6335354),
    LatLng(-6.9730965, 107.6334992),
    LatLng(-6.9731498, 107.6334415),
    LatLng(-6.9732669, 107.6333047),
    LatLng(-6.9739019, 107.6326382),
    LatLng(-6.9739511, 107.6326248),
    LatLng(-6.9740250, 107.6326088),
    LatLng(-6.9740603, 107.6325980),
    LatLng(-6.9744437, 107.6325403),
    LatLng(-6.9747597, 107.6324340),
    LatLng(-6.9748191, 107.6324698),
    LatLng(-6.9750573, 107.6325926),
    LatLng(-6.9752184, 107.6326986),
    LatLng(-6.9754460, 107.6329333),
    LatLng(-6.9755306, 107.6329688),
    LatLng(-6.9756371, 107.6329654),
    LatLng(-6.9760504, 107.6329319),
    LatLng(-6.9761877, 107.6328865),
    LatLng(-6.9762394, 107.6327978),
    LatLng(-6.9774654, 107.6315466),
    LatLng(-6.9776200, 107.6313900),
    LatLng(-6.9779500, 107.6317500),
    LatLng(-6.9786500, 107.6310800),
    LatLng(-6.9778500, 107.6306200),
    LatLng(-6.9777357, 107.6305917),
    LatLng(-6.9776897, 107.6301411),
    LatLng(-6.9776505, 107.6299500),
    LatLng(-6.9776405, 107.6298387),
    LatLng(-6.9776425, 107.6297320),
    LatLng(-6.9776837, 107.6294491),
    LatLng(-6.9777157, 107.6292425),
    LatLng(-6.9777250, 107.6290642),
    LatLng(-6.9771872, 107.6290481),
    LatLng(-6.9756444, 107.6290561),
    LatLng(-6.9753076, 107.6290521),
    LatLng(-6.9752314, 107.6290444),
    LatLng(-6.9752204, 107.6290434),
    LatLng(-6.9751658, 107.6289844),
    LatLng(-6.9748710, 107.6287074),
    LatLng(-6.9743039, 107.6282313),
    LatLng(-6.9738060, 107.6277861),
    LatLng(-6.9732909, 107.6282461),
    LatLng(-6.9731484, 107.6283976),
    LatLng(-6.9719577, 107.6283936),
    LatLng(-6.9719437, 107.6284074),
    LatLng(-6.9719344, 107.6284312),
    LatLng(-6.9719360, 107.6284644),
    LatLng(-6.9719360, 107.6284781),
    LatLng(-6.9713819, 107.6284996),
    LatLng(-6.9713727, 107.6281416),
    LatLng(-6.9713512, 107.6280972),
    LatLng(-6.9712548, 107.6268379),
    LatLng(-6.9712235, 107.6267521),
    LatLng(-6.9707124, 107.6267702),
    LatLng(-6.9702045, 107.6267943),
    LatLng(-6.9696254, 107.6275329),
    LatLng(-6.9696164, 107.6275597),
    LatLng(-6.9694956, 107.6277231),
    LatLng(-6.9685079, 107.6275742),
    LatLng(-6.9684786, 107.6280342),
    LatLng(-6.9684853, 107.6284620),
    LatLng(-6.9692014, 107.6286001),
    LatLng(-6.9696267, 107.6303470),
    LatLng(-6.9697046, 107.6307312),
  ];

  /// Ray-casting algorithm untuk mengecek apakah titik koordinat berada di dalam poligon Telkom University
  static bool isPointInsideCampus(LatLng point) {
    bool inside = false;
    for (int i = 0, j = telkomBoundary.length - 1; i < telkomBoundary.length; j = i++) {
      final xi = telkomBoundary[i].latitude;
      final yi = telkomBoundary[i].longitude;
      final xj = telkomBoundary[j].latitude;
      final yj = telkomBoundary[j].longitude;

      final intersect = ((yi > point.longitude) != (yj > point.longitude)) &&
          (point.latitude < (xj - xi) * (point.longitude - yi) / (yj - yi) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  @override
  void initState() {
    super.initState();
    _selectedSpotId = widget.selectedId;
    _currentZoom = widget.isFullScreen ? 16.2 : 15.6;
    _tileLoadFailed = widget.simulateTileError;
    if (_cachedUserLocation != null) {
      _userLocation = _cachedUserLocation;
      _isOutOfCampus = !isPointInsideCampus(_cachedUserLocation!);
    }
    _checkUserLocation(moveToLocation: false);
  }

  @override
  void dispose() {
    _moveController?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CampusSpotMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != oldWidget.selectedId && widget.selectedId != null) {
      _selectedSpotId = widget.selectedId;
      _showPopupCard = false;
    }
    if (_selectedSpotId != null && _findValidSpot(_selectedSpotId) == null) {
      _selectedSpotId = null;
      _showPopupCard = false;
    }
    if (widget.selectedId != null && _mapReady && _lastFocusedSpotId != widget.selectedId) {
      final target = _findValidSpot(widget.selectedId);
      if (target != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusSpot(target);
        });
      }
    }
    if (widget.showHeatmap != oldWidget.showHeatmap) {
      _localShowHeatmap = null;
    }
    if (widget.simulateTileError != oldWidget.simulateTileError) {
      _tileLoadFailed = widget.simulateTileError;
      if (!widget.simulateTileError) _tileErrorDismissed = false;
    }
  }

  FeedingSpotModel? _findValidSpot(String? id) {
    if (id == null) return null;
    for (final s in widget.spots) {
      if (s.id == id && s.latitude != 0.0 && s.longitude != 0.0) return s;
    }
    return null;
  }

  double get _selectedZoom => widget.isFullScreen ? 18.0 : 17.5;

  static double _metersPerPixel(double latitude, double zoom) =>
      156543.03392 * math.cos(latitude * math.pi / 180) / math.pow(2, zoom);

  LatLng _offsetForPopup(LatLng target, double zoom) {
    final mapHeight = widget.isFullScreen
        ? MediaQuery.sizeOf(context).height
        : widget.height;
    // Shift camera south so the marker stays centered above the bottom info card.
    final shiftPx = (mapHeight * 0.24).clamp(40.0, 68.0);
    final deltaLat = (shiftPx * _metersPerPixel(target.latitude, zoom)) / 111320.0;
    return LatLng(target.latitude - deltaLat, target.longitude);
  }

  void _cancelMapAnimation() {
    _moveController?.stop();
    _moveController?.dispose();
    _moveController = null;
  }

  void _animateMapMove(
    LatLng dest,
    double destZoom, {
    Duration duration = const Duration(milliseconds: 420),
  }) {
    if (!_mapReady || !mounted) return;
    _cancelMapAnimation();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _mapController.move(dest, destZoom);
      return;
    }
    final camera = _mapController.camera;
    final latTween = Tween<double>(begin: camera.center.latitude, end: dest.latitude);
    final lngTween = Tween<double>(begin: camera.center.longitude, end: dest.longitude);
    final zoomTween = Tween<double>(begin: camera.zoom, end: destZoom);
    final controller = AnimationController(duration: duration, vsync: this);
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeInOutCubic);
    _moveController = controller;
    controller.addListener(() {
      if (!mounted) return;
      _mapController.move(
        LatLng(latTween.evaluate(curve), lngTween.evaluate(curve)),
        zoomTween.evaluate(curve),
      );
    });
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        if (_moveController == controller) _moveController = null;
        controller.dispose();
      }
    });
    controller.forward();
  }

  void _focusSpot(FeedingSpotModel spot, {bool withPopupOffset = false}) {
    _lastFocusedSpotId = spot.id;
    final raw = LatLng(spot.latitude, spot.longitude);
    final target = withPopupOffset ? _offsetForPopup(raw, _selectedZoom) : raw;
    _animateMapMove(target, _selectedZoom);
  }

  List<_SpotCluster> _clusterSpots(List<FeedingSpotModel> spots, double zoom) {
    if (spots.length <= 6 || zoom >= 16.6) {
      return [for (final s in spots) _SpotCluster([s])];
    }
    final thresholdMeters = 44.0 * _metersPerPixel(campusCenter.latitude, zoom);
    final clusters = <_SpotCluster>[];
    for (final spot in spots) {
      _SpotCluster? match;
      for (final cluster in clusters) {
        final d = Geolocator.distanceBetween(
          spot.latitude,
          spot.longitude,
          cluster.center.latitude,
          cluster.center.longitude,
        );
        if (d <= thresholdMeters) {
          match = cluster;
          break;
        }
      }
      if (match != null) {
        match.spots.add(spot);
      } else {
        clusters.add(_SpotCluster([spot]));
      }
    }
    return clusters;
  }

  void _handleToggleHeatmap() {
    if (widget.onToggleHeatmap != null) {
      widget.onToggleHeatmap!();
    } else {
      setState(() => _localShowHeatmap = !_effectiveShowHeatmap);
    }
  }

  Color _heatmapFillColor(FeedingHeatmapPoint point) {
    if (point.isLowActivity) return const Color(0x52D63A34);
    if (point.isMediumActivity) return const Color(0x52D47E08);
    return const Color(0x4D1F8248);
  }

  Color _heatmapBorderColor(FeedingHeatmapPoint point) {
    if (point.isLowActivity) return const Color(0xB3D63A34);
    if (point.isMediumActivity) return const Color(0xB3D47E08);
    return const Color(0xB31F8248);
  }

  Future<void> _checkUserLocation({bool moveToLocation = true}) async {
    final immediatePos = _userLocation ?? _cachedUserLocation;
    if (moveToLocation && _outOfCampusDismissed) {
      setState(() => _outOfCampusDismissed = false);
    }
    if (moveToLocation && immediatePos != null) {
      _animateMapMove(immediatePos, 17.0);
    }

    if (immediatePos == null) {
      setState(() => _locating = true);
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locating = false);
        return;
      }

      // 2. Cek lastKnownPosition terlebih dahulu bila belum ada cache
      if (immediatePos == null) {
        final lastPos = await Geolocator.getLastKnownPosition();
        if (lastPos != null && mounted) {
          final cached = LatLng(lastPos.latitude, lastPos.longitude);
          _cachedUserLocation = cached;
          setState(() {
            _userLocation = cached;
            _isOutOfCampus = !isPointInsideCampus(cached);
            _locating = false;
          });
          if (moveToLocation) {
            _animateMapMove(cached, 17.0);
          }
        }
      }

      // 3. Sinkronisasi posisi satelit terbaru di background
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 3),
        ),
      );

      final userPos = LatLng(position.latitude, position.longitude);
      _cachedUserLocation = userPos;

      if (mounted) {
        setState(() {
          _userLocation = userPos;
          _isOutOfCampus = !isPointInsideCampus(userPos);
          _locating = false;
        });

        if (moveToLocation && immediatePos == null) {
          _animateMapMove(userPos, 17.0);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validSpots = widget.spots.where((s) => s.latitude != 0.0 && s.longitude != 0.0).toList();
    final activeSelectedId = _selectedSpotId;
    final selectedSpot = activeSelectedId != null && validSpots.any((s) => s.id == activeSelectedId)
        ? validSpots.firstWhere((s) => s.id == activeSelectedId)
        : null;
    final center = selectedSpot != null
        ? LatLng(selectedSpot.latitude, selectedSpot.longitude)
        : campusCenter;
    // Keep the selected marker unclustered and painted last so it stays on top.
    final unselectedSpots = [
      for (final spot in validSpots)
        if (spot.id != activeSelectedId) spot,
    ];
    final clusters = _clusterSpots(unselectedSpots, _currentZoom);

    final radius = BorderRadius.circular(widget.isFullScreen ? 0 : widget.borderRadius);

    return RepaintBoundary(
      child: Container(
        decoration: widget.isFullScreen
            ? null
            : BoxDecoration(
                borderRadius: radius,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0B231914),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
        child: ClipRRect(
          borderRadius: radius,
          child: Container(
            height: widget.isFullScreen ? null : widget.height,
            color: const Color(0xFFF3EFE8),
            foregroundDecoration: widget.isFullScreen
                ? null
                : BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: const Color(0xFFE5DBD0)),
                  ),
            child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: selectedSpot != null
                    ? (widget.isFullScreen ? 16.4 : 15.9)
                    : (widget.isFullScreen ? 16.2 : 15.6),
                onMapReady: () {
                  _mapReady = true;
                  final target = _findValidSpot(activeSelectedId);
                  if (target != null) _focusSpot(target);
                },
                onPositionChanged: (camera, hasGesture) {
                  if (hasGesture) _cancelMapAnimation();
                  final nextBucket = (camera.zoom * 2).floor() / 2;
                  final prevBucket = (_currentZoom * 2).floor() / 2;
                  if (nextBucket != prevBucket && validSpots.length > 6 && mounted) {
                    setState(() => _currentZoom = camera.zoom);
                  } else {
                    _currentZoom = camera.zoom;
                  }
                },
                onTap: (_, __) {
                  if (_showPopupCard || (widget.selectedId == null && _selectedSpotId != null)) {
                    setState(() {
                      _showPopupCard = false;
                      if (widget.selectedId == null) _selectedSpotId = null;
                    });
                  }
                },
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag | InteractiveFlag.doubleTapZoom,
                ),
              ),
              children: [
                if (!widget.simulateTileError)
                  TileLayer(
                    key: ValueKey('osm-tiles-$_tileLayerGeneration'),
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'id.meowtopia.meowtopia',
                    errorTileCallback: (tile, error, stackTrace) {
                      if (mounted && !_tileLoadFailed) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && !_tileLoadFailed) {
                            setState(() => _tileLoadFailed = true);
                          }
                        });
                      }
                    },
                  ),
                const _CampusBoundaryOverlay(boundary: telkomBoundary),
                if (_effectiveShowHeatmap && _effectiveHeatmapPoints.isNotEmpty)
                  CircleLayer(
                    circles: [
                      for (final point in _effectiveHeatmapPoints)
                        CircleMarker(
                          point: LatLng(point.latitude, point.longitude),
                          radius: 28 + (point.coverage * 18),
                          useRadiusInMeter: true,
                          color: _heatmapFillColor(point),
                          borderColor: _heatmapBorderColor(point),
                          borderStrokeWidth: 1.5,
                        ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    // Marker Spot Pakan
                    for (final cluster in clusters)
                      if (cluster.spots.length > 1)
                        _buildClusterMarker(cluster)
                      else
                        _buildSpotMarker(cluster.spots.first, isSelected: false),
                    if (selectedSpot != null)
                      _buildSpotMarker(selectedSpot, isSelected: true),
                    // Marker Posisi User Saat Ini
                    if (_userLocation != null)
                      Marker(
                        point: _userLocation!,
                        width: 32,
                        height: 32,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blueAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black38, blurRadius: 6),
                            ],
                          ),
                          child: const Icon(
                            Icons.my_location_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (_effectiveShowHeatmap ||
                (_isOutOfCampus && !_outOfCampusDismissed) ||
                (_tileLoadFailed && !_tileErrorDismissed))
              Positioned(
                top: 10,
                left: 10,
                right: 58,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: widget.isFullScreen ? 260 : widget.height - 20,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_effectiveShowHeatmap)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE6DBD0)),
                            ),
                            child: const Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              children: [
                                _LegendDot(
                                  color: Color(0xFF1F8248),
                                  label: 'Baru dikasih makan',
                                ),
                                _LegendDot(
                                  color: Color(0xFFD47E08),
                                  label: 'Tersedia, mungkin sedikit',
                                ),
                                _LegendDot(
                                  color: Color(0xFFD63A34),
                                  label: 'Makanan kosong',
                                ),
                              ],
                            ),
                          ),
                        if (_isOutOfCampus && !_outOfCampusDismissed) ...[
                          if (_effectiveShowHeatmap) const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.fromLTRB(9, 5, 4, 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFF4C7C3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_off_outlined,
                                  color: Color(0xFFB72823),
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                const Flexible(
                                  child: Text(
                                    'Di luar area Telkom University',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB72823),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    tooltip: 'Tutup info lokasi',
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: Color(0xFFB72823),
                                    ),
                                    onPressed: () => setState(
                                      () => _outOfCampusDismissed = true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_tileLoadFailed && !_tileErrorDismissed) ...[
                          if (_effectiveShowHeatmap ||
                              (_isOutOfCampus && !_outOfCampusDismissed))
                            const SizedBox(height: 6),
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFF6D37B)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      Icons.wifi_off_rounded,
                                      color: Color(0xFF965406),
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Peta gagal dimuat atau tidak ada koneksi. Daftar spot tetap dapat digunakan.',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF7C4605),
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        GestureDetector(
                                          onTap: () => setState(() {
                                            _tileLoadFailed = false;
                                            _tileLayerGeneration++;
                                          }),
                                          child: const Text(
                                            'Muat ulang peta',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: MeowStyle.orangeDark,
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Tutup peringatan peta',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                        color: Color(0xFF7C4605),
                                      ),
                                      onPressed: () => setState(
                                        () => _tileErrorDismissed = true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 10,
              right: 10,
              child: Column(
                children: [
                  _MapCircleControl(
                    tooltip: 'Fokus ke lokasi saya',
                    onTap: _locating
                        ? null
                        : () => _checkUserLocation(moveToLocation: true),
                    child: _locating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.my_location_rounded,
                            size: 19,
                            color: Color(0xFF231914),
                          ),
                  ),
                  const SizedBox(height: 8),
                  _MapCircleControl(
                    tooltip: _effectiveShowHeatmap
                        ? 'Sembunyikan heatmap 24 jam'
                        : 'Tampilkan heatmap 24 jam',
                    background:
                        _effectiveShowHeatmap ? MeowStyle.orange : Colors.white,
                    onTap: _handleToggleHeatmap,
                    child: Icon(
                      _effectiveShowHeatmap
                          ? Icons.layers_rounded
                          : Icons.layers_outlined,
                      size: 19,
                      color: _effectiveShowHeatmap
                          ? Colors.white
                          : const Color(0xFF231914),
                    ),
                  ),
                  if (widget.onOpenFullScreen != null) ...[
                    const SizedBox(height: 8),
                    _MapCircleControl(
                      tooltip: 'Layar penuh',
                      onTap: widget.onOpenFullScreen,
                      child: const Icon(
                        Icons.fullscreen_rounded,
                        size: 19,
                        color: Color(0xFF231914),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Kartu Ringkas Spot saat Marker Diketuk (MEOW-26) atau Atribusi Bawah
            if (selectedSpot != null && _showPopupCard)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEAE0D5)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22231914),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedSpot.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF231914),
                              ),
                            ),
                            const SizedBox(height: 5),
                            SpotFoodStatusPill(
                              spot: selectedSpot,
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                      if (widget.selectedId != selectedSpot.id) ...[
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: MeowStyle.orange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            if (widget.isFullScreen) {
                              Navigator.pop(context);
                            }
                            context.push('/feeding/spot/${selectedSpot.id}');
                          },
                          child: const Text(
                            'Detail',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 2),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        tooltip: 'Tutup kartu lokasi',
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF6D5A4E),
                        ),
                        onPressed: () => setState(() {
                          _showPopupCard = false;
                          if (widget.selectedId == null) _selectedSpotId = null;
                        }),
                      ),
                    ],
                  ),
                ),
              )
            else
              Positioned(
                bottom: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14231914),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.place_rounded,
                        size: 11,
                        color: Color(0xFF231914),
                      ),
                      SizedBox(width: 3),
                      Text(
                        'OpenStreetMap',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A3A30),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  Marker _buildSpotMarker(FeedingSpotModel spot, {required bool isSelected}) {
    return Marker(
      key: ValueKey('spot-marker-${spot.id}'),
      point: LatLng(spot.latitude, spot.longitude),
      width: isSelected ? 68 : 44,
      height: isSelected ? 68 : 44,
      child: Semantics(
        label: '${spot.name} - ${spot.locationName}',
        selected: isSelected,
        button: true,
        child: GestureDetector(
          onTap: () {
            setState(() {
              _selectedSpotId = spot.id;
              _showPopupCard = true;
            });
            if (_mapReady) _focusSpot(spot, withPopupOffset: true);
          },
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: isSelected ? 64 : 34,
              height: isSelected ? 64 : 34,
              decoration: isSelected
                  ? const BoxDecoration(
                      color: Color(0x3AF97316),
                      shape: BoxShape.circle,
                    )
                  : null,
              alignment: Alignment.center,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: isSelected ? 50 : 34,
                height: isSelected ? 50 : 34,
                decoration: BoxDecoration(
                  color: isSelected
                      ? MeowStyle.orange
                      : !spot.isActive
                      ? const Color(0xFF8C857D)
                      : spot.isFresh
                      ? const Color(0xFF1F8248)
                      : spot.isMediumActivity
                      ? const Color(0xFFD47E08)
                      : const Color(0xFFD63A34),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: isSelected ? 3.2 : 2.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? const Color(0x529D4300)
                          : const Color(0x2B231914),
                      blurRadius: isSelected ? 12 : 5,
                      offset: Offset(0, isSelected ? 4 : 2),
                    ),
                  ],
                ),
                child: Icon(
                  spot.isActive
                      ? Icons.pets_rounded
                      : Icons.pause_circle_outline_rounded,
                  size: isSelected ? 26 : 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildClusterMarker(_SpotCluster cluster) {
    final hasEmpty = cluster.spots.any((s) => s.isActive && s.hasLowActivity);
    final hasMedium = cluster.spots.any((s) => s.isActive && s.isMediumActivity);
    final color = hasEmpty
        ? const Color(0xFFD63A34)
        : hasMedium
        ? const Color(0xFFD47E08)
        : const Color(0xFF1F8248);
    return Marker(
      key: ValueKey('spot-cluster-${cluster.spots.first.id}'),
      point: cluster.center,
      width: 48,
      height: 48,
      child: Semantics(
        label: '${cluster.spots.length} spot berdekatan',
        button: true,
        child: GestureDetector(
          onTap: () => _animateMapMove(
            cluster.center,
            (_currentZoom + 1.5).clamp(16.0, 17.5),
          ),
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.8),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33231914),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${cluster.spots.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotCluster {
  _SpotCluster(this.spots);
  final List<FeedingSpotModel> spots;

  LatLng get center {
    var lat = 0.0;
    var lng = 0.0;
    for (final s in spots) {
      lat += s.latitude;
      lng += s.longitude;
    }
    return LatLng(lat / spots.length, lng / spots.length);
  }
}

class _CampusBoundaryOverlay extends StatelessWidget {
  const _CampusBoundaryOverlay({required this.boundary});
  final List<LatLng> boundary;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final offsets = <Offset>[
      for (final pt in boundary)
        () {
          final p = camera.latLngToScreenPoint(pt);
          return Offset(p.x, p.y);
        }(),
    ];

    return IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(
          painter: _CampusBoundaryPainter(campusOffsets: offsets),
        ),
      ),
    );
  }
}

class _CampusBoundaryPainter extends CustomPainter {
  const _CampusBoundaryPainter({required this.campusOffsets});

  final List<Offset> campusOffsets;

  @override
  void paint(Canvas canvas, Size size) {
    if (campusOffsets.length < 3) return;

    final screenRect = Offset.zero & size;

    final campusPath = Path()..moveTo(campusOffsets.first.dx, campusOffsets.first.dy);
    for (int i = 1; i < campusOffsets.length; i++) {
      campusPath.lineTo(campusOffsets[i].dx, campusOffsets[i].dy);
    }
    campusPath.close();

    // 1. Area Luar Kampus (No-Go Zone): pakai evenOdd clip (jauh lebih ringan dibanding Path.combine)
    final outsidePath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(screenRect)
      ..addPath(campusPath, Offset.zero);

    canvas.save();
    canvas.clipPath(outsidePath);

    // Veil lembut di luar batas kampus agar peta tetap bersih & cepat dirender
    canvas.drawRect(
      screenRect,
      Paint()
        ..color = const Color(0x1F6B5B4D)
        ..style = PaintingStyle.fill,
    );

    canvas.restore();

    // Garis batas perimeter Telkom University (double stroke bersih)
    canvas.drawPath(
      campusPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 4.0
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      campusPath,
      Paint()
        ..color = const Color(0xFF231914)
        ..strokeWidth = 1.9
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _CampusBoundaryPainter oldDelegate) =>
      !listEquals(campusOffsets, oldDelegate.campusOffsets);
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8.5, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: MeowStyle.ink,
          ),
        ),
      ],
    );
  }
}

class _MapCircleControl extends StatelessWidget {
  const _MapCircleControl({
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.background = Colors.white,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: const Color(0x24231914),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 38, height: 38, child: Center(child: child)),
        ),
      ),
    );
  }
}

class FeedingMessage extends StatelessWidget {
  const FeedingMessage(this.message, {super.key, this.action, this.onAction});
  final String message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      children: [
        const FeatureArtwork.custom(
          icon: Icons.info_rounded,
          color: MeowStyle.orange,
          size: 42,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: MeowStyle.brown, height: 1.5),
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          MeowButton(label: action!, onPressed: onAction),
        ],
      ],
    ),
  );
}
