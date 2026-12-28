import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Favourite/favourite_page.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Refresh%20Token/refresh_token.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/Bottom%20Navigation/bloc_conde_in_one_navigation.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/Bottom%20Navigation/bottom_navigation_page.dart';

void main() {
  final requests = <String>[];
  var itemCount = 0;

  setUp(() {
    requests.clear();
    final mock = InterceptorsWrapper(
      onRequest: (options, handler) {
        final type = options.uri.queryParameters['targetType']!;
        requests.add(type);
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'success': true,
              'data': [
                for (var i = 1; i <= itemCount; i++)
                  {
                    'targetId': i,
                    'meta': {'title': 'Name $i', 'partyInitial': 'P$i'},
                  },
              ],
            },
          ),
        );
      },
    );
    apiClient.interceptors.insert(0, mock);
    addTearDown(() => apiClient.interceptors.remove(mock));
  });

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final key = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => BottomNavBloc()..add(SelectBottomNavItemEvent(1)),
          child: Scaffold(
            key: key,
            body: FavouritePage(
              scaffoldKey: key,
              bottomNavigationBar: const BottomNavigationPage(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('header and navigation scroll with the favourites', (
    tester,
  ) async {
    itemCount = 9;
    await show(tester, const Size(360, 736));
    final title = find.text('MY FAVOURITE').hitTestable();
    final menu = find.byIcon(Icons.menu).hitTestable();
    final navigation = find.byType(BottomNavigationPage).hitTestable();
    expect(title, findsOneWidget);
    expect(menu, findsOneWidget);
    expect(navigation, findsNothing);

    await tester.drag(title, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(menu, findsNothing);
    expect(find.text("My Favorite Party's").hitTestable(), findsNothing);
    expect(navigation, findsOneWidget);

    await tester.drag(navigation, const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(menu, findsOneWidget);
    expect(navigation, findsNothing);
  });

  testWidgets('dragging over cards reaches expanded states above navigation', (
    tester,
  ) async {
    itemCount = 9;
    const size = Size(360, 736);
    await show(tester, size);
    expect(find.text('P5'), findsOneWidget);
    expect(find.text('P6'), findsNothing);
    expect(find.byType(Scrollable), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Favorite').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text('Name 9').hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Name 9')).dy,
      lessThan(tester.getTopLeft(find.byType(BottomNavigationPage)).dy),
    );
  });

  testWidgets('pull to refresh works when the page fits on screen', (
    tester,
  ) async {
    itemCount = 1;
    await show(tester, const Size(360, 900));
    expect(requests, hasLength(3));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(requests, hasLength(6));
  });

  testWidgets('a tablet grid fits its columns as it scrolls', (tester) async {
    itemCount = 6;
    await show(tester, const Size(800, 1024));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Name 3').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
