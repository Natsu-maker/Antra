import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'theme.dart';
import 'extras.dart';
import 'map_view.dart';
import 'run.dart';

class Guide {
  const Guide(this.muscles, this.steps, this.mistakes);
  final String muscles, steps, mistakes;
}

const guides = <String, Guide>{
  'press': Guide('Chest, front shoulders, triceps', 'Set your shoulder blades back and down. Lower with control to chest level. Press up without bouncing.', 'Elbows flared wide, bouncing off the chest, hips lifting.'),
  'fly': Guide('Chest, front shoulders', 'Keep a soft bend in the elbows. Open until you feel a comfortable stretch. Bring the hands together by squeezing the chest.', 'Going too deep, too much weight, turning it into a press.'),
  'overhead': Guide('Shoulders, triceps', 'Brace your abs and glutes. Press from shoulder height to straight overhead. Lower slowly.', 'Arching the lower back, half reps, pressing far out in front.'),
  'raise': Guide('Shoulders', 'Use a light weight. Lead with the elbows and lift to shoulder height. Lower slowly.', 'Swinging, shrugging, going too heavy.'),
  'reardelt': Guide('Rear shoulders, upper back', 'Pull or open the arms while keeping your chest still. Squeeze the back of your shoulders, then return slowly.', 'Using body swing, shrugging toward the ears.'),
  'shrug': Guide('Upper traps, shoulders', 'Stand tall and lift with control. Pause at the top, then lower fully.', 'Rolling the shoulders, jerking, pulling too high if it pinches.'),
  'vertical': Guide('Lats, biceps', 'Start with arms long. Pull your elbows down toward your ribs. Return all the way with control.', 'Kicking or swinging, half range, pulling behind the neck.'),
  'row': Guide('Upper back, lats, biceps', 'Keep your back flat and chest proud. Pull toward your lower ribs, squeeze, then lower slowly.', 'Rounding the back, yanking with momentum, shrugging.'),
  'hinge': Guide('Glutes, hamstrings, lower back', 'Push your hips back with a flat back. Keep the weight close. Stand up by driving the hips forward.', 'Rounding the back, squatting the movement, leaning back hard at the top.'),
  'squat': Guide('Quads, glutes', 'Feet about shoulder width. Brace, sit down between your hips, knees tracking over toes. Drive up through the whole foot.', 'Knees caving in, heels lifting, losing a neutral back.'),
  'lunge': Guide('Quads, glutes', 'Take a stable step or stance. Lower straight down, then push up through the front foot.', 'Narrow tightrope stance, front heel lifting, rushing.'),
  'extension': Guide('Quads', 'Line your knee up with the machine pivot. Straighten smoothly, pause, lower slowly.', 'Kicking the weight up, lifting off the seat.'),
  'legcurl': Guide('Hamstrings', 'Keep hips down. Curl the pad toward you, pause, return slowly.', 'Hips popping up, dropping the weight.'),
  'calf': Guide('Calves', 'Get a full stretch at the bottom, rise as high as you can, pause.', 'Bouncing, tiny range.'),
  'curl': Guide('Biceps, forearms', 'Keep elbows by your sides. Curl up without moving the upper arm. Lower slowly.', 'Swinging the hips, elbows drifting forward.'),
  'triceps': Guide('Triceps', 'Keep the upper arms still. Straighten the elbows fully, then return with control.', 'Elbows flaring, using body weight to push.'),
  'wrist': Guide('Forearms', 'Rest your forearms on a bench. Move only the wrists, slowly.', 'Too much weight, fast jerky reps.'),
  'crunch': Guide('Abs', 'Curl your ribs toward your hips. Breathe out at the top. Lower slowly.', 'Pulling on the neck, using momentum.'),
  'legraise': Guide('Abs, hip flexors', 'Keep your lower back controlled. Raise the legs or knees, lower slowly.', 'Swinging, lower back arching.'),
  'twist': Guide('Obliques', 'Lean back slightly with a flat back. Rotate from the ribs, not just the arms.', 'Rounding the back, rushing.'),
  'rollout': Guide('Abs, lats', 'Brace hard, roll out only as far as you can keep your back flat, pull back.', 'Hips sagging, going too far too soon.'),
  'cardio': Guide('Heart and lungs', 'Start easy for a few minutes, then settle into a pace you can hold.', 'Starting too fast, skipping the warm up.'),
  'general': Guide('Depends on the movement', 'Start light, move with control through a comfortable range.', 'Adding weight before the form is solid.'),
};

const patterns = <String, List<String>>{
  'press': ['Bench Press', 'Incline Bench Press', 'Dumbbell Press', 'Incline Dumbbell Press', 'Push Up', 'Chest Dip', 'Machine Chest Press'],
  'fly': ['Chest Fly', 'Cable Crossover'],
  'overhead': ['Shoulder Press', 'Dumbbell Shoulder Press', 'Arnold Press'],
  'raise': ['Lateral Raise', 'Front Raise'],
  'reardelt': ['Rear Delt Fly', 'Face Pull'],
  'shrug': ['Shrug', 'Upright Row'],
  'vertical': ['Pull Up', 'Chin Up', 'Lat Pulldown'],
  'row': ['Barbell Row', 'Dumbbell Row', 'Seated Cable Row', 'T-Bar Row'],
  'hinge': ['Deadlift', 'Romanian Deadlift', 'Back Extension', 'Hip Thrust'],
  'squat': ['Squat', 'Front Squat', 'Goblet Squat', 'Leg Press'],
  'lunge': ['Lunge', 'Bulgarian Split Squat'],
  'extension': ['Leg Extension'],
  'legcurl': ['Leg Curl'],
  'calf': ['Calf Raise'],
  'curl': ['Barbell Curl', 'Dumbbell Curl', 'Hammer Curl', 'Preacher Curl', 'Cable Curl'],
  'triceps': ['Triceps Pushdown', 'Skull Crusher', 'Overhead Triceps Extension', 'Close Grip Bench Press'],
  'wrist': ['Wrist Curl'],
  'crunch': ['Crunch', 'Sit Up', 'Cable Crunch'],
  'legraise': ['Leg Raise', 'Hanging Knee Raise'],
  'twist': ['Russian Twist'],
  'rollout': ['Ab Wheel Rollout'],
};

class GuideList extends StatelessWidget {
  const GuideList(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) => appPage('Exercises', [
        for (final g in library.keys) ...[
          heading(g.toUpperCase()),
          for (final n in store.names(g))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(n),
              onTap: () => open(context, ExercisePage(store, n)),
            ),
        ],
      ]);
}

class ExercisePage extends StatefulWidget {
  const ExercisePage(this.store, this.name, {super.key});
  final Store store;
  final String name;
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  String metric = 'weight'; // weight | 1rm | volume | reps

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final name = widget.name;
    final cardio = store.isCardio(name);
    var id = cardio ? 'cardio' : 'general';
    for (final p in patterns.entries) {
      if (p.value.contains(name)) id = p.key;
    }
    final g = guides[id]!;
    final group = store.groupOf(name);
    var others = [...?patterns[id]]..remove(name);
    if (others.isEmpty && library.containsKey(group)) {
      others = (store.names(group)..remove(name)).take(4).toList();
    }
    final sessions = <(String, List<Json>)>[];
    for (final h in store.history) {
      final sets = (h['log'] as List).map((e) => Json.from(e as Map)).where((e) => e['n'] == name).toList();
      if (sets.isNotEmpty) sessions.add((h['date'] as String, sets));
    }

    final isBodyweight = !cardio &&
        sessions.isNotEmpty &&
        sessions.every((s) => s.$2.every((e) => (e['kg'] as num) == 0));

    final mode = isBodyweight ? 'reps' : metric;
    final points = <double>[
      for (final s in sessions.reversed)
        () {
          final workSets = s.$2.where((e) => e['tag'] != 'warmup').toList();
          final use = workSets.isEmpty ? s.$2 : workSets;
          if (cardio) return use.fold<double>(0, (a, e) => max(a, (e['kg'] as num).toDouble()));
          if (mode == 'reps') return use.fold<double>(0, (a, e) => max(a, (e['reps'] as num).toDouble()));
          if (mode == '1rm') {
            return use.fold<double>(
              0,
              (a, e) => max(a, epley1rm((e['kg'] as num).toDouble(), (e['reps'] as num).toInt())),
            );
          }
          if (mode == 'volume') {
            return use.fold<double>(0, (a, e) => a + (e['kg'] as num) * (e['reps'] as num));
          }
          return use.fold<double>(0, (a, e) => max(a, (e['kg'] as num).toDouble()));
        }(),
    ];

    final chartLabel = cardio
        ? 'DISTANCE TREND (KM)'
        : switch (mode) {
            'reps' => 'MAX REPS TREND',
            '1rm' => 'EST. 1RM TREND (EPLEY, KG)',
            'volume' => 'SESSION VOLUME TREND (KG)',
            _ => 'TOP WEIGHT TREND (KG)',
          };

    final best1rm = (!cardio && !isBodyweight)
        ? sessions.fold<double>(
            0,
            (best, s) => s.$2
                .where((e) => e['tag'] != 'warmup')
                .fold<double>(best, (a, e) => max(a, epley1rm((e['kg'] as num).toDouble(), (e['reps'] as num).toInt()))),
          )
        : 0.0;

    return appPage(name, [
      Text(g.muscles, style: TextStyle(color: ice)),
      if (best1rm > 0)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Est. 1RM: ${num1((best1rm * 10).round() / 10)} kg', style: big(24)),
        ),
      heading('HOW TO'),
      Text(g.steps, style: const TextStyle(height: 1.5)),
      heading('COMMON MISTAKES'),
      Text(g.mistakes, style: const TextStyle(height: 1.5)),
      const SizedBox(height: 12),
      const Text('General guidance, not medical advice. Stop if something hurts.', style: TextStyle(color: dim, fontSize: 12)),
      if (others.isNotEmpty) ...[
        heading('ALTERNATIVES'),
        Wrap(spacing: 8, children: [
          for (final o in others)
            ActionChip(label: Text(o), onPressed: () => open(context, ExercisePage(store, o))),
        ]),
      ],
      if (points.length > 1) ...[
        heading(chartLabel),
        if (!cardio && !isBodyweight)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(spacing: 6, children: [
              for (final (k, lbl) in [('weight', 'Weight'), ('1rm', 'Est. 1RM'), ('volume', 'Volume')])
                ChoiceChip(
                  label: Text(lbl, style: const TextStyle(fontSize: 12)),
                  selected: metric == k,
                  onSelected: (_) => setState(() => metric = k),
                ),
            ]),
          ),
        SizedBox(height: 145, child: CustomPaint(painter: LinePainter(points, ice))),
      ],
      heading('YOUR HISTORY'),
      if (sessions.isEmpty) const Text('Not logged yet.', style: TextStyle(color: dim)),
      for (final s in sessions)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(s.$1),
          subtitle: Text(s.$2.map(store.describe).join('  |  '), style: const TextStyle(color: dim)),
        ),
    ]);
  }
}

class LinePainter extends CustomPainter {
  LinePainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(min), high = values.reduce(max);
    final span = high - low < 0.001 ? 1.0 : high - low;
    Offset at(int i) => Offset(
          8 + (size.width - 16) * i / (values.length - 1),
          size.height - 14 - (size.height - 28) * (values[i] - low) / span,
        );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = color,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 3, Paint()..color = Colors.white);
    }
    TextPainter(
      text: TextSpan(text: num1((high * 10).round() / 10), style: const TextStyle(color: dim, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, const Offset(2, 0));
    TextPainter(
      text: TextSpan(text: num1((low * 10).round() / 10), style: const TextStyle(color: dim, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(2, size.height - 12));
  }

  @override
  bool shouldRepaint(LinePainter old) =>
      old.color != color ||
      old.values.length != values.length ||
      (values.isNotEmpty && old.values.isNotEmpty && old.values.last != values.last);
}

DateTime parseDate(Object? date) => DateTime.tryParse(date as String) ?? DateTime.now();

DateTime monday([int weeksAgo = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - (n.weekday - 1) - 7 * weeksAgo);
}

List<Json> between(Store s, DateTime from, DateTime to) => s.history.where((h) {
      final d = parseDate(h['date']);
      return !d.isBefore(from) && d.isBefore(to);
    }).toList();

List<Json> setsOf(List<Json> sessions) => [
      for (final h in sessions)
        for (final e in h['log'] as List) Json.from(e as Map),
    ];

double kmOf(Store s, List<Json> sets) =>
    sets.where((e) => s.isCardio(e['n'] as String)).fold<double>(0, (a, e) => a + (e['kg'] as num));

class Bars extends StatelessWidget {
  const Bars(this.values, this.labels, {super.key});
  final List<int> values;
  final List<String> labels;
  @override
  Widget build(BuildContext context) {
    final top = values.fold<int>(1, max);
    return SizedBox(
      height: 130,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${values[i]}', style: const TextStyle(fontSize: 11, color: dim)),
              Container(
                height: 80 * values[i] / top + 2,
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                color: i == values.length - 1 ? ice : line,
              ),
              Text(labels[i], style: const TextStyle(fontSize: 10, color: dim)),
            ]),
          ),
      ]),
    );
  }
}

class HeatPainter extends CustomPainter {
  HeatPainter(this.counts, this.restDays, this.color, this.selectedDay);
  final Map<String, int> counts;
  final Set<String> restDays;
  final Color color;
  final String? selectedDay;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 18;
    final start = monday(17);
    final now = DateTime.now();
    for (var w = 0; w < 18; w++) {
      for (var d = 0; d < 7; d++) {
        final day = DateTime(start.year, start.month, start.day + w * 7 + d);
        if (day.isAfter(now)) continue;
        final key = dayKey(day);
        final n = counts[key] ?? 0;
        final isRest = restDays.contains(key);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * cell + 1.5, d * cell + 1.5, cell - 3, cell - 3),
          const Radius.circular(3),
        );
        final fill = n > 0
            ? color.withValues(alpha: (0.35 + n / 25).clamp(0.0, 1.0))
            : isRest
                ? dim.withValues(alpha: 0.4)
                : line;
        canvas.drawRRect(rect, Paint()..color = fill);
        if (selectedDay == key) {
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = Colors.white,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(HeatPainter old) {
    if (old.color != color ||
        old.selectedDay != selectedDay ||
        old.restDays.length != restDays.length ||
        old.counts.length != counts.length) {
      return true;
    }
    for (final e in counts.entries) {
      if (old.counts[e.key] != e.value) return true;
    }
    return false;
  }
}

class BodyPainter extends CustomPainter {
  BodyPainter(this.sets, this.color, this.selectedGroup);
  final Map<String, int> sets;
  final Color color;
  final String? selectedGroup;

  static String? hitTestGroup(Offset local, Size size) {
    final k = size.height / 200;
    for (final (front, cx) in [(true, size.width * 0.27), (false, size.width * 0.73)]) {
      final zones = <(double, double, double, double, String)>[
        (-38, 30, 18, 20, 'Shoulders'),
        (20, 30, 18, 20, 'Shoulders'),
        (-18, 30, 36, 30, front ? 'Chest' : 'Back'),
        (-16, 62, 32, 34, front ? 'Core' : 'Back'),
        (-40, 52, 13, 50, 'Arms'),
        (27, 52, 13, 50, 'Arms'),
        (-18, 100, 17, 96, 'Legs'),
        (1, 100, 17, 96, 'Legs'),
      ];
      for (final (x, y, w, h, g) in zones) {
        final rect = Rect.fromLTWH(cx + x * k, y * k, w * k, h * k);
        if (rect.contains(local)) return g;
      }
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final top = sets.values.fold<int>(1, max);
    final k = size.height / 200;
    void draw(double cx, double x, double y, double w, double h, String? group) {
      final n = group == null ? 0 : sets[group] ?? 0;
      final fill = n == 0 ? line : color.withValues(alpha: 0.3 + 0.7 * n / top);
      final rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + x * k, y * k, w * k, h * k),
        Radius.circular(8 * k),
      );
      canvas.drawRRect(rr, Paint()..color = fill);
      if (group != null && group == selectedGroup) {
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = Colors.white,
        );
      }
    }

    for (final front in [true, false]) {
      final c = size.width * (front ? 0.27 : 0.73);
      draw(c, -11, 2, 22, 24, null);
      draw(c, -38, 30, 18, 20, 'Shoulders');
      draw(c, 20, 30, 18, 20, 'Shoulders');
      draw(c, -18, 30, 36, 30, front ? 'Chest' : 'Back');
      draw(c, -16, 62, 32, 34, front ? 'Core' : 'Back');
      draw(c, -40, 52, 13, 50, 'Arms');
      draw(c, 27, 52, 13, 50, 'Arms');
      draw(c, -18, 100, 17, 96, 'Legs');
      draw(c, 1, 100, 17, 96, 'Legs');
    }
  }

  @override
  bool shouldRepaint(BodyPainter old) =>
      old.color != color || old.selectedGroup != selectedGroup || old.sets != sets;
}

class StatsPage extends StatefulWidget {
  const StatsPage(this.store, {super.key});
  final Store store;
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  String? selectedDay;
  String? selectedMuscle;

  Widget compare(String label, num now, num before) {
    final diff = now - before;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text('Last week: ${num1((before * 10).round() / 10)}', style: const TextStyle(color: dim)),
      trailing: Text(
        '${num1((now * 10).round() / 10)}  (${diff >= 0 ? '+' : ''}${num1((diff * 10).round() / 10)})',
        style: TextStyle(color: ice),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final history = store.history;
    final counts = <String, int>{};
    final sessionCounts = <String, int>{};
    for (final h in history) {
      final d = h['date'] as String;
      counts[d] = (counts[d] ?? 0) + (h['log'] as List).length;
      sessionCounts[d] = (sessionCounts[d] ?? 0) + 1;
    }
    final restDays = store.restDays;
    final muscles = store.muscleSets();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final thisWeek = between(store, monday(), tomorrow);
    final lastWeek = between(store, monday(1), monday());
    final weeks = [
      for (var i = 7; i >= 0; i--)
        between(store, monday(i), i == 0 ? tomorrow : monday(i - 1)).length,
    ];
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final perMonth = [
      for (final m in months) between(store, m, DateTime(m.year, m.month + 1)).length,
    ];
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final byGroup = <String, int>{};
    for (final h in history) {
      for (final e in h['log'] as List) {
        final g = store.groupOf((e as Map)['n'] as String);
        byGroup[g] = (byGroup[g] ?? 0) + 1;
      }
    }
    final runPrs = store.runRecords();

    return appPage('Stats', [
      heading('CONSISTENCY, 18 WEEKS (TAP A DAY)'),
      LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          final height = width * 7 / 18;
          return GestureDetector(
            onTapDown: (d) {
              final cell = width / 18;
              final w = (d.localPosition.dx / cell).floor().clamp(0, 17);
              final dayIdx = (d.localPosition.dy / cell).floor().clamp(0, 6);
              final start = monday(17);
              final day = DateTime(start.year, start.month, start.day + w * 7 + dayIdx);
              if (day.isAfter(now)) return;
              setState(() => selectedDay = dayKey(day));
            },
            child: SizedBox(
              width: width,
              height: height,
              child: CustomPaint(painter: HeatPainter(counts, restDays, ice, selectedDay)),
            ),
          );
        },
      ),
      if (selectedDay != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            '$selectedDay  •  ${sessionCounts[selectedDay] ?? 0} session(s), ${counts[selectedDay] ?? 0} set(s)${restDays.contains(selectedDay) ? '  •  Rest day' : ''}',
            style: TextStyle(color: ice, fontSize: 12),
          ),
        ),
      heading('MUSCLES, LAST 7 DAYS (TAP TO INSPECT)'),
      LayoutBuilder(
        builder: (context, box) {
          final size = Size(box.maxWidth, 220);
          return GestureDetector(
            onTapDown: (d) {
              final hit = BodyPainter.hitTestGroup(d.localPosition, size);
              if (hit != null) setState(() => selectedMuscle = hit);
            },
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: CustomPaint(painter: BodyPainter(muscles, ice, selectedMuscle)),
            ),
          );
        },
      ),
      if (selectedMuscle != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            '$selectedMuscle  •  ${muscles[selectedMuscle] ?? 0} working sets (7d)  •  Last: ${store.lastTrainedGroup(selectedMuscle!) ?? 'never'}',
            style: TextStyle(color: ice, fontSize: 12),
          ),
        ),
      heading('THIS WEEK VS LAST'),
      compare('Sessions', thisWeek.length, lastWeek.length),
      compare('Sets', setsOf(thisWeek).length, setsOf(lastWeek).length),
      compare('Kg lifted', store.volume(setsOf(thisWeek)), store.volume(setsOf(lastWeek))),
      compare('Cardio km', kmOf(store, setsOf(thisWeek)), kmOf(store, setsOf(lastWeek))),
      if ((runPrs['totalKm'] as num) > 0) ...[
        heading('GPS MILESTONES'),
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Total GPS distance'),
          trailing: Text('${num1(runPrs['totalKm'] as num)} km', style: TextStyle(color: ice)),
        ),
        if (runPrs['fastest1k'] != null)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Fastest 1 km'),
            trailing: Text('${fmtPace(runPrs['fastest1k'] as double)} / km', style: TextStyle(color: ice)),
          ),
      ],
      heading('SESSIONS PER WEEK'),
      Bars(weeks, [for (var i = 7; i >= 0; i--) '${monday(i).day}/${monday(i).month}']),
      heading('SESSIONS PER MONTH'),
      Bars(perMonth, [for (final m in months) monthNames[m.month - 1]]),
      heading('SETS BY GROUP, ALL TIME'),
      if (byGroup.isEmpty) const Text('Nothing logged yet.', style: TextStyle(color: dim)),
      for (final e in byGroup.entries)
        ListTile(contentPadding: EdgeInsets.zero, title: Text(e.key), trailing: Text('${e.value}')),
    ]);
  }
}

const challenges = <String, (String, int)>{
  'w3': ('3 sessions this week', 3),
  'w10k': ('10 cardio km this week', 10),
  'wm': ('All daily missions on 4 days this week', 4),
  'm12': ('12 sessions this month', 12),
};

class Goals extends StatefulWidget {
  const Goals(this.store, {super.key});
  final Store store;
  @override
  State<Goals> createState() => _GoalsState();
}

class _GoalsState extends State<Goals> {
  Store get s => widget.store;

  num progress(String id) {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    final week = between(s, monday(), end);
    if (id == 'w3') return week.length;
    if (id == 'w10k') return (kmOf(s, setsOf(week)) * 10).floor() / 10;
    if (id == 'm12') return between(s, DateTime(now.year, now.month), end).length;
    final missions = s.missionList;
    if (missions.isEmpty) return 0;
    final all = (s.data['missions'] as Map?) ?? {};
    return all.entries
        .where((m) => !parseDate(m.key).isBefore(monday()) && missions.every((m.value as List).contains))
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final history = s.history;
    final sets = setsOf(history);
    final runs = history.where((h) => h['route'] != null).toList();
    final longest = setsOf(runs).fold<double>(0, (a, e) => max(a, (e['kg'] as num).toDouble()));
    final kinds = sets.map((e) => e['n']).toSet().length;
    final lifted = s.volume(sets);
    final bestStreak = max(s.streak, ((s.data['bestStreak'] as num?)?.toInt() ?? 0));
    final badges = <(String, bool)>[
      ('First session', history.isNotEmpty),
      ('10 sessions', history.length >= 10),
      ('50 sessions', history.length >= 50),
      ('3 day streak', bestStreak >= 3),
      ('7 day streak', bestStreak >= 7),
      ('30 day streak', bestStreak >= 30),
      ('First GPS activity', runs.isNotEmpty),
      ('5 km in one go', longest >= 5),
      ('10 km in one go', longest >= 10),
      ('Tried 5 exercises', kinds >= 5),
      ('Tried 15 exercises', kinds >= 15),
      ('10,000 kg lifted', lifted >= 10000),
      ('First personal record', s.data['prs'] != null),
    ];
    final joined = ((s.data['challenges'] as List?) ?? []).cast<String>().toList();
    return appPage('Goals', [
      heading('CHALLENGES (OPTIONAL)'),
      for (final c in challenges.entries) ...[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.value.$1),
          subtitle: joined.contains(c.key)
              ? Text(
                  '${progress(c.key)} / ${c.value.$2}${progress(c.key) >= c.value.$2 ? '  done' : ''}',
                  style: TextStyle(color: ice),
                )
              : null,
          value: joined.contains(c.key),
          onChanged: (on) => setState(() {
            if (on) {
              joined.add(c.key);
            } else {
              joined.remove(c.key);
            }
            s.data['challenges'] = joined;
            s.save();
          }),
        ),
        if (joined.contains(c.key))
          LinearProgressIndicator(
            value: (progress(c.key) / c.value.$2).clamp(0.0, 1.0).toDouble(),
            backgroundColor: line,
            color: ice,
          ),
      ],
      heading('ACHIEVEMENTS  ${badges.where((b) => b.$2).length}/${badges.length}'),
      for (final b in badges)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(b.$2 ? Icons.emoji_events : Icons.lock_outline, color: b.$2 ? ice : dim),
          title: Text(b.$1, style: TextStyle(color: b.$2 ? Colors.white : dim)),
        ),
    ]);
  }
}

class Recap extends StatefulWidget {
  const Recap(this.store, {super.key});
  final Store store;
  @override
  State<Recap> createState() => _RecapState();
}

class _RecapState extends State<Recap> {
  final card = GlobalKey();
  int weeksAgo = 0;

  Future<void> captureAndExport(BuildContext context, {required bool share}) async {
    try {
      final boundary = card.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final raw = bytes!.buffer.asUint8List();
      final name = 'antra-week-${dayKey(monday(weeksAgo))}.png';
      if (share) {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/$name');
        await f.writeAsBytes(raw);
        await SharePlus.instance.share(
          ShareParams(files: [XFile(f.path, mimeType: 'image/png')], text: 'My week on Antra'),
        );
      } else {
        final saved = await FilePicker.saveFile(fileName: name, bytes: raw);
        if (saved != null && context.mounted) toast(context, 'Image saved');
      }
    } catch (e) {
      if (context.mounted) toast(context, 'Could not export: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = monday(weeksAgo);
    final end = DateTime(start.year, start.month, start.day + 7);
    final sessions = between(widget.store, start, end);
    final sets = setsOf(sessions);
    final vol = widget.store.volume(sets);
    final km = (kmOf(widget.store, sets) * 100).round() / 100;
    final rangeLabel = '${dayKey(start).substring(5)} → ${dayKey(DateTime(end.year, end.month, end.day - 1)).substring(5)}';

    return appPage('Weekly recap', [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(() => weeksAgo++),
        ),
        Text(weeksAgo == 0 ? 'THIS WEEK ($rangeLabel)' : rangeLabel, style: small),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: weeksAgo == 0 ? null : () => setState(() => weeksAgo--),
        ),
      ]),
      const SizedBox(height: 12),
      RepaintBoundary(
        key: card,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ANTRA  |  $rangeLabel', style: small),
            const SizedBox(height: 24),
            Text('${sessions.length}', style: big(96)),
            const Text('SESSIONS', style: small),
            const SizedBox(height: 24),
            Text('${sets.length} sets', style: big(30)),
            Text('${num1(vol)} kg lifted', style: big(30)),
            Text('${num1(km)} km cardio', style: big(30)),
            const SizedBox(height: 24),
            Text('${widget.store.streak} day streak  •  ${widget.store.rank}', style: TextStyle(color: ice)),
          ]),
        ),
      ),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () => captureAndExport(context, share: true),
            icon: const Icon(Icons.share, size: 18),
            label: const Text('Share'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => captureAndExport(context, share: false),
            icon: const Icon(Icons.download, size: 18),
            label: const Text('Save PNG'),
          ),
        ),
      ]),
    ]);
  }
}

class QuickLog extends StatefulWidget {
  const QuickLog(this.store, {super.key});
  final Store store;
  @override
  State<QuickLog> createState() => _QuickLogState();
}

class _QuickLogState extends State<QuickLog> {
  final input = TextEditingController();
  List<Json> found = [];

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => appPage('Quick log', [
        const Text('Example: 3 sets of 12 push ups, 3x15 crunches and 2x10 squats at 40 kg', style: TextStyle(color: dim)),
        TextField(
          controller: input,
          minLines: 2,
          maxLines: 5,
          onChanged: (v) => setState(() => found = widget.store.parseLog(v)),
        ),
        heading('CHECK BEFORE SAVING'),
        if (found.isEmpty) const Text('Nothing recognised yet.', style: TextStyle(color: dim)),
        for (final e in found)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${e['n']}'),
            trailing: Text(widget.store.describe(e)),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: found.isEmpty
              ? null
              : () {
                  widget.store.quickLog(found);
                  Navigator.pop(context);
                  toast(context, 'Logged ${found.length} sets');
                },
          child: Text('Save ${found.length} sets'),
        ),
      ]);
}

class PlateCalc extends StatefulWidget {
  const PlateCalc({super.key, this.initialWeight = 60});
  final double initialWeight;
  @override
  State<PlateCalc> createState() => _PlateCalcState();
}

class _PlateCalcState extends State<PlateCalc> {
  double bar = 20;
  late final TextEditingController ctl = TextEditingController(text: num1(widget.initialWeight));
  late double target = widget.initialWeight;

  static const plateSizes = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];
  static final plateColors = <double, Color>{
    25.0: Color(0xFFE05252),
    20.0: Color(0xFF4A90E2),
    15.0: Color(0xFFF5C451),
    10.0: Color(0xFF4CC38A),
    5.0: Color(0xFFEAECEF),
    2.5: Color(0xFF7A7F87),
    1.25: Color(0xFF4B5058),
  };

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  List<double> _computePerSide() {
    var rem = (target - bar) / 2;
    if (rem <= 0) return [];
    final out = <double>[];
    for (final p in plateSizes) {
      while (rem + 1e-6 >= p) {
        out.add(p);
        rem -= p;
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final perSide = _computePerSide();
    final loaded = bar + perSide.fold<double>(0, (a, b) => a + b) * 2;
    final diff = target - loaded;
    return appPage('Plate calculator', [
      TextField(
        controller: ctl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: big(40),
        decoration: const InputDecoration(labelText: 'Target weight (kg)'),
        onChanged: (v) => setState(() => target = double.tryParse(v) ?? 0),
      ),
      const SizedBox(height: 16),
      const Text('BAR WEIGHT', style: small),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final b in [20.0, 15.0, 10.0, 0.0])
          ChoiceChip(
            label: Text(b == 0 ? 'None' : '${num1(b)} kg'),
            selected: bar == b,
            onSelected: (_) => setState(() => bar = b),
          ),
      ]),
      heading('PLATES PER SIDE'),
      if (perSide.isEmpty)
        Text(target <= bar ? 'Bar alone (${num1(bar)} kg).' : 'Target too small for available plates.', style: const TextStyle(color: dim))
      else ...[
        Container(
          height: 110,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              Container(width: 22, height: 12, color: dim),
              for (final p in perSide)
                Container(
                  width: p >= 15 ? 24 : 18,
                  height: (42 + p * 2.1).clamp(44.0, 92.0),
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    color: plateColors[p] ?? dim,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.center,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      num1(p),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p == 5 || p == 15 ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          perSide.map((p) => '${num1(p)} kg').join('  +  '),
          style: TextStyle(color: ice, fontSize: 16),
        ),
        const SizedBox(height: 6),
        Text(
          'Total loaded: ${num1(loaded)} kg${diff.abs() > 0.05 ? '  (${diff > 0 ? '-' : '+'}${num1((diff.abs() * 100).round() / 100)} kg from target)' : ''}',
          style: const TextStyle(color: dim, fontSize: 12),
        ),
      ],
    ]);
  }
}

class SessionDetailPage extends StatefulWidget {
  const SessionDetailPage(this.store, this.index, {super.key});
  final Store store;
  final int index;
  @override
  State<SessionDetailPage> createState() => _SessionDetailPageState();
}

class _SessionDetailPageState extends State<SessionDetailPage> {
  late Json session;
  late List<Json> sets;
  late TextEditingController nameCtl;
  late TextEditingController noteCtl;
  late String date;

  @override
  void initState() {
    super.initState();
    session = Json.from(widget.store.history[widget.index]);
    sets = (session['log'] as List).map((e) => Json.from(e as Map)).toList();
    nameCtl = TextEditingController(text: '${session['name']}');
    noteCtl = TextEditingController(text: '${session['note'] ?? ''}');
    date = '${session['date']}';
  }

  @override
  void dispose() {
    nameCtl.dispose();
    noteCtl.dispose();
    super.dispose();
  }

  void saveChanges() {
    final updated = Json.from(session);
    updated['name'] = nameCtl.text.trim().isEmpty ? 'Workout' : nameCtl.text.trim();
    updated['note'] = noteCtl.text.trim();
    updated['date'] = date;
    updated['log'] = sets;
    widget.store.updateHistory(widget.index, updated);
    Navigator.pop(context);
    toast(context, 'Session updated');
  }

  Future<void> pickDate() async {
    final init = DateTime.tryParse(date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => date = dayKey(picked));
  }

  Future<void> editSet(int i) async {
    final s = sets[i];
    final cardio = widget.store.isCardio('${s['n']}');
    final repsCtl = TextEditingController(text: '${s['reps']}');
    final kgCtl = TextEditingController(text: num1(s['kg'] as num));
    var tag = (s['tag'] as String?) ?? 'normal';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('${s['n']}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: repsCtl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: cardio ? 'Minutes' : 'Reps'),
            ),
            TextField(
              controller: kgCtl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: cardio ? 'Distance (km)' : 'Weight (kg)'),
            ),
            if (!cardio) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, children: [
                for (final t in setTags)
                  ChoiceChip(label: Text(t), selected: tag == t, onSelected: (_) => set(() => tag = t)),
              ]),
            ],
          ]),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => sets.removeAt(i));
                Navigator.pop(c, false);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
            ),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Update')),
          ],
        ),
      ),
    );
    if (ok == true) {
      setState(() {
        sets[i] = {
          'n': s['n'],
          'reps': (int.tryParse(repsCtl.text) ?? (s['reps'] as num).toInt()).clamp(1, 600),
          'kg': (double.tryParse(kgCtl.text) ?? (s['kg'] as num).toDouble()).clamp(0.0, 500.0),
          if (!cardio && tag != 'normal') 'tag': tag,
        };
      });
    }
    repsCtl.dispose();
    kgCtl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isGps = session['route'] != null;
    final splits = (session['splits'] as List?)?.map((e) => (e as num).toDouble()).toList() ?? [];
    final activityType = sets.isNotEmpty ? '${sets.first['n']}' : 'Running';

    return appPage(
      'Session',
      [
        TextField(
          controller: nameCtl,
          style: big(30),
          decoration: const InputDecoration(labelText: 'Name', border: InputBorder.none),
        ),
        Row(children: [
          ActionChip(
            avatar: const Icon(Icons.calendar_today, size: 14),
            label: Text(date),
            onPressed: pickDate,
          ),
          const SizedBox(width: 8),
          if (session['secs'] != null)
            Text(fmtDuration(Duration(seconds: (session['secs'] as num).toInt())), style: const TextStyle(color: dim)),
        ]),
        TextField(
          controller: noteCtl,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Note'),
        ),
        if (isGps) ...[
          heading('ROUTE'),
          RouteView(session['route'] as List, activityType: activityType),
          Wrap(spacing: 8, children: [
            if (session['elev'] != null) Chip(label: Text('Elev ${session['elev']} m')),
            if (session['cal'] != null) Chip(label: Text('${session['cal']} kcal')),
          ]),
          Wrap(spacing: 4, children: [
            TextButton.icon(
              onPressed: () => shareOrSaveGpx(context, widget.store, session, share: true),
              icon: const Icon(Icons.share, size: 16),
              label: const Text('Share GPX'),
            ),
            TextButton.icon(
              onPressed: () => shareOrSaveGpx(context, widget.store, session, share: false),
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Save GPX'),
            ),
          ]),
          if (splits.isNotEmpty) ...[
            heading('KM SPLITS'),
            for (var i = 0; i < splits.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('KM ${i + 1}', style: const TextStyle(color: dim)),
                trailing: Text('${fmtPace(splits[i])} / km', style: TextStyle(color: ice)),
              ),
          ],
        ],
        heading('SETS (${sets.length})  •  TAP TO EDIT'),
        for (var i = 0; i < sets.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${sets[i]['n']}'),
            trailing: Text(widget.store.describe(sets[i]), style: TextStyle(color: ice)),
            onTap: () => editSet(i),
          ),
      ],
      actions: [
        HoldToDelete(
          tooltip: 'Hold to delete session',
          onDone: () {
            widget.store.deleteHistory(widget.index);
            Navigator.pop(context);
            toast(context, 'Session deleted');
          },
        ),
        TextButton(onPressed: saveChanges, child: const Text('Save')),
      ],
    );
  }
}
