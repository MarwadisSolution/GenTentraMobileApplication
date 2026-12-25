import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../Reusable Functions/reusable_functions.dart' show api;

typedef _FeatureMeta = ({
  String? name,
  String? stateName,
  String? stateCode,
  String? districtName,
  String? districtCode,
  String? year,
});

typedef _RawFeature = ({
  _FeatureMeta meta,
  List<List<List<Offset>>> polygons,
});

typedef _RawRegion = ({
  String? label,
  String? stateName,
  String? stateCode,
  String? districtName,
  String? districtCode,
  String? year,
  int? districtCount,
  bool isStateGroup,
  List<List<List<Offset>>> polygons,
});

class MapRegion {
  final String? label;
  final String? stateName;
  final String? stateCode;
  final String? districtName;
  final String? districtCode;
  final String? year;
  final int? districtCount;
  final bool isStateGroup;
  final List<Path> paths;

  const MapRegion({
    this.label,
    this.stateName,
    this.stateCode,
    this.districtName,
    this.districtCode,
    this.year,
    this.districtCount,
    this.isStateGroup = false,
    required this.paths,
  });

  bool contains(Offset point) => paths.any((path) => path.contains(point));
}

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
      final paths = <Path>[];
      for (final rings in region.polygons) {
        final path = Path()..fillType = PathFillType.evenOdd;
        for (final ring in rings) {
          path.addPolygon(ring, true);
        }
        paths.add(path);
      }
      if (paths.isNotEmpty) {
        regions.add(
          MapRegion(
            label: region.label,
            stateName: region.stateName,
            stateCode: region.stateCode,
            districtName: region.districtName,
            districtCode: region.districtCode,
            year: region.year,
            districtCount: region.districtCount,
            isStateGroup: region.isStateGroup,
            paths: paths,
          ),
        );
      }
    }
    return regions.isEmpty ? null : GeographyMapData._(geometry.size, regions);
  }
}

String? _propText(Object? value) {
  if (value is! String && value is! num) return null;
  final text = value.toString().trim();
  return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
}

const _FeatureMeta _emptyMeta = (
  name: null,
  stateName: null,
  stateCode: null,
  districtName: null,
  districtCode: null,
  year: null,
);

/// GeoJSON uses longitude, latitude. Project all polygons into the same local
/// coordinates so that the drawing and hit testing share one scale.
({Size size, List<_RawRegion> regions})? _decodeGeometry(Uint8List bytes) {
  final root = jsonDecode(utf8.decode(bytes));
  final features = <_RawFeature>[];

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

  void collectPolygons(Object? node, List<List<List<Offset>>> out) {
    if (node is! Map) return;
    switch (node['type']) {
      case 'GeometryCollection':
        if (node['geometries'] case List geometries) {
          for (final geometry in geometries) {
            collectPolygons(geometry, out);
          }
        }
      case 'Polygon':
        final rings = polygonRings(node['coordinates']);
        if (rings.isNotEmpty) out.add(rings);
      case 'MultiPolygon':
        if (node['coordinates'] case List parts) {
          for (final part in parts) {
            final rings = polygonRings(part);
            if (rings.isNotEmpty) out.add(rings);
          }
        }
    }
  }

  void visit(Object? node, [_FeatureMeta meta = _emptyMeta]) {
    if (node is! Map) return;
    switch (node['type']) {
      case 'FeatureCollection':
        if (node['features'] case List items) {
          for (final feature in items) {
            visit(feature);
          }
        }
      case 'Feature':
        final properties = node['properties'];
        if (properties is Map) {
          meta = (
            name: _propText(properties['name']),
            stateName: _propText(properties['st_nm']),
            stateCode:
                _propText(properties['st_code']) ??
                _propText(properties['code']),
            districtName: _propText(properties['district']),
            districtCode: _propText(properties['dt_code']),
            year: _propText(properties['year']),
          );
        }
        final polygons = <List<List<Offset>>>[];
        collectPolygons(node['geometry'], polygons);
        if (polygons.isNotEmpty) {
          features.add((meta: meta, polygons: polygons));
        }
      case 'GeometryCollection':
      case 'Polygon':
      case 'MultiPolygon':
        final polygons = <List<List<Offset>>>[];
        collectPolygons(node, polygons);
        if (polygons.isNotEmpty) {
          features.add((meta: meta, polygons: polygons));
        }
    }
  }

  visit(root);
  if (features.isEmpty) return null;

  var west = double.infinity, east = double.negativeInfinity;
  var south = double.infinity, north = double.negativeInfinity;
  var shiftedWest = double.infinity, shiftedEast = double.negativeInfinity;
  final allRings = features
      .expand((feature) => feature.polygons)
      .expand((polygon) => polygon);
  for (final ring in allRings) {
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
  for (final ring in allRings) {
    for (var i = 0; i < ring.length; i++) {
      final point = ring[i];
      final lon = wrap && point.dx < 0 ? point.dx + 360 : point.dx;
      ring[i] = Offset((lon - west) * longitudeScale, north - point.dy);
    }
  }

  final distinctStates = features
      .map((f) => f.meta.stateName?.toLowerCase())
      .whereType<String>()
      .toSet();
  final hasDistricts = features.any((f) => f.meta.districtName != null);
  final shouldGroupByState = distinctStates.length > 1 && hasDistricts;

  final regions = <_RawRegion>[];
  if (shouldGroupByState) {
    final grouped = <String, List<_RawFeature>>{};
    for (final feature in features) {
      final stateKey = feature.meta.stateName?.toLowerCase();
      if (stateKey == null) {
        final meta = feature.meta;
        regions.add((
          label: meta.districtName ?? meta.name,
          stateName: meta.stateName,
          stateCode: meta.stateCode,
          districtName: meta.districtName,
          districtCode: meta.districtCode,
          year: meta.year,
          districtCount: null,
          isStateGroup: false,
          polygons: feature.polygons,
        ));
      } else {
        grouped.putIfAbsent(stateKey, () => []).add(feature);
      }
    }
    for (final stateFeatures in grouped.values) {
      final stateName = stateFeatures.first.meta.stateName;
      final stateCode = stateFeatures
          .map((f) => f.meta.stateCode)
          .whereType<String>()
          .firstOrNull;
      final year = stateFeatures
          .map((f) => f.meta.year)
          .whereType<String>()
          .firstOrNull;
      regions.add((
        label: stateName,
        stateName: stateName,
        stateCode: stateCode,
        districtName: null,
        districtCode: null,
        year: year,
        districtCount: stateFeatures.length,
        isStateGroup: true,
        polygons: stateFeatures.expand((f) => f.polygons).toList(),
      ));
    }
  } else {
    for (final feature in features) {
      final meta = feature.meta;
      regions.add((
        label: meta.districtName ?? meta.name ?? meta.stateName,
        stateName: meta.stateName,
        stateCode: meta.stateCode,
        districtName: meta.districtName,
        districtCode: meta.districtCode,
        year: meta.year,
        districtCount: null,
        isStateGroup: false,
        polygons: feature.polygons,
      ));
    }
  }

  return (
    size: Size((east - west) * longitudeScale, north - south),
    regions: regions,
  );
}
