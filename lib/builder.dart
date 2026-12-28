import 'package:flutter/material.dart';
import 'data.dart';
import 'theme.dart';
import 'extras.dart';

class Editor extends StatefulWidget {
  const Editor(this.store, {super.key, this.index});
  final Store store;
  final int? index;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final TextEditingController name;
  late final List<Json> items;

  @override
  void initState() {
    super.initState();
    final w = widget.index == null ? null : widget.store.workouts[widget.index!];
    name = TextEditingController(text: w == null ? '' : '${w['name']}');
    items = w == null ? [] : (w['ex'] as List).map((e) => Json.from(e as Map)).toList();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final picked = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => Picker(widget.store)),
    );
    if (picked == null || !mounted) return;
    final cardio = widget.store.isCardio(picked);
    setState(() => items.add(cardio ? ex(picked, 1, 20, 2) : ex(picked)));
  }

  void save() {
    final title = name.text.trim();
    widget.store.saveWorkout(widget.index, {'name': title.isEmpty ? 'My workout' : title, 'ex': items});
    Navigator.pop(context);
  }

  Widget counter(Json item, String key, String label, num step, num min, num max) {
    final value = item[key] as num;
    void change(num d) => setState(() => item[key] = (value + d).clamp(min, max));
    return Expanded(
      child: Column(children: [
        Text(label, style: small),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            InkWell(
              onTap: () => change(-step),
              child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.remove, size: 16, color: dim)),
            ),
            Text(num1(value)),
            InkWell(
              onTap: () => change(step),
              child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.add, size: 16, color: dim)),
            ),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          actions: [
            if (widget.index != null)
              IconButton(
                tooltip: 'Duplicate workout',
                icon: const Icon(Icons.copy_outlined, size: 20),
                onPressed: () {
                  widget.store.duplicateWorkout(widget.index!);
                  Navigator.pop(context);
                  toast(context, 'Workout duplicated');
                },
              ),
            if (widget.index != null)
              HoldToDelete(onDone: () {
                widget.store.deleteWorkout(widget.index!);
                Navigator.pop(context);
              }),
            TextButton(onPressed: save, child: const Text('Save')),
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: name,
              style: big(32),
              decoration: const InputDecoration(hintText: 'Workout name', border: InputBorder.none),
            ),
          ),
          Expanded(
            child: ReorderableListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onReorder: (from, to) => setState(() {
                if (to > from) to--;
                items.insert(to, items.removeAt(from));
              }),
              children: [
                for (final item in items)
                  Container(
                    key: ObjectKey(item),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
                    child: Column(children: [
                      Row(children: [
                        Expanded(child: Text('${item['n']}', style: big(20))),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18, color: dim),
                          onPressed: () => setState(() => items.remove(item)),
                        ),
                        const SizedBox(width: 28),
                      ]),
                      Row(children: [
                        counter(item, 'sets', 'SETS', 1, 1, 10),
                        counter(item, 'reps', widget.store.isCardio('${item['n']}') ? 'MIN' : 'REPS', 1, 1, 600),
                        counter(
                          item,
                          'kg',
                          widget.store.isCardio('${item['n']}') ? 'KM' : 'KG',
                          widget.store.isCardio('${item['n']}') ? 0.5 : 2.5,
                          0,
                          500,
                        ),
                      ]),
                    ]),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(onPressed: add, child: const Text('Add exercise')),
              ),
            ),
          ),
        ]),
      );
}

class ReorderWorkoutsPage extends StatelessWidget {
  const ReorderWorkoutsPage(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: Colors.black, title: const Text('Reorder workouts')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final list = store.workouts;
            return ReorderableListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              onReorder: store.reorderWorkouts,
              itemBuilder: (context, i) => ListTile(
                key: ValueKey('${list[i]['name']}_$i'),
                title: Text('${list[i]['name']}', style: big(22)),
                subtitle: Text('${(list[i]['ex'] as List).length} exercises', style: const TextStyle(color: dim)),
                trailing: const Icon(Icons.drag_handle, color: dim),
              ),
            );
          },
        ),
      );
}

class Picker extends StatefulWidget {
  const Picker(this.store, {super.key});
  final Store store;
  @override
  State<Picker> createState() => _PickerState();
}

class _PickerState extends State<Picker> {
  String query = '';
  String group = 'All';

  Future<void> create() async {
    var text = query.trim();
    var target = group == 'All' ? 'Chest' : group;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('New exercise'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                initialValue: text,
                autofocus: true,
                onChanged: (v) => text = v.trim(),
                decoration: const InputDecoration(hintText: 'Name'),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 6, children: [
                for (final g in library.keys)
                  ChoiceChip(label: Text(g), selected: target == g, onSelected: (_) => set(() => target = g)),
              ]),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Add'))],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (widget.store.addCustom(text, target)) {
      Navigator.pop(context, text);
    } else {
      toast(context, 'Empty or already in the list');
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = [
      for (final g in library.keys)
        if (group == 'All' || group == g)
          for (final n in widget.store.names(g))
            if (n.toLowerCase().contains(query.toLowerCase())) (n, g),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: UnrollSearch(onChanged: (v) => setState(() => query = v)),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: create)],
      ),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (final g in ['All', ...library.keys])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(g), selected: group == g, onSelected: (_) => setState(() => group = g)),
              ),
          ]),
        ),
        Expanded(
          child: ListView(children: [
            for (final (n, g) in found)
              ListTile(
                title: Text(n),
                subtitle: Text(g, style: const TextStyle(color: dim)),
                onTap: () => Navigator.pop(context, n),
              ),
          ]),
        ),
      ]),
    );
  }
}
