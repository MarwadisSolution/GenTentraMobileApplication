// Country Profile Reusable Functions & UI Components
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Reusable Functions/reusable_functions.dart';
import 'Country_page_data.dart' show CountryPageData;
String? civicText(Object? value) {
  if (value is! String && value is! num) return null;
  final text = value.toString().trim();
  if (text.isEmpty || text == '-' || text.toLowerCase() == 'null') return null;
  return text;
}

/// The read-only editor accepts plain text or an encoded rich-text document.
String? civicRichText(Object? value) {
  if (value is String) return civicText(value);
  if (value is Map && value['text'] is String && civicText(value['text']) != null) {
    return jsonEncode(value);
  }
  return null;
}

List<String> civicMediaUrls(Object? values) {
  if (values is String) values = [values];
  if (values is! List) return const [];
  return values.whereType<String>().map(civicText).whereType<String>().toList();
}
/// Formats the date provided by the profile.
String formatCountryDate(String? rawDate) {
  if (rawDate == null || rawDate.trim().isEmpty) return '';
  try {
    final parsed = DateTime.tryParse(rawDate.trim());
    if (parsed == null) return rawDate;
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  } catch (_) {
    return rawDate;
  }
}

/// Full-width prominent section divider matching the separator above the Info tab (#EBEBEB)
Widget buildSectionDivider(
  BuildContext context, {
  double? topMargin,
  double? bottomMargin,
}) {
  final double screenWidth = MediaQuery.of(context).size.width;
  final double screenHeight = MediaQuery.of(context).size.height;
  return Container(
    width: double.infinity,
    height: screenWidth * (6.0 / 375.0),
    margin: EdgeInsets.only(
      top: topMargin ?? screenHeight * 0.016,
      bottom: bottomMargin ?? screenHeight * 0.016,
    ),
    color: const Color(0xFFEBEBEB),
  );
}

/// Custom compact TabBar indicator decoration matching Party & Country reference
class SmallTabIndicator extends Decoration {
  final double width;
  final double height;
  final Color color;
  final BorderRadiusGeometry borderRadius;

  const SmallTabIndicator({
    required this.width,
    required this.height,
    this.color = Colors.red,
    this.borderRadius = const BorderRadius.all(Radius.circular(2)),
  });

  @override
  Decoration? lerpFrom(Decoration? a, double t) {
    if (a is SmallTabIndicator) {
      return SmallTabIndicator(
        width: lerpDouble(a.width, width, t) ?? width,
        height: lerpDouble(a.height, height, t) ?? height,
        color: Color.lerp(a.color, color, t) ?? color,
        borderRadius: BorderRadiusGeometry.lerp(a.borderRadius, borderRadius, t) ?? borderRadius,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  Decoration? lerpTo(Decoration? b, double t) {
    if (b is SmallTabIndicator) {
      return SmallTabIndicator(
        width: lerpDouble(width, b.width, t) ?? width,
        height: lerpDouble(height, b.height, t) ?? height,
        color: Color.lerp(color, b.color, t) ?? b.color,
        borderRadius: BorderRadiusGeometry.lerp(borderRadius, b.borderRadius, t) ?? b.borderRadius,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _SmallTabIndicatorPainter(this, onChanged);
  }
}

class _SmallTabIndicatorPainter extends BoxPainter {
  final SmallTabIndicator decoration;

  _SmallTabIndicatorPainter(this.decoration, VoidCallback? onChanged)
      : super(onChanged);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final Rect rect = offset & (configuration.size ?? Size.zero);
    final double indicatorWidth = decoration.width;
    final double indicatorHeight = decoration.height;
    // Left-align indicator to start at left edge of tab text
    final double left = rect.left;
    final double top = rect.bottom - indicatorHeight;
    final Rect indicatorRect = Rect.fromLTWH(
      left,
      top,
      indicatorWidth,
      indicatorHeight,
    );
    final Paint paint = Paint()..color = decoration.color;
    canvas.drawRRect(
      decoration.borderRadius
          .resolve(configuration.textDirection)
          .toRRect(indicatorRect),
      paint,
    );
  }
}

/// Sliver TabBar Delegate
class SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;
  final double dividerHeight;

  SliverTabBarDelegate(
    this.tabBar, {
    this.dividerHeight = 0.0,
  }) : backgroundColor = Colors.white;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height + dividerHeight;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(SliverTabBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.dividerHeight != dividerHeight;
  }
}

class DraggableProfileButton extends StatefulWidget {
  final VoidCallback onTap;

  const DraggableProfileButton({super.key, required this.onTap});

  @override
  State<DraggableProfileButton> createState() => _DraggableProfileButtonState();
}

class _DraggableProfileButtonState extends State<DraggableProfileButton> {
  final _position = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;
          final fabSize = constraints.biggest.shortestSide * (62 / 375);
          final minX = screenWidth * 0.02;
          final minY = padding.top + screenHeight * 0.02;
          final maxX = math.max(minX, screenWidth - fabSize - minX);
          final maxY = math.max(
            minY,
            screenHeight - padding.bottom - fabSize - screenHeight * 0.02,
          );
          final initial = Offset(
            screenWidth - fabSize - screenWidth * 0.05,
            screenHeight - padding.bottom - fabSize - screenHeight * 0.06,
          );
          Offset bounded(Offset p) =>
              Offset(p.dx.clamp(minX, maxX), p.dy.clamp(minY, maxY));

          return Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<Offset?>(
              valueListenable: _position,
              builder: (context, position, child) => Transform.translate(
                offset: bounded(position ?? initial),
                child: child,
              ),
              child: GestureDetector(
                dragStartBehavior: DragStartBehavior.down,
                onPanUpdate: (details) {
                  _position.value = bounded(
                    bounded(_position.value ?? initial) + details.delta,
                  );
                },
                onTap: widget.onTap,
                child: RepaintBoundary(
                  child: Container(
                    width: fabSize,
                    height: fabSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFE3A31), Color(0xFFFF6B4A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFFE3A31,
                          ).withValues(alpha: 0.38),
                          blurRadius: screenWidth * 0.035,
                          offset: Offset(0, screenHeight * 0.006),
                        ),
                      ],
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        CountryPageData.orangeButtonLogo,
                        width: fabSize * 0.52,
                        height: fabSize * 0.52,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CivicPortrait extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  const CivicPortrait(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final base = Uri.parse(api);
    final uri = base.resolve(path.trim());
    final blank = SizedBox(width: width, height: height);
    if (!uri.isScheme('https') && !uri.isScheme('http')) return blank;

    Widget portrait(Map<String, String>? headers) {
      if (uri.path.toLowerCase().endsWith('.svg')) {
        return SvgPicture.network(
          uri.toString(),
          headers: headers,
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          errorBuilder: (_, _, _) => blank,
        );
      }
      return CachedNetworkImage(
        imageUrl: uri.toString(),
        httpHeaders: headers,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorWidget: (_, _, _) => blank,
      );
    }

    if (uri.origin != base.origin) return portrait(null);
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return blank;
        final token = snapshot.data!.getString('accessToken');
        return portrait(
          token == null ? null : {'Authorization': 'Bearer $token'},
        );
      },
    );
  }
}
