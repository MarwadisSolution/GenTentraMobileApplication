import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/ElectionPage/ElectionPage_Modal.dart';
import 'package:gen_tentra_mobile_application/ElectionPage/Resuable_Functions.dart';

void main() {
  test('parseElectionText removes curly brackets and extracts rich/object text', () {
    expect(
      parseElectionText('{"text":"Stay informed about upcoming polls.","styles":[]}'),
      'Stay informed about upcoming polls.',
    );
    expect(
      parseElectionText({'ops': [{'insert': 'Election updates\n'}]}),
      'Election updates',
    );
    expect(
      parseElectionText({'en': 'Localized intro text'}),
      'Localized intro text',
    );
    expect(
      parseElectionText('{Upcoming elections overview}'),
      'Upcoming elections overview',
    );

    final response = ElectionListResponseModel.fromJson({
      'label': '{Upcoming Elections}',
      'description': '{"text":"Track state and national elections.","styles":[]}',
      'elections': [],
    });
    expect(response.label, 'Upcoming Elections');
    expect(response.description, 'Track state and national elections.');
  });

  testWidgets('ElectionCard uses MediaQuery 355x361 proportions', (tester) async {
    const election = ElectionModel(
      id: 1,
      state: 'Maharashtra',
      typeOfElection: 'Legislative Assembly elections',
      date: '2026-10-24',
      seat: 288,
      image: '',
      bgColour: '#84CC16',
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(375, 812)),
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: const [ElectionCard(election: election)],
            ),
          ),
        ),
      ),
    );

    final cardBox = tester.getSize(
      find.descendant(
        of: find.byType(ElectionCard),
        matching: find.byType(Stack),
      ).first,
    );
    expect(cardBox.width, closeTo(355.0, 0.1));
    expect(cardBox.height, closeTo(361.0, 0.1));
  });

  testWidgets('Election result party logos fill the full circle without inner padding', (
    tester,
  ) async {
    const election = ElectionModel(
      id: 10,
      state: 'West Bengal',
      typeOfElection: 'Assembly',
      date: '2021-05-02',
      image: '',
      bgColour: '#FD8454',
      winLogos: ['Assets/party1.png', 'Assets/party2.png'],
      results: [
        ElectionResultModel(
          partyId: 1,
          seatsWon: 207,
          partySeqNo: 1,
          name: 'Party One',
          winnerPartyLogoUrl: 'Assets/party1.png',
        ),
      ],
    );

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(375, 812)),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ElectionResultBanner(
                  election: election,
                  progress: 0,
                  visibleBannerHeight: 300,
                ),
                ElectionResultItemCard(
                  result: ElectionResultModel(
                    partyId: 1,
                    seatsWon: 207,
                    partySeqNo: 1,
                    name: 'Party One',
                    winnerPartyLogoUrl: 'Assets/party1.png',
                  ),
                  isWinner: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final bannerClip = find.descendant(
      of: find.byType(ElectionResultBanner),
      matching: find.byType(ClipOval),
    );
    expect(bannerClip, findsNWidgets(2));
    expect(
      find.descendant(of: bannerClip, matching: find.byType(Padding)),
      findsNothing,
    );

    final itemClip = find.descendant(
      of: find.byType(ElectionResultItemCard),
      matching: find.byType(ClipOval),
    );
    expect(itemClip, findsOneWidget);
    expect(
      find.descendant(of: itemClip, matching: find.byType(Padding)),
      findsNothing,
    );
  });
}
