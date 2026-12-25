import 'package:flutter/material.dart';

import 'package:flutter_svg/flutter_svg.dart';

import 'reusable_functions.dart';

class ReusableSliverAppBar extends StatelessWidget {
  final String? title;
  final Widget? titleWidget;
  final bool? automaticallyImplyLeading;
  final bool pinned;
  final double height;
  final Widget? child;
  final bool? isMenuNeeded;
  final VoidCallback? onMenuTap;
  final List<Widget>? actions;

  const ReusableSliverAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.automaticallyImplyLeading,
// <<<<<<< HEAD
//     this.height = 200,
// =======
    this.pinned = true,
    this.height=200,
//>>>>>>> origin/Punit3
    this.child,
    this.isMenuNeeded,
    this.onMenuTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      titleSpacing: 0,
      backgroundColor: Colors.transparent,
      elevation: 0,
      forceElevated: false,
      automaticallyImplyLeading: false,
      // automaticallyImplyActions:automaticallyImplyLeading,
      leading: isMenuNeeded == false
          ? null
          : automaticallyImplyLeading == true
          ? IconButton(
              onPressed: () => Navigator.pop(context),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: Transform.rotate(
                angle: 3.14,
                child: SvgPicture.asset(
                  "Assets/arrow.svg",
                  height: MediaQuery.of(context).size.height * 0.016,
                ),
              ),
            )
          : automaticallyImplyLeading == false
          ? IconButton(
              onPressed: onMenuTap,
              icon: const Icon(Icons.menu, color: Color(0xFFE3E3E3)),
            )
          : null,

      title: Padding(
        padding: EdgeInsets.only(
          left: automaticallyImplyLeading == false
              ? MediaQuery.of(context).size.width * 0.04
              : 0.0,
        ),
        child:
            titleWidget ??
            Text(
              title ?? '',
              textAlign: TextAlign.left,
              style: TextStyle(
                color: ColorScheme.of(context).surface,
                fontWeight: FontWeight.w600,
                fontSize: (MediaQuery.of(context).size.width * 0.06).clamp(
                  14.0,
                  18.0,
                ),
                letterSpacing: 0.5,
              ),
            ),
      ),
      actions: actions,

      //  backgroundColor: Colors.black,
      //automaticallyImplyLeading: true,
      iconTheme: IconThemeData(color: ColorScheme.of(context).secondary),
      expandedHeight: height,
      floating: false,
      snap: false,
// <<<<<<< HEAD
//       pinned: true,
//       flexibleSpace: Container(
//         decoration: const BoxDecoration(
//           gradient: GradientColors.primaryGradient,
//           // borderRadius: BorderRadius.vertical(
//           //   bottom: Radius.circular(20),
//           // ),
//         ),
// =======
      pinned: pinned,
    flexibleSpace: Container(
      decoration: const BoxDecoration(
        gradient: GradientColors.primaryGradient,
        // borderRadius: BorderRadius.vertical(
        //   bottom: Radius.circular(20),
        // ),
      ),
// >>>>>>> origin/Punit3

        child: FlexibleSpaceBar(background: child),
      ),
    );
  }
}

class SliverSections extends StatelessWidget {
  final Widget child;

  const SliverSections({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(child: child);
  }
}
