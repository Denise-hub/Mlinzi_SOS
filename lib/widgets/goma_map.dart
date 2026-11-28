import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/goma_places.dart';
import '../theme/app_theme.dart';

/// Map of Goma. A device marker is drawn only when [deviceLat] and [deviceLon] come from a fix.
class GomaMap extends StatefulWidget {
  const GomaMap({
    super.key,
    this.deviceLat,
    this.deviceLon,
    this.destinationLat,
    this.destinationLon,
    this.destinationLabel,
    this.deviceLabel,
    this.offlineLabel,
  });

  final double? deviceLat;
  final double? deviceLon;
  final double? destinationLat;
  final double? destinationLon;
  final String? destinationLabel;
  final String? deviceLabel;
  final String? offlineLabel;

  @override
  State<GomaMap> createState() => _GomaMapState();
}

class _GomaMapState extends State<GomaMap> {
  bool _tilesFailed = false;

  bool get _hasDevice => widget.deviceLat != null && widget.deviceLon != null;
  bool get _hasDestination => widget.destinationLat != null && widget.destinationLon != null;

  @override
  Widget build(BuildContext context) {
    final device = _hasDevice ? LatLng(widget.deviceLat!, widget.deviceLon!) : null;
    final destination = _hasDestination ? LatLng(widget.destinationLat!, widget.destinationLon!) : null;
    final center = destination ?? device ?? const LatLng(gomaCenterLat, gomaCenterLon);
    return Stack(
      children: [
        FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: destination != null && device != null ? 13 : 13.4,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.mlinzi.mlinzi_sos',
          errorTileCallback: (tile, error, stackTrace) {
            if (_tilesFailed) return;
            _tilesFailed = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {});
            });
          },
        ),
        if (device != null && destination != null)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [device, destination],
                color: AppColors.softBlue,
                strokeWidth: 4,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (destination != null)
              Marker(
                point: destination,
                width: 32,
                height: 32,
                alignment: Alignment.topCenter,
                child: Semantics(
                  label: widget.destinationLabel ?? '',
                  child: const Icon(Icons.place, color: AppColors.navy, size: 32),
                ),
              ),
            if (device != null)
              Marker(
                point: device,
                width: 32,
                height: 32,
                alignment: Alignment.topCenter,
                child: Semantics(
                  label: widget.deviceLabel ?? '',
                  child: const Icon(Icons.place, color: AppColors.alert, size: 32),
                ),
              ),
          ],
        ),
      ],
    ),
        if (_tilesFailed && widget.offlineLabel != null)
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.navyDeep.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  widget.offlineLabel!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.cream, fontSize: 12, height: 1.3),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
