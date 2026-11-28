import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/distance_track.dart';
import '../services/place_search.dart';
import '../services/route_estimate.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/backdrop.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import '../widgets/live_map.dart';
import 'journey_screen.dart';

/// Plan a monitored journey anywhere in the world: search a destination,
/// get a road estimate, choose when to be checked on, and start live tracking.
class JourneySetupScreen extends StatefulWidget {
  const JourneySetupScreen({super.key});

  @override
  State<JourneySetupScreen> createState() => _JourneySetupScreenState();
}

class _JourneySetupScreenState extends State<JourneySetupScreen> {
  final _query = TextEditingController();
  final _minutes = TextEditingController(text: '30');
  final _purpose = TextEditingController();
  Timer? _debounce;
  List<PlaceHit> _hits = const [];
  PlaceHit? _place;
  RouteEstimate? _estimate;
  bool _searching = false;
  bool _estimating = false;
  bool _starting = false;
  bool _consent = false;
  String? _note;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<MockSession>().warmUpLocation());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _minutes.dispose();
    _purpose.dispose();
    super.dispose();
  }

  int get _duration {
    final value = int.tryParse(_minutes.text.trim()) ?? 0;
    return value.clamp(1, 24 * 60);
  }

  void _onQuery(String text) {
    _debounce?.cancel();
    setState(() {
      _place = null;
      _estimate = null;
      _searchError = null;
    });
    if (text.trim().length < 3) {
      setState(() => _hits = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 550), () => _search(text));
  }

  Future<void> _search(String text) async {
    final session = context.read<MockSession>();
    setState(() => _searching = true);
    try {
      final hits = await PlaceSearch.query(
        text,
        language: session.t.localeCode,
        nearLat: session.deviceLat ?? session.savedLat,
        nearLon: session.deviceLon ?? session.savedLon,
      );
      if (!mounted || _query.text != text) return;
      setState(() {
        _hits = hits;
        _searchError = hits.isEmpty ? session.t.noPlacesFound : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hits = const [];
        _searchError = session.online ? session.t.searchFailed : session.t.searchOffline;
      });
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _choose(PlaceHit hit) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _place = hit;
      _hits = const [];
      _query.text = hit.shortLabel;
    });
    await _estimateRoute();
  }

  Future<void> _estimateRoute() async {
    final session = context.read<MockSession>();
    final place = _place;
    if (place == null) return;
    setState(() {
      _estimating = true;
      _note = null;
    });
    await session.warmUpLocation();
    final lat = session.deviceLat ?? session.savedLat;
    final lon = session.deviceLon ?? session.savedLon;
    RouteEstimate? estimate;
    if (lat != null && lon != null) {
      estimate = await RouteEstimate.driving(
        fromLat: lat,
        fromLon: lon,
        toLat: place.latitude,
        toLon: place.longitude,
      );
    }
    if (!mounted) return;
    setState(() {
      _estimating = false;
      _estimate = estimate;
      if (estimate != null) {
        // A little margin over the driving time; walkers can raise it.
        final minutes = (estimate.seconds / 60 * 1.2).ceil().clamp(5, 24 * 60);
        _minutes.text = '$minutes';
        _note = session.t.routeEstimated;
      } else {
        _note = lat == null ? session.t.routeNeedsGps : session.t.routeUnavailable;
      }
    });
  }

  Future<void> _start() async {
    final session = context.read<MockSession>();
    final t = session.t;
    final label = _place?.shortLabel ?? _query.text.trim();
    if (label.isEmpty) {
      setState(() => _note = t.destinationRequired);
      return;
    }
    if (!_consent) {
      setState(() => _note = t.trackingConsentRequired);
      return;
    }
    if (session.contacts.isEmpty) {
      setState(() => _note = t.journeyNeedsContacts);
      return;
    }
    setState(() => _starting = true);
    final started = DateTime.now();
    final journey = JourneyRecord(
      id: session.newId(),
      destination: label,
      destinationLat: _place?.latitude,
      destinationLon: _place?.longitude,
      startedAt: started,
      expectedArrival: started.add(Duration(minutes: _duration)),
      startLabel: session.placeName,
      startLat: session.deviceLat ?? session.savedLat,
      startLon: session.deviceLon ?? session.savedLon,
      purpose: _purpose.text.trim(),
      expectedDistanceM: _estimate?.metres,
      distanceSource: _estimate == null ? 'manual' : 'route',
      expectedDurationMin: _duration,
      contactIds: [for (final contact in session.contacts) contact.id],
    );
    final error = await session.startJourney(journey, consented: true);
    if (!mounted) return;
    setState(() => _starting = false);
    if (error != null) {
      setState(() => _note = error);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => JourneyScreen(journeyId: journey.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final device = session.deviceLat != null && session.deviceLon != null
        ? LatLng(session.deviceLat!, session.deviceLon!)
        : null;
    final destination = _place == null ? null : LatLng(_place!.latitude, _place!.longitude);
    final arrival = DateFormat('HH:mm', t.localeCode).format(DateTime.now().add(Duration(minutes: _duration)));

    return MlinziPage(
      title: t.startJourney,
      body: ListView(
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 28),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBadge(icon: Icons.route_rounded, size: 46, filled: true),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  t.journeyPreview,
                  style: TextStyle(color: p.onBgSoft, height: 1.45, fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GlassPanel(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Label(t.destination),
                const SizedBox(height: 8),
                AppField(
                  controller: _query,
                  hint: t.searchDestination,
                  prefixIcon: Icons.search_rounded,
                  onChanged: _onQuery,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _search,
                  suffix: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : null,
                ),
                if (_searchError != null) ...[
                  const SizedBox(height: 8),
                  Text(_searchError!, style: TextStyle(color: p.inkMuted, fontSize: 12.5)),
                ],
                for (final hit in _hits)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(Icons.place_outlined, color: p.accentText),
                    title: Text(hit.shortLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(hit.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => _choose(hit),
                  ),
                if (_place != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 170,
                      child: LiveMap(
                        key: ValueKey('${_place!.latitude},${_place!.longitude},${_estimate?.points.length}'),
                        device: device,
                        destination: destination,
                        route: _estimate?.points ?? const [],
                        interactive: false,
                        offlineLabel: t.mapOffline,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Fact(
                          icon: Icons.straighten_rounded,
                          label: t.expectedDistance,
                          value: _estimating
                              ? '…'
                              : _estimate == null
                                  ? (device == null
                                      ? '—'
                                      : formatDistance(
                                          haversineMetres(device.latitude, device.longitude,
                                              destination!.latitude, destination.longitude),
                                          kmUnit: t.kmUnit,
                                        ))
                                  : formatDistance(_estimate!.metres, kmUnit: t.kmUnit),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Fact(
                          icon: Icons.directions_car_filled_rounded,
                          label: t.drivingTime,
                          value: _estimating
                              ? '…'
                              : _estimate == null
                                  ? '—'
                                  : '${(_estimate!.seconds / 60).ceil()} ${t.minutesShort}',
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                _Label(t.checkInAfter),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final minutes in const [15, 30, 45, 60, 90])
                      ChoiceChip(
                        label: Text('$minutes ${t.minutesShort}'),
                        selected: _duration == minutes,
                        showCheckmark: false,
                        selectedColor: p.accent,
                        backgroundColor: p.field,
                        labelStyle: TextStyle(
                          color: _duration == minutes ? Colors.white : p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(color: _duration == minutes ? p.accent : p.fieldBorder),
                        shape: const StadiumBorder(),
                        onSelected: (_) => setState(() => _minutes.text = '$minutes'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                AppField(
                  controller: _minutes,
                  hint: t.durationMinutes,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.timer_outlined,
                  compact: true,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppSpace.radius),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.schedule_rounded, color: p.accentText, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.expectedAt,
                          style: TextStyle(color: p.ink, fontWeight: FontWeight.w600, fontSize: 13.5),
                        ),
                      ),
                      Text(
                        arrival,
                        style: TextStyle(color: p.accentText, fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.graceExplained(session.graceMinutes),
                  style: TextStyle(color: p.inkMuted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                AppField(
                  controller: _purpose,
                  hint: t.purpose,
                  prefixIcon: Icons.notes_outlined,
                  compact: true,
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  value: _consent,
                  onChanged: (value) => setState(() => _consent = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    t.consentTracking,
                    style: TextStyle(color: p.ink, fontSize: 13, height: 1.35),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_note != null) ...[
                  const SizedBox(height: 4),
                  Text(_note!, style: TextStyle(color: p.inkMuted, height: 1.35, fontSize: 13)),
                ],
                const SizedBox(height: 12),
                PrimaryButton(
                  label: t.beginPreview,
                  icon: Icons.play_arrow_rounded,
                  busy: _starting,
                  onPressed: _estimating ? null : _start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Text(
      text.toUpperCase(),
      style: TextStyle(color: p.accentText, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: p.field, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, color: p.brand, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15)),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.inkMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
