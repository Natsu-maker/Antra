import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';

const dim = Color(0xFF7A7F87);
const line = Color(0xFF1C1F24);
const cardBg = Color(0xFF0A0C10);
const small = TextStyle(fontSize: 12, color: dim, letterSpacing: 2);

const accentOptions = <String, Color>{
  'ice': Color(0xFF7FD4FF),
  'mint': Color(0xFF6EF2B7),
  'amber': Color(0xFFFFC15E),
  'coral': Color(0xFFFF7A7A),
  'violet': Color(0xFFB39DFF),
  'mono': Color(0xFFF2F4F7),
};

const accentLabels = <String, String>{
  'ice': 'Ice',
  'mint': 'Mint',
  'amber': 'Amber',
  'coral': 'Coral',
  'violet': 'Violet',
  'mono': 'Mono',
};

Color ice = accentOptions['ice']!;

void applyAccent(String key) {
  ice = accentOptions[key] ?? accentOptions['ice']!;
}

TextStyle big(double size) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w300,
      letterSpacing: -1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

void buzz(Store s, {bool heavy = false}) {
  if (s.prefs.getBool('haptics') ?? true) {
    if (heavy) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
  }
}

void restAlert(Store s) {
  if (s.prefs.getBool('timerSound') ?? true) {
    SystemSound.play(SystemSoundType.alert);
  }
  if (s.prefs.getBool('haptics') ?? true) {
    HapticFeedback.heavyImpact();
  }
}

void open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

Widget appPage(String title, List<Widget> children, {List<Widget>? actions}) => Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: Text(title), actions: actions),
      body: ListView(padding: const EdgeInsets.all(24), children: children),
    );

Widget heading(String text) =>
    Padding(padding: const EdgeInsets.only(top: 28, bottom: 12), child: Text(text, style: small));

void toast(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

String fmtDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${d.inMinutes}:${s.toString().padLeft(2, '0')}';
}

String fmtPace(double secondsPerKm) {
  if (!secondsPerKm.isFinite || secondsPerKm <= 0 || secondsPerKm > 3600) return '--';
  final rounded = secondsPerKm.round();
  return '${rounded ~/ 60}:${(rounded % 60).toString().padLeft(2, '0')}';
}

class Elastic extends MaterialScrollBehavior {
  const Elastic();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
