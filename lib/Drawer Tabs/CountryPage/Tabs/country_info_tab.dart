import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../Reusable Functions/leadership_card_sizes.dart';
import '../../../Reusable Functions/rich_text_editor.dart';
import '../Country_page_data.dart';

/// [INFO TAB PAGE] Renders civic information, key details, national leadership,
/// and cabinet ministers for the country.
class CountryInfoPage extends StatelessWidget {
  final CountryModel country;

  const CountryInfoPage({super.key, required this.country});

  @override
  Widget build(BuildContext context) {
    final bool isIndia =
        country.name.toLowerCase().contains('india') ||
            country.name.isEmpty ||
            country.registrationCode == 'IND';
    final String countryName = country.name.isNotEmpty
        ? country.name
        : (isIndia ? 'India' : '');
    final String descriptionText = country.info?.trim().isNotEmpty == true
        ? country.info!.trim()
        : "";

    final offices = <String, List<NationalLeader>>{};
    final cabinets = country.otherCabinets
        .where((m) => (m.firstName + m.lastName).trim().isNotEmpty)
        .toList();
    for (final leader in country.leaders) {
      if (leader.name.trim().isEmpty) continue;
      final role = leader.title.toLowerCase();
      if (leader.isCabinetMinister) {
        cabinets.add(
          CabinetMinister.fromJson({
            'name': leader.name,
            'imageUrl': leader.imageUrl,
          }),
        );
        continue;
      }
      final office = role.trim() == 'president' ? 'President' : leader.title;
      offices.putIfAbsent(office, () => []).add(leader);
    }
    // Profiles can also supply only the current holder's name.
    for (final entry in {
      'President': country.president,
      'Prime Minister': country.primeMinister,
      'Defence Minister': country.defenceMinister,
      'Home Minister': country.homeMinister,
    }.entries) {
      final name = entry.value?.trim();
      if (name == null || name.isEmpty) continue;
      final role = offices.keys.firstWhere(
            (title) => title.trim().toLowerCase() == entry.key.toLowerCase(),
        orElse: () => entry.key,
      );
      // NationalLeader.includeCurrentHolder(
      //   offices.putIfAbsent(role, () => []),
      //   name,
      //   entry.key,
      // );
    }

    final presidents = offices['President'];
    if (presidents != null) {
      final currentName = country.president?.trim().toLowerCase();
      var index = presidents.indexWhere((leader) => leader.badge.isNotEmpty);
      if (index < 0) {
        index = presidents.indexWhere(
              (leader) => leader.name.trim().toLowerCase() == currentName,
        );
      }
      if (index > 0) {
        final current = presidents.removeAt(index);
        presidents.insert(0, current);
      }

    }
    final Map<String, int> officeOrder = {

      'president': 0,
      'prime minister': 1,
      'home minister': 2,
      'defence minister': 3,
      'chief minister': 4,
    };
    offices.removeWhere(
          (key, value) => key.trim().toLowerCase().contains('chief minister') ||
          key.trim().toLowerCase().contains('cheif minister'),
    );
    final sortedOffices = offices.entries.toList();

    sortedOffices.sort((a, b) {
      final orderA =
          officeOrder[a.key.trim().toLowerCase()] ?? 999;

      final orderB =
          officeOrder[b.key.trim().toLowerCase()] ?? 999;

      return orderA.compareTo(orderB);
    });

    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    // ValueNotifier replaces setState for READ MORE / READ LESS toggle
    final expandedNotifier = ValueNotifier<bool>(false);

    return ValueListenableBuilder<bool>(
      valueListenable: expandedNotifier,
      builder: (context, isInfoExpanded, _) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: screenHeight * 0.016),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (descriptionText.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppRichTextEditor(
                        fieldKey: 'CountryInfo',
                        value:descriptionText
                        , readOnly: true, ),

                      // RichText(
                      //   maxLines: isInfoExpanded ? null : 4,
                      //   overflow: isInfoExpanded
                      //       ? TextOverflow.visible
                      //       : TextOverflow.ellipsis,
                      //   text: TextSpan(
                      //     style: TextStyle(
                      //       fontSize: (screenWidth * (15.0 / 375.0)).clamp(
                      //         14.0,
                      //         16.0,
                      //       ),
                      //       fontWeight: FontWeight.w400,
                      //       color: const Color(0xFF333333),
                      //       height: 1.5,
                      //     ),
                      //     children: [
                      //       if (countryName.isNotEmpty)
                      //         TextSpan(
                      //           text: '$countryName, ',
                      //           style: const TextStyle(
                      //             fontWeight: FontWeight.w700,
                      //           ),
                      //         ),
                      //       TextSpan(
                      //         text:
                      //             (countryName.isNotEmpty &&
                      //                 descriptionText.startsWith(countryName))
                      //             ? descriptionText
                      //                   .substring(countryName.length)
                      //                   .trimLeft()
                      //             : descriptionText,
                      //       ),
                      //     ],
                      //   ),
                      // ),
                      SizedBox(height: screenHeight * 0.008),
                      // GestureDetector(
                      //   onTap: () {
                      //     expandedNotifier.value = !expandedNotifier.value;
                      //   },
                      //   child: Text(
                      //     isInfoExpanded ? 'READ LESS' : 'READ MORE',
                      //     style: TextStyle(
                      //       fontSize: (screenWidth * (13.0 / 375.0)).clamp(
                      //         12.0,
                      //         14.0,
                      //       ),
                      //       fontWeight: FontWeight.w800,
                      //       color: const Color(0xFFFE3A31),
                      //       letterSpacing: 0.3,
                      //     ),
                      //   ),
                      // ),
                      SizedBox(height: screenHeight * 0.02),
                    ],
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCivicDetailRow(
                      context,
                      iconAsset: CountryPageData.capitalIcon,
                      label: CountryPageData.capital,
                      value: country.capital?.trim().isNotEmpty == true
                          ? country.capital!.trim()
                          : (isIndia ? 'New Delhi' : '-'),
                    ),
                    _buildCivicDetailRow(
                      context,
                      iconAsset: CountryPageData.nationalAnthemIcon,
                      label: CountryPageData.nationalAnthem,
                      value: country.nationalAnthem?.trim().isNotEmpty == true
                          ? country.nationalAnthem!.trim()
                          : (isIndia ? 'Jana Gana Mana' : '-'),
                    ),
                    _buildCivicDetailRow(
                      context,
                      iconAsset: CountryPageData.populationIcon,
                      label: CountryPageData.population,
                      value: country.population?.trim().isNotEmpty == true
                          ? country.population!.trim()
                          : "-",
                    ),
                    if (country.president?.trim().isNotEmpty == true)
                      _buildCivicDetailRow(
                        context,
                        iconAsset: CountryPageData.presidentIcon,
                        label: CountryPageData.president,
                        value: country.president!.trim(),
                      ),
                    if (country.primeMinister?.trim().isNotEmpty == true)
                      _buildCivicDetailRow(
                        context,
                        iconAsset: CountryPageData.primeMinisterIcon,
                        label: CountryPageData.primeMinister,
                        value: country.primeMinister!.trim(),
                      ),
                    _buildCivicDetailRow(
                      context,
                      iconAsset: CountryPageData.dateOfIndependenceIcon,
                      label: CountryPageData.dateOfIndependence,
                      value:
                      country.independenceDay?.trim().isNotEmpty == true &&
                          formatCountryDate(country.independenceDay) != '-'
                          ? formatCountryDate(country.independenceDay)
                          : (isIndia ? '15 August 1947' : '-'),
                    ),
                  ],
                ),
              ),
              for (final office in sortedOffices) ...[
                buildSectionDivider(context),
                _buildLeaderHorizontalSection(
                  context,
                  title: office.key.toUpperCase(),
                  leaders: office.value,
                  showPartyLogo: office.value.any(
                        (leader) => leader.partyLogo?.isNotEmpty == true,
                  ),
                ),
              ],

              // if (cabinets.isNotEmpty) ...[
              //   buildSectionDivider(context),
              //   _buildOtherCabinetsSection(context, cabinets),
              // ],
            ],
          ),
        );
      }, // end ValueListenableBuilder builder
    ); // end ValueListenableBuilder
  }

  Widget _buildCivicDetailRow(
      BuildContext context, {
        required String iconAsset,
        required String label,
        required String value,
        Widget? trailing,
      }) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: screenWidth * 0.075,
            height: screenWidth * 0.075,
            child: Center(
              child: SizedBox.square(
                dimension: screenWidth * 0.058,
                child: SvgPicture.asset(iconAsset),
              ),
            ),
          ),
          SizedBox(width: screenWidth * 0.035),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: (screenWidth * (13.0 / 375.0)).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.21,
                    color: const Color(0xFF666666),
                  ),
                ),
                SizedBox(height: screenHeight * 0.003),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: (screenWidth * 0.045).clamp(14.0, 16.0),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.31,
                    color: const Color(0xFF1E1E1E),
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _buildLeaderHorizontalSection(
      BuildContext context, {
        required String title,
        required List<NationalLeader> leaders,
        bool showPartyLogo = true,
      }) {
    final Map<String, int> leaderOrder = {
      'PRIME MINISTER': 0,
      'PRESIDENT': 1,
      'HOME MINISTER': 2,
      'DEFENCE MINISTER': 3,
      'CHIEF MINISTER': 4,
    };

    final sortedLeaders = List<NationalLeader>.from(leaders);

    sortedLeaders.sort((a, b) {
      final orderA = leaderOrder[a.badge.toUpperCase().trim()] ?? 999;
      final orderB = leaderOrder[b.badge.toUpperCase().trim()] ?? 999;

      return orderA.compareTo(orderB);
    });

    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    final double cardWidth = screenWidth * (280.0 / 375.0);
    final cardImageHeight = LeadershipCardSizes(screenWidth).featuredImageHeight;
    final double listHeight = cardWidth * (396.0 / 280.0);
    final double cardRadius = cardWidth * (20.0 / 280.0);
    final double cardMarginRight = screenWidth * (16.0 / 375.0);
    final double spacingBelowImage = cardWidth * (10.0 / 280.0);
    final double partyLogoSize = cardWidth * (42.0 / 280.0);
    final double badgeBottom = cardImageHeight * (12.0 / 339.0);
    final double badgeRight = cardWidth * (12.0 / 280.0);
    final double badgeHorizontalPadding = cardWidth * (12.0 / 280.0);
    final double badgeVerticalPadding = cardImageHeight * (5.0 / 339.0);
    final double badgeRadius = cardWidth * (14.0 / 280.0);
    String tag = leaders.isNotEmpty && leaders.first.badge.length > 7
        ? leaders.first.badge.substring(7)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
          child: Text(
            title,
            style: TextStyle(
              fontSize: (screenWidth * (16.0 / 375.0)).clamp(15.0, 18.0),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: const Color(0xFF1E1E1E),
            ),
          ),
        ),
        SizedBox(height: screenHeight * 0.016),
        SizedBox(
          height: listHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
            itemCount: sortedLeaders.length,
            itemBuilder: (context, index) {
              final leader = sortedLeaders[index];
              return Container(
                width: cardWidth,
                margin: EdgeInsets.only(right: cardMarginRight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card Image with rounded corners and translucent pill badge
                    Container(
                      height: cardImageHeight,
                      width: cardWidth,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(cardRadius),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(cardRadius),
                            child: leader.imageUrl.isNotEmpty
                                ? CivicPortrait(
                              leader.imageUrl,
                              fit: BoxFit.cover,
                            )
                                : const SizedBox.shrink(),
                          ),
                          if (leader.badge.isNotEmpty) ...[
                            Positioned(
                              bottom: badgeBottom,
                              right: badgeRight,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: badgeHorizontalPadding,
                                  vertical: badgeVerticalPadding,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(
                                    badgeRadius,
                                  ),
                                ),
                                child: Text(
                                  leader.badge,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: (screenWidth * (12.0 / 375.0))
                                        .clamp(11.0, 13.0),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            Positioned(
                              bottom: badgeBottom,
                              right: badgeRight,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: badgeHorizontalPadding,
                                  vertical: badgeVerticalPadding,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(
                                    badgeRadius,
                                  ),
                                ),
                                child: Text(
                                  "Past$tag",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: (screenWidth * (12.0 / 375.0))
                                        .clamp(11.0, 13.0),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: spacingBelowImage),
                    // Below image: Party Logo (if applicable) and Name + Tenure
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (showPartyLogo &&
                            leader.name.trim().isNotEmpty &&
                            leader.partyLogo != null &&
                            leader.partyLogo!.isNotEmpty) ...[
                          ClipOval(
                            child: Container(
                              width: partyLogoSize,
                              height: partyLogoSize,
                              color: ColorScheme.of(context).surface,
                              child: CivicPortrait(
                                leader.partyLogo!,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          SizedBox(width: cardWidth * (8.0 / 280.0)),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                leader.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: (screenWidth * (15.0 / 375.0))
                                      .clamp(14.0, 16.0),
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E1E1E),
                                ),
                              ),
                              if (leader.tenure.isNotEmpty) ...[
                                SizedBox(height: screenHeight * 0.003),
                                Text(
                                  leader.tenure,
                                  style: TextStyle(
                                    fontSize: (screenWidth * (13.0 / 375.0))
                                        .clamp(12.0, 14.0),
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF4CAF50),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Widget _buildOtherCabinetsSection(
  //     BuildContext context,
  //     List<CabinetMinister> cabinets,
  //     ) {
  //   final double screenWidth = MediaQuery.of(context).size.width;
  //   final double screenHeight = MediaQuery.of(context).size.height;
  //   final cardSizes = LeadershipCardSizes(screenWidth);
  //
  //   return Padding(
  //     padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Row(
  //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //           children: [
  //             Flexible(
  //               child: Text(
  //                 'OTHER CABINET MINISTERS',
  //                 style: TextStyle(
  //                   fontSize: (screenWidth * (16.0 / 375.0)).clamp(15.0, 18.0),
  //                   fontWeight: FontWeight.w800,
  //                   letterSpacing: 0.5,
  //                   color: const Color(0xFF1E1E1E),
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //         SizedBox(height: screenHeight * 0.004),
  //         GridView.builder(
  //           padding: EdgeInsets.zero,
  //           shrinkWrap: true,
  //           physics: const NeverScrollableScrollPhysics(),
  //           gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
  //             crossAxisCount: 3,
  //             crossAxisSpacing: screenWidth * 0.026,
  //             mainAxisExtent: cardSizes.memberCardHeight,
  //           ),
  //           itemCount: cabinets.length,
  //           itemBuilder: (context, index) {
  //             final minister = cabinets[index];
  //             final double ministerRadius = screenWidth * 0.04;
  //             return Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 SizedBox(
  //                   width: double.infinity,
  //                   height: cardSizes.memberImageHeight,
  //                   child: ClipRRect(
  //                     borderRadius: BorderRadius.circular(ministerRadius),
  //                     child: ColoredBox(
  //                       color: minister.backgroundColor,
  //                       child: minister.imageUrl.isNotEmpty
  //                           ? CivicPortrait(minister.imageUrl, fit: BoxFit.cover)
  //                           : const SizedBox.shrink(),
  //                     ),
  //                   ),
  //                 ),
  //                 SizedBox(height: screenWidth * 0.02),
  //                 Text(
  //                   minister.firstName,
  //                   maxLines: 1,
  //                   overflow: TextOverflow.ellipsis,
  //                   style: TextStyle(
  //                     fontSize: (screenWidth * (14.0 / 375.0)).clamp(
  //                       13.0,
  //                       15.0,
  //                     ),
  //                     fontWeight: FontWeight.w700,
  //                     color: const Color(0xFF1E1E1E),
  //                   ),
  //                 ),
  //                 Text(
  //                   minister.lastName,
  //                   maxLines: 1,
  //                   overflow: TextOverflow.ellipsis,
  //                   style: TextStyle(
  //                     fontSize: (screenWidth * (13.0 / 375.0)).clamp(
  //                       12.0,
  //                       14.0,
  //                     ),
  //                     fontWeight: FontWeight.w400,
  //                     color: const Color(0xFF666666),
  //                   ),
  //                 ),
  //               ],
  //             );
  //           },
  //         ),
  //       ],
  //     ),
  //   );
  // }
}
