import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/add_event.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/apis.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_bloc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_event.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/full_event_desc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/reusable_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final (withBackground, withGallery) in [
    (false, false),
    (true, false),
    (true, true),
  ]) {
    testWidgets(
      'Politician previews a draft (background: $withBackground, gallery: $withGallery)',
      (tester) async {
        const imagePath = 'Assets/appLogo.png';
        const backgroundPath = 'Assets/CountryPage/indian_flag.png';
        final background = File(backgroundPath).absolute;
        SharedPreferences.setMockInitialValues({
          if (!withBackground) 'cached_profile': '{"avatarUrl":"$imagePath"}',
        });
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 820);
        tester.view.padding = const FakeViewPadding(top: 28);
        addTearDown(tester.view.reset);
        final bloc = EventsBloc(EventApis());
        addTearDown(bloc.close);
        await tester.pumpWidget(
          MaterialApp(
            // Keep the wide Ahem test font within the form's fixed buttons.
            // The preview route uses the normal text scale.
            home: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 0.5,
              child: BlocProvider.value(
                value: bloc,
                child: const AddEvent(
                  partyId: 0,
                  fromWhichPage: 'Politician',
                  isPolitician: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Town hall');
        await tester.enterText(find.byType(TextField).at(1), 'Meet and greet');
        bloc.add(JoiningButtonEvent(true));
        if (withBackground) {
          final context = tester.element(find.byType(AddEvent));
          await tester.runAsync(
            () => precacheImage(FileImage(background), context),
          );
          bloc.add(BackgroundImageFileEvent(background));
        }
        if (withGallery) {
          bloc.add(AddImageEvent([File(imagePath).absolute]));
        }
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('PREVIEW'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('PREVIEW'));
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(FullEventDesc)),
          Offset.zero & tester.view.physicalSize,
        );
        expect(find.text('Town hall'), findsOneWidget);
        expect(find.text('Meet and greet'), findsOneWidget);
        expect(find.text('JOIN'), findsOneWidget);
        final card = tester.widget<ReusableEventCard>(
          find.byType(ReusableEventCard),
        );
        expect(card.isAdmin || card.isPolitician, isFalse);
        expect(card.onJoin, isNull);
        expect(card.onShare, isNull);
        final draft = tester
            .widget<FullEventDesc>(find.byType(FullEventDesc))
            .eventData;
        expect(draft.author?.photoUrl, withBackground ? isNull : imagePath);
        final cardRect = tester.getRect(find.byType(ReusableEventCard));
        final aboutRect = tester.getRect(find.text('Meet and greet'));
        if (withBackground) {
          final header = find.image(FileImage(background));
          expect(header, findsOneWidget);
          final rect = tester.getRect(header);
          expect(rect.topLeft, Offset.zero);
          expect(rect.width, tester.view.physicalSize.width);
          expect(rect.bottom, greaterThan(cardRect.top));
          final raw = tester.widget<RawImage>(
            find.descendant(of: header, matching: find.byType(RawImage)),
          );
          expect(raw.image, isNotNull);
          expect(raw.fit, BoxFit.cover);
        }
        if (withGallery) {
          final photos = find.byWidgetPredicate(
            (w) => w is Image && w.image is FileImage,
          );
          expect(photos, findsNWidgets(2));
          await tester.tap(photos.last);
          await tester.pumpAndSettle();
          expect(find.byType(InteractiveViewer), findsOneWidget);
          expect(photos, findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
        } else {
          expect(find.text('Event Photos'), findsNothing);
        }

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AddEvent), findsOneWidget);
        expect(find.text('Town hall'), findsOneWidget);
        expect(find.text('Meet and greet'), findsOneWidget);

        // Compare the preview with the normal Events tab detail layout.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FullEventDesc(
                eventData: draft.copyWith(
                  id: 10,
                  bgImageUrl: withBackground ? backgroundPath : null,
                  medias: const [],
                ),
                partyId: 0,
                fromWhichPage: 'Party',
                isAdmin: false,
                isPolitician: false,
                useParentEventsBloc: false,
                useSoftJoinedStyle: true,
                isFullScreen: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(ReusableEventCard)), cardRect);
        expect(tester.getRect(find.text('Meet and greet')), aboutRect);
        final live = tester.widget<ReusableEventCard>(
          find.byType(ReusableEventCard),
        );
        expect(live.onJoin, isNotNull);
        expect(live.onShare, isNotNull);
      },
    );
  }
}
