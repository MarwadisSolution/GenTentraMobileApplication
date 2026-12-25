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
  bool _isSheetOpen = false;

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

    final h = MediaQuery.sizeOf(context).height;
    final selected = _selected;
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

          return Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (tap) {
                final point = tap.localPosition / scale;
                final hit = (selected != null && selected.contains(point))
                    ? selected
                    : data.regions.reversed
                          .where((region) => region.contains(point))
                          .firstOrNull;
                final next = hit == selected ? null : hit;
                setState(() => _selected = next);
                if (next != null) {
                  _showRegionSheet(next);
                }
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: _MapPainter(data, selected),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRegionSheet(MapRegion region) {
    if (_isSheetOpen || !mounted) return;
    final hasContent =
        region.label != null ||
        region.stateName != null ||
        region.districtName != null ||
        region.stateCode != null ||
        region.districtCount != null;
    if (!hasContent) return;

    _isSheetOpen = true;
    final screenSize = MediaQuery.sizeOf(context);
    final w = screenSize.width;
    final h = screenSize.height;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withValues(alpha: 0.14),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(w * 0.05)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              w * 0.04,
              h * 0.012,
              w * 0.04,
              h * 0.016,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: EdgeInsets.only(bottom: h * 0.014),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                _buildSelectedInfoCard(w, h, region),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      _isSheetOpen = false;
      if (mounted && _selected == region) {
        setState(() => _selected = null);
      }
    });
  }

  Widget _buildSelectedInfoCard(double w, double h, MapRegion region) {
    final isDistrict = !region.isStateGroup && region.districtName != null;
    if (isDistrict) return _buildDistrictInfoCard(w, h, region);
    return _buildStateInfoCard(w, h, region);
  }

  /// State / region info card matching the earlier India map bottom card.
  Widget _buildStateInfoCard(double w, double h, MapRegion region) {
    final title = region.label ?? region.stateName;
    final details = [
      if (region.districtCount case final count?)
        '$count ${count == 1 ? 'District' : 'Districts'}',
      if (region.stateCode case final code?)
        'Code: $code'
      else if (region.districtCount != null)
        'Code: -',
    ];
    if (title == null && details.isEmpty) return const SizedBox.shrink();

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
                  Text(
                    details.join('  •  '),
                    style: TextStyle(
                      fontSize: (w * 0.035).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF757575),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// District info card matching the earlier state map bottom card.
  Widget _buildDistrictInfoCard(double w, double h, MapRegion region) {
    final details = [
      if (region.districtCode != null || region.stateName != null)
        'District Code: ${region.districtCode ?? '-'}',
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
                  Text(
                    details.join('  •  '),
                    style: TextStyle(
                      fontSize: (w * 0.035).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF757575),
                    ),
                  ),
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
