import 'package:antra/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Store> fresh() async {
  SharedPreferences.setMockInitialValues({});
  return Store(await SharedPreferences.getInstance());
}

void main() {
  test('a set gives XP and the rest lock blocks spamming', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    s.completeSet();
    s.completeSet();
    expect(s.done, 1);
    expect(s.xp, 10);
  });

  test('changing rest never shortens or breaks the active lock', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    s.completeSet();
    s.addRest(15);
    s.addRest(15);
    final reloaded = Store(s.prefs);
    reloaded.completeSet();
    expect(reloaded.done, 1);
    expect(reloaded.xp, 10);
  });

  test('changing rest preserves lock in older saved sessions', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    s.completeSet();
    s.data.remove('lockEnd');
    s.addRest(30);
    s.completeSet();
    expect(s.done, 1);
  });

  test('daily XP is capped', () async {
    final s = await fresh();
    s.data['xpDay'] = today();
    s.data['xpToday'] = dailyXpCap;
    s.start(s.workouts.first);
    s.completeSet();
    expect(s.xp, 0);
  });

  test('workout planned reps and kg are respected per session', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    expect(s.reps, 8);
    expect(s.kg, 20);
    s.addKg(5);
    expect(s.kg, 25);
    s.endSession();
    // Next session respects workout plan again
    s.start(s.workouts.first);
    expect(s.kg, 20);
  });

  test('warmup sets do not count toward volume or PRs', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    s.setActiveTag('warmup');
    final pr = s.completeSet();
    expect(pr, false);
    expect(s.volume(s.log), 0);
    s.endSession();
    expect(s.records.containsKey('Bench Press'), false);
  });

  test('a finished session is saved, editable, and deletable', () async {
    final s = await fresh();
    s.start(s.workouts.first);
    s.completeSet();
    s.endSession();
    final again = Store(s.prefs);
    expect(again.history.length, 1);
    expect(again.records.containsKey('Bench Press'), true);
    expect(again.hasAutoBackup, true);

    final updated = Json.from(again.history.first);
    updated['name'] = 'Renamed Day';
    again.updateHistory(0, updated);
    expect(again.history.first['name'], 'Renamed Day');

    again.deleteHistory(0);
    expect(again.history, isEmpty);
  });

  test('backup restores valid data and rejects bad dates or junk', () async {
    final s = await fresh();
    s.setProfile({'age': 19, 'gender': 'Male', 'height': 170, 'weight': 65, 'goal': 'Stay fit'});
    final file = s.export();
    final other = await fresh();
    expect(other.restore('hello'), false);
    expect(other.restore('{"app":"antra","data":{"workouts":5}}'), false);
    expect(
      other.restore('{"app":"antra","data":{"workouts":[],"history":[{"name":"Bad","date":"not-a-date","log":[]}]}}'),
      false,
    );
    expect(other.restore(file), true);
    expect(other.profile!['age'], 19);
  });

  test('custom missions, rest day, and runs build a streak and export', () async {
    final s = await fresh();
    expect(s.streak, 0);
    s.addMission('Read 20 pages');
    expect(s.missionList.contains('Read 20 pages'), true);
    for (final m in s.missionList) {
      s.toggleMission(m);
    }
    expect(s.streak, 1);

    s.toggleRestDay();
    expect(s.isRestDay(), true);

    s.addRun(
      'Running',
      12,
      2.4,
      [
        [0.0, 0.0],
        [0.01, 0.0],
      ],
      secs: 720,
      splits: [300, 305],
      calories: 150,
    );
    expect(s.history.length, 1);
    expect(s.week()['km'], 2.4);
    expect(s.runRecords()['fastest1k'], 300);
    expect(s.exportCsv().contains('Running'), true);
    expect(s.exportGpx(s.history.first).contains('<trkpt'), true);
  });

  test('typed log handles crunches, huge numbers, and pause blocks sets', () async {
    final s = await fresh();
    final found = s.parseLog('three sets of twelve push-ups, 2x15 crunches and 2x10 squats at 40 kg');
    expect(found.length, 7);
    expect(found.first['n'], 'Push Up');
    expect(found[3]['n'], 'Crunch');
    expect(found.last['kg'], 40);

    // Huge number should not crash
    expect(() => s.parseLog('999999999999999999999x10 squats'), returnsNormally);

    s.quickLog(found);
    expect(s.xp, 35);

    s.start(s.workouts.first);
    s.togglePause();
    s.completeSet();
    expect(s.done, 0);
  });

  test('body logs update profile weight and lookup closest weight', () async {
    final s = await fresh();
    s.setProfile({'age': 21, 'gender': 'Male', 'height': 175, 'weight': 70, 'goal': 'Build muscle'});
    s.addBodyLog(weight: 71.5, waist: 80);
    expect(s.profile!['weight'], 71.5);
    expect(s.weightOnOrNear(today()), 71.5);
    s.deleteBodyLog(0);
    expect(s.bodyLogs, isEmpty);
  });

  test('epley 1rm and duplicate/reorder workouts work', () async {
    expect(epley1rm(100, 1), 100);
    expect(epley1rm(100, 10).round(), 133);
    final s = await fresh();
    final count = s.workouts.length;
    s.duplicateWorkout(0);
    expect(s.workouts.length, count + 1);
    expect(s.workouts[1]['name'], 'Push Day (copy)');
    s.reorderWorkouts(0, 2);
    expect(s.workouts[0]['name'], 'Push Day (copy)');
  });
}
