import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/CountryPage/Country_page_data.dart';
import 'package:gen_tentra_mobile_application/CountryPage/urban_creator_model.dart';
import 'package:gen_tentra_mobile_application/CountryPage/urban_creators_page.dart';

class _Repository extends CountryProfileRepository {
  @override
  Future<UrbanCreatorPageData> fetchUrbanCreators(
    int stateId,
    int page,
  ) async => UrbanCreatorPageData.fromJson({
    'items': [
      {'id': 1, 'builderName': 'Builder', 'cityName': 'Test city'},
    ],
    'page': page,
    'hasNext': false,
  });
}

void main() {
  testWidgets('urban creator filters follow the rendered introduction', (
    tester,
  ) async {
    final repository = _Repository();
    for (final intro in [
      'Short intro',
      List.filled(45, 'Introduction').join(' '),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: UrbanCreatorsPage(
                stateId: 1,
                introduction: intro,
                active: true,
                repository: repository,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(ChoiceChip).first).dy,
        closeTo(
          tester.getBottomLeft(find.text(intro)).dy +
              tester.widget<Text>(find.text(intro)).style!.fontSize! / 2,
          1,
        ),
      );
    }
  });

  testWidgets('state statistics use 22 logical pixels and omit absent values', (
    tester,
  ) async {
    final state = StateModel.fromJson({
      'code': 'AB',
      'urbanCreatorDescription': 'Intro',
    }).copyWith();
    expect(state.urbanCreatorDescription, 'Intro');
    expect(state.registrationCode, isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CivicProfileStats({
            'STATE CODE': state.code,
            'REGISTRATION': state.registrationCode,
          }),
        ),
      ),
    );
    for (final text in ['STATE CODE', 'AB']) {
      expect(tester.widget<Text>(find.text(text)).style?.fontSize, 22);
    }
    expect(find.text('REGISTRATION'), findsNothing);
  });
}
