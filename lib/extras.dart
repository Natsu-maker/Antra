import 'dart:math';
import 'package:flutter/material.dart';
import 'data.dart';
import 'theme.dart';
import 'builder.dart';

class SquashToggle extends StatelessWidget {
  const SquashToggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!value),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: value ? 1 : 0),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          builder: (context, t, _) {
            final stretch = sin(pi * t.clamp(0.0, 1.0));
            final width = 22 + 12 * stretch;
            return Container(
              width: 52,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: Color.lerp(line, ice, t),
              ),
              child: Stack(children: [
                Positioned(
                  left: 4 + (44 - width) * t,
                  top: 4 + 3 * stretch,
                  width: width,
                  height: 22 - 6 * stretch,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}

class HoldToDelete extends StatefulWidget {
  const HoldToDelete({super.key, required this.onDone, this.tooltip = 'Hold to delete'});
  final VoidCallback onDone;
  final String tooltip;
  @override
  State<HoldToDelete> createState() => _HoldToDeleteState();
}

class _HoldToDeleteState extends State<HoldToDelete> with SingleTickerProviderStateMixin {
  late final AnimationController hold =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  @override
  void initState() {
    super.initState();
    hold.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        hold.reset();
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    hold.dispose();
    super.dispose();
  }

  void release() {
    if (hold.status == AnimationStatus.forward) hold.reverse();
  }

  @override
  Widget build(BuildContext context) => Tooltip(
        message: widget.tooltip,
        child: GestureDetector(
          onTapDown: (_) => hold.forward(),
          onTapUp: (_) => release(),
          onTapCancel: release,
          child: AnimatedBuilder(
            animation: hold,
            builder: (context, _) => SizedBox(
              width: 44,
              height: 44,
              child: Stack(alignment: Alignment.center, children: [
                CircularProgressIndicator(value: hold.value, strokeWidth: 2, color: Colors.redAccent),
                const Icon(Icons.delete_outline, size: 20),
              ]),
            ),
          ),
        ),
      );
}

class GlidingNav extends StatelessWidget {
  const GlidingNav({super.key, required this.items, required this.index, required this.onTap});
  final List<(IconData, String)> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          height: 64,
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: line, width: 0.5))),
          child: Stack(children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                alignment: Alignment(-1 + 2 * index / (items.length - 1), -1),
                child: FractionallySizedBox(
                  widthFactor: 1 / items.length,
                  child: SizedBox(
                    height: 2,
                    child: Center(
                      child: SizedBox(width: 28, height: 2, child: ColoredBox(color: ice)),
                    ),
                  ),
                ),
              ),
            ),
            Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(items[i].$1, color: i == index ? ice : dim),
                      const SizedBox(height: 4),
                      Text(
                        items[i].$2,
                        style: TextStyle(fontSize: 11, color: i == index ? Colors.white : dim),
                      ),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      );
}

class PlayProgress extends StatefulWidget {
  const PlayProgress({super.key, required this.enabled, required this.onStart});
  final bool enabled;
  final VoidCallback onStart;
  @override
  State<PlayProgress> createState() => _PlayProgressState();
}

class _PlayProgressState extends State<PlayProgress> {
  bool loading = false;

  Future<void> go() async {
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted) return;
    setState(() => loading = false);
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: loading ? 72 : 48,
        height: 48,
        alignment: Alignment.center,
        child: loading
            ? TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 300),
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: line,
                  color: ice,
                ),
              )
            : IconButton(
                icon: Icon(Icons.play_arrow, color: widget.enabled ? ice : dim, size: 32),
                onPressed: widget.enabled ? go : null,
              ),
      );
}

class NewWorkoutMenu extends StatefulWidget {
  const NewWorkoutMenu(this.store, {super.key});
  final Store store;
  @override
  State<NewWorkoutMenu> createState() => _NewWorkoutMenuState();
}

class _NewWorkoutMenuState extends State<NewWorkoutMenu> {
  bool open = false;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          OutlinedButton(
            onPressed: () => setState(() => open = !open),
            child: Text(open ? 'Close' : 'New workout'),
          ),
          if (open) ...[
            ListTile(
              title: const Text('Blank workout'),
              onTap: () {
                setState(() => open = false);
                Navigator.push(context, MaterialPageRoute(builder: (_) => Editor(widget.store)));
              },
            ),
            for (final name in splits.keys)
              ListTile(
                title: Text(name),
                subtitle: const Text('Ready split', style: TextStyle(color: dim)),
                onTap: () {
                  widget.store.addSplit(name);
                  setState(() => open = false);
                },
              ),
          ],
        ]),
      );
}

class UnrollSearch extends StatefulWidget {
  const UnrollSearch({super.key, required this.onChanged});
  final ValueChanged<String> onChanged;
  @override
  State<UnrollSearch> createState() => _UnrollSearchState();
}

class _UnrollSearchState extends State<UnrollSearch> {
  bool open = false;
  final text = TextEditingController();

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Align(
          alignment: Alignment.centerRight,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            width: open ? box.maxWidth : 48,
            height: 44,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              IconButton(
                icon: Icon(open ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() => open = !open);
                  if (!open) {
                    text.clear();
                    widget.onChanged('');
                  }
                },
              ),
              if (open)
                Expanded(
                  child: TextField(
                    controller: text,
                    autofocus: true,
                    style: const TextStyle(fontSize: 16),
                    onChanged: widget.onChanged,
                    decoration: const InputDecoration(hintText: 'Search', border: InputBorder.none, isDense: true),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class HeartPainter extends CustomPainter {
  HeartPainter(this.fill, this.phase, this.color);
  final double fill, phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final heart = Path()
      ..moveTo(w / 2, h * 0.92)
      ..cubicTo(-w * 0.2, h * 0.52, w * 0.1, -h * 0.05, w / 2, h * 0.28)
      ..cubicTo(w * 0.9, -h * 0.05, w * 1.2, h * 0.52, w / 2, h * 0.92);
    canvas.save();
    canvas.clipPath(heart);
    final level = h * (1 - fill);
    final water = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w; x++) {
      water.lineTo(x, level + sin(x / w * 2 * pi + phase) * 3);
    }
    water
      ..lineTo(w, h)
      ..close();
    if (fill > 0) canvas.drawPath(water, Paint()..color = color);
    canvas.restore();
    canvas.drawPath(
      heart,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(HeartPainter old) =>
      old.fill != fill || old.phase != phase || old.color != color;
}

class RankCard extends StatefulWidget {
  const RankCard(this.store, {super.key});
  final Store store;
  @override
  State<RankCard> createState() => _RankCardState();
}

class _RankCardState extends State<RankCard> {
  Offset tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final xp = widget.store.xp;
    final next = xp >= 2000 ? 2000 : xp >= 500 ? 2000 : 500;
    final from = xp >= 500 ? 500 : 0;
    final progress = ((xp - from) / (next - from)).clamp(0.0, 1.0);
    return GestureDetector(
      onPanUpdate: (d) => setState(() => tilt = Offset(
            (tilt.dx + d.delta.dx / 200).clamp(-0.3, 0.3),
            (tilt.dy + d.delta.dy / 200).clamp(-0.3, 0.3),
          )),
      onPanEnd: (_) => setState(() => tilt = Offset.zero),
      onPanCancel: () => setState(() => tilt = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(end: tilt),
        duration: const Duration(milliseconds: 200),
        builder: (context, t, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateX(-t.dy)
            ..rotateY(t.dx),
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(24),
            color: cardBg,
          ),
          child: Row(children: [
            SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(value: progress, strokeWidth: 4, backgroundColor: line, color: ice),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.store.rank, style: big(30)),
                Text(
                  xp >= 2000 ? '$xp XP  |  top rank' : '$xp / $next XP',
                  style: const TextStyle(color: dim),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
