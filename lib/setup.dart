import 'package:flutter/material.dart';
import 'data.dart';
import 'theme.dart';

class Setup extends StatefulWidget {
  const Setup(this.store, {super.key, this.editing = false});
  final Store store;
  final bool editing;
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> {
  late final Json p = {
    'age': 18,
    'gender': '',
    'height': 170,
    'weight': 65,
    'goal': '',
    ...?widget.store.profile,
  };
  int step = 0;

  bool get ready => (step != 1 || p['gender'] != '') && (step != 4 || p['goal'] != '');

  void next() {
    if (step < 4) {
      setState(() => step++);
      return;
    }
    widget.store.setProfile(p);
    if (widget.editing) Navigator.pop(context);
  }

  Widget number(String key, String unit, int min, int max) {
    final value = (p[key] as num).toInt();
    void change(int d) => setState(() => p[key] = (value + d).clamp(min, max));
    return Column(children: [
      Text('$value', style: big(96)),
      Text(unit, style: small),
      Slider(
        value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
        min: min.toDouble(),
        max: max.toDouble(),
        onChanged: (v) => setState(() => p[key] = v.round()),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: () => change(-1), icon: const Icon(Icons.remove)),
        const SizedBox(width: 32),
        IconButton(onPressed: () => change(1), icon: const Icon(Icons.add)),
      ]),
    ]);
  }

  Widget choices(String key, List<String> options) => Column(
        children: [
          for (final o in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(o, style: TextStyle(fontSize: 22, color: p[key] == o ? ice : Colors.white)),
              trailing: p[key] == o ? Icon(Icons.check, color: ice) : null,
              onTap: () => setState(() => p[key] = o),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    const titles = ['How old are you?', 'Your gender?', 'Your height?', 'Your weight?', 'Your goal?'];
    final body = [
      number('age', 'YEARS', 13, 80),
      choices('gender', const ['Male', 'Female', 'Other']),
      number('height', 'CM', 120, 220),
      number('weight', 'KG', 30, 200),
      choices('goal', const ['Build muscle', 'Get lean', 'Get stronger', 'Stay fit']),
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              if (step > 0) IconButton(onPressed: () => setState(() => step--), icon: const Icon(Icons.arrow_back)),
              const Spacer(),
              Text('${step + 1} / 5', style: small),
            ]),
            const SizedBox(height: 32),
            Text(titles[step], style: big(36)),
            Expanded(child: Center(child: SingleChildScrollView(child: body[step]))),
            SizedBox(
              height: 56,
              child: FilledButton(onPressed: ready ? next : null, child: Text(step == 4 ? 'Done' : 'Continue')),
            ),
          ]),
        ),
      ),
    );
  }
}
