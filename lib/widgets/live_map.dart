import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

/// Live tracking map: follows the traveller like a ride app, draws the road
/// route ahead, the path already travelled, and the destination.
///
/// Tiles come from OpenStreetMap, which is free for light use only. For a
/// public release, set [LiveMap.tileUrl] to a provider with a key (MapTiler,
/// Stadia, Mapbox…).
class LiveMap extends StatefulWidget {
  const LiveMap({
    super.key,
    this.device,
    this.heading,
    this.destination,
    this.route = const [],
    this.trail = const [],
    this.fallbackCenter,
    this.offlineLabel,
    this.recenterLabel,
    this.accent,
    this.interactive = true,
  });

  static String tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final LatLng? device;
  final double? heading;
  final LatLng? destination;
  final List<LatLng> route;
  final List<LatLng> trail;
  final LatLng? fallbackCenter;
  final String? offlineLabel;
  final String? recenterLabel;
  final Color? accent;
  final bool interactive;

  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> with SingleTickerProviderStateMixin {
  final _map = MapController();
  late final AnimationController _pulse;
  bool _ready = false;
  bool _follow = true;
  bool _tilesFailed = false;
  int _tileGeneration = 0;
  StreamSubscription<List<ConnectivityResult>>? _link;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    // When the connection comes back, clear the offline note and reload the
    // tiles that failed while offline.
    _link = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online && _tilesFailed && mounted) {
        setState(() {
          _tilesFailed = false;
          _tileGeneration++;
        });
      }
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _link?.cancel();
    _pulse.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LiveMap old) {
    super.didUpdateWidget(old);
    final device = widget.device;
    if (!_ready || !_follow || device == null) return;
    if (old.device == device) return;
    _map.move(device, math.max(_map.camera.zoom, 15));
  }

  void _recenter() {
    setState(() => _follow = true);
    final device = widget.device;
    if (device != null) {
      _map.move(device, 16);
    } else if (widget.destination != null) {
      _map.move(widget.destination!, 14);
    }
  }

  MapOptions _options() {
    final device = widget.device;
    final destination = widget.destination;
    final points = [?device, ?destination, ...widget.route];
    CameraFit? fit;
    if (points.length >= 2) {
      fit = CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(40, 60, 40, 60),
        maxZoom: 16,
      );
    }
    return MapOptions(
      initialCenter: device ?? destination ?? widget.fallbackCenter ?? const LatLng(0, 20),
      initialZoom: device != null || destination != null ? 15 : (widget.fallbackCenter != null ? 12 : 2.5),
      initialCameraFit: fit,
      interactionOptions: InteractionOptions(
        flags: widget.interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
      ),
      onMapReady: () => _ready = true,
      onPositionChanged: (camera, hasGesture) {
        if (hasGesture && _follow) setState(() => _follow = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = widget.accent ?? p.accent;
    final device = widget.device;
    final destination = widget.destination;
    final straight = widget.route.length < 2 && device != null && destination != null;
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: _options(),
          children: [
            TileLayer(
              key: ValueKey(_tileGeneration),
              urlTemplate: LiveMap.tileUrl,
              userAgentPackageName: 'com.mlinzi.mlinzi_sos',
              tileBuilder: p.isDark ? darkModeTileBuilder : null,
              errorTileCallback: (tile, error, stackTrace) {
                if (_tilesFailed) return;
                _tilesFailed = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() {});
                });
              },
            ),
            if (widget.route.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: widget.route,
                    color: Colors.white.withValues(alpha: p.isDark ? 0.25 : 0.9),
                    strokeWidth: 9,
                  ),
                  Polyline(points: widget.route, color: p.brand, strokeWidth: 5),
                ],
              ),
            if (straight)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [device, destination],
                    color: p.brand,
                    strokeWidth: 3,
                    pattern: StrokePattern.dashed(segments: const [10, 8]),
                  ),
                ],
              ),
            if (widget.trail.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(points: widget.trail, color: accent, strokeWidth: 5),
                ],
              ),
            MarkerLayer(
              markers: [
                if (destination != null)
                  Marker(
                    point: destination,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: _DestinationPin(color: accent),
                  ),
                if (device != null)
                  Marker(
                    point: device,
                    width: 64,
                    height: 64,
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) => _DeviceDot(
                        pulse: _pulse.value,
                        heading: widget.heading,
                        color: accent,
                      ),
                    ),
                  ),
              ],
            ),
            const SimpleAttributionWidget(source: Text('OpenStreetMap')),
          ],
        ),
        if (widget.interactive)
          Positioned(
            right: 12,
            bottom: 52, // clear of the OpenStreetMap attribution, which must stay visible
            child: Material(
              color: p.surface,
              shape: const CircleBorder(),
              elevation: 3,
              child: IconButton(
                tooltip: widget.recenterLabel,
                onPressed: _recenter,
                icon: Icon(
                  _follow ? Icons.my_location_rounded : Icons.location_searching_rounded,
                  color: _follow ? accent : p.brand,
                ),
              ),
            ),
          ),
        if (_tilesFailed && widget.offlineLabel != null)
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  widget.offlineLabel!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.ink, fontSize: 12, height: 1.3),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DeviceDot extends StatelessWidget {
  const _DeviceDot({required this.pulse, required this.heading, required this.color});

  final double pulse;
  final double? heading;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 20 + 40 * pulse,
          height: 20 + 40 * pulse,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.28 * (1 - pulse)),
          ),
        ),
        if (heading != null)
          Transform.rotate(
            angle: heading! * math.pi / 180,
            child: Icon(Icons.navigation_rounded, color: color, size: 30),
          )
        else
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6)],
            ),
          ),
      ],
    );
  }
}

class _DestinationPin extends StatelessWidget {
  const _DestinationPin({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(Icons.location_on_rounded, size: 44, color: AppColors.navy),
        Positioned(
          top: 9,
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ],
    );
  }
}
