import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/device_location.dart';
import '../services/place_search.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/backdrop.dart';
import '../widgets/components.dart';

class LocationMapScreen extends StatefulWidget {
  const LocationMapScreen({super.key});

  @override
  State<LocationMapScreen> createState() => _LocationMapScreenState();
}

class _LocationMapScreenState extends State<LocationMapScreen> {
  final _search = TextEditingController();
  final _map = MapController();
  Timer? _debounce;

  late LatLng _point;
  late double _zoom;
  bool _adjusted = false;
  bool _fromGps = false;
  bool _satellite = false;
  bool _busy = false;
  bool _suppressQuery = false;
  String? _label;
  String? _searchError;
  String? _gpsMessage;
  bool _tilesFailed = false;
  List<PlaceHit> _results = const [];

  @override
  void initState() {
    super.initState();
    final session = context.read<MockSession>();
    if (session.savedLat != null && session.savedLon != null) {
      _point = LatLng(session.savedLat!, session.savedLon!);
      _zoom = 15;
      _label = session.placeName;
      _adjusted = true;
      _fromGps = session.savedKind == SavedPlaceKind.gps;
    } else if (session.deviceLat != null && session.deviceLon != null) {
      _point = LatLng(session.deviceLat!, session.deviceLon!);
      _zoom = 15;
    } else {
      // No country is assumed: start on a world view until GPS or a search answers.
      _point = const LatLng(0, 20);
      _zoom = 2.2;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    try {
      _map.dispose();
    } catch (_) {
      // The controller may already be released with the map.
    }
    super.dispose();
  }

  void _onQuery(String value) {
    if (_suppressQuery) return;
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _results = const [];
        _searchError = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 650), () => _runSearch(value));
  }

  Future<void> _runSearch(String value) async {
    final language = context.read<MockSession>().t.localeCode;
    setState(() => _searchError = null);
    try {
      final session = context.read<MockSession>();
      final hits = await PlaceSearch.query(
        value,
        language: language,
        nearLat: session.deviceLat ?? session.savedLat,
        nearLon: session.deviceLon ?? session.savedLon,
      );
      if (!mounted || _search.text.trim() != value.trim()) return;
      setState(() {
        _results = hits;
        _searchError = hits.isEmpty ? context.read<MockSession>().t.noSearchResults : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _results = const [];
        _searchError = context.read<MockSession>().t.searchFailed;
      });
    }
  }

  void _selectHit(PlaceHit hit) {
    final next = LatLng(hit.latitude, hit.longitude);
    _map.move(next, 16);
    _suppressQuery = true;
    _search.text = hit.label;
    _suppressQuery = false;
    setState(() {
      _point = next;
      _label = hit.label;
      _adjusted = true;
      _fromGps = false;
      _results = const [];
      _searchError = null;
    });
  }

  Future<void> _useGps() async {
    setState(() => _busy = true);
    final session = context.read<MockSession>();
    final fix = await DeviceLocation.read(request: true);
    if (!mounted) return;
    session.applyGps(status: fix.status, latitude: fix.latitude, longitude: fix.longitude);
    if (!fix.hasFix) {
      setState(() {
        _busy = false;
        _fromGps = false;
        _gpsMessage = fix.status == LocationStatus.denied
            ? session.t.gpsDeniedBody
            : session.t.gpsUnavailableBody;
      });
      return;
    }
    final next = LatLng(fix.latitude!, fix.longitude!);
    String? label;
    try {
      label = await PlaceSearch.reverse(next.latitude, next.longitude, language: session.t.localeCode);
    } catch (_) {
      label = null;
    }
    if (!mounted) return;
    _map.move(next, 16);
    setState(() {
      _point = next;
      _label = label;
      _adjusted = true;
      _fromGps = true;
      _busy = false;
      _gpsMessage = session.t.liveCandidate;
      _results = const [];
    });
  }

  Future<void> _confirm() async {
    if (!_adjusted) return;
    setState(() => _busy = true);
    final session = context.read<MockSession>();
    var label = _label?.trim() ?? '';
    if (label.isEmpty) {
      try {
        label = await PlaceSearch.reverse(
              _point.latitude,
              _point.longitude,
              language: session.t.localeCode,
            ) ??
            _format(_point);
      } catch (_) {
        label = _format(_point);
      }
    }
    if (!mounted) return;
    session.saveChosenPlace(
      label: label,
      latitude: _point.latitude,
      longitude: _point.longitude,
      fromGps: _fromGps,
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(session.t.locationSaved)));
  }

  String _format(LatLng point) =>
      '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final banner = !_adjusted
        ? t.movePin
        : _fromGps
            ? t.liveCandidate
            : t.selectedPin;
    return MlinziBackdrop(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(leading: const MlinziBackButton(), title: Text(t.mapTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: GlassField(
              child: TextField(
              controller: _search,
              onChanged: _onQuery,
              style: TextStyle(color: p.ink, fontSize: 15),
              decoration: InputDecoration(
                filled: true,
                fillColor: p.field,
                hintText: t.searchPlaces,
                hintStyle: TextStyle(color: p.inkMuted),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.alert),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: AppColors.alert),
                ),
              ),
            ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return selected ? AppColors.alert : p.bgTop.withValues(alpha: 0.7);
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return selected ? Colors.white : p.onBg;
                  }),
                ),
                segments: [
                  ButtonSegment(value: false, label: Text(t.mapLayer)),
                  ButtonSegment(value: true, label: Text(t.satelliteLayer)),
                ],
                selected: {_satellite},
                onSelectionChanged: (value) => setState(() => _satellite = value.first),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _point,
                    initialZoom: _zoom,
                    onPositionChanged: (camera, hasGesture) {
                      if (!hasGesture) return;
                      setState(() {
                        _point = camera.center;
                        _adjusted = true;
                        _fromGps = false;
                        _label = null;
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      key: ValueKey(_satellite),
                      urlTemplate: _satellite
                          ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                          : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.mlinzi.mlinzi_sos',
                      maxZoom: 19,
                      tileBuilder: !_satellite && context.palette.isDark ? darkModeTileBuilder : null,
                      errorTileCallback: (tile, error, stackTrace) {
                        if (_tilesFailed) return;
                        _tilesFailed = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() {});
                        });
                      },
                    ),
                  ],
                ),
                if (_tilesFailed)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.bgTop.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          t.mapOffline,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.onBg, fontSize: 12, height: 1.3),
                        ),
                      ),
                    ),
                  ),
                if (_adjusted)
                  const IgnorePointer(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 36),
                        child: Icon(Icons.location_pin, color: AppColors.alert, size: 44),
                      ),
                    ),
                  ),
                if (_results.isNotEmpty || _searchError != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 8,
                    child: Material(
                      color: p.onBg,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 168),
                        child: _results.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  _searchError!,
                                  style: TextStyle(color: p.ink),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: _results.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1, color: Color(0x226E5E52)),
                                itemBuilder: (context, index) {
                                  final hit = _results[index];
                                  return ListTile(
                                    dense: true,
                                    leading: Icon(Icons.place_outlined, color: p.onBgMuted),
                                    title: Text(
                                      hit.label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: p.ink, fontSize: 13),
                                    ),
                                    onTap: () => _selectHit(hit),
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.bgTop.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.onBgMuted.withValues(alpha: 0.35)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _label ?? (_adjusted ? _format(_point) : t.mapArea),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.onBg, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            banner,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.onBgSoft, fontSize: 12),
                          ),
                          if (_gpsMessage != null && _gpsMessage != t.liveCandidate) ...[
                            const SizedBox(height: 4),
                            Text(
                              _gpsMessage!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: p.accentText, fontSize: 12, height: 1.3),
                            ),
                          ],
                          const SizedBox(height: 10),
                          PrimaryButton(
                            label: t.useThisLocation,
                            onPressed: _adjusted && !_busy ? _confirm : null,
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton(
                              onPressed: _busy ? null : _useGps,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.onBg,
                                side: BorderSide(color: p.onBgMuted),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppSpace.pill),
                                ),
                              ),
                              child: Text(t.useMyGps),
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
        ],
      ),
      ),
    );
  }
}
