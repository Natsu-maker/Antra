import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const restSeconds = 90;
const minRest = 30;
const dailyXpCap = 300;
const defaultMissions = ['Drink enough water', 'Sleep 7+ hours', 'Skincare', 'Stretch 10 minutes'];
const setTags = ['normal', 'warmup', 'failure', 'drop'];

typedef Json = Map<String, dynamic>;

const library = <String, List<String>>{
  'Chest': ['Bench Press', 'Incline Bench Press', 'Dumbbell Press', 'Incline Dumbbell Press', 'Chest Fly', 'Cable Crossover', 'Push Up', 'Chest Dip', 'Machine Chest Press'],
  'Back': ['Deadlift', 'Pull Up', 'Chin Up', 'Lat Pulldown', 'Barbell Row', 'Dumbbell Row', 'Seated Cable Row', 'T-Bar Row', 'Face Pull', 'Back Extension'],
  'Legs': ['Squat', 'Front Squat', 'Goblet Squat', 'Leg Press', 'Romanian Deadlift', 'Lunge', 'Bulgarian Split Squat', 'Leg Extension', 'Leg Curl', 'Hip Thrust', 'Calf Raise'],
  'Shoulders': ['Shoulder Press', 'Dumbbell Shoulder Press', 'Arnold Press', 'Lateral Raise', 'Front Raise', 'Rear Delt Fly', 'Upright Row', 'Shrug'],
  'Arms': ['Barbell Curl', 'Dumbbell Curl', 'Hammer Curl', 'Preacher Curl', 'Cable Curl', 'Triceps Pushdown', 'Skull Crusher', 'Overhead Triceps Extension', 'Close Grip Bench Press', 'Wrist Curl'],
  'Core': ['Crunch', 'Sit Up', 'Leg Raise', 'Hanging Knee Raise', 'Russian Twist', 'Cable Crunch', 'Ab Wheel Rollout'],
  'Cardio': ['Running', 'Walking', 'Cycling', 'Skipping Rope', 'Swimming', 'Elliptical', 'Rowing Machine'],
};

Json ex(String name, [int sets = 3, int reps = 10, double kg = 10]) =>
    {'n': name, 'sets': sets, 'reps': reps, 'kg': kg};

final splits = <String, List<Json>>{
  'Push / Pull / Legs': [
    {'name': 'Push Day', 'ex': [ex('Bench Press', 3, 8, 20), ex('Shoulder Press'), ex('Incline Dumbbell Press'), ex('Lateral Raise', 3, 12, 5), ex('Triceps Pushdown', 3, 12)]},
    {'name': 'Pull Day', 'ex': [ex('Lat Pulldown', 3, 10, 25), ex('Barbell Row', 3, 8, 20), ex('Face Pull', 3, 12), ex('Barbell Curl'), ex('Hammer Curl', 3, 12, 7.5)]},
    {'name': 'Leg Day', 'ex': [ex('Squat', 3, 8, 20), ex('Romanian Deadlift', 3, 10, 20), ex('Leg Press', 3, 10, 40), ex('Leg Curl', 3, 12, 15), ex('Calf Raise', 4, 15, 20)]},
  ],
  'Upper / Lower': [
    {'name': 'Upper Day', 'ex': [ex('Bench Press', 3, 8, 20), ex('Barbell Row', 3, 8, 20), ex('Shoulder Press'), ex('Lat Pulldown', 3, 10, 25), ex('Dumbbell Curl', 3, 12, 7.5), ex('Triceps Pushdown', 3, 12)]},
    {'name': 'Lower Day', 'ex': [ex('Squat', 3, 8, 20), ex('Romanian Deadlift', 3, 10, 20), ex('Lunge'), ex('Calf Raise', 4, 15, 20), ex('Leg Raise', 3, 12, 0)]},
  ],
  'Full Body': [
    {'name': 'Full Body', 'ex': [ex('Squat', 3, 8, 20), ex('Bench Press', 3, 8, 20), ex('Lat Pulldown', 3, 10, 25), ex('Shoulder Press'), ex('Crunch', 3, 15, 0)]},
  ],
};

String today() => DateTime.now().toIso8601String().substring(0, 10);

String dayKey(DateTime d) => d.toIso8601String().substring(0, 10);

String num1(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

double epley1rm(double kg, int reps) {
  if (kg <= 0 || reps <= 0) return 0;
  if (reps == 1) return kg;
  return kg * (1 + reps / 30.0);
}

String tagLabel(String? tag) => switch (tag) {
      'warmup' => 'W',
      'failure' => 'F',
      'drop' => 'D',
      _ => '',
    };

class Store extends ChangeNotifier {
  Store(this.prefs) {
    for (final key in ['data', 'autoBackup']) {
      final raw = prefs.getString(key);
      if (raw == null) continue;
      try {
        final loaded = jsonDecode(raw) as Json;
        if (!_valid(loaded)) continue;
        data = loaded;
        break;
      } catch (_) {}
    }
    data['workouts'] ??= _copy(splits['Push / Pull / Legs']!);
    _rebuildGroupIndex();
  }

  static final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static bool _isValidDate(Object? v) => v is String && _dateRe.hasMatch(v) && DateTime.tryParse(v) != null;

  static bool _valid(Json d) {
    try {
      final p = d['profile'] as Map?;
      if (p != null) {
        for (final key in ['age', 'height', 'weight']) {
          p[key] as num;
        }
        p['goal'] as String;
      }
      for (final w in (d['workouts'] as List?) ?? []) {
        (w as Map)['name'] as String;
        for (final e in w['ex'] as List) {
          (e as Map)['n'] as String;
          e['sets'] as num;
          e['reps'] as num;
          e['kg'] as num;
        }
      }
      for (final h in (d['history'] as List?) ?? []) {
        final map = h as Map;
        if (!_isValidDate(map['date'])) return false;
        for (final e in map['log'] as List) {
          (e as Map)['n'] as String;
          e['reps'] as num;
          e['kg'] as num;
        }
        final route = map['route'];
        if (route != null) {
          for (final pt in route as List) {
            final coords = pt as List;
            if (coords.length < 2) return false;
            coords[0] as num;
            coords[1] as num;
          }
        }
      }
      for (final c in (d['custom'] as List?) ?? []) {
        (c as Map)['n'] as String;
        c['group'] as String;
      }
      for (final m in ((d['missions'] as Map?) ?? {}).entries) {
        if (!_isValidDate(m.key)) return false;
        m.value as List;
      }
      for (final r in (d['restDays'] as List?) ?? []) {
        if (!_isValidDate(r)) return false;
      }
      for (final b in (d['bodyLogs'] as List?) ?? []) {
        final bm = b as Map;
        if (!_isValidDate(bm['date'])) return false;
        bm['weight'] as num?;
      }
      for (final ch in (d['challenges'] as List?) ?? []) {
        ch as String;
      }
      for (final cm in (d['customMissions'] as List?) ?? []) {
        cm as String;
      }
      d['xp'] as num?;
      d['xpToday'] as num?;
      d['rest'] as num?;
      d['accent'] as String?;
      d['session'] as Map<String, dynamic>?;
      return true;
    } catch (_) {
      return false;
    }
  }

  final SharedPreferences prefs;
  Json data = {};
  final Map<String, String> _groupIndex = {};

  void _rebuildGroupIndex() {
    _groupIndex.clear();
    for (final entry in library.entries) {
      for (final n in entry.value) {
        _groupIndex[n] = entry.key;
      }
    }
    for (final c in custom) {
      _groupIndex[c['n'] as String] = c['group'] as String;
    }
  }

  String groupOf(String name) => _groupIndex[name] ?? 'Other';

  String export() => jsonEncode({'app': 'antra', 'version': 2, 'data': data});

  String exportCsv() {
    String q(Object? v) {
      final s = '${v ?? ''}';
      return (s.contains(',') || s.contains('"') || s.contains('\n'))
          ? '"${s.replaceAll('"', '""')}"'
          : s;
    }

    final buf = StringBuffer('date,session,exercise,group,reps_or_min,kg_or_km,tag,duration_sec,note\n');
    for (final h in history) {
      final date = h['date'];
      final name = h['name'];
      final secs = h['secs'] ?? '';
      final note = h['note'] ?? '';
      for (final raw in h['log'] as List) {
        final e = raw as Map;
        final n = e['n'] as String;
        buf.writeln([date, name, n, groupOf(n), e['reps'], e['kg'], e['tag'] ?? 'normal', secs, note].map(q).join(','));
      }
    }
    return buf.toString();
  }

  String exportGpx(Json session) {
    final route = (session['route'] as List?) ?? [];
    final name = _xmlEsc('${session['name'] ?? 'Antra activity'}');
    final date = '${session['date'] ?? today()}';
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<gpx version="1.1" creator="Antra" xmlns="http://www.topografix.com/GPX/1/1">')
      ..writeln('  <metadata><name>$name</name><time>${date}T00:00:00Z</time></metadata>')
      ..writeln('  <trk><name>$name</name><trkseg>');
    for (final pt in route) {
      final list = pt as List;
      final lat = (list[0] as num).toDouble();
      final lon = (list[1] as num).toDouble();
      buf.writeln('    <trkpt lat="${lat.toStringAsFixed(6)}" lon="${lon.toStringAsFixed(6)}"/>');
    }
    buf
      ..writeln('  </trkseg></trk>')
      ..writeln('</gpx>');
    return buf.toString();
  }

  static String _xmlEsc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  bool restore(String text) {
    try {
      final file = jsonDecode(text) as Json;
      if (file['app'] != 'antra') return false;
      final incoming = file['data'] as Json;
      if (!_valid(incoming) || incoming['workouts'] == null) return false;
      prefs.setString('autoBackup', jsonEncode(data));
      data = incoming;
      _rebuildGroupIndex();
      save();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool get hasAutoBackup => prefs.getString('autoBackup') != null;

  bool restoreAuto() {
    final raw = prefs.getString('autoBackup');
    return raw != null && restore('{"app":"antra","data":$raw}');
  }

  static List<dynamic> _copy(List<Json> v) => jsonDecode(jsonEncode(v)) as List<dynamic>;

  List<Json> _list(String key) => ((data[key] as List?) ?? []).map((e) => Json.from(e as Map)).toList();

  Json? get profile => data['profile'] as Json?;
  List<Json> get workouts => _list('workouts');
  List<Json> get history => _list('history');
  List<Json> get custom => _list('custom');
  List<Json> get bodyLogs => _list('bodyLogs');
  Json? get session => data['session'] as Json?;
  int get xp => (data['xp'] as num?)?.toInt() ?? 0;
  String get rank => xp >= 2000 ? 'Ascended' : xp >= 500 ? 'Iron' : 'Rookie';
  String get accentKey => (data['accent'] as String?) ?? 'ice';

  void setAccent(String key) {
    data['accent'] = key;
    save();
  }

  List<String> get missionList {
    final saved = data['customMissions'] as List?;
    if (saved == null) return defaultMissions;
    return saved.cast<String>().toList();
  }

  void addMission(String title) {
    final t = title.trim();
    if (t.isEmpty || missionList.any((m) => m.toLowerCase() == t.toLowerCase())) return;
    data['customMissions'] = [...missionList, t];
    save();
  }

  void removeMission(String title) {
    final list = missionList..remove(title);
    data['customMissions'] = list;
    save();
  }

  Set<String> get restDays => ((data['restDays'] as List?) ?? []).cast<String>().toSet();

  bool isRestDay([String? date]) => restDays.contains(date ?? today());

  void toggleRestDay([String? date]) {
    final d = date ?? today();
    final all = restDays;
    if (!all.remove(d)) all.add(d);
    data['restDays'] = all.toList()..sort();
    save();
  }

  void save({bool notify = true}) {
    final run = streak;
    if (run > ((data['bestStreak'] as num?) ?? 0)) data['bestStreak'] = run;
    prefs.setString('data', jsonEncode(data));
    if (notify) notifyListeners();
  }

  void _autoBackup() => prefs.setString('autoBackup', jsonEncode(data));

  void setProfile(Json p) {
    data['profile'] = p;
    save();
  }

  List<String> names(String group) => [
        ...?library[group],
        for (final c in custom)
          if (c['group'] == group) c['n'] as String,
      ];

  bool isCardio(String name) => groupOf(name) == 'Cardio';

  bool addCustom(String name, String group) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _groupIndex.keys.any((n) => n.toLowerCase() == trimmed.toLowerCase())) {
      return false;
    }
    data['custom'] = [...custom, {'n': trimmed, 'group': group}];
    _rebuildGroupIndex();
    save();
    return true;
  }

  void saveWorkout(int? index, Json workout) {
    final all = workouts;
    if (index == null) {
      all.add(workout);
    } else {
      all[index] = workout;
    }
    data['workouts'] = all;
    save();
  }

  void duplicateWorkout(int index) {
    final all = workouts;
    final copy = jsonDecode(jsonEncode(all[index])) as Json;
    copy['name'] = '${copy['name']} (copy)';
    all.insert(index + 1, copy);
    data['workouts'] = all;
    save();
  }

  void reorderWorkouts(int from, int to) {
    final all = workouts;
    if (to > from) to--;
    all.insert(to, all.removeAt(from));
    data['workouts'] = all;
    save();
  }

  void deleteWorkout(int index) {
    data['workouts'] = workouts..removeAt(index);
    save();
  }

  void addSplit(String name) {
    final have = workouts.map((w) => w['name']).toSet();
    data['workouts'] = [
      ...workouts,
      for (final w in _copy(splits[name]!))
        if (!have.contains((w as Map)['name'])) w,
    ];
    save();
  }

  // ---- Active Session ----

  void start(Json workout) {
    data['session'] = {
      'name': workout['name'],
      'date': today(),
      'ex': jsonDecode(jsonEncode(workout['ex'])),
      'log': <dynamic>[],
      'overrides': <String, dynamic>{},
      'startedAt': DateTime.now().millisecondsSinceEpoch,
      'pausedMs': 0,
      'tag': 'normal',
    };
    data['restEnd'] = 0;
    data['lockEnd'] = 0;
    save();
  }

  List<Json> get plan => ((session?['ex'] as List?) ?? []).map((e) => Json.from(e as Map)).toList();
  List<Json> get log => ((session?['log'] as List?) ?? []).map((e) => Json.from(e as Map)).toList();
  int get done => log.length;
  int get total => plan.fold<int>(0, (a, e) => a + (e['sets'] as num).toInt());
  bool get finished => done >= total;

  int get exercise {
    var left = done;
    final p = plan;
    for (var i = 0; i < p.length; i++) {
      final sets = (p[i]['sets'] as num).toInt();
      if (left < sets) return i;
      left -= sets;
    }
    return p.isEmpty ? 0 : p.length - 1;
  }

  int get setNumber => done - plan.take(exercise).fold<int>(0, (a, e) => a + (e['sets'] as num).toInt()) + 1;
  String get current => plan[exercise]['n'] as String;
  String get activeTag => (session?['tag'] as String?) ?? 'normal';

  void setActiveTag(String tag) {
    if (session == null || !setTags.contains(tag)) return;
    session!['tag'] = tag;
    save();
  }

  Map<String, dynamic> get _overrides {
    final s = session;
    if (s == null) return {};
    return (s['overrides'] as Map<String, dynamic>?) ?? {};
  }

  int get reps {
    final ov = _overrides[current] as Map?;
    if (ov != null && ov['reps'] != null) return (ov['reps'] as num).toInt();
    return (plan[exercise]['reps'] as num).toInt();
  }

  double get kg {
    final ov = _overrides[current] as Map?;
    if (ov != null && ov['kg'] != null) return (ov['kg'] as num).toDouble();
    return (plan[exercise]['kg'] as num).toDouble();
  }

  void _setOverride(String field, num value) {
    final s = session;
    if (s == null) return;
    final all = Json.from((s['overrides'] as Map?) ?? {});
    final cur = Json.from((all[current] as Map?) ?? {});
    cur[field] = value;
    all[current] = cur;
    s['overrides'] = all;
    save();
  }

  void addReps(int d) => _setOverride('reps', (reps + d).clamp(1, 600));
  void addKg(double d) => _setOverride('kg', (kg + d).clamp(0.0, 500.0));

  int get rest => (data['rest'] as num?)?.toInt() ?? restSeconds;

  void addRest(int delta) {
    data['lockEnd'] ??= _lockEnd;
    data['rest'] = (rest + delta).clamp(minRest, 300);
    save();
  }

  int get restLeft {
    final end = (data['restEnd'] as num?)?.toInt() ?? 0;
    final ms = end - DateTime.now().millisecondsSinceEpoch;
    return ms <= 0 ? 0 : (ms / 1000).ceil().clamp(0, rest);
  }

  int get _lockEnd =>
      (data['lockEnd'] as num?)?.toInt() ??
      ((data['restEnd'] as num?)?.toInt() ?? 0) - (rest - minRest) * 1000;

  int get lockLeft {
    final ms = _lockEnd - DateTime.now().millisecondsSinceEpoch;
    return ms <= 0 ? 0 : (ms / 1000).ceil().clamp(0, minRest);
  }

  bool completeSet() {
    if (finished || paused || lockLeft > 0) return false;
    final tag = activeTag;
    final entry = <String, dynamic>{
      'n': current,
      'reps': reps,
      'kg': kg,
      if (tag != 'normal') 'tag': tag,
    };
    final record = tag != 'warmup' && _isRecord(entry);
    if (record) data['prs'] = ((data['prs'] as num?) ?? 0) + 1;
    session!['log'] = [...log, entry];
    session!['tag'] = 'normal';
    _award(10);
    final now = DateTime.now().millisecondsSinceEpoch;
    data['restEnd'] = finished ? 0 : now + rest * 1000;
    data['lockEnd'] = finished ? 0 : now + minRest * 1000;
    save();
    return record;
  }

  void skipExercise() {
    if (finished) return;
    final p = plan;
    final i = exercise;
    final completed = setNumber - 1;
    if (completed == 0) {
      p.removeAt(i);
    } else {
      p[i]['sets'] = completed;
    }
    session!['ex'] = p;
    if (finished) {
      data['restEnd'] = 0;
      data['lockEnd'] = 0;
    }
    save();
  }

  void endSession() {
    final s = session;
    if (s == null) return;
    if (log.isNotEmpty) {
      data['history'] = [
        {'name': s['name'], 'date': s['date'], 'log': log, 'secs': duration.inSeconds, 'note': s['note'] ?? ''},
        ...history,
      ];
    }
    data['session'] = null;
    data['restEnd'] = 0;
    data['lockEnd'] = 0;
    _autoBackup();
    save();
  }

  // ---- History Editing ----

  void updateHistory(int index, Json updated) {
    final all = history;
    if (index < 0 || index >= all.length) return;
    if ((updated['log'] as List).isEmpty) {
      all.removeAt(index);
    } else {
      all[index] = updated;
    }
    data['history'] = all;
    _autoBackup();
    save();
  }

  void deleteHistory(int index) {
    final all = history;
    if (index < 0 || index >= all.length) return;
    all.removeAt(index);
    data['history'] = all;
    _autoBackup();
    save();
  }

  void _award(int amount) {
    final earned = data['xpDay'] == today() ? ((data['xpToday'] as num?)?.toInt() ?? 0) : 0;
    final room = dailyXpCap - earned;
    final add = room <= 0 ? 0 : amount.clamp(0, room);
    if (add == 0) return;
    data['xpDay'] = today();
    data['xpToday'] = earned + add;
    data['xp'] = xp + add;
  }

  void addRun(
    String type,
    int minutes,
    double km,
    List<List<double>> route, {
    int? secs,
    double? elevationGain,
    List<double>? splits,
    double? calories,
  }) {
    data['history'] = [
      {
        'name': 'GPS $type',
        'date': today(),
        'log': [
          {'n': type, 'reps': minutes, 'kg': km}
        ],
        if (secs != null) 'secs': secs,
        'route': route,
        if (elevationGain != null && elevationGain > 0) 'elev': (elevationGain * 10).round() / 10,
        if (splits != null && splits.isNotEmpty) 'splits': splits,
        if (calories != null && calories > 0) 'cal': calories.round(),
      },
      ...history,
    ];
    _award(km.floor() * 10 + (km >= 0.5 ? 10 : 0));
    _autoBackup();
    save();
  }

  // ---- Body Logs ----

  void addBodyLog({
    required double weight,
    String? date,
    double? waist,
    double? chest,
    double? arms,
    double? thighs,
    double? bodyFat,
    String? note,
    bool updateProfile = true,
  }) {
    final entry = <String, dynamic>{
      'date': date ?? today(),
      'weight': (weight * 10).round() / 10,
      if (waist != null && waist > 0) 'waist': waist,
      if (chest != null && chest > 0) 'chest': chest,
      if (arms != null && arms > 0) 'arms': arms,
      if (thighs != null && thighs > 0) 'thighs': thighs,
      if (bodyFat != null && bodyFat > 0) 'bodyFat': bodyFat,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    };
    final logs = bodyLogs..insert(0, entry);
    logs.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    data['bodyLogs'] = logs;
    if (updateProfile && profile != null) {
      final p = Json.from(profile!);
      p['weight'] = entry['weight'];
      data['profile'] = p;
    }
    _autoBackup();
    save();
  }

  void deleteBodyLog(int index) {
    final logs = bodyLogs;
    if (index < 0 || index >= logs.length) return;
    logs.removeAt(index);
    data['bodyLogs'] = logs;
    save();
  }

  double? weightOnOrNear(String date) {
    final logs = bodyLogs;
    if (logs.isEmpty) return (profile?['weight'] as num?)?.toDouble();
    final target = DateTime.tryParse(date);
    if (target == null) return (logs.first['weight'] as num?)?.toDouble();
    Json? closest;
    int bestDiff = 999999;
    for (final l in logs) {
      final d = DateTime.tryParse(l['date'] as String);
      if (d == null) continue;
      final diff = d.difference(target).inDays.abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        closest = l;
      }
    }
    return bestDiff <= 14 ? (closest?['weight'] as num?)?.toDouble() : null;
  }

  // ---- Missions & Streaks ----

  List<String> get missionsDone =>
      (((data['missions'] as Map?)?[today()] as List?) ?? []).cast<String>().toList();

  void toggleMission(String name) {
    final all = Json.from((data['missions'] as Map?) ?? {});
    final done = missionsDone;
    if (!done.remove(name)) done.add(name);
    all[today()] = done;
    data['missions'] = all;
    save();
  }

  int get streak {
    final missions = missionList;
    final days = <String>{
      for (final h in history) h['date'] as String,
      for (final r in restDays) r,
      if (missions.isNotEmpty)
        for (final m in ((data['missions'] as Map?) ?? {}).entries)
          if (missions.every((m.value as List).contains)) m.key as String,
    };
    var d = DateTime.now();
    if (!days.contains(dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
    var count = 0;
    while (days.contains(dayKey(d))) {
      count++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return count;
  }

  List<Json> get _recent {
    final now = DateTime.now();
    final from = dayKey(DateTime(now.year, now.month, now.day - 6));
    return history.where((h) => (h['date'] as String).compareTo(from) >= 0).toList();
  }

  List<Json> get _recentSets => [
        for (final h in _recent)
          for (final e in h['log'] as List) Json.from(e as Map),
      ];

  Json week() {
    final sets = _recentSets;
    return {
      'sessions': _recent.length,
      'sets': sets.length,
      'volume': volume(sets),
      'km': (sets.where((e) => isCardio(e['n'] as String)).fold<double>(0, (a, e) => a + (e['kg'] as num)) * 100).round() / 100,
    };
  }

  Map<String, int> muscleSets() {
    final sets = _recentSets;
    final counts = <String, int>{
      for (final g in library.keys)
        if (g != 'Cardio') g: 0,
    };
    for (final e in sets) {
      if (e['tag'] == 'warmup') continue;
      final g = groupOf(e['n'] as String);
      if (counts.containsKey(g)) counts[g] = counts[g]! + 1;
    }
    return counts;
  }

  String? lastTrainedGroup(String group) {
    for (final h in history) {
      for (final raw in h['log'] as List) {
        if (groupOf((raw as Map)['n'] as String) == group) {
          return h['date'] as String;
        }
      }
    }
    return null;
  }

  String? tip(String name) {
    if (isCardio(name)) return null;
    final target = (plan[exercise]['reps'] as num).toInt();
    for (final h in history) {
      final sets = (h['log'] as List)
          .map((e) => Json.from(e as Map))
          .where((e) => e['n'] == name && e['tag'] != 'warmup')
          .toList();
      if (sets.isEmpty) continue;
      final top = sets.fold<double>(0, (a, e) => (e['kg'] as num) > a ? (e['kg'] as num).toDouble() : a);
      if (top > 0 && sets.length >= (plan[exercise]['sets'] as num) && sets.every((e) => (e['reps'] as num) >= target)) {
        return 'You hit every rep last time. Try ${num1(top + 2.5)} kg.';
      }
      return 'Match last time first, then add weight.';
    }
    return null;
  }

  bool get paused => session?['pausedAt'] != null;

  Duration get duration {
    final s = session;
    if (s == null || s['startedAt'] == null) return Duration.zero;
    final end = (s['pausedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch;
    final ms = end - (s['startedAt'] as num).toInt() - ((s['pausedMs'] as num?)?.toInt() ?? 0);
    return Duration(milliseconds: ms < 0 ? 0 : ms);
  }

  void togglePause() {
    final s = session;
    if (s == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (paused) {
      s['pausedMs'] = ((s['pausedMs'] as num?) ?? 0) + now - (s['pausedAt'] as num);
      s['pausedAt'] = null;
    } else {
      s['pausedAt'] = now;
    }
    save();
  }

  void setNote(String note) {
    session?['note'] = note;
    save();
  }

  bool _isRecord(Json entry) {
    final name = entry['n'] as String;
    if (isCardio(name)) return false;
    final key = (entry['kg'] as num) > 0 ? 'kg' : 'reps';
    var best = 0.0;
    for (final e in [
      for (final h in history)
        for (final raw in h['log'] as List) Json.from(raw as Map),
      ...log,
    ]) {
      if (e['tag'] == 'warmup') continue;
      if (e['n'] == name && (e[key] as num) > best) best = (e[key] as num).toDouble();
    }
    return best > 0 && (entry[key] as num) > best;
  }

  static String _plain(String s) {
    var t = s.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (RegExp(r'(ches|shes|xes|sses|oes)$').hasMatch(t)) {
      t = t.substring(0, t.length - 2);
    } else if (t.endsWith('s') && !t.endsWith('ss')) {
      t = t.substring(0, t.length - 1);
    }
    return t;
  }

  List<Json> parseLog(String text) {
    const words = ['one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve'];
    var t = text.toLowerCase();
    for (var i = 0; i < words.length; i++) {
      t = t.replaceAll(RegExp('\\b${words[i]}\\b'), '${i + 1}');
    }
    final all = {
      for (final g in library.keys)
        if (g != 'Cardio')
          for (final n in names(g)) _plain(n): n,
    };
    final out = <Json>[];
    for (var part in t.split(RegExp(r',|;|\n|\band\b'))) {
      var kg = 0.0;
      final weight = RegExp(r'(?:at|@|with)?\s*(\d+(?:\.\d+)?)\s*kgs?\b').firstMatch(part);
      if (weight != null) {
        final parsedKg = double.tryParse(weight.group(1)!);
        if (parsedKg == null) continue;
        kg = parsedKg.clamp(0.0, 500.0);
        part = part.replaceRange(weight.start, weight.end, '');
      }
      final m = RegExp(r'(\d+)\s*(?:sets?\s*(?:of\s*)?|x\s*)(\d+)\s*(?:reps?\s*(?:of\s*)?)?(.*)').firstMatch(part);
      if (m == null) continue;
      final name = all[_plain(m.group(3)!)];
      if (name == null) continue;
      final setsRaw = int.tryParse(m.group(1)!);
      final repsRaw = int.tryParse(m.group(2)!);
      if (setsRaw == null || repsRaw == null) continue;
      final sets = setsRaw.clamp(1, 10);
      final reps = repsRaw.clamp(1, 600);
      for (var i = 0; i < sets; i++) {
        out.add({'n': name, 'reps': reps, 'kg': kg});
      }
    }
    return out;
  }

  void quickLog(List<Json> entries) {
    data['history'] = [
      {'name': 'Quick log', 'date': today(), 'log': entries},
      ...history,
    ];
    _award(entries.length * 5);
    _autoBackup();
    save();
  }

  Future<void> reset() async {
    await prefs.clear();
    data = {'workouts': _copy(splits['Push / Pull / Legs']!)};
    _rebuildGroupIndex();
    notifyListeners();
  }

  double volume(List<Json> entries) => entries.fold<double>(
        0,
        (a, e) => isCardio(e['n'] as String) || e['tag'] == 'warmup'
            ? a
            : a + (e['reps'] as num) * (e['kg'] as num),
      );

  String describe(Json e) {
    final tag = tagLabel(e['tag'] as String?);
    final suffix = tag.isEmpty ? '' : '  [$tag]';
    return isCardio(e['n'] as String)
        ? '${e['reps']} min, ${num1(e['kg'] as num)} km'
        : '${num1(e['kg'] as num)} kg x ${e['reps']}$suffix';
  }

  String? lastTime(String name) {
    for (final h in history) {
      final sets = (h['log'] as List).map((e) => Json.from(e as Map)).where((e) => e['n'] == name).toList();
      if (sets.isNotEmpty) return sets.map(describe).join('  |  ');
    }
    return null;
  }

  Map<String, Json> get records {
    final best = <String, Json>{};
    for (final h in history) {
      for (final raw in h['log'] as List) {
        final e = Json.from(raw as Map);
        if (e['tag'] == 'warmup') continue;
        final name = e['n'] as String;
        final old = best[name];
        final key = isCardio(name) || (e['kg'] as num) > 0 ? 'kg' : 'reps';
        if (old == null || (e[key] as num) > (old[key] as num)) best[name] = e;
      }
    }
    return best;
  }

  Json runRecords() {
    double? fastest1k;
    double? fastest5k;
    double longestRun = 0, longestWalk = 0, longestRide = 0, totalKm = 0;
    for (final h in history) {
      if (h['route'] == null) continue;
      final log = h['log'] as List;
      if (log.isEmpty) continue;
      final e = log.first as Map;
      final type = '${e['n']}';
      final km = (e['kg'] as num).toDouble();
      final secs = (h['secs'] as num?)?.toDouble() ?? (e['reps'] as num).toDouble() * 60;
      totalKm += km;
      if (type == 'Running' && km > longestRun) longestRun = km;
      if (type == 'Walking' && km > longestWalk) longestWalk = km;
      if (type == 'Cycling' && km > longestRide) longestRide = km;
      if (type == 'Running') {
        final splits = (h['splits'] as List?)?.map((s) => (s as num).toDouble()).toList() ?? [];
        for (final sp in splits) {
          if (sp > 0 && (fastest1k == null || sp < fastest1k)) fastest1k = sp;
        }
        if (splits.isEmpty && km >= 1.0 && secs > 0) {
          final pace = secs / km;
          if (fastest1k == null || pace < fastest1k) fastest1k = pace;
        }
        if (km >= 5.0 && secs > 0) {
          final fiveK = secs * (5.0 / km);
          if (fastest5k == null || fiveK < fastest5k) fastest5k = fiveK;
        }
      }
    }
    return {
      'fastest1k': fastest1k,
      'fastest5k': fastest5k,
      'longestRun': (longestRun * 100).round() / 100,
      'longestWalk': (longestWalk * 100).round() / 100,
      'longestRide': (longestRide * 100).round() / 100,
      'totalKm': (totalKm * 100).round() / 100,
    };
  }
}
