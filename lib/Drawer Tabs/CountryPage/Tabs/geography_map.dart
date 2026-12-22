import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'geography_map_data.dart';

class GeographyMap extends StatefulWidget {
  const GeographyMap({
    super.key,
    required this.url,
    required this.isActive,
    this.load = GeographyMapData.load,
  });

  final String url;
  final bool isActive;
  final Future<GeographyMapData?> Function(String, CancelToken) load;

  @override
  State<GeographyMap> createState() => _GeographyMapState();
}

class _GeographyMapState extends State<GeographyMap> {
  CancelToken? _request;
  GeographyMapData? _data;
  MapRegion? _selected;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _load();
  }

  @override
  void didUpdateWidget(GeographyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedUrl = oldWidget.url != widget.url;
    if (changedUrl) {
      _request?.cancel();
      _request = null;
      _data = null;
      _selected = null;
    }
    if (!widget.isActive || _request != null || _data != null) return;
    if (changedUrl || !oldWidget.isActive) _load();
  }

  Future<void> _load() async {
    final request = _request = CancelToken();
    try {
      final data = await widget.load(widget.url, request);
      if (mounted && !request.isCancelled && data != null) {
        setState(() => _data = data);
      }
    } on Exception {
      // Unavailable or invalid media should leave only the profile details.
    } finally {
      if (_request == request) _request = null;
    }
  }

  @override
  void dispose() {
    _request?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) return const SizedBox.shrink();

    final height = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.025),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = applyBoxFit(
            BoxFit.contain,
            data.size,
            Size(constraints.maxWidth, height * 0.65),
          ).destination;
          final scale = size.width / data.size.width;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTapUp: (tap) {
                  final point = tap.localPosition / scale;
                  final hit = data.regions.reversed
                      .where((region) => region.path.contains(point))
                      .firstOrNull;
                  setState(() => _selected = hit == _selected ? null : hit);
                },
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: size,
                    painter: _MapPainter(data, _selected),
                  ),
                ),
              ),
              if (_selected?.label case final label?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter(this.data, this.selected);

  final GeographyMapData data;
  final MapRegion? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / data.size.width;
    final fill = Paint();
    final boundary = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8 / scale
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(scale);
    for (final region in data.regions) {
      fill.color = region == selected
          ? const Color(0xFFFE3A31)
          : const Color(0xFF0D5C96);
      canvas.drawPath(region.path, fill);
      canvas.drawPath(region.path, boundary);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      data != oldDelegate.data || selected != oldDelegate.selected;
}
