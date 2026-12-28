// import 'package:dio/dio.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:gen_tentra_mobile_application/ElectionPage/ElectionPage.dart';
// import 'package:gen_tentra_mobile_application/EventPage/EventPage.dart';
// import 'package:gen_tentra_mobile_application/EventPage/EventPage_Data.dart';
// import 'package:gen_tentra_mobile_application/EventPage/Reusable_Functions.dart';
// import 'package:gen_tentra_mobile_application/Login%20Page/Refresh%20Token/refresh_token.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// void main() {
//   setUp(() {
//     final mock = InterceptorsWrapper(
//       onRequest: (options, handler) => handler.resolve(
//         Response(
//           requestOptions: options,
//           statusCode: 200,
//           data: {
//             'data': {'items': [], 'elections': []},
//           },
//         ),
//       ),
//     );
//     apiClient.interceptors.insert(0, mock);
//     addTearDown(() => apiClient.interceptors.remove(mock));
//   });
//
//   testWidgets('empty events show All Dates only in the calendar', (
//     tester,
//   ) async {
//     tester.view.devicePixelRatio = 1;
//     tester.view.physicalSize = const Size(390, 844);
//     addTearDown(tester.view.reset);
//     SharedPreferences.setMockInitialValues({
//       'userId': '1',
//       'role': 'ROLE_USER',
//     });
//     await tester.pumpWidget(
//       MaterialApp(home: EventPage(scaffoldKey: GlobalKey<ScaffoldState>())),
//     );
//     await tester.pumpAndSettle();
//
//     final allDates = find.text('All Dates');
//     expect(find.text(EventsPageData.noEventsFound), findsOneWidget);
//     expect(allDates, findsOneWidget);
//     expect(
//       find.descendant(of: find.byType(EventCalendarFilter), matching: allDates),
//       findsOneWidget,
//     );
//
//     await tester.tap(allDates);
//     await tester.pumpAndSettle();
//     expect(allDates, findsNothing);
//     expect(find.text('Today'), findsOneWidget);
//     await tester.tap(find.text('Today'));
//     await tester.pumpAndSettle();
//     expect(allDates, findsOneWidget);
//     expect(find.byType(Tab), findsNWidgets(2));
//     await tester.tap(find.text('PAST EVENTS'));
//     await tester.pumpAndSettle();
//     expect(find.text(EventsPageData.noPastEventsFound), findsOneWidget);
//   });
//
//   testWidgets('Events tabs match Elections with My Events enabled', (
//     tester,
//   ) async {
//     tester.view.devicePixelRatio = 2;
//     tester.view.physicalSize = const Size(738, 1600);
//     addTearDown(tester.view.reset);
//     SharedPreferences.setMockInitialValues({
//       'userId': '1',
//       'role': 'ROLE_POLITICIAN',
//       'politicianId': '2',
//     });
//     Future<void> show(Widget page) async {
//       await tester.pumpWidget(MaterialApp(home: page));
//       await tester.pumpAndSettle();
//     }
//
//     TextStyle styleOf(String label) =>
//         DefaultTextStyle.of(tester.element(find.text(label))).style;
//     final bar = find.byType(TabBar);
//     await show(ElectionPage(scaffoldKey: GlobalKey<ScaffoldState>()));
//     final active = styleOf('UPCOMING');
//     final inactive = styleOf('PAST/RESULT');
//     final height = tester.getSize(bar).height;
//     final left = tester.getTopLeft(find.text('UPCOMING')).dx;
//
//     await show(EventPage(scaffoldKey: GlobalKey<ScaffoldState>()));
//     expect(find.byType(Tab), findsNWidgets(3));
//     expect(styleOf('ALL EVENTS'), active);
//     expect(styleOf('MY EVENTS'), inactive);
//     expect(styleOf('PAST EVENTS'), inactive);
//     expect(tester.getSize(bar).height, height);
//     expect(tester.getTopLeft(find.text('ALL EVENTS')).dx, left);
//     expect(tester.widget<TabBar>(bar).indicatorSize, TabBarIndicatorSize.label);
//     await tester.tap(find.text('MY EVENTS'));
//     await tester.pumpAndSettle();
//     expect(styleOf('MY EVENTS'), active);
//     expect(styleOf('ALL EVENTS'), inactive);
//   });
// }
