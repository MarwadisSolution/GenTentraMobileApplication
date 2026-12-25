import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Tabs/geography_map.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Tabs/geography_map_data.dart';

const _countryGeoJson = '''
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "properties": {"district": "Pune", "dt_code": "521", "st_nm": "Maharashtra", "st_code": "27", "year": "2011_c"},
      "geometry": {"type": "Polygon", "coordinates": [[[0,0],[4,0],[4,4],[0,4],[0,0]]]}
    },
    {
      "type": "Feature",
      "properties": {"district": "Kolhapur", "dt_code": "530", "st_nm": "Maharashtra", "st_code": "27", "year": "2011_c"},
      "geometry": {"type": "Polygon", "coordinates": [[[4,0],[8,0],[8,4],[4,4],[4,0]]]}
    },
    {
      "type": "Feature",
      "properties": {"district": "Aizawl", "dt_code": "261", "st_nm": "Mizoram", "st_code": 15, "year": "2011_c"},
      "geometry": {"type": "Polygon", "coordinates": [[[8,0],[12,0],[12,4],[8,4],[8,0]]]}
    }
  ]
}
''';

const _stateGeoJson = '''
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "properties": {"district": "Pune", "dt_code": "521", "st_nm": "Maharashtra", "st_code": "27", "year": "2011_c"},
      "geometry": {"type": "Polygon", "coordinates": [[[0,0],[4,0],[4,4],[0,4],[0,0]]]}
    },
    {
      "type": "Feature",
      "properties": {"district": "Kolhapur", "st_nm": "Maharashtra", "st_code": "27", "year": "2011_c"},
      "geometry": {"type": "Polygon", "coordinates": [[[4,0],[8,0],[8,4],[4,4],[4,0]]]}
    }
  ]
}
''';

const _multiPolygonWithHole = '''
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "properties": {"district": "Islands", "dt_code": "99", "st_nm": "TestState", "st_code": "10"},
      "geometry": {
        "type": "MultiPolygon",
        "coordinates": [
          [[[0,0],[4,0],[4,4],[0,4],[0,0]], [[1,1],[1,3],[3,3],[3,1],[1,1]]],
          [[[6,0],[8,0],[8,4],[6,4],[6,0]]]
        ]
      }
    }
  ]
}
''';

const _stateOnlyGeoJson = '''
{
  "type": "FeatureCollection",
  "features": [
    {
      "type": "Feature",
      "properties": {"st_nm": "Gujarat", "st_code": "24"},
      "geometry": {"type": "Polygon", "coordinates": [[[0,0],[4,0],[4,4],[0,4],[0,0]]]}
    },
    {
      "type": "Feature",
      "properties": {"name": "Goa", "code": "30"},
      "geometry": {"type": "Polygon", "coordinates": [[[4,0],[8,0],[8,4],[4,4],[4,0]]]}
    }
  ]
}
''';

void main() {
  test('country GeoJSON groups districts by state with counts and codes', () async {
    final data = (await GeographyMapData.decode(utf8.encode(_countryGeoJson)))!;
    expect(data.regions, hasLength(2));

    final maharashtra = data.regions.first;
    expect(maharashtra.isStateGroup, isTrue);
    expect(maharashtra.stateName, 'Maharashtra');
    expect(maharashtra.stateCode, '27');
    expect(maharashtra.districtCount, 2);
    expect(maharashtra.paths, hasLength(2));

    final mizoram = data.regions.last;
    expect(mizoram.isStateGroup, isTrue);
    expect(mizoram.stateName, 'Mizoram');
    expect(mizoram.stateCode, '15');
    expect(mizoram.districtCount, 1);
  });

  test('state GeoJSON keeps individual districts with codes', () async {
    final data = (await GeographyMapData.decode(utf8.encode(_stateGeoJson)))!;
    expect(data.regions, hasLength(2));
    expect(data.regions.first.isStateGroup, isFalse);
    expect(data.regions.first.districtName, 'Pune');
    expect(data.regions.first.districtCode, '521');
    expect(data.regions.first.stateName, 'Maharashtra');
    expect(data.regions.last.districtName, 'Kolhapur');
    expect(data.regions.last.districtCode, isNull);
  });

  test('MultiPolygon keeps holes and disconnected parts in one region', () async {
    final data = (await GeographyMapData.decode(
      utf8.encode(_multiPolygonWithHole),
    ))!;
    final islands = data.regions.single;
    expect(islands.paths, hasLength(2));
    expect(islands.contains(const Offset(0.5, 2)), isTrue);
    expect(islands.contains(const Offset(2, 2)), isFalse);
    expect(islands.contains(const Offset(7, 2)), isTrue);
  });

  test('state-only GeoJSON preserves code without inventing district count', () async {
    final data = (await GeographyMapData.decode(utf8.encode(_stateOnlyGeoJson)))!;
    expect(data.regions, hasLength(2));
    expect(data.regions.first.isStateGroup, isFalse);
    expect(data.regions.first.label, 'Gujarat');
    expect(data.regions.first.stateCode, '24');
    expect(data.regions.first.districtCount, isNull);
    expect(data.regions.last.label, 'Goa');
    expect(data.regions.last.stateCode, '30');
  });

  testWidgets('country map tap shows state card with district count and code', (tester) async {
    final data = await tester.runAsync(
      () => GeographyMapData.decode(utf8.encode(_countryGeoJson)),
    );
    Future<GeographyMapData?> load(String url, CancelToken cancel) async => data;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GeographyMap(url: '/india.geojson', isActive: true, load: load),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final canvas = find.descendant(
      of: find.byType(GeographyMap),
      matching: find.byType(CustomPaint),
    );
    final rect = tester.getRect(canvas);

    // Tap Maharashtra (left 2/3) -> bottom sheet pops up
    await tester.tapAt(rect.centerLeft + Offset(rect.width * 0.2, 0));
    await tester.pumpAndSettle();
    expect(find.text('Maharashtra'), findsOneWidget);
    expect(find.text('2 Districts  •  Code: 27'), findsOneWidget);
    expect(find.byIcon(Icons.location_on), findsOneWidget);

    // Dismiss sheet by tapping outside
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Maharashtra'), findsNothing);

    // Tap Mizoram (right 1/3) -> bottom sheet pops up
    await tester.tapAt(rect.centerRight - Offset(rect.width * 0.1, 0));
    await tester.pumpAndSettle();
    expect(find.text('Mizoram'), findsOneWidget);
    expect(find.text('1 District  •  Code: 15'), findsOneWidget);
  });

  testWidgets('state map tap shows district card with code, state, and badge', (tester) async {
    final data = await tester.runAsync(
      () => GeographyMapData.decode(utf8.encode(_stateGeoJson)),
    );
    Future<GeographyMapData?> load(String url, CancelToken cancel) async => data;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GeographyMap(url: '/mh.geojson', isActive: true, load: load),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final canvas = find.descendant(
      of: find.byType(GeographyMap),
      matching: find.byType(CustomPaint),
    );
    final rect = tester.getRect(canvas);

    // Tap Pune (left half) -> bottom sheet pops up
    await tester.tapAt(rect.centerLeft + Offset(rect.width * 0.25, 0));
    await tester.pumpAndSettle();
    expect(find.text('Pune'), findsOneWidget);
    expect(find.text('District Code: 521  •  Maharashtra'), findsOneWidget);
    expect(find.text('SELECTED'), findsOneWidget);
    expect(find.byIcon(Icons.place), findsOneWidget);

    // Dismiss sheet by tapping outside
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Pune'), findsNothing);

    // Tap Kolhapur (right half, missing dt_code -> '-')
    await tester.tapAt(rect.centerRight - Offset(rect.width * 0.25, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kolhapur'), findsOneWidget);
    expect(find.text('District Code: -  •  Maharashtra'), findsOneWidget);

    // Dismiss sheet clears selection
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Kolhapur'), findsNothing);
  });
}
