import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backup.dart';
import 'body.dart';
import 'builder.dart';
import 'data.dart';
import 'extras.dart';
import 'more.dart';
import 'photos.dart';
import 'run.dart';
import 'setup.dart';
import 'theme.dart';
import 'today.dart';

void logError(SharedPreferences prefs, String text) {
  final old = prefs.getStringList('errors') ?? [];
  final all = [...old, '${DateTime.now().toIso8601String()} $text'];
  prefs.setStringList('errors', all.length > 20 ? all.sublist(all.length - 20) : all);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = Store(prefs);
  applyAccent(store.accentKey);
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    logError(prefs, details.exceptionAsString());
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logError(prefs, '$error');
    return true;
  };
  runApp(AntraApp(store));
}

class AntraApp extends StatelessWidget {
  const AntraApp(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          applyAccent(store.accentKey);
          return MaterialApp(
            title: 'Antra',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const Elastic(),
            theme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: Colors.black,
              colorScheme: ColorScheme.dark(primary: ice, onPrimary: Colors.black, surface: Colors.black),
            ),
            home: store.profile == null ? Setup(store) : Home(store),
          );
        },
      );
}

class Home extends StatefulWidget {
  const Home(this.store, {super.key});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  bool deletingData = false;
  Store get s => widget.store;

  void push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Widget row(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
        child: Row(children: [
          Text(label, style: small),
          const Spacer(),
          Text(value, style: big(22)),
        ]),
      );

  Widget title(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 20),
        child: Text(text, style: big(52)),
      );

  Widget trainPage() {
    final workouts = s.workouts;
    return ListView(padding: const EdgeInsets.all(24), children: [
      title('Train'),
      TodayHeader(s),
      if (s.session != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 16, top: 8),
          child: FilledButton(
            onPressed: () => push(WorkoutScreen(s)),
            child: Text('Resume ${s.session!['name']}'),
          ),
        ),
      for (var i = 0; i < workouts.length; i++)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          title: Text('${workouts[i]['name']}', style: big(24)),
          subtitle: Text('${(workouts[i]['ex'] as List).length} exercises', style: const TextStyle(color: dim)),
          onTap: () => push(Editor(s, index: i)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 18, color: dim),
              onSelected: (v) {
                if (v == 'dup') {
                  s.duplicateWorkout(i);
                  toast(context, 'Workout duplicated');
                } else if (v == 'edit') {
                  push(Editor(s, index: i));
                } else if (v == 'reorder') {
                  push(ReorderWorkoutsPage(s));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'dup', child: Text('Duplicate')),
                PopupMenuItem(value: 'reorder', child: Text('Reorder list')),
              ],
            ),
            PlayProgress(
              enabled: s.session == null && (workouts[i]['ex'] as List).isNotEmpty,
              onStart: () {
                s.start(workouts[i]);
                push(WorkoutScreen(s));
              },
            ),
          ]),
        ),
      if (workouts.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text('No workouts yet. Make one or add a split below.', style: TextStyle(color: dim)),
        ),
      const SizedBox(height: 16),
      NewWorkoutMenu(s),
      const SizedBox(height: 8),
      Wrap(spacing: 4, children: [
        TextButton(onPressed: () => push(QuickLog(s)), child: const Text('Quick log')),
        TextButton(onPressed: () => push(GuideList(s)), child: const Text('Exercise guide')),
        TextButton(onPressed: () => push(const PlateCalc()), child: const Text('Plate calc')),
      ]),
    ]);
  }

  Widget historyPage() {
    final history = s.history;
    final records = s.records.entries.toList();
    final extra = records.isEmpty ? 0 : records.length + 1;
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: 1 + (history.isEmpty ? 1 : history.length) + extra,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            title('History'),
            Wrap(spacing: 8, children: [
              ActionChip(label: const Text('Stats'), onPressed: () => push(StatsPage(s))),
              ActionChip(label: const Text('Goals'), onPressed: () => push(Goals(s))),
              ActionChip(label: const Text('Weekly recap'), onPressed: () => push(Recap(s))),
            ]),
            const SizedBox(height: 8),
          ]);
        }
        if (history.isEmpty && i == 1) {
          return const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Nothing here yet. Start a workout or run and save it.', style: TextStyle(color: dim)),
          );
        }
        final sessions = history.isEmpty ? 1 : history.length;
        if (i <= sessions) return sessionTile(i - 1, history[i - 1]);
        final r = i - sessions - 1;
        if (r == 0) {
          return const Padding(padding: EdgeInsets.only(top: 32), child: Text('PERSONAL BESTS', style: small));
        }
        final best = records[r - 1];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(best.key),
          trailing: Text(s.describe(best.value), style: TextStyle(color: ice)),
          onTap: () => push(ExercisePage(s, best.key)),
        );
      },
    );
  }

  Widget sessionTile(int idx, Json h) {
    final sets = (h['log'] as List).map((e) => Json.from(e as Map)).toList();
    final isGps = h['route'] != null;
    final dur = h['secs'] == null ? '' : '  |  ${fmtDuration(Duration(seconds: (h['secs'] as num).toInt()))}';
    final summary = isGps && sets.isNotEmpty
        ? '${h['date']}  |  ${num1(sets.first['kg'] as num)} km$dur'
        : '${h['date']}  |  ${sets.length} sets  |  ${num1(s.volume(sets))} kg$dur';
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        leading: Icon(isGps ? Icons.route : Icons.fitness_center, color: isGps ? ice : dim, size: 20),
        title: Text('${h['name']}', style: big(22)),
        subtitle: Text(
          '$summary${(h['note'] ?? '') == '' ? '' : '\n${h['note']}'}',
          style: const TextStyle(color: dim, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: dim, size: 18),
        onTap: () => push(SessionDetailPage(s, idx)),
      ),
    );
  }

  Future<void> deleteData() async {
    if (deletingData) return;
    deletingData = true;
    try {
      await RunTracker.instance.discard();
      final root = await getApplicationDocumentsDirectory();
      final photos = Directory('${root.path}/photos');
      if (await photos.exists()) await photos.delete(recursive: true);
      await s.reset();
    } finally {
      deletingData = false;
    }
  }

  Widget youPage() {
    final p = s.profile!;
    return ListView(padding: const EdgeInsets.all(24), children: [
      title('You'),
      RankCard(s),
      const SizedBox(height: 16),
      row('STREAK', '${s.streak} days'),
      row('AGE', '${p['age']}'),
      row('GENDER', '${p['gender']}'),
      row('HEIGHT', '${p['height']} cm'),
      row('WEIGHT', '${p['weight']} kg'),
      row('GOAL', '${p['goal']}'),
      const SizedBox(height: 16),
      Wrap(spacing: 4, children: [
        TextButton.icon(
          onPressed: () => push(Setup(s, editing: true)),
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit profile'),
        ),
        TextButton.icon(
          onPressed: () => push(BodyLogPage(s)),
          icon: const Icon(Icons.monitor_weight_outlined, size: 16),
          label: const Text('Body log'),
        ),
        TextButton.icon(
          onPressed: () => push(Photos(s)),
          icon: const Icon(Icons.photo_library_outlined, size: 16),
          label: const Text('Progress photos'),
        ),
      ]),
      const SizedBox(height: 20),
      const Text('ACCENT COLOR', style: small),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 8, children: [
        for (final entry in accentOptions.entries)
          GestureDetector(
            onTap: () {
              s.setAccent(entry.key);
              buzz(s);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: s.accentKey == entry.key ? entry.value : line,
                  width: s.accentKey == entry.key ? 1.8 : 1,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: entry.value, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(accentLabels[entry.key]!, style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ),
      ]),
      const SizedBox(height: 24),
      Row(children: [
        const Text('Haptics'),
        const Spacer(),
        SquashToggle(
          value: s.prefs.getBool('haptics') ?? true,
          onChanged: (v) {
            s.prefs.setBool('haptics', v);
            setState(() {});
          },
        ),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        const Text('Rest timer sound alert'),
        const Spacer(),
        SquashToggle(
          value: s.prefs.getBool('timerSound') ?? true,
          onChanged: (v) {
            s.prefs.setBool('timerSound', v);
            setState(() {});
          },
        ),
      ]),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            final log = (s.prefs.getStringList('errors') ?? []).join('\n');
            Clipboard.setData(ClipboardData(text: log));
            toast(context, log.isEmpty ? 'No errors logged' : 'Error log copied');
          },
          child: const Text('Copy error log'),
        ),
      ),
      BackupSection(s),
      const SizedBox(height: 24),
      Row(children: [
        const Expanded(child: Text('Hold to delete all data and photos', style: TextStyle(color: dim))),
        HoldToDelete(onDone: deleteData),
      ]),
      const SizedBox(height: 20),
      const Center(child: Text('Antra v2.0.0', style: TextStyle(color: dim, fontSize: 11))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget Function()>[trainPage, () => RunPage(s), historyPage, youPage];
    final current = tab.clamp(0, pages.length - 1);
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(key: ValueKey(current), child: pages[current]()),
        ),
      ),
      bottomNavigationBar: GlidingNav(
        index: current,
        onTap: (i) {
          if (!deletingData) setState(() => tab = i);
        },
        items: const [
          (Icons.fitness_center, 'Train'),
          (Icons.directions_run, 'Run'),
          (Icons.timeline, 'History'),
          (Icons.person_outline, 'You'),
        ],
      ),
    );
  }
}

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen(this.store, {super.key});
  final Store store;
  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> with TickerProviderStateMixin {
  late final AnimationController glow =
      AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat(reverse: true);
  late final AnimationController hold =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final Timer timer;
  int _lastRestLeft = 0;

  Store get s => widget.store;

  @override
  void initState() {
    super.initState();
    _lastRestLeft = s.restLeft;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final nowRest = s.restLeft;
      if (_lastRestLeft > 0 && nowRest == 0 && !s.paused && !s.finished) {
        restAlert(s);
      }
      _lastRestLeft = nowRest;
      if (mounted && !s.paused) setState(() {});
    });
    hold.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        buzz(s, heavy: true);
        final before = s.rank;
        final record = s.completeSet();
        _lastRestLeft = s.restLeft;
        if (record) toast(context, 'NEW PR  🏆');
        hold.reset();
        setState(() {});
        if (s.rank != before) levelUp();
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    glow.dispose();
    hold.dispose();
    super.dispose();
  }

  void levelUp() {
    showDialog<void>(
      context: context,
      builder: (c) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: InkWell(
          onTap: () => Navigator.pop(c),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('RANK UP', style: small),
              Text(s.rank, style: big(56)),
              const SizedBox(height: 24),
              const Text('Tap to continue', style: TextStyle(color: dim)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget heart(double size) => AnimatedBuilder(
        animation: glow,
        builder: (context, _) => CustomPaint(
          size: Size(size, size),
          painter: HeartPainter(s.total == 0 ? 0 : s.done / s.total, glow.value * 6.28, ice),
        ),
      );

  Future<void> note() async {
    var text = '${s.session?['note'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Workout note'),
        content: TextFormField(initialValue: text, autofocus: true, maxLines: 4, onChanged: (v) => text = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) s.setNote(text.trim());
  }

  void release() {
    if (hold.status == AnimationStatus.forward) hold.reverse();
  }

  Future<void> confirmAndEnd() async {
    if (!s.finished && s.log.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('End workout early?'),
          content: Text('${s.done} of ${s.total} sets will be saved to History.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('End & save')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    Navigator.pop(context);
    s.endSession();
  }

  Widget stepper(String value, String label, VoidCallback minus, VoidCallback plus) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(onPressed: () => setState(minus), icon: const Icon(Icons.remove, color: dim)),
          Column(children: [Text(value, style: big(56)), Text(label, style: small)]),
          IconButton(onPressed: () => setState(plus), icon: const Icon(Icons.add, color: dim)),
        ],
      );

  Widget holdButton() {
    final locked = s.lockLeft > 0;
    return GestureDetector(
      onTapDown: locked || s.paused ? null : (_) => hold.forward(),
      onTapUp: (_) => release(),
      onTapCancel: release,
      child: AnimatedBuilder(
        animation: hold,
        builder: (context, _) => SizedBox(
          width: 112,
          height: 112,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: hold.value,
                strokeWidth: 3,
                backgroundColor: line,
                color: ice,
              ),
            ),
            Text(
              s.paused ? 'PAUSED' : locked ? '${s.lockLeft}s' : 'HOLD',
              style: TextStyle(letterSpacing: 3, color: locked ? dim : Colors.white),
            ),
          ]),
        ),
      ),
    );
  }

  List<Widget> active() {
    final cardio = s.isCardio(s.current);
    final last = s.lastTime(s.current);
    final tip = s.tip(s.current);
    final planned = s.plan[s.exercise];
    return [
      heart(54),
      const SizedBox(height: 14),
      Text(s.current, textAlign: TextAlign.center, style: big(32)),
      const SizedBox(height: 6),
      Text(
        cardio
            ? 'ROUND ${s.setNumber} OF ${planned['sets']}'
            : 'SET ${s.setNumber} OF ${planned['sets']}',
        style: small,
      ),
      if (!cardio) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, alignment: WrapAlignment.center, children: [
          for (final t in setTags)
            ChoiceChip(
              label: Text(
                t == 'normal' ? 'Normal' : '${t[0].toUpperCase()}${t.substring(1)}',
                style: const TextStyle(fontSize: 11),
              ),
              selected: s.activeTag == t,
              onSelected: (_) => setState(() => s.setActiveTag(t)),
            ),
        ]),
      ],
      if (last != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Last: $last', textAlign: TextAlign.center, style: const TextStyle(color: dim, fontSize: 12)),
        ),
      if (tip != null) Text(tip, textAlign: TextAlign.center, style: TextStyle(color: ice, fontSize: 12)),
      const SizedBox(height: 22),
      stepper('${s.reps}', cardio ? 'MINUTES' : 'REPS', () => s.addReps(-1), () => s.addReps(1)),
      const SizedBox(height: 10),
      stepper(num1(s.kg), cardio ? 'KM' : 'KG', () => s.addKg(cardio ? -0.5 : -2.5), () => s.addKg(cardio ? 0.5 : 2.5)),
      const SizedBox(height: 16),
      Text(s.restLeft > 0 ? 'Rest ${s.restLeft}s' : ' ', style: TextStyle(color: s.restLeft > 0 ? ice : dim)),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        TextButton(onPressed: () => setState(() => s.addRest(-15)), child: const Text('-15s')),
        Text('rest ${s.rest}s', style: const TextStyle(color: dim, fontSize: 12)),
        TextButton(onPressed: () => setState(() => s.addRest(15)), child: const Text('+15s')),
      ]),
      holdButton(),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        TextButton(onPressed: () => setState(s.skipExercise), child: const Text('Skip exercise')),
        TextButton(onPressed: confirmAndEnd, child: const Text('End workout')),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (s.session == null) return const Scaffold();
    return Scaffold(
      body: AnimatedBuilder(
        animation: glow,
        builder: (context, child) => Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.5),
              radius: 0.9 + glow.value * 0.3,
              colors: [ice.withValues(alpha: 0.14), Colors.black],
            ),
          ),
          child: child,
        ),
        child: SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
              const Spacer(),
              Text(fmtDuration(s.duration), style: big(20)),
              const Spacer(),
              if (!s.finished && !s.isCardio(s.current))
                IconButton(
                  tooltip: 'Plate calculator',
                  icon: const Icon(Icons.calculate_outlined, size: 20),
                  onPressed: () => open(context, PlateCalc(initialWeight: s.kg > 0 ? s.kg : 60)),
                ),
              IconButton(
                icon: Icon(s.paused ? Icons.play_arrow : Icons.pause),
                onPressed: () => setState(() {
                  release();
                  s.togglePause();
                }),
              ),
              IconButton(icon: const Icon(Icons.edit_note), onPressed: note),
              if (!s.finished)
                IconButton(
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => open(context, ExercisePage(s, s.current)),
                ),
            ]),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: s.finished
                        ? [
                            heart(120),
                            const SizedBox(height: 24),
                            Text('Done.', style: big(52)),
                            const SizedBox(height: 8),
                            Text('${s.done} sets  |  ${num1(s.volume(s.log))} kg moved', style: const TextStyle(color: dim)),
                            const SizedBox(height: 32),
                            FilledButton(onPressed: confirmAndEnd, child: const Text('Save workout')),
                          ]
                        : active(),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
