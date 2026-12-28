import 'dart:math';
import 'package:flutter/material.dart';
import 'data.dart';
import 'theme.dart';
import 'extras.dart';

class BodyLogPage extends StatefulWidget {
  const BodyLogPage(this.store, {super.key});
  final Store store;
  @override
  State<BodyLogPage> createState() => _BodyLogPageState();
}

class _BodyLogPageState extends State<BodyLogPage> {
  Store get s => widget.store;

  Future<void> addEntry() async {
    final weightCtl = TextEditingController(
      text: num1((s.profile?['weight'] as num?) ?? 65),
    );
    final waistCtl = TextEditingController();
    final chestCtl = TextEditingController();
    final armsCtl = TextEditingController();
    final thighsCtl = TextEditingController();
    final bfCtl = TextEditingController();
    final noteCtl = TextEditingController();
    var syncProfile = true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Log body check-in'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: weightCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Weight (kg) *'),
              ),
              TextField(
                controller: waistCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Waist (cm)'),
              ),
              TextField(
                controller: chestCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Chest (cm)'),
              ),
              TextField(
                controller: armsCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Arms (cm)'),
              ),
              TextField(
                controller: thighsCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Thighs (cm)'),
              ),
              TextField(
                controller: bfCtl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Body fat (%)'),
              ),
              TextField(
                controller: noteCtl,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Update profile weight', style: TextStyle(fontSize: 13)),
                value: syncProfile,
                onChanged: (v) => set(() => syncProfile = v ?? true),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved == true) {
      final w = double.tryParse(weightCtl.text.trim());
      if (w == null || w < 20 || w > 300) {
        if (mounted) toast(context, 'Enter a valid weight in kg');
      } else {
        s.addBodyLog(
          weight: w,
          waist: double.tryParse(waistCtl.text.trim()),
          chest: double.tryParse(chestCtl.text.trim()),
          arms: double.tryParse(armsCtl.text.trim()),
          thighs: double.tryParse(thighsCtl.text.trim()),
          bodyFat: double.tryParse(bfCtl.text.trim()),
          note: noteCtl.text,
          updateProfile: syncProfile,
        );
        setState(() {});
      }
    }

    for (final ctl in [weightCtl, waistCtl, chestCtl, armsCtl, thighsCtl, bfCtl, noteCtl]) {
      ctl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final logs = s.bodyLogs;
    final pts = logs.reversed.map((l) => (l['weight'] as num).toDouble()).toList();
    final latest = logs.isEmpty ? null : (logs.first['weight'] as num).toDouble();
    final first = logs.length < 2 ? null : (logs.last['weight'] as num).toDouble();
    final delta = (latest != null && first != null) ? latest - first : null;

    return appPage(
      'Body log',
      [
        Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(latest == null ? '--' : '${num1(latest)} kg', style: big(48)),
            Text(
              delta == null ? 'CURRENT WEIGHT' : '${delta >= 0 ? '+' : ''}${num1((delta * 10).round() / 10)} kg overall',
              style: TextStyle(fontSize: 12, color: delta == null ? dim : ice, letterSpacing: 1.5),
            ),
          ]),
          const Spacer(),
          FilledButton.icon(onPressed: addEntry, icon: const Icon(Icons.add), label: const Text('Log')),
        ]),
        if (pts.length >= 2) ...[
          heading('WEIGHT TREND (KG)'),
          SizedBox(height: 150, child: CustomPaint(painter: _WeightLinePainter(pts, ice))),
        ],
        heading('CHECK-INS'),
        if (logs.isEmpty)
          const Text('No body logs yet. Tap Log to track weight and measurements.', style: TextStyle(color: dim)),
        for (var i = 0; i < logs.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: line))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${num1(logs[i]['weight'] as num)} kg  •  ${logs[i]['date']}', style: big(20)),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (logs[i]['waist'] != null) 'Waist ${num1(logs[i]['waist'] as num)} cm',
                      if (logs[i]['chest'] != null) 'Chest ${num1(logs[i]['chest'] as num)} cm',
                      if (logs[i]['arms'] != null) 'Arms ${num1(logs[i]['arms'] as num)} cm',
                      if (logs[i]['thighs'] != null) 'Thighs ${num1(logs[i]['thighs'] as num)} cm',
                      if (logs[i]['bodyFat'] != null) 'BF ${num1(logs[i]['bodyFat'] as num)}%',
                      if (logs[i]['note'] != null) '${logs[i]['note']}',
                    ].join('  |  '),
                    style: const TextStyle(color: dim, fontSize: 12),
                  ),
                ]),
              ),
              HoldToDelete(onDone: () {
                s.deleteBodyLog(i);
                setState(() {});
              }),
            ]),
          ),
      ],
    );
  }
}

class _WeightLinePainter extends CustomPainter {
  _WeightLinePainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(min);
    final high = values.reduce(max);
    final span = high - low < 0.1 ? 1.0 : high - low;
    Offset at(int i) => Offset(
          10 + (size.width - 20) * i / (values.length - 1),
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
        ..strokeWidth = 2.5
        ..color = color,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 3.5, Paint()..color = Colors.white);
    }
    final tpHigh = TextPainter(
      text: TextSpan(text: num1((high * 10).round() / 10), style: const TextStyle(color: dim, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    tpHigh.paint(canvas, const Offset(2, 0));
    final tpLow = TextPainter(
      text: TextSpan(text: num1((low * 10).round() / 10), style: const TextStyle(color: dim, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    tpLow.paint(canvas, Offset(2, size.height - 12));
  }

  @override
  bool shouldRepaint(_WeightLinePainter old) =>
      old.color != color || old.values.length != values.length || old.values.last != values.last;
}
