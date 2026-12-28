import 'package:flutter/material.dart';

/// Shared header tabs for the Events and Elections pages.
TabBar buildPageTabBar(
  BuildContext context, {
  TabController? controller,
  required List<Tab> tabs,
  required ValueChanged<int> onTap,
}) {
  final size = MediaQuery.sizeOf(context);


  return TabBar(
    controller: controller,
    onTap: onTap,
    isScrollable: true,
    tabAlignment: TabAlignment.start,
    padding: EdgeInsets.symmetric(horizontal: size.width * 0.01),
    labelPadding: EdgeInsets.symmetric(horizontal: size.width * 0.045),
    overlayColor: WidgetStateProperty.all(Colors.transparent),
    indicatorColor: const Color(0xFFFE3A31),
    indicatorSize: TabBarIndicatorSize.label,
    indicatorWeight: (size.height * 0.003).clamp(2.0, 3.5),
    dividerColor: ColorScheme.of(context).onSurface.withValues(alpha: 0.15),
    labelColor: Colors.black,
    unselectedLabelColor: const Color(0xFF666666),
          labelStyle: TextStyle(
        fontSize: size.width * 0.04,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
      unselectedLabelStyle: TextStyle(
        fontSize: size.width * 0.04,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
      ),
    tabs: tabs,
  );
}
