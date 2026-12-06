import 'package:flutter/material.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Tabs/info_tab.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Tabs/geographic_tab.dart';
import 'package:gen_tentra_mobile_application/CountryPage/StateProfile/Tabs/state_info_tab.dart';
import 'package:gen_tentra_mobile_application/CountryPage/StateProfile/state_model.dart';
import 'package:gen_tentra_mobile_application/CountryPage/reusable_functions.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Tabs/IndiaMap/india_map_widget.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/CountryPage/country_api.dart';
import 'package:gen_tentra_mobile_application/CountryPage/country_model.dart';

void main() {
  testWidgets(
    'the orange button tracks every movement between frames and remains tappable',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [DraggableProfileButton(onTap: () => taps++)],
            ),
          ),
        ),
      );
      final button = find.descendant(
        of: find.byType(DraggableProfileButton),
        matching: find.byType(GestureDetector),
      );
      final start = tester.getCenter(button);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(-30, -30));
      await tester.pump();
      final before = tester.getCenter(button);
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(-8, -4));
      }
      await tester.pump();
      expect(tester.getCenter(button), before + const Offset(-32, -16));
      await gesture.up();
      await tester.tap(button);
      expect(taps, 1);
    },
  );

  testWidgets(
    'a map state tap shows the selected state without an exploration action',
    (tester) async {
      await tester.runAsync(IndiaMapParser.load);
      GeoState? selection;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: IndiaMapWidget(
                onStateSelected: (state) => selection = state,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final canvas = find
          .descendant(
            of: find.byType(IndiaMapWidget),
            matching: find.byType(GestureDetector),
          )
          .first;
      await tester.tap(canvas);
      await tester.pump();
      expect(selection, isNotNull);
      expect(find.text(selection!.name), findsOneWidget);
      expect(find.text('Explore State'), findsNothing);
    },
  );

  test('post history uses year ranges and badges only active terms', () {
    for (final role in ['President', 'Prime Minister', 'Chief Minister']) {
      final fields = {'title': role, 'validFrom': '2022-08-15'};
      final former = NationalLeader.fromJson({
        ...fields,
        'validTo': '2024-12-05',
        'badge': role,
      });
      final active = NationalLeader.fromJson({...fields, 'current': true});
      expect(former.badge, isEmpty);
      expect(former.tenure, '2022 - 2024');
      expect(active.badge, NationalLeader.currentBadge(role));
      expect(active.tenure, '2022 - Present');
      expect(
        NationalLeader.fromJson({...fields, 'badge': role}).badge,
        isEmpty,
      );
      expect(
        NationalLeader.fromJson({
          ...fields,
          'validTo': null,
          'current': false,
        }).badge,
        isEmpty,
      );
    }
  });

  testWidgets(
    'only named incumbents are badged and empty offices are omitted',
    (tester) async {
      final records = [
        {
          'name': 'Prior holder',
          'startDate': '2018-03-07',
          'endDate': '2022-03-07',
        },
        {'name': 'Incumbent', 'startDate': '2022-03-07'},
      ];
      final country = CountryModel.fromJson({
        'name': 'Test country',
        'president': 'Incumbent',
        'govPosts': [
          {'title': 'President', 'posts': records},
          {
            'title': 'Home Minister',
            'posts': [
              {'holderName': '  '},
            ],
          },
        ],
      });
      final state = StateModel.fromJson({
        'chiefMinister': 'Incumbent',
        'govPosts': [
          {'title': 'Chief Minister', 'posts': records},
        ],
      });
      for (final entry in [
        (CountryInfoPage(country: country), 'Current President'),
        (StateInfoPage(state: state), 'Current CM'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: entry.$1)),
          ),
        );
        expect(find.text(entry.$2, skipOffstage: false), findsOneWidget);
        expect(
          find.text('2022 - Present', skipOffstage: false),
          findsOneWidget,
        );
        expect(find.text('HOME MINISTER', skipOffstage: false), findsNothing);
        expect(
          find.text('OTHER CABINET MINISTERS', skipOffstage: false),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'Show Less and Show More change a single long geographic paragraph',
    (tester) async {
      final description = List.filled(30, 'Geographic description.').join(' ');
      final country = CountryModel.fromJson({
        'geographicDescription': description,
      });
      Widget page() => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: CountryGeoPage(country: country)),
        ),
      );
      await tester.pumpWidget(page());
      expect(find.text(description, findRichText: true), findsOneWidget);
      await tester.ensureVisible(find.text('SHOW LESS'));
      await tester.tap(find.text('SHOW LESS'));
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(find.text(description, findRichText: true), findsNothing);
      await tester.tap(find.text('SHOW MORE'));
      await tester.pump();
      expect(find.text(description, findRichText: true), findsOneWidget);
    },
  );

  testWidgets(
    'Home Minister and the cabinet grid both render their backend portraits',
    (tester) async {
      final country = CountryModel.fromJson({
        'name': 'Test country',
        'govPosts': [
          for (final office in ['Home Minister', 'Cabinet Minister'])
            {
              'title': office,
              'posts': [
                {
                  'holderName': office,
                  'holderImageUrl': '/uploads/$office.jpg',
                },
              ],
            },
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CountryInfoPage(country: country),
            ),
          ),
        ),
      );
      expect(find.text('HOME MINISTER', skipOffstage: false), findsOneWidget);
      expect(
        find.text('OTHER CABINET MINISTERS', skipOffstage: false),
        findsOneWidget,
      );
      final portraits = tester.widgetList<CivicPortrait>(
        find.byType(CivicPortrait, skipOffstage: false),
      );
      expect(
        portraits.map((p) => p.path),
        containsAll([
          '/uploads/Home Minister.jpg',
          '/uploads/Cabinet Minister.jpg',
        ]),
      );
    },
  );

  test(
    'country keeps office groups and holders with and without portraits',
    () {
      final country = CountryModel.fromJson({
        'govPosts': [
          {
            'title': 'Cabinet Minister',
            'posts': [
              {
                'holderName': 'Current holder',
                'holderImageUrl': '/uploads/portrait.jpg',
              },
              {'holderName': 'Former holder'},
            ],
          },
        ],
      });
      expect(country.leaders.map((p) => p.name), [
        'Current holder',
        'Former holder',
      ]);
      expect(country.leaders.first.title, 'Cabinet Minister');
      expect(country.leaders.first.imageUrl, '/uploads/portrait.jpg');
      expect(country.leaders.last.imageUrl, isEmpty);
    },
  );

  test(
    'state resolves career rows to the holder portrait on the post detail',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            dynamic data = [];
            if (request.path.endsWith('/states/7')) {
              data = {'id': 7, 'name': 'Test state'};
            } else if (request.path.endsWith('/gov-posts')) {
              expect(request.queryParameters['stateId'], 7);
              data = {
                'items': [
                  {
                    'id': 42,
                    'govpost': 'Chief Minister',
                    'name': 'Office holder',
                  },
                ],
                'hasNext': false,
              };
            } else if (request.path.endsWith('/gov-posts/42')) {
              data = {
                'holder': {'avatarUrl': '/media/holder.jpg'},
              };
            }
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {'data': data},
              ),
            );
          },
        ),
      );
      final state = await CountryProfileRepository(
        dio: dio,
      ).fetchStateProfile(7);
      expect(state.leaders.single.name, 'Office holder');
      expect(state.leaders.single.imageUrl, '/media/holder.jpg');
    },
  );

  test('fetchCountryProfile throws when API fails without hardcoded fallback', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.reject(
            DioException(
              requestOptions: request,
              type: DioExceptionType.connectionError,
              message: 'Network error',
            ),
          );
        },
      ),
    );
    await expectLater(
      CountryProfileRepository(dio: dio).fetchCountryProfile(
        countryId: 13,
      ),
      throwsA(isA<Exception>()),
    );
  });
}
