import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../Reusable Functions/reusable_functions.dart'
    show GradientColors;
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
  final _map = ValueNotifier<({GeographyMapData data, MapRegion? selected})?>(
    null,
  );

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
      _map.value = null;
    }
    if (!widget.isActive || _request != null || _map.value != null) return;
    if (changedUrl || !oldWidget.isActive) _load();
  }

  Future<void> _load() async {
    final request = _request = CancelToken();
    try {
      final data = await widget.load(widget.url, request);
      if (mounted && !request.isCancelled && data != null) {
        _map.value = (data: data, selected: null);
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
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final h = screen.height;
    return ValueListenableBuilder(
      valueListenable: _map,
      builder: (context, map, _) {
        if (map == null) return const SizedBox.shrink();
        final (:data, :selected) = map;

        return Padding(
          padding: EdgeInsets.only(top: h * 0.02),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = applyBoxFit(
                BoxFit.contain,
                data.size,
                Size(constraints.maxWidth, h * 0.65),
              ).destination;
              final scale = size.width / data.size.width;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (tap) {
                        final point = tap.localPosition / scale;
                        final hit = selected?.contains(point) == true
                            ? null
                            : data.regions.reversed
                                  .where((region) => region.contains(point))
                                  .firstOrNull;
                        _map.value = (data: data, selected: hit);
                      },
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: size,
                          painter: _MapPainter(data, selected),
                        ),
                      ),
                    ),
                  ),
                  if (selected != null)...[
                    _buildSelectedInfoCard(screen, selected),
                SizedBox(height: h*0.03,),
                  ]
                    ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSelectedInfoCard(Size screen, MapRegion region) {
    final w = screen.width;
    final h = screen.height;
    final isDistrict = !region.isStateGroup && region.districtName != null;
    final card = isDistrict
        ? _buildDistrictInfoCard(w, h, region)
        : _buildStateInfoCard(w, h, region);
    if (card == null) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(
        top: h * 0.02,
        // Only district cards have a trailing badge to clear the profile button.
        bottom: isDistrict
            ? MediaQuery.paddingOf(context).bottom +
                  screen.shortestSide * (62 / 375) +
                  h * 0.08
            : 2,
      ),
      child: card,
    );
  }

  Widget _buildDetails(double w, List<String> details) {
    final fontSize = (w * 0.035).clamp(12.0, 14.0);
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < details.length; i++) ...[
            if (i > 0)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: fontSize * 0.5),
                  child: SizedBox.square(
                    dimension: fontSize * 0.4,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: GradientColors.primaryGradient,
                      ),
                    ),
                  ),
                ),
              ),
            TextSpan(text: details[i]),
          ],
        ],
      ),
      semanticsLabel: details.join(', '),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF757575),
      ),
    );
  }

  Widget? _buildStateInfoCard(double w, double h, MapRegion region) {
    final title = region.label ?? region.stateName;
    final details = [
      if (region.districtCount case final count?)
        '$count ${count == 1 ? 'District' : 'Districts'}',
      if (region.stateCode case final code?) 'State code: $code',
    ];
    if (title == null && details.isEmpty) return null;

    return Container(
      padding: EdgeInsets.all(w * 0.04),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFB),
        borderRadius: BorderRadius.circular(w * 0.035),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: w * 0.11,
            height: w * 0.11,
            decoration: BoxDecoration(
              color: const Color(0xFFFE3A31).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.location_on,
                size: w * 0.055,
                color: const Color(0xFFFE3A31),
              ),
            ),
          ),
          SizedBox(width: w * 0.035),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: (w * 0.043).clamp(15.0, 18.0),
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                if (details.isNotEmpty) ...[
                  if (title != null) SizedBox(height: h * 0.003),
                  _buildDetails(w, details),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDistrictInfoCard(double w, double h, MapRegion region) {
    final details = [
      if (region.districtCode case final code?) 'District Code: $code',
      ?region.stateName,
    ];

    return Container(
      padding: EdgeInsets.all(w * 0.04),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFB),
        borderRadius: BorderRadius.circular(w * 0.035),
        border: Border.all(
          color: const Color(0xFFFE3A31).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: w * 0.11,
            height: w * 0.11,
            decoration: BoxDecoration(
              color: const Color(0xFFFE3A31).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.place,
                size: w * 0.055,
                color: const Color(0xFFFE3A31),
              ),
            ),
          ),
          SizedBox(width: w * 0.035),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  region.districtName!,
                  style: TextStyle(
                    fontSize: (w * 0.043).clamp(15.0, 17.0),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E1E1E),
                  ),
                ),
                if (details.isNotEmpty) ...[
                  SizedBox(height: h * 0.003),
                  _buildDetails(w, details),
                ],
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: w * 0.025,
              vertical: h * 0.006,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFE3A31),
              borderRadius: BorderRadius.circular(w * 0.015),
            ),
            child: Text(
              'SELECTED',
              style: TextStyle(
                fontSize: (w * 0.03).clamp(10.0, 12.0),
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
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
    final fill = Paint()..isAntiAlias = true;
    final boundary = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8 / scale
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.save();
    canvas.scale(scale);
    for (final region in data.regions) {
      if (region == selected) continue;
      fill.color = const Color(0xFF0D5C96);
      for (final path in region.paths) {
        canvas.drawPath(path, fill);
        canvas.drawPath(path, boundary);
      }
    }
    if (selected case final active?) {
      fill.color = const Color(0xFFFE3A31);
      boundary.strokeWidth = 1.6 / scale;
      for (final path in active.paths) {
        canvas.drawPath(path, fill);
        canvas.drawPath(path, boundary);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      data != oldDelegate.data || selected != oldDelegate.selected;
}
