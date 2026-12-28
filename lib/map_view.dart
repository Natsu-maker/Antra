import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';

const _darkMapMatrix = <double>[
  -0.85, 0, 0, 0, 225,
  0, -0.85, 0, 0, 232,
  0, 0, -0.82, 0, 240,
  0, 0, 0, 1, 0,
];

String googleMapsMode(String activityType) {
  final lower = activityType.toLowerCase();
  if (lower.contains('cycl') || lower.contains('ride') || lower.contains('bike')) {
    return 'bicycling';
  }
  return 'walking';
}

Future<bool> openInGoogleMaps(List<dynamic> route, {String activityType = 'Walking'}) async {
  if (route.isEmpty) return false;
  String pair(dynamic p) {
    final l = p as List;
    return '${(l[0] as num).toDouble().toStringAsFixed(6)},${(l[1] as num).toDouble().toStringAsFixed(6)}';
  }

  Uri uri;
  if (route.length == 1) {
    uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': pair(route.first),
    });
  } else {
    final params = <String, String>{
      'api': '1',
      'origin': pair(route.first),
      'destination': pair(route.last),
      'travelmode': googleMapsMode(activityType),
    };
    if (route.length > 2) {
      final inner = route.sublist(1, route.length - 1);
      const maxWaypoints = 8;
      final step = max(1, (inner.length / maxWaypoints).ceil());
      final sampled = <String>[];
      for (var i = 0; i < inner.length && sampled.length < maxWaypoints; i += step) {
        sampled.add(pair(inner[i]));
      }
      if (sampled.isNotEmpty) {
        params['waypoints'] = sampled.join('|');
      }
    }
    uri = Uri.https('www.google.com', '/maps/dir/', params);
  }
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class RunMapView extends StatefulWidget {
  const RunMapView({
    super.key,
    required this.route,
    this.height = 240,
    this.interactive = true,
    this.live = false,
    this.showStreetTiles = true,
    this.activityType = 'Running',
  });

  final List<dynamic> route;
  final double height;
  final bool interactive;
  final bool live;
  final bool showStreetTiles;
  final String activityType;

  @override
  State<RunMapView> createState() => _RunMapViewState();
}

class _RunMapViewState extends State<RunMapView> {
  final MapController _controller = MapController();
  bool _follow = true;
  bool _mapReady = false;
  int _lastPointCount = 0;

  List<LatLng> get _points => [
        for (final p in widget.route)
          LatLng(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
      ];

  void _fitRoute() {
    final pts = _points;
    if (!_mapReady || pts.isEmpty) return;
    if (pts.length == 1) {
      _controller.move(pts.first, 16);
      return;
    }
    final bounds = LatLngBounds.fromPoints(pts);
    if ((bounds.north - bounds.south).abs() < 1e-6 && (bounds.east - bounds.west).abs() < 1e-6) {
      _controller.move(pts.last, 16);
      return;
    }
    _controller.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(28),
        maxZoom: 17.5,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant RunMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.route.length != _lastPointCount) {
      _lastPointCount = widget.route.length;
      if (_mapReady && _points.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_mapReady) return;
          if (widget.live && _follow) {
            _controller.move(_points.last, max(_controller.camera.zoom, 15.5));
          } else if (!widget.live) {
            _fitRoute();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Marker> _buildKmMarkers(List<LatLng> pts) {
    if (pts.length < 2) return const [];
    const dist = Distance();
    final markers = <Marker>[];
    var total = 0.0;
    var nextKm = 1;
    for (var i = 1; i < pts.length; i++) {
      total += dist(pts[i - 1], pts[i]);
      if (total >= nextKm * 1000) {
        markers.add(
          Marker(
            point: pts[i],
            width: 22,
            height: 22,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
                border: Border.all(color: ice, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$nextKm',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ),
        );
        nextKm++;
      }
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final pts = _points;
    if (!widget.showStreetTiles || pts.isEmpty) {
      return SizedBox(
        height: widget.height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: line),
          ),
          child: pts.isEmpty
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.map_outlined, color: dim, size: 28),
                    SizedBox(height: 8),
                    Text('Waiting for GPS route...', style: TextStyle(color: dim, fontSize: 12)),
                  ]),
                )
              : CustomPaint(painter: RoutePainter(widget.route, ice)),
        ),
      );
    }

    final initialCenter = pts.last;
    final kmMarkers = _buildKmMarkers(pts);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: cardBg,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 15.5,
                minZoom: 3,
                maxZoom: 19,
                interactionOptions: InteractionOptions(
                  flags: widget.interactive
                      ? InteractiveFlag.all & ~InteractiveFlag.rotate
                      : InteractiveFlag.none,
                ),
                onMapReady: () {
                  _mapReady = true;
                  _lastPointCount = widget.route.length;
                  if (!widget.live && pts.length >= 2) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoute());
                  }
                },
                onPositionChanged: (_, hasGesture) {
                  if (hasGesture && _follow) setState(() => _follow = false);
                },
              ),
              children: [
                ColorFiltered(
                  colorFilter: const ColorFilter.matrix(_darkMapMatrix),
                  child: TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: const String.fromEnvironment(
                      'APP_ID',
                      defaultValue: 'com.antra.app',
                    ),
                    maxNativeZoom: 19,
                  ),
                ),
                if (pts.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: pts,
                        color: ice.withValues(alpha: 0.25),
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                      ),
                      Polyline(
                        points: pts,
                        color: ice,
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    ...kmMarkers,
                    Marker(
                      point: pts.first,
                      width: 14,
                      height: 14,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                      ),
                    ),
                    Marker(
                      point: pts.last,
                      width: 18,
                      height: 18,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: ice, width: 3),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (widget.interactive)
              Positioned(
                right: 10,
                bottom: 10,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _MapChip(
                    icon: Icons.my_location,
                    active: _follow && widget.live,
                    onTap: () {
                      setState(() => _follow = true);
                      if (widget.live && _points.isNotEmpty) {
                        _controller.move(_points.last, 16);
                      } else {
                        _fitRoute();
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  _MapChip(
                    icon: Icons.open_in_new,
                    onTap: () async {
                      final ok = await openInGoogleMaps(widget.route, activityType: widget.activityType);
                      if (!ok && context.mounted) toast(context, 'Could not open Google Maps');
                    },
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.icon, required this.onTap, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black.withValues(alpha: 0.78),
        shape: const CircleBorder(side: BorderSide(color: line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: active ? ice : Colors.white),
          ),
        ),
      );
}

class RouteView extends StatelessWidget {
  const RouteView(this.route, {super.key, this.activityType = 'Running'});
  final List<dynamic> route;
  final String activityType;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RunMapView(route: route, height: 190, activityType: activityType),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                final ok = await openInGoogleMaps(route, activityType: activityType);
                if (!ok && context.mounted) toast(context, 'Could not open Google Maps');
              },
              icon: const Icon(Icons.map_outlined, size: 16),
              label: const Text('Open in Google Maps'),
            ),
          ),
        ],
      );
}

class RoutePainter extends CustomPainter {
  RoutePainter(this.route, this.color);
  final List<dynamic> route;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;
    final lat0 = ((route.first as List)[0] as num) * pi / 180;
    final points = [
      for (final p in route) Offset(((p as List)[1] as num) * cos(lat0), -(p[0] as num).toDouble()),
    ];
    var box = Rect.fromPoints(points.first, points.first);
    for (final p in points) {
      box = box.expandToInclude(Rect.fromPoints(p, p));
    }
    final scale = min((size.width - 28) / max(box.width, 1e-9), (size.height - 28) / max(box.height, 1e-9));
    Offset map(Offset p) => (p - box.center) * scale + size.center(Offset.zero);
    final path = Path()..moveTo(map(points.first).dx, map(points.first).dy);
    for (final p in points.skip(1)) {
      path.lineTo(map(p).dx, map(p).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.drawCircle(map(points.first), 4, Paint()..color = Colors.greenAccent);
    canvas.drawCircle(map(points.last), 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(RoutePainter old) =>
      old.route.length != route.length || old.color != color;
}
