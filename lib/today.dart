import 'package:flutter/material.dart';
import 'data.dart';
import 'theme.dart';

class TodayHeader extends StatelessWidget {
  const TodayHeader(this.store, {super.key});
  final Store store;

  Future<void> _editMissions(BuildContext context) async {
    final ctl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (c) => ListenableBuilder(
        listenable: store,
        builder: (c, _) => AlertDialog(
          title: const Text('Daily missions'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final m in store.missionList)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(m),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18, color: dim),
                    onPressed: () => store.removeMission(m),
                  ),
                ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: ctl,
                    decoration: const InputDecoration(hintText: 'Add custom mission'),
                    onSubmitted: (v) {
                      store.addMission(v);
                      ctl.clear();
                    },
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.add, color: ice),
                  onPressed: () {
                    store.addMission(ctl.text);
                    ctl.clear();
                  },
                ),
              ]),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Done'))],
        ),
      ),
    );
    ctl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = store.missionsDone;
    final missions = store.missionList;
    final restDay = store.isRestDay();
    final week = store.week();
    final muscles = store.muscleSets();
    final most = muscles.values.fold<int>(1, (a, b) => b > a ? b : a);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('${store.streak} DAY STREAK', style: TextStyle(color: ice, letterSpacing: 2)),
        const Spacer(),
        ChoiceChip(
          label: Text(restDay ? 'Rest day ✓' : 'Rest day', style: const TextStyle(fontSize: 12)),
          selected: restDay,
          onSelected: (_) {
            buzz(store);
            store.toggleRestDay();
          },
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        const Text('DAILY MISSIONS', style: small),
        const Spacer(),
        InkWell(
          onTap: () => _editMissions(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text('EDIT', style: TextStyle(fontSize: 11, color: dim, letterSpacing: 1.5)),
          ),
        ),
      ]),
      const SizedBox(height: 4),
      if (missions.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('No missions yet. Tap EDIT to add one.', style: TextStyle(color: dim, fontSize: 13)),
        ),
      for (final m in missions)
        InkWell(
          onTap: () {
            buzz(store);
            store.toggleMission(m);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(children: [
              Icon(
                done.contains(m) ? Icons.check_circle : Icons.circle_outlined,
                color: done.contains(m) ? ice : dim,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  m,
                  style: TextStyle(
                    color: done.contains(m) ? dim : Colors.white,
                    decoration: done.contains(m) ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('LAST 7 DAYS', style: small),
        subtitle: Text(
          '${week['sessions']} sessions  |  ${week['sets']} sets  |  ${num1(week['km'] as num)} km',
          style: const TextStyle(color: dim),
        ),
        children: [
          Text('${num1(week['volume'] as num)} kg lifted', style: big(28)),
          const SizedBox(height: 12),
          for (final m in muscles.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 84, child: Text(m.key, style: const TextStyle(fontSize: 12))),
                Expanded(
                  child: LinearProgressIndicator(
                    value: m.value / most,
                    minHeight: 6,
                    backgroundColor: line,
                    color: ice.withValues(alpha: m.value == 0 ? 0 : 0.3 + 0.7 * m.value / most),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text('${m.value}', textAlign: TextAlign.right, style: const TextStyle(color: dim, fontSize: 12)),
                ),
              ]),
            ),
          const SizedBox(height: 12),
        ],
      ),
      const SizedBox(height: 16),
      const Text('WORKOUTS', style: small),
    ]);
  }
}
