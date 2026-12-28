import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/CountryPage/Country_page_data.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Leadership%20Tab/leadership_tab.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_modal.dart';

void main() {
  for (final size in [const Size(360, 736), const Size(412, 915)]) {
    testWidgets('Party and Country share portrait and grid heights on $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);

      Future<void> show(Widget tab) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: tab)),
        ),
      );
      Finder portraitsIn(Type type) => find.descendant(
        of: find.byType(type),
        matching: find.byType(ClipRRect),
      );

      await show(
        CountryInfoPage(
          country: CountryModel(
            id: 1,
            name: 'India',
            leaders: [
              for (final office in ['President', 'Prime Minister'])
                NationalLeader.fromJson({'title': office, 'name': 'A Leader'}),
            ],
            otherCabinets: [
              CabinetMinister.fromJson({'name': 'A Minister'}),
            ],
          ),
        ),
      );
      final national = portraitsIn(ListView);
      expect(national, findsNWidgets(2));
      final featuredHeight = tester.getSize(national.first).height;
      expect(featuredHeight, closeTo(size.width * 339 / 375, 0.01));
      expect(tester.getSize(national.last).height, featuredHeight);
      final cabinetHeight = tester.getSize(portraitsIn(GridView)).height;
      expect(cabinetHeight, closeTo(size.width * 0.5, 0.01));
      final rowHeight = tester.getSize(find.byType(GridView)).height;

      await show(
        LeadershipTab(
          leaders: [
            for (final name in ['Leader', 'Minister'])
              LeaderGroupModel.fromJson({
                'members': [
                  {'name': name},
                ],
              }),
          ],
          members: const [],
          membersByRegion: const {},
        ),
      );
      expect(tester.getSize(portraitsIn(PageView)).height, featuredHeight);
      expect(tester.getSize(portraitsIn(GridView)).height, cabinetHeight);
      final partyGrid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          partyGrid.gridDelegate as SliverGridDelegateWithMaxCrossAxisExtent;
      expect(delegate.mainAxisExtent, rowHeight);
      expect(tester.takeException(), isNull);
    });
  }
}
