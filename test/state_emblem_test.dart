import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Country_page_data.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/reusable_functions.dart'
    show api;

Future<void> showState(WidgetTester tester, Map<String, dynamic> data) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CountryFlagPage.forState(
            state: StateModel.fromJson({'id': 42, ...data}),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('an empty state profile never requests replacement symbols', () async {
    final dio = Dio();
    final requests = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final path = options.uri.path;
          requests.add(path);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'success': true,
                'data': path.endsWith('/states/42')
                    ? {'id': 42, 'symbols': []}
                    : [],
              },
            ),
          );
        },
      ),
    );

    final profile = await CountryProfileRepository(
      dio: dio,
    ).fetchStateProfile(42);
    expect(requests, contains('/api/v1/civic/states/42'));
    expect(requests, isNot(contains('/api/v1/civic/symbols')));
    expect(profile.symbols, isEmpty);
    expect(profile.symbolInfo, isNull);
  });

  testWidgets(
    'absent fields, unrelated values and blank rich text stay hidden',
    (tester) async {
      await showState(tester, {
        'name': 'Example state',
        'info': 'General information',
        'cultureAndTradition': 'Unrelated text',
        'symbolInfo': '{"text":"   ","styles":[]}',
        'symbols': [
          {
            'kind': 'FLAG',
            'label': 'null',
            'description': '-',
            'urls': [' ', null],
          },
          {'kind': 'EMBLEM', 'description': '{"text":"","styles":[]}'},
          {
            'kind': 'FLAG',
            'name': 'Other name',
            'info': 'Other info',
            'imageUrl': '/other.jpg',
          },
          {'type': 'EMBLEM', 'label': 'Missing kind'},
          {
            'kind': 'FLAG',
            'urls': [
              'file:///tmp/file.png',
              'invalid',
              'ftp://example.org/file.png',
            ],
          },
        ],
      });
      expect(tester.getSize(find.byType(CountryFlagPage)).height, 0);
      expect(find.byType(Image), findsNothing);
      expect(find.byType(Icon), findsNothing);
    },
  );

  testWidgets('only the selected state’s own flag and emblem are shown', (
    tester,
  ) async {
    await showState(tester, {
      'symbolInfo': '{"text":"Profile intro","styles":[]}',
      'symbols': [
        {
          'ownerType': 'STATE',
          'ownerId': '42',
          'kind': 'STATE_EMBLEM',
          'label': 'API caption',
        },
        {'kind': 'flag', 'description': 'Flag description'},
        {
          'ownerType': 'COUNTRY',
          'ownerId': 42,
          'kind': 'EMBLEM',
          'label': 'Country',
        },
        {'ownerId': 99, 'kind': 'FLAG', 'label': 'Another state'},
        {'kind': 'NATIONAL_FLAG', 'label': 'National'},
        {'kind': 'MAP', 'label': 'Map'},
      ],
    });
    expect(find.text('Profile intro', findRichText: true), findsOneWidget);
    expect(find.text('API caption'), findsOneWidget);
    expect(find.text('Flag description', findRichText: true), findsOneWidget);
    expect(find.byType(RichText), findsNWidgets(3));
    expect(find.byType(Image), findsNothing);

    await showState(tester, {});
    expect(tester.getSize(find.byType(CountryFlagPage)).height, 0);
    expect(find.byType(RichText), findsNothing);
  });

  testWidgets('broken images leave no placeholder and keep their API caption', (
    tester,
  ) async {
    // The Flutter test HTTP client returns 400 for all image requests.
    await showState(tester, {
      'symbols': [
        {
          'kind': 'STATE_FLAG',
          'urls': ['/media/first.png', 'https://example.org/second.png'],
          'label': 'Supplied caption',
        },
      ],
    });
    await tester.pumpAndSettle();
    final urls = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as NetworkImage).url);
    expect(urls, ['$api/media/first.png', 'https://example.org/second.png']);
    expect(find.text('Supplied caption'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
    expect(find.byType(RawImage), findsNothing);
    for (final image in find.byType(Image).evaluate()) {
      expect(image.size?.height, 0);
    }
  });

  testWidgets(
    'country symbolInfo appears above the flag after profile loading',
    (tester) async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final path = options.uri.path;
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': switch (path) {
                    '/api/v1/civic/countries/13' => {
                      'id': 13,
                      'info': 'General country information',
                      'symbolInfo':
                          '{"text":"Symbol introduction","styles":[]}',
                    },
                    '/api/v1/civic/symbols' => [
                      {
                        'kind': 'FLAG',
                        'description': 'Flag details',
                        'label': 'Flag caption',
                      },
                    ],
                    _ => [],
                  },
                },
              ),
            );
          },
        ),
      );
      final repository = CountryProfileRepository(dio: dio);
      final country = await tester.runAsync(
        () => repository.fetchCountryProfile(countryId: 13),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CountryPageData.buildTabContent(index: 1, country: country!),
          ),
        ),
      );
      final intro = find.text('Symbol introduction', findRichText: true);
      final details = find.text('Flag details', findRichText: true);
      expect(intro, findsOneWidget);
      expect(
        tester.getBottomLeft(intro).dy,
        lessThan(tester.getTopLeft(details).dy),
      );
      expect(find.text('Flag caption'), findsOneWidget);
      expect(
        find.text('General country information', findRichText: true),
        findsNothing,
      );
    },
  );

  testWidgets('the country introduction can stand alone and be cleared', (
    tester,
  ) async {
    for (final value in ['Intro only', null, '  ', '{"text":"","styles":[]}']) {
      final country = CountryModel.fromJson({
        'id': 13,
        'symbolInfo': value,
        'info': 'Unrelated content',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CountryFlagPage(country: country),
            ),
          ),
        ),
      );
      if (value == 'Intro only') {
        expect(find.text('Intro only', findRichText: true), findsOneWidget);
      } else {
        expect(tester.getSize(find.byType(CountryFlagPage)).height, 0);
      }
    }
  });

  testWidgets('rich-text objects display their text on both symbol tabs', (
    tester,
  ) async {
    final profile = {
      'id': 13,
      'symbolInfo': {
        'text': 'Formatted intro',
        'styles': [
          {'start': 0, 'end': 9, 'bold': true},
        ],
      },
    };
    await showState(tester, profile);
    expect(find.text('Formatted intro', findRichText: true), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CountryFlagPage(country: CountryModel.fromJson(profile)),
        ),
      ),
    );
    expect(find.text('Formatted intro', findRichText: true), findsOneWidget);
  });

  testWidgets('country flag data retains its own API field mapping', (
    tester,
  ) async {
    final country = CountryModel.fromJson({
      'id': 8,
      'nationalSymbols': [
        {'type': 'NATIONAL_FLAG', 'title': 'Country flag'},
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CountryFlagPage(country: country)),
      ),
    );
    expect(find.text('Country flag'), findsOneWidget);
  });
}
