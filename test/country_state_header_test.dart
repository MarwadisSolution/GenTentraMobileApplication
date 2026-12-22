import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Country_screen.dart';

void main() {
  testWidgets('country and state titles stay centered beside the back arrow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in const [Size(320, 640), Size(390, 844), Size(844, 390)]) {
      tester.view.physicalSize = size;
      final top = size.width > size.height ? 0.0 : 36.0;
      Offset? previous;
      for (final name in ['India', 'Andaman and Nicobar Islands']) {
        for (final progress in [0.25, 0.5, 1.0]) {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: EdgeInsets.only(top: top),
                ),
                child: Scaffold(
                  body: CountryBannerSection(
                    banners: const [],
                    countryName: name,
                    progress: progress,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final arrow = find.descendant(
            of: find.byType(IconButton),
            matching: find.byType(SvgPicture),
          );
          final title = tester.getRect(find.text(name));
          final button = tester.getRect(arrow);
          expect(button.center.dy, closeTo(title.center.dy, 0.01));
          expect(button.right, lessThan(title.left));
          expect(title.top, greaterThanOrEqualTo(top));
          final context = tester.element(find.byType(CountryBannerSection));
          final sheetTop =
              size.height * (1 - CountryBannerSection.maxSheetRatio(context));
          expect(title.bottom, lessThanOrEqualTo(sheetTop));
          expect(button.bottom, lessThanOrEqualTo(sheetTop));
          expect(title.centerLeft, previous ?? title.centerLeft);
          previous = title.centerLeft;
        }
      }
    }
  });
}
