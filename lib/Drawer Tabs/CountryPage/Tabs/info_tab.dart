import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../Reusable Functions/rich_text_editor.dart';
import '../country_page_data.dart';

/// [INFO TAB PAGE] Renders civic information, key details, national leadership,
/// and cabinet ministers for the country.
class CountryInfoPage extends StatelessWidget {
  final CountryModel country;

  const CountryInfoPage({super.key, required this.country});

  @override
  Widget build(BuildContext context) {
    final descriptionText = country.info?.trim() ?? '';

    final offices = <String, List<NationalLeader>>{};
    final cabinets = country.otherCabinets
        .where((m) => (m.firstName + m.lastName).trim().isNotEmpty)
        .toList();
    for (final leader in country.leaders) {
      if (leader.name.trim().isEmpty) continue;
      if (leader.isCabinetMinister) {
        cabinets.add(
          CabinetMinister.fromJson({
            'name': leader.name,
            'imageUrl': leader.imageUrl,
          }),
        );
        continue;
      }
      final office = leader.title.trim().toUpperCase();
      if (office.isEmpty ||
          office.contains('CHIEF MINISTER') ||
          office.contains('CHEIF MINISTER')) {
        continue;
      }
      offices.putIfAbsent(office, () => []).add(leader);
    }

    const officeOrder = [
      'PRIME MINISTER',
      'PRESIDENT',
      'HOME MINISTER',
      'DEFENCE MINISTER',
    ];
    int rank(String office) {
      final index = officeOrder.indexOf(office);
      return index < 0 ? officeOrder.length : index;
    }

    final sortedOffices = offices.entries.toList()
      ..sort((a, b) => rank(a.key).compareTo(rank(b.key)));

    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    final details = [
      (CountryPageData.capitalIcon, CountryPageData.capital, country.capital),
      (
        CountryPageData.nationalAnthemIcon,
        CountryPageData.nationalAnthem,
        country.nationalAnthem,
      ),
      (
        CountryPageData.populationIcon,
        CountryPageData.population,
        country.population,
      ),
      (
        CountryPageData.presidentIcon,
        CountryPageData.president,
        country.president,
      ),
      (
        CountryPageData.primeMinisterIcon,
        CountryPageData.primeMinister,
        country.primeMinister,
      ),
      (
        CountryPageData.primeMinisterIcon,
        'DEFENCE MINISTER',
        country.defenceMinister,
      ),
      (
        CountryPageData.primeMinisterIcon,
        'HOME MINISTER',
        country.homeMinister,
      ),
      (
        CountryPageData.dateOfIndependenceIcon,
        CountryPageData.dateOfIndependence,
        formatCountryDate(country.independenceDay),
      ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: screenHeight * 0.016),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (descriptionText.isNotEmpty) ...[
                  AppRichTextEditor(
                    fieldKey: 'CountryInfo',
                    value: descriptionText,
                    readOnly: true,
                  ),
                  SizedBox(height: screenHeight * 0.028),
                ],
                for (final (icon, label, value) in details)
                  if (value != null && value.trim().isNotEmpty)
                    _buildCivicDetailRow(
                      context,
                      iconAsset: icon,
                      label: label,
                      value: value.trim(),
                    ),
              ],
            ),
          ),
          for (final office in sortedOffices) ...[
            buildSectionDivider(context),
            _buildLeaderHorizontalSection(
              context,
              title: office.key,
              leaders: office.value,
              showPartyLogo: office.value.any(
                (leader) => leader.partyLogo?.isNotEmpty == true,
              ),
            ),
          ],

          if (cabinets.isNotEmpty) ...[
            buildSectionDivider(context),
            _buildOtherCabinetsSection(context, cabinets),
          ],
        ],
      ),
    );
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
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    final double cardWidth = screenWidth * (280.0 / 375.0);
    final double cardImageHeight = cardWidth * (339.0 / 280.0);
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
            itemCount: leaders.length,
            itemBuilder: (context, index) {
              final leader = leaders[index];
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

  Widget _buildOtherCabinetsSection(
    BuildContext context,
    List<CabinetMinister> cabinets,
  ) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'OTHER CABINET MINISTERS',
                  style: TextStyle(
                    fontSize: (screenWidth * (16.0 / 375.0)).clamp(15.0, 18.0),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: const Color(0xFF1E1E1E),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: screenHeight * 0.004),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: screenWidth * 0.026,
              mainAxisSpacing: screenHeight * 0.016,
              childAspectRatio: 0.59,
            ),
            itemCount: cabinets.length,
            itemBuilder: (context, index) {
              final minister = cabinets[index];
              final double ministerRadius = screenWidth * 0.04;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: minister.backgroundColor,
                        borderRadius: BorderRadius.circular(ministerRadius),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(ministerRadius),
                        child: minister.imageUrl.isNotEmpty
                            ? CivicPortrait(
                                minister.imageUrl,
                                fit: BoxFit.cover,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.007),
                  Text(
                    minister.firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: (screenWidth * (14.0 / 375.0)).clamp(
                        13.0,
                        15.0,
                      ),
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E1E1E),
                    ),
                  ),
                  Text(
                    minister.lastName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: (screenWidth * (13.0 / 375.0)).clamp(
                        12.0,
                        14.0,
                      ),
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF666666),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
