import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/apis.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_bloc.dart';
import 'package:gen_tentra_mobile_application/EventPage/ElectionPage_Modal.dart';
import 'package:gen_tentra_mobile_application/EventPage/Reusable_Functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PosterApi extends EventApis {
  final List<EventModel> events;

  _PosterApi(this.events);

  @override
  Future<EventPaginationResponse> getTheEvents({
    int? partyId,
    int? politicianId,
    required int page,
    required int size,
  }) async => EventPaginationResponse(
    items: events,
    page: page,
    size: size,
    totalItems: events.length,
    totalPages: 1,
    hasNext: false,
  );
}

void main() {
  final events = [
    EventModel(
      id: 1,
      kind: 'PUBLIC',
      title: 'Town hall',
      eventFrom: DateTime(2099, 1, 31),
      timeFrom: const TimeOfDay(hour: 11, minute: 4),
      bgImageUrl: 'Assets/CountryPage/indian_flag.png',
      displayJoinButton: true,
      attendeeCount: 1,
    ),
    EventModel(
      id: 2,
      kind: 'PUBLIC',
      title: 'Meetup',
      eventFrom: DateTime(2026, 12, 18),
      timeFrom: const TimeOfDay(hour: 22, minute: 5),
      address: Address(addressText: 'FC Road'),
      bgImageUrl: 'Assets/appLogo.png',
      displayJoinButton: false,
    ),
    EventModel(
      id: 3,
      kind: 'PUBLIC',
      title: 'Neighbourhood planning and community development meeting ' * 3,
      eventFrom: DateTime(2099, 6, 1),
      address: Address(addressText: 'Meeting room, community centre ' * 4),
      bgImageUrl: 'Assets/appLogo.png',
      displayJoinButton: true,
      isRequestorAttending: true,
      attendeeCount: 5,
    ),
    EventModel(id: 4, kind: 'PUBLIC', title: 'No poster'),
  ];

  for (final partyTab in [true, false]) {
    final screen = partyTab ? 'Party Events tab' : 'Events page';
    testWidgets('$screen keeps cards the same size and position on posters', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final controller = ScrollController();
      final bloc = EventsBloc(_PosterApi(events));
      addTearDown(controller.dispose);
      addTearDown(bloc.close);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (size, scale) in const [
        (Size(360, 880), 1.0),
        (Size(320, 640), 1.0),
        (Size(412, 820), 1.5),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                controller: controller,
                child: partyTab
                    ? BlocProvider.value(
                        value: bloc,
                        child: EventTab(scrollController: controller),
                      )
                    : Column(
                        children: [
                          for (final event in events)
                            EventPageCardItem(
                              eventData: event,
                              canManage: event.id == 3,
                              isPolitician: false,
                              isJoining: false,
                              onTap: () {},
                              onShare: () {},
                              onJoin: () {},
                              onEdit: () {},
                              onDelete: () {},
                            ),
                        ],
                      ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('JOIN'), findsOneWidget);
        expect(find.text('JOINED'), findsOneWidget);
        final cards = find.byWidgetPredicate(
          (w) => w is Material && w.type == MaterialType.card,
        );
        final posters = find.byType(Image);
        expect(cards, findsNWidgets(events.length));
        expect(posters, findsNWidgets(3));
        expect(
          tester.getSize(cards.last).width,
          greaterThan(tester.getSize(cards.first).width),
        );
        final firstPoster = tester.getRect(posters.first);
        final firstCard = tester
            .getRect(cards.first)
            .shift(-firstPoster.topLeft);
        expect(firstCard.left, greaterThan(0));
        expect(firstCard.top, greaterThan(0));
        for (var i = 1; i < posters.evaluate().length; i++) {
          final poster = tester.getRect(posters.at(i));
          final card = tester.getRect(cards.at(i)).shift(-poster.topLeft);
          expect(card, rectMoreOrLessEquals(firstCard));
          expect(poster.width, closeTo(firstPoster.width, 0.01));
          expect(poster.height, closeTo(firstPoster.height, 0.01));
          expect(poster.width - card.right, closeTo(card.left, 0.01));
          expect(poster.height - card.bottom, closeTo(card.left, 0.01));
        }
      }
    });
  }
}
