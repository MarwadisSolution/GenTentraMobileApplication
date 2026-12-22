import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Tabs/geography_map.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Tabs/geography_map_data.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/country_page_data.dart';

const _shapes = '''
{
  "type":"FeatureCollection",
  "features":[
    {"type":"Feature","properties":{"district":"Islands"},"geometry":{
      "type":"MultiPolygon","coordinates":[
        [[[0,0],[4,0],[4,4],[0,4],[0,0]],[[1,1],[1,3],[3,3],[3,1],[1,1]]],
        [[[6,0],[8,0],[8,4],[6,4],[6,0]]]
      ]
    }},
    {"type":"Feature","geometry":{"type":"Polygon","coordinates":[
      [[4,0],[6,0],[6,4],[4,4],[4,0]]
    ]}}
  ]
}
''';

void main() {
  test('country and state enrichment keep their own geography entries', () {
    final json = {
      'id': 42,
      'geographies': [
        null,
        {'ownerType': 'COUNTRY', 'ownerId': 3, 'map': '/other'},
        {
          'ownerType': 'COUNTRY',
          'ownerId': '42',
          'map': ' https://example.org/country ',
        },
        {'ownerType': 'STATE', 'ownerId': 42, 'map': '/state', 'area': '48 ha'},
      ],
    };
    final country = CountryModel.fromJson(json).copyWith(symbols: const []);
    final state = StateModel.fromJson(
      json,
    ).copyWith(leaders: const []).toCountryModel();
    expect(country.geographies.single.mapUrl, 'https://example.org/country');
    expect(state.geographies.single.mapUrl, '/state');
    expect(state.geographies.single.area, '48 ha');
  });

  testWidgets(
    'missing or invalid map leaves API text and available stats only',
    (tester) async {
      for (final map in [
        null,
        '',
        '  ',
        'null',
        'invalid',
        'file:///local',
        23,
      ]) {
        final profile = StateModel.fromJson({
          'info': 'Unrelated profile description',
          'population': 'Old population',
          'geographies': [
            {
              'map': map,
              'area': '10 mi²',
              'detail': '{"text":"A coastal district","styles":[]}',
              'population': 530,
            },
          ],
        }).toCountryModel();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: CountryGeoPage(country: profile)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('A coastal district', findRichText: true),
          findsOneWidget,
        );
        expect(find.text('10 mi²'), findsOneWidget);
        expect(find.text('530'), findsOneWidget);
        expect(find.text('Old population'), findsNothing);
        expect(find.text('REGISTRATION CODE'), findsNothing);
        expect(find.byType(GeographyMap), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      }
    },
  );

  testWidgets(
    'country tab uses API maps and clears them when switching to an empty profile',
    (tester) async {
      Future<void> show(CountryModel country) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CountryPageData.buildTabContent(
              index: 2,
              country: country,
              isActive: false,
            ),
          ),
        ),
      );
      await show(
        CountryModel.fromJson({
          'geographies': [
            {'map': '/api/media/first', 'registrationCode': 'A1'},
            {'map': '/api/media/second'},
          ],
        }),
      );
      expect(find.text('A1'), findsOneWidget);
      final maps = tester.widgetList<GeographyMap>(find.byType(GeographyMap));
      expect(maps.map((m) => m.url), ['/api/media/first', '/api/media/second']);
      expect(maps.every((m) => !m.isActive), isTrue);

      await show(CountryModel.fromJson({'info': 'No geographic data'}));
      expect(find.byType(GeographyMap), findsNothing);
      expect(tester.getSize(find.byType(CountryGeoPage)).height, 0);
    },
  );

  test(
    'GeoJSON preserves multipart regions, holes and unnamed polygons',
    () async {
      final data = (await GeographyMapData.decode(utf8.encode(_shapes)))!;
      expect(data.regions, hasLength(2));
      final islands = data.regions.first;
      expect(islands.label, 'Islands');
      expect(islands.path.contains(const Offset(0.5, 2)), isTrue);
      expect(islands.path.contains(const Offset(2, 2)), isFalse);
      expect(islands.path.contains(const Offset(7, 2)), isTrue);
      expect(data.regions.last.path.contains(const Offset(5, 2)), isTrue);
    },
  );

  test('boundaries crossing the date line stay together', () async {
    const source = '''
      {"type":"Polygon","coordinates":[
        [[179,-1],[-179,-1],[-179,1],[179,1],[179,-1]]
      ]}
    ''';
    final data = await GeographyMapData.decode(utf8.encode(source));
    expect(data!.size, const Size(2, 2));
    expect(data.regions.single.path.contains(const Offset(1, 1)), isTrue);
  });

  test('empty or unusable geometry has no drawing', () async {
    for (final source in [
      '',
      '{"type":"FeatureCollection","features":[]}',
      '{"type":"Polygon","coordinates":[[[1,2],[1,2],[1,2]]]}',
      '{"type":"Polygon","coordinates":[[[4,1],null,[1,5]]]}',
    ]) {
      expect(await GeographyMapData.decode(utf8.encode(source)), isNull);
    }
  });

  testWidgets(
    'maps load on demand, remain interactive and collapse on failure',
    (tester) async {
      final data = await tester.runAsync(
        () => GeographyMapData.decode(utf8.encode(_shapes)),
      );
      final requests = <String>[];
      final pending = Completer<GeographyMapData?>();
      late CancelToken token;
      Future<GeographyMapData?> load(String url, CancelToken cancel) async {
        requests.add(url);
        if (url == '/broken') throw const FormatException();
        if (url == '/pending') {
          token = cancel;
          return pending.future;
        }
        return data;
      }

      Future<void> show(String url, {bool active = true}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: GeographyMap(url: url, isActive: active, load: load),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final map = find.byType(GeographyMap);
      await show('/valid', active: false);
      expect(requests, isEmpty);
      await show('/valid');
      await show('/valid', active: false);
      await show('/valid');
      expect(requests, ['/valid']);
      final rect = tester.getRect(map);
      await tester.tapAt(rect.centerRight - Offset(rect.width / 8, 0));
      await tester.pumpAndSettle();
      expect(find.text('Islands'), findsOneWidget);

      await show('/pending');
      expect(tester.getSize(map).height, 0);
      await show('/broken');
      expect(token.isCancelled, isTrue);
      pending.complete(data);
      await tester.pumpAndSettle();
      expect(tester.getSize(map).height, 0);
      expect(find.text('Islands'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
