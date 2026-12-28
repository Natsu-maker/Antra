import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'theme.dart';
import 'map_view.dart';

const activities = <String, double>{'Running': 7, 'Walking': 3.5, 'Cycling': 17};
const activityMets = <String, double>{'Running': 9.8, 'Walking': 3.8, 'Cycling': 7.5};

class RunTracker extends ChangeNotifier {
  static final instance = RunTracker();

  String type = 'Running';
  bool running = false;
  bool paused = false;
  double meters = 0;
  double elevationGain = 0;
  int ignored = 0;
  int _consecutiveJumps = 0;
  double? _lastAltitude;
  double? targetKm;
  int? targetMinutes;
  bool _targetHit = false;
  String? lastError;

  List<List<double>> route = [];
  List<double> splits = []; // seconds per completed km
  int _lastSplitSecs = 0;
  int _nextSplitKm = 1;

  DateTime? started;
  DateTime? _pausedAt;
  int _pausedMs = 0;
  Position? last;
  StreamSubscription<Position>? sub;
  Timer? timer;
  int _generation = 0;
  bool _starting = false;
  bool _stopping = false;
  bool hapticsEnabled = true;

  Duration get elapsed {
    final s = started;
    if (s == null) return Duration.zero;
    final end = _pausedAt ?? DateTime.now();
    final ms = end.difference(s).inMilliseconds - _pausedMs;
    return Duration(milliseconds: ms < 0 ? 0 : ms);
  }

  double estimateCalories(double weightKg) {
    final hours = elapsed.inSeconds / 3600.0;
    final met = activityMets[type] ?? 7.0;
    return met * weightKg.clamp(30, 200) * hours;
  }

  void setType(String t) {
    if (running) return;
    type = t;
    notifyListeners();
  }

  void setTarget({double? km, int? minutes}) {
    targetKm = km;
    targetMinutes = minutes;
    notifyListeners();
  }

  void togglePause() {
    if (!running) return;
    if (paused) {
      final p = _pausedAt;
      if (p != null) _pausedMs += DateTime.now().difference(p).inMilliseconds;
      _pausedAt = null;
      paused = false;
    } else {
      _pausedAt = DateTime.now();
      paused = true;
    }
    notifyListeners();
  }

  Future<String?> start({bool haptics = true}) async {
    if (running || _starting || _stopping) return null;
    _starting = true;
    final generation = ++_generation;
    hapticsEnabled = haptics;
    lastError = null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return 'Turn on location first.';
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return 'Antra needs location permission to track.';
      }
      if (generation != _generation) return null;
      meters = 0;
      elevationGain = 0;
      ignored = 0;
      _consecutiveJumps = 0;
      _lastAltitude = null;
      _targetHit = false;
      route = [];
      splits = [];
      _lastSplitSecs = 0;
      _nextSplitKm = 1;
      last = null;
      _pausedAt = null;
      _pausedMs = 0;
      paused = false;
      started = DateTime.now();
      running = true;
      sub = Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'Antra is tracking',
            notificationText: 'Your activity is being recorded',
            enableWakeLock: true,
          ),
        ),
      ).listen(
        add,
        onError: (Object err) {
          lastError = '$err';
          notifyListeners();
        },
      );
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!paused) _checkTargets();
        notifyListeners();
      });
      notifyListeners();
      return null;
    } finally {
      _starting = false;
    }
  }

  void _checkTargets() {
    if (_targetHit) return;
    final hitKm = targetKm != null && (meters / 1000) >= targetKm!;
    final hitMin = targetMinutes != null && elapsed.inMinutes >= targetMinutes!;
    if (hitKm || hitMin) {
      _targetHit = true;
      if (hapticsEnabled) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    }
  }

  void add(Position p) {
    if (!running || paused) return;
    if (p.accuracy > 30) return;
    final prev = last;
    if (prev != null) {
      final d = Geolocator.distanceBetween(prev.latitude, prev.longitude, p.latitude, p.longitude);
      final seconds = p.timestamp.difference(prev.timestamp).inMilliseconds / 1000;
      if (seconds <= 0) return;
      if (d / seconds > activities[type]!) {
        ignored++;
        _consecutiveJumps++;
        // Do not poison the anchor with a single bad GPS spike.
        // Only re-anchor if 3 consecutive points agree on the new location.
        if (_consecutiveJumps >= 3) {
          last = p;
          _consecutiveJumps = 0;
        }
        notifyListeners();
        return;
      }
      _consecutiveJumps = 0;
      meters += d;
    }

    final alt = p.altitude;
    if (alt.isFinite && p.altitudeAccuracy <= 20) {
      if (_lastAltitude != null) {
        final delta = alt - _lastAltitude!;
        if (delta >= 2.0) {
          elevationGain += delta;
          _lastAltitude = alt;
        } else if (delta <= -2.0) {
          _lastAltitude = alt;
        }
      } else {
        _lastAltitude = alt;
      }
    }

    while (meters >= _nextSplitKm * 1000) {
      final nowSecs = elapsed.inSeconds;
      splits.add((nowSecs - _lastSplitSecs).toDouble());
      _lastSplitSecs = nowSecs;
      _nextSplitKm++;
      if (hapticsEnabled) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    }

    last = p;
    route.add([p.latitude, p.longitude]);
    _checkTargets();
    notifyListeners();
  }

  Future<bool> stop(Store s) async {
    if (!running) return false;
    final generation = _generation;
    final km = (meters / 10).round() / 100;
    final secs = elapsed.inSeconds;
    final minutes = max(1, (secs / 60).round());
    final activity = type;
    final elev = elevationGain;
    final recordedSplits = List<double>.from(splits);
    final weight = (s.profile?['weight'] as num?)?.toDouble() ?? 65.0;
    final calories = estimateCalories(weight);
    final rawRoute = List<List<double>>.from(route);
    _stopping = true;
    try {
      await _stopTracking();
      if (generation != _generation) return false;
      final step = max(1, (rawRoute.length / 250).ceil());
      final thin = [for (var i = 0; i < rawRoute.length; i += step) rawRoute[i]];
      if (rawRoute.isNotEmpty && thin.last != rawRoute.last) thin.add(rawRoute.last);
      if (km < 0.05) return false;
      s.addRun(
        activity,
        minutes,
        km,
        thin,
        secs: secs,
        elevationGain: elev,
        splits: recordedSplits,
        calories: calories,
      );
      return true;
    } finally {
      started = null;
      _pausedAt = null;
      _pausedMs = 0;
      paused = false;
      _stopping = false;
      notifyListeners();
    }
  }

  Future<void> discard() async {
    _generation++;
    final cancel = _stopTracking();
    started = null;
    _pausedAt = null;
    _pausedMs = 0;
    paused = false;
    meters = 0;
    elevationGain = 0;
    ignored = 0;
    _consecutiveJumps = 0;
    _lastAltitude = null;
    lastError = null;
    last = null;
    route = [];
    splits = [];
    notifyListeners();
    await cancel;
  }

  Future<void> _stopTracking() async {
    running = false;
    timer?.cancel();
    timer = null;
    final subscription = sub;
    sub = null;
    await subscription?.cancel();
  }
}

Future<void> shareOrSaveGpx(BuildContext context, Store store, Json session, {bool share = false}) async {
  final gpx = store.exportGpx(session);
  final name = 'antra-${session['date'] ?? today()}.gpx';
  try {
    if (share) {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$name');
      await f.writeAsString(gpx);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path, mimeType: 'application/gpx+xml')], subject: '${session['name']}'),
      );
    } else {
      final saved = await FilePicker.saveFile(fileName: name, bytes: utf8.encode(gpx));
      if (saved != null && context.mounted) toast(context, 'GPX saved');
    }
  } catch (e) {
    if (context.mounted) toast(context, 'Could not export GPX: $e');
  }
}

class RunPage extends StatefulWidget {
  const RunPage(this.store, {super.key});
  final Store store;
  @override
  State<RunPage> createState() => _RunPageState();
}

class _RunPageState extends State<RunPage> {
  bool streetMap = true;

  Store get store => widget.store;

  Widget _stat(String label, String value) => Column(children: [
        Text(value, style: big(26)),
        const SizedBox(height: 2),
        Text(label, style: small),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = RunTracker.instance;
    final weight = (store.profile?['weight'] as num?)?.toDouble() ?? 65.0;
    final prs = store.runRecords();
    return ListenableBuilder(
      listenable: t,
      builder: (context, _) {
        final km = t.meters / 1000;
        final e = t.elapsed;
        final pace = km < 0.05 ? '--' : fmtPace(e.inSeconds / km);
        final cal = t.estimateCalories(weight).round();
        final goalProgress = t.targetKm != null
            ? (km / t.targetKm!).clamp(0.0, 1.0)
            : t.targetMinutes != null
                ? (e.inSeconds / (t.targetMinutes! * 60)).clamp(0.0, 1.0)
                : null;

        return ListView(padding: const EdgeInsets.all(24), children: [
          Row(children: [
            Text('Run', style: big(52)),
            const Spacer(),
            IconButton(
              tooltip: streetMap ? 'Switch to offline grid' : 'Switch to street map',
              icon: Icon(streetMap ? Icons.map : Icons.grid_on, color: ice),
              onPressed: () => setState(() => streetMap = !streetMap),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final a in activities.keys)
              ChoiceChip(
                label: Text(a),
                selected: t.type == a,
                onSelected: t.running ? null : (_) => t.setType(a),
              ),
          ]),
          if (!t.running) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text('GOAL  ', style: small),
                for (final (label, kmGoal, minGoal) in const [
                  ('None', null, null),
                  ('1 km', 1.0, null),
                  ('3 km', 3.0, null),
                  ('5 km', 5.0, null),
                  ('10 km', 10.0, null),
                  ('15 min', null, 15),
                  ('30 min', null, 30),
                  ('45 min', null, 45),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                      selected: t.targetKm == kmGoal && t.targetMinutes == minGoal,
                      onSelected: (_) => t.setTarget(km: kmGoal, minutes: minGoal),
                    ),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          Center(child: Text(km.toStringAsFixed(2), style: big(84))),
          Center(
            child: Text(
              t.paused ? 'KM  •  PAUSED' : 'KM',
              style: TextStyle(fontSize: 12, color: t.paused ? ice : dim, letterSpacing: 2),
            ),
          ),
          if (goalProgress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: goalProgress, minHeight: 6, backgroundColor: line, color: ice),
            ),
            const SizedBox(height: 4),
            Text(
              t.targetKm != null
                  ? '${(goalProgress * 100).round()}% of ${num1(t.targetKm!)} km goal'
                  : '${(goalProgress * 100).round()}% of ${t.targetMinutes} min goal',
              textAlign: TextAlign.center,
              style: const TextStyle(color: dim, fontSize: 12),
            ),
          ],
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _stat('TIME', fmtDuration(e)),
            _stat('MIN/KM', pace),
            _stat('ELEV', '${t.elevationGain.round()}m'),
            _stat('KCAL', '$cal'),
          ]),
          const SizedBox(height: 20),
          RunMapView(
            route: t.route,
            height: 240,
            live: t.running,
            showStreetTiles: streetMap,
            activityType: t.type,
          ),
          if (t.route.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final ok = await openInGoogleMaps(t.route, activityType: t.type);
                  if (!ok && context.mounted) toast(context, 'Could not open Google Maps');
                },
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Open route in Google Maps'),
              ),
            ),
          if (t.lastError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('GPS warning: ${t.lastError}', style: const TextStyle(color: Colors.amber, fontSize: 12)),
            ),
          if (t.ignored > 0)
            Text('${t.ignored} too-fast GPS jumps ignored', style: const TextStyle(color: dim, fontSize: 12)),
          if (t.splits.isNotEmpty) ...[
            heading('KM SPLITS'),
            for (var i = 0; i < t.splits.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('KM ${i + 1}', style: const TextStyle(color: dim)),
                trailing: Text('${fmtPace(t.splits[i])} / km', style: TextStyle(color: ice)),
              ),
          ],
          const SizedBox(height: 16),
          if (t.running)
            Row(children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      buzz(store);
                      t.togglePause();
                    },
                    icon: Icon(t.paused ? Icons.play_arrow : Icons.pause),
                    label: Text(t.paused ? 'Resume' : 'Pause'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: FilledButton(
                    onPressed: () async {
                      buzz(store, heavy: true);
                      final saved = await t.stop(store);
                      if (context.mounted) {
                        toast(context, saved ? 'Saved to History' : 'Too short to save (< 50 m)');
                      }
                    },
                    child: const Text('Stop & save'),
                  ),
                ),
              ),
            ])
          else
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: () async {
                  buzz(store, heavy: true);
                  final error = await t.start(haptics: store.prefs.getBool('haptics') ?? true);
                  if (error != null && context.mounted) toast(context, error);
                },
                child: const Text('Start'),
              ),
            ),
          if ((prs['totalKm'] as num) > 0) ...[
            heading('RUN PERSONAL BESTS'),
            if (prs['fastest1k'] != null)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Fastest 1 km'),
                trailing: Text('${fmtPace(prs['fastest1k'] as double)} / km', style: TextStyle(color: ice)),
              ),
            if (prs['fastest5k'] != null)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Fastest 5 km (est.)'),
                trailing: Text(fmtDuration(Duration(seconds: (prs['fastest5k'] as double).round())), style: TextStyle(color: ice)),
              ),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Longest run / walk / ride'),
              trailing: Text('${num1(prs['longestRun'] as num)} / ${num1(prs['longestWalk'] as num)} / ${num1(prs['longestRide'] as num)} km'),
            ),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Total GPS distance'),
              trailing: Text('${num1(prs['totalKm'] as num)} km', style: TextStyle(color: ice)),
            ),
          ],
        ]);
      },
    );
  }
}
