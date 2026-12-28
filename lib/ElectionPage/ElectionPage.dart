import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Reusable Functions/page_tab_bar.dart';
import '../Reusable Functions/reusable_functions.dart';
import '../Reusable Functions/sliver_app_bar_reusable.dart';
import 'ElectionPage_Block.dart';
import 'ElectionPage_Data.dart';
import 'ElectionPage_Event.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_State.dart';
import 'ElectionPage_api.dart';
import 'Resuable_Functions.dart';

class ElectionPage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const ElectionPage({super.key, required this.scaffoldKey});

  @override
  State<ElectionPage> createState() => _ElectionPageState();
}

class _ElectionPageState extends State<ElectionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ElectionBloc _electionBloc;

  @override
  void initState() {
    super.initState();
    _electionBloc = ElectionBloc(ElectionPageApi())
      ..add(FetchUpcomingElectionsEvent())
      ..add(FetchPastElectionsEvent());

    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!mounted) return;
      if (!_tabController.indexIsChanging) {
        _electionBloc.add(ChangeElectionTabEvent(_tabController.index));
      }
    });
  }

  bool _onPastScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;

    final state = _electionBloc.state;
    if (metrics.extentAfter < MediaQuery.sizeOf(context).height * 0.35 &&
        state.pastStatus == ElectionStatus.loaded &&
        state.pastHasMore &&
        !state.isLoadingMorePast) {
      _electionBloc.add(FetchPastElectionsEvent(loadMore: true));
    }
    return false;
  }

  void _openResultScreen(ElectionModel election) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ElectionResultScreen(
          electionId: election.id,
          initialElection: election,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _electionBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return BlocProvider.value(
      value: _electionBloc,
// <<<<<<< HEAD
//       child: Scaffold(
//         backgroundColor: Colors.white,
//         body: CustomScrollView(
//           physics: const NeverScrollableScrollPhysics(),
//           slivers: [
//             ReusableSliverAppBar(
//               title: ElectionPageData.title,
//               automaticallyImplyLeading: false,
//               height: h * 0.05,
//               onMenuTap: () {
//                 widget.scaffoldKey.currentState?.openDrawer();
//               },
//
//             ),
//             SliverFillRemaining(
//               child: Stack(
//                 children: [
//                   Container(
//                     height: h * 0.08,
//                     width: double.infinity,
//                     decoration: const BoxDecoration(
//                       gradient: GradientColorsForBellowAppbar.gradientBelowAppbar,
//                     ),
//                   ),
//                   Positioned.fill(
//                     top: h * 0.02,
//                     child: Container(
//                       decoration: BoxDecoration(
//                         color: ColorScheme.of(context).surface,
//                         borderRadius: BorderRadius.only(
//                           topLeft: Radius.circular(w * 0.065),
//                           topRight: Radius.circular(w * 0.065),
//                         ),
//                       ),
//                       clipBehavior: Clip.antiAlias,
//                       child: BlocBuilder<ElectionBloc, ElectionState>(
//                         builder: (context, state) {
//                           final activeLabel = state.activeLabel;
//                           final activeDescription = state.activeDescription;
//
//                           return Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               if (activeLabel.isNotEmpty ||
//                                   activeDescription.isNotEmpty)
//                                 Padding(
//                                   padding: EdgeInsets.only(
//                                     left: w * 0.05,
//                                     right: w * 0.05,
//                                     top: h * 0.022,
//                                     bottom: h * 0.008,
//                                   ),
//                                   child: Column(
//                                     crossAxisAlignment:
//                                         CrossAxisAlignment.start,
//                                     children: [
//                                       if (activeLabel.isNotEmpty)
//                                         Text(
//                                           activeLabel,
//                                           style: TextStyle(
//                                             fontSize:
//                                                 w * 0.05,
//                                             fontWeight: FontWeight.w700,
//                                           ),
//                                         ),
//                                       if (activeDescription.isNotEmpty) ...[
//                                         SizedBox(height: h * 0.004),
//                                         Text(
//                                           activeDescription,
//                                           style: TextStyle(
//                                             fontSize:
//                                                 w * 0.045,
//                                             fontWeight: FontWeight.w400,
//                                             color: const Color(0xFF666666),
//                                             height: 1.35,
//                                           ),
//                                         ),
//                                       ],
//                                     ],
//                                   ),
//                                 ),
//                               TabBar(
//                                 controller: _tabController,
//                                 onTap: (index) {
//                                   _electionBloc
//                                       .add(ChangeElectionTabEvent(index));
//                                 },
//                                 isScrollable: true,
//                                 tabAlignment: TabAlignment.start,
//                                 padding: EdgeInsets.symmetric(
//                                   horizontal: w * 0.01,
//                                 ),
//                                 labelPadding: EdgeInsets.symmetric(
//                                   horizontal: w * 0.045,
//                                 ),
//                                 overlayColor: WidgetStateProperty.all(
//                                   Colors.transparent,
//                                 ),
//                                 indicatorColor: const Color(0xFFFE3A31),
//                                 indicatorSize: TabBarIndicatorSize.label,
//                                 indicatorWeight: h * 0.0025,
//                                 dividerColor: ColorScheme.of(context)
//                                     .onSurface
//                                     .withValues(alpha: 0.15),
//                                 labelColor: Colors.black,
//                                 unselectedLabelColor: const Color(0xFF666666),
//                                 labelStyle: TextStyle(
//                                   fontSize: w * 0.04,
//                                   fontWeight: FontWeight.w600,
//                                   letterSpacing: 0.25,
//                                 ),
//                                 unselectedLabelStyle: TextStyle(
//                                   fontSize: w * 0.04,
//                                   fontWeight: FontWeight.w400,
//                                   letterSpacing: 0.25,
//                                 ),
//                                 tabs: const [
//                                   Tab(text: ElectionPageData.upcomingTab),
//                                   Tab(text: ElectionPageData.pastResultTab),
//                                 ],
//                               ),
//                               Expanded(
//                                 child: TabBarView(
//                                   controller: _tabController,
//                                   children: [
//                                     _buildUpcomingTab(state, w, h),
//                                     _buildPastTab(state, w, h),
//                                   ],
//                                 ),
//                               ),
//                               SizedBox(height: h*0.063,),
//                             ],
//                           );
//                         },
// =======
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: GradientColors.primaryGradient,
          ),
          child: SafeArea(
            bottom: false,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  overscroll: false,
                  physics: const ClampingScrollPhysics(),
                ),
                child: _buildElectionLayout(w, h),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildElectionLayout(double w, double h) {
    return CustomScrollView(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        ReusableSliverAppBar(
          title: ElectionPageData.title,
          automaticallyImplyLeading: false,
          height: h * 0.06,
          onMenuTap: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
        SliverFillRemaining(
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(w * 0.06)),
            clipBehavior: Clip.antiAlias,
            child: BlocBuilder<ElectionBloc, ElectionState>(
              builder: (context, state) =>
                  _buildElectionScrollView(state, w, h),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildElectionScrollView(ElectionState state, double w, double h) {
    final label = state.activeLabel;
    final description = state.activeDescription;
    final tabs = buildPageTabBar(
      context,
      controller: _tabController,
      onTap: (index) => _electionBloc.add(ChangeElectionTabEvent(index)),
      tabs: const [
        Tab(text: ElectionPageData.upcomingTab,),
        Tab(text: ElectionPageData.pastResultTab),
      ],
    );

    return NestedScrollView(
      physics: const _ElectionHeaderPhysics(),
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        if (label.isNotEmpty || description.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                w * 0.05,
                h * 0.022,
                w * 0.05,
                h * 0.008,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: h * 0.004,
                children: [
                  if (label.isNotEmpty)
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: (w * 0.045),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                  if (description.isNotEmpty)
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: (w * 0.04),
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF666666),
                        height: 1.35,
//>>>>>>> origin/Punit3
                      ),
                    ),
                ],
              ),
            ),
// <<<<<<< HEAD
//
//           ],
//         ),
// =======
          ),
      ],
      // A long description can leave only part of the tab strip visible.
      body: Stack(
        children: [
          Positioned(top: 0, left: 0, right: 0, child: tabs),
          Positioned.fill(
            top: tabs.preferredSize.height,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUpcomingTab(state, w, h),
                NotificationListener<ScrollUpdateNotification>(
                  onNotification: _onPastScroll,
                  child: _buildPastTab(state, w, h),
                ),
              ],
            ),
          ),
        ],
//>>>>>>> origin/Punit3
      ),
    );
  }

// <<<<<<< HEAD
//   TabBar _buildElectionTabs(double w, double h) {
//     return TabBar(
//       controller: _tabController,
//       onTap: (index) {
//         _electionBloc.add(ChangeElectionTabEvent(index));
//       },
//       isScrollable: true,
//       tabAlignment: TabAlignment.start,
//       padding: EdgeInsets.symmetric(horizontal: w * 0.01),
//       labelPadding: EdgeInsets.symmetric(horizontal: w * 0.045),
//       overlayColor: WidgetStateProperty.all(Colors.transparent),
//       indicatorColor: const Color(0xFFFE3A31),
//       indicatorSize: TabBarIndicatorSize.label,
//       indicatorWeight: (h * 0.003).clamp(2.0, 3.5),
//       dividerColor: ColorScheme.of(context).onSurface.withValues(alpha: 0.15),
//       labelColor: Colors.black,
//       unselectedLabelColor: const Color(0xFF666666),
//       labelStyle: TextStyle(
//         fontSize: w * 0.04,
//         fontWeight: FontWeight.w700,
//         letterSpacing: 0.3,
//       ),
//       unselectedLabelStyle: TextStyle(
//         fontSize: w * 0.04,
//         fontWeight: FontWeight.w400,
//         letterSpacing: 0.3,
//       ),
//       tabs: const [
//         Tab(text: ElectionPageData.upcomingTab),
//         Tab(text: ElectionPageData.pastResultTab),
//       ],
//     );
//   }
//
// =======
// >>>>>>> origin/Punit
  Widget _buildUpcomingTab(ElectionState state, double w, double h) {
    if (state.upcomingStatus == ElectionStatus.loading ||
        state.upcomingStatus == ElectionStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Color(0xFFFE3A31),
        ),
      );
    }

    if (state.upcomingStatus == ElectionStatus.error) {
      return _buildErrorView(
        w: w,
        h: h,
        message: state.upcomingError ?? ElectionPageData.failedToLoadElections,
        onRetry: () => _electionBloc.add(FetchUpcomingElectionsEvent()),
      );
    }

    if (state.upcomingElections.isEmpty) {
      return RefreshIndicator(
        color: const Color(0xFFFE3A31),
        onRefresh: () async {
          _electionBloc.add(FetchUpcomingElectionsEvent());
        },
        child: ListView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: h * 0.25),
            Center(
              child: Text(
                ElectionPageData.noUpcomingElections,
                style: TextStyle(
                  fontSize: (w * 0.045),
                  color: const Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFE3A31),
      onRefresh: () async {
        _electionBloc.add(FetchUpcomingElectionsEvent());
      },
      child: ListView.builder(
        key: const PageStorageKey('upcoming-elections'),
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: h * 0.012, bottom: h * 0.03),
        itemCount: state.upcomingElections.length + 1,
        itemBuilder: (context, index) {
          if (index >= state.upcomingElections.length) {
            return SizedBox(height: h * 0.063);
          }
          final election = state.upcomingElections[index];
          return ElectionCard(election: election, isPast: false);
        },
      ),
    );
  }

  Widget _buildPastTab(ElectionState state, double w, double h) {
    if (state.pastStatus == ElectionStatus.loading ||
        state.pastStatus == ElectionStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Color(0xFFFE3A31),
        ),
      );
    }

    if (state.pastStatus == ElectionStatus.error &&
        state.pastElections.isEmpty) {
      return _buildErrorView(
        w: w,
        h: h,
        message: state.pastError ?? ElectionPageData.failedToLoadElections,
        onRetry: () =>
            _electionBloc.add(FetchPastElectionsEvent(loadMore: false)),
      );
    }

    if (state.pastElections.isEmpty) {
      return RefreshIndicator(
        color: const Color(0xFFFE3A31),
        onRefresh: () async {
          _electionBloc.add(FetchPastElectionsEvent(loadMore: false));
        },
        child: ListView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: h * 0.25),
            Center(
              child: Text(
                ElectionPageData.noPastElections,
                style: TextStyle(
                  fontSize: w * 0.045,
                  color: const Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFFE3A31),
      onRefresh: () async {
        _electionBloc.add(FetchPastElectionsEvent(loadMore: false));
      },
      child: ListView.builder(
        key: const PageStorageKey('past-elections'),
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: h * 0.012, bottom: h * 0.03),
        itemCount: state.pastElections.length + 1,
        itemBuilder: (context, index) {
          if (index >= state.pastElections.length) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.isLoadingMorePast)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: h * 0.02),
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFFFE3A31),
                      ),
                    ),
                  ),
                SizedBox(height: h * 0.063),
              ],
            );
          }

          final election = state.pastElections[index];
          return ElectionCard(
            election: election,
            isPast: true,
            onTap: () => _openResultScreen(election),
          );
        },
      ),
    );
  }

  Widget _buildErrorView({
    required double w,
    required double h,
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: w * 0.08),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: w * 0.14,
              color: const Color(0xFFFE3A31),
            ),
            SizedBox(height: h * 0.015),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: (w * 0.038).clamp(13.0, 16.0),
                color: const Color(0xFF555555),
              ),
            ),
            SizedBox(height: h * 0.02),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFE3A31),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(w * 0.03),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: w * 0.06,
                  vertical: h * 0.012,
                ),
              ),
              child: const Text(ElectionPageData.retry),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keep the tabs pinned when switching between descriptions of different heights.
class _ElectionHeaderPhysics extends ScrollPhysics {
  const _ElectionHeaderPhysics({super.parent});

  @override
  _ElectionHeaderPhysics applyTo(ScrollPhysics? ancestor) =>
      _ElectionHeaderPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    if (oldPosition.extentBefore > 0 && oldPosition.extentAfter == 0) {
      return newPosition.maxScrollExtent;
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}
