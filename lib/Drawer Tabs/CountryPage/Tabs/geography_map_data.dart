import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../Reusable Functions/reusable_functions.dart' show api;

typedef _Region = ({String? label, List<List<Offset>> rings});
typedef MapRegion = ({String? label, Path path});

class GeographyMapData {
  final Size size;
  final List<MapRegion> regions;

  GeographyMapData._(this.size, this.regions);

  // Public media can be hosted separately. Never forward the user's token.
  static final _media = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  static Future<GeographyMapData?> load(
    String url,
    CancelToken cancelToken,
  ) async {
    final response = await _media.getUri<Uint8List>(
      Uri.parse(api).resolve(url),
      options: Options(responseType: ResponseType.bytes),
      cancelToken: cancelToken,
    );
    final bytes = response.data;
    if (bytes == null || cancelToken.isCancelled) return null;
    return decode(bytes);
  }

  static Future<GeographyMapData?> decode(Uint8List bytes) async {
    if (bytes.isEmpty) return null;
    final geometry = await compute(_decodeGeometry, bytes);
    if (geometry == null) return null;

    // Flutter paths are native objects. Build them once on the UI isolate.
    final regions = <MapRegion>[];
    for (final region in geometry.regions) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in region.rings) {
        path.addPolygon(ring, true);
      }
      regions.add((label: region.label, path: path));
    }
    return GeographyMapData._(geometry.size, regions);
  }
}

/// GeoJSON uses longitude, latitude. Project all polygons into the same local
/// coordinates so that the drawing and hit testing share one scale.
({Size size, List<_Region> regions})? _decodeGeometry(Uint8List bytes) {
  final root = jsonDecode(utf8.decode(bytes));
  final regions = <_Region>[];

  List<List<Offset>> polygonRings(Object? coordinates) {
    if (coordinates is! List) return const [];
    final rings = <List<Offset>>[];
    for (final ring in coordinates) {
      if (ring is! List || ring.length < 3) return const [];
      final points = <Offset>[];
      for (final position in ring) {
        if (position case [
          num lon,
          num lat,
          ...,
        ] when lon.abs() <= 180 && lat.abs() <= 90) {
          points.add(Offset(lon.toDouble(), lat.toDouble()));
        } else {
          return const [];
        }
      }
      rings.add(points);
    }
    return rings;
  }

  void visit(Object? node, [String? label]) {
    if (node is! Map) return;
    switch (node['type']) {
      case 'FeatureCollection':
        if (node['features'] case List features) {
          for (final feature in features) {
            visit(feature);
          }
        }
      case 'Feature':
        final properties = node['properties'];
        if (properties is Map) {
          label =
              [properties['district'], properties['name'], properties['st_nm']]
                  .whereType<String>()
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .firstOrNull;
        }
        visit(node['geometry'], label);
      case 'GeometryCollection':
        if (node['geometries'] case List geometries) {
          for (final geometry in geometries) {
            visit(geometry, label);
          }
        }
      case 'Polygon':
        final rings = polygonRings(node['coordinates']);
        if (rings.isNotEmpty) regions.add((label: label, rings: rings));
      case 'MultiPolygon':
        if (node['coordinates'] case List parts) {
          // Disconnected parts of a district should highlight together.
          final rings = parts.expand(polygonRings).toList();
          if (rings.isNotEmpty) regions.add((label: label, rings: rings));
        }
    }
  }

  visit(root);
  if (regions.isEmpty) return null;

  var west = double.infinity, east = double.negativeInfinity;
  var south = double.infinity, north = double.negativeInfinity;
  var shiftedWest = double.infinity, shiftedEast = double.negativeInfinity;
  final rings = regions.expand((region) => region.rings);
  for (final ring in rings) {
    for (final point in ring) {
      west = math.min(west, point.dx);
      east = math.max(east, point.dx);
      final shifted = point.dx < 0 ? point.dx + 360 : point.dx;
      shiftedWest = math.min(shiftedWest, shifted);
      shiftedEast = math.max(shiftedEast, shifted);
      south = math.min(south, point.dy);
      north = math.max(north, point.dy);
    }
  }
  // Keep islands on either side of the date line next to one another.
  final wrap = shiftedEast - shiftedWest < east - west;
  if (wrap) {
    west = shiftedWest;
    east = shiftedEast;
  }
  if (west >= east || south >= north) return null;

  final longitudeScale = math.cos((north + south) * math.pi / 360);
  for (final ring in rings) {
    for (var i = 0; i < ring.length; i++) {
      final point = ring[i];
      final lon = wrap && point.dx < 0 ? point.dx + 360 : point.dx;
      ring[i] = Offset((lon - west) * longitudeScale, north - point.dy);
    }
  }
  return (
    size: Size((east - west) * longitudeScale, north - south),
    regions: regions,
  );
}
