import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/EventPage/ElectionPage.dart';
import 'package:gen_tentra_mobile_application/EventPage/ElectionPage_Data.dart';
import 'package:gen_tentra_mobile_application/EventPage/Reusable_Functions.dart';
import 'package:gen_tentra_mobile_application/Login Page/Refresh Token/refresh_token.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const statusBarHeight = 28.0;
  final tabs = find.byType(EventTabStrip);
  final calendar = find.byType(EventCalendarFilter);

  Future<List<int>> openEvents(
    WidgetTester tester,
    TargetPlatform platform, {
    required int count,
  }) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: statusBarHeight);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    SharedPreferences.setMockInitialValues({
      'role': 'ROLE_PARTY_ADMIN',
      'AdminOfParty': 20,
      'userId': '1',
    });
    final pages = <int>[];
    final stub = InterceptorsWrapper(
      onRequest: (request, handler) {
        final isMyTab = request.queryParameters.containsKey('partyId');
        final page = request.queryParameters['page'] as int;
        if (!isMyTab) pages.add(page);
        handler.resolve(
          Response(
            requestOptions: request,
            statusCode: 200,
            data: {
              'data': {
                'items': List.generate(
                  isMyTab ? 0 : count,
                  (i) => {
                    'id': page * count + i + 1,
                    'eventTitle': 'Event $i',
                    'eventFrom': DateTime.now().toIso8601String(),
                    'eventTo': DateTime.now()
                        .add(const Duration(days: 1))
                        .toIso8601String(),
                    'timeFrom': '10:00:00',
                  },
                ),
                'hasNext': !isMyTab && count > 1 && page == 0,
              },
            },
          ),
        );
      },
    );
    apiClient.interceptors.insert(0, stub);
    addTearDown(() => apiClient.interceptors.remove(stub));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform, useMaterial3: true),
        home: EventPage(scaffoldKey: GlobalKey<ScaffoldState>()),
      ),
    );
    await tester.pumpAndSettle();
    expect(pages, [0]);
    expect(find.text(EventsPageData.title).hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(tabs).dy, greaterThan(statusBarHeight));
    return pages;
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('Swiping the calendar hides it with one event on $platform', (
      tester,
    ) async {
      await openEvents(tester, platform, count: 1);
      await tester.drag(calendar, const Offset(0, -260));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      expect(find.text('Event 0').hitTestable(), findsOneWidget);
      await tester.drag(tabs, const Offset(-160, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text(EventsPageData.pastEventsTab));
      await tester.pumpAndSettle();
      expect(find.text(EventsPageData.noPastEventsFound), findsOneWidget);
      expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      await tester.drag(tabs, const Offset(0, 230));
      await tester.pumpAndSettle();
      expect(calendar.hitTestable(), findsOneWidget);
    });

    testWidgets('Tabs stay pinned while event cards scroll on $platform', (
      tester,
    ) async {
      final pages = await openEvents(tester, platform, count: 10);
      expect(find.text('Event 0'), findsOneWidget);
      await tester.dragFrom(const Offset(190, 570), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      expect(calendar.hitTestable(), findsNothing);
      expect(find.text(EventsPageData.title).hitTestable(), findsNothing);
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);
      for (int i = 0; i < 6 && pages.length == 1; i++) {
        await tester.dragFrom(const Offset(190, 600), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      }
      expect(pages, [0, 1]);
      await tester.tap(find.text(EventsPageData.myEventsTab));
      await tester.pumpAndSettle();
      expect(find.text(EventsPageData.noEventsFound), findsOneWidget);
      expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      await tester.dragFrom(const Offset(190, 300), const Offset(0, 250));
      await tester.pumpAndSettle();
      expect(calendar.hitTestable(), findsOneWidget);
    });

    testWidgets('Empty events collapse and still refresh on $platform', (
      tester,
    ) async {
      final pages = await openEvents(tester, platform, count: 0);
      final message = find.text(EventsPageData.noEventsFound);
      expect(message, findsOneWidget);
      await tester.dragFrom(const Offset(190, 600), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(tabs).dy, closeTo(statusBarHeight, 0.1));
      final before = tester.getRect(message);
      final drag = await tester.startGesture(before.center);
      await drag.moveBy(const Offset(0, -35));
      await drag.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(message), before);
      await drag.up();
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(190, 290), const Offset(0, 215));
      await tester.pumpAndSettle();
      expect(calendar.hitTestable(), findsOneWidget);
      expect(pages, [0]);
      await tester.dragFrom(const Offset(190, 310), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(pages, [0, 0]);
    });
  }
}
