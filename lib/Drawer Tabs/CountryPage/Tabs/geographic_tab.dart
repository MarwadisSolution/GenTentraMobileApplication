import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../Reusable Functions/rich_text_editor.dart';
import '../country_page_data.dart';
import 'geography_map.dart';

/// Displays the geography entries supplied by the current country or state.
class CountryGeoPage extends StatelessWidget {
  const CountryGeoPage({
    super.key,
    required this.country,
    this.isActive = true,
  });

  final CountryModel country;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    if (country.geographies.isEmpty) return const SizedBox.shrink();

    final size = MediaQuery.sizeOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size.width * 0.05),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final geography in country.geographies) ...[
            _buildDetails(geography, size),
            if (geography.mapUrl case final url?)
              GeographyMap(url: url, isActive: isActive),
          ],
        ],
      ),
    );
  }

  Widget _buildDetails(ProfileGeography geography, Size size) {
    final hasDetail = RichTextValue.decode(
      geography.detail,
    ).text.trim().isNotEmpty;
    final stats = [
      if (geography.area case final area?)
        _buildStatRow(
          iconAsset: CountryPageData.geographicAreaIcon,
          label: 'AREA',
          value: area,
          w: size.width,
          h: size.height,
        ),
      if (geography.registrationCode case final code?)
        _buildStatRow(
          iconAsset: CountryPageData.geographicRegistrationCodeIcon,
          label: 'REGISTRATION CODE',
          value: code,
          w: size.width,
          h: size.height,
        ),
      if (geography.population case final population?)
        _buildStatRow(
          iconAsset: CountryPageData.geographicPopulationIcon,
          label: CountryPageData.population,
          value: population,
          w: size.width,
          h: size.height,
        ),
    ];
    if (!hasDetail && stats.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: size.height * 0.018),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: size.height * 0.025,
        children: [
          if (hasDetail)
            AppRichTextEditor(
              fieldKey: 'GeographicInfo',
              value: geography.detail,
              readOnly: true,
            ),
          if (stats.isNotEmpty)
            Column(spacing: size.height * 0.016, children: stats),
        ],
      ),
    );
  }

  Widget _buildStatRow({
    required String iconAsset,
    required String label,
    required String value,
    required double w,
    required double h,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: w * 0.048,
          height: w * 0.048,
          child: Center(
            child: SvgPicture.asset(
              iconAsset,
              width: w * 0.038,
              height: w * 0.038,
            ),
          ),
        ),
        SizedBox(width: w * 0.035),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: (w * (13.0 / 375.0)).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF666666),
                  letterSpacing: 0.21,
                ),
              ),
              SizedBox(height: h * 0.002),
              Text(
                value,
                style: TextStyle(
                  fontSize: (w * 0.045).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E1E1E),
                  letterSpacing: 0.31,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

typedef GeographicTabSection = CountryGeoPage;
typedef CountryGeoTab = CountryGeoPage;
