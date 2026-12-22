import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

  const ElectionPage({
    super.key,
    required this.scaffoldKey,
  });

  @override
  State<ElectionPage> createState() => _ElectionPageState();
}

class _ElectionPageState extends State<ElectionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ElectionBloc _electionBloc;
  final ScrollController _pastScrollController = ScrollController();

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

    _pastScrollController.addListener(_onPastScroll);
  }

  void _onPastScroll() {
    if (!_pastScrollController.hasClients) return;
    final h = MediaQuery.of(context).size.height;
    if (_pastScrollController.position.extentAfter < h * 0.35) {
      final state = _electionBloc.state;
      if (state.pastStatus == ElectionStatus.loaded &&
          state.pastHasMore &&
          !state.isLoadingMorePast) {
        _electionBloc.add(FetchPastElectionsEvent(loadMore: true));
      }
    }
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
    _pastScrollController.dispose();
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
      child: Scaffold(
        backgroundColor: Colors.white,
        body: CustomScrollView(
          physics: const NeverScrollableScrollPhysics(),
          slivers: [
            ReusableSliverAppBar(
              title: ElectionPageData.title,
              automaticallyImplyLeading: false,
              height: h * 0.06,
              onMenuTap: () {
                widget.scaffoldKey.currentState?.openDrawer();
              },
              // actions: [
              //   IconButton(
              //     onPressed: () {},
              //     icon: SvgPicture.asset(ElectionPageData.plusIcon),
              //   ),
              //   IconButton(
              //     onPressed: () {},
              //     icon: SvgPicture.asset(ElectionPageData.bellIcon),
              //   ),
              // ],
            ),
            SliverFillRemaining(
              child: Stack(
                children: [
                  Container(
                    height: h * 0.08,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: GradientColorsForBellowAppbar.gradientBelowAppbar,
                    ),
                  ),
                  Positioned.fill(
                    top: h * 0.02,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(w * 0.065),
                          topRight: Radius.circular(w * 0.065),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: BlocBuilder<ElectionBloc, ElectionState>(
                        builder: (context, state) {
                          final activeLabel = state.activeLabel;
                          final activeDescription = state.activeDescription;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (activeLabel.isNotEmpty ||
                                  activeDescription.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: w * 0.05,
                                    right: w * 0.05,
                                    top: h * 0.022,
                                    bottom: h * 0.008,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (activeLabel.isNotEmpty)
                                        Text(
                                          activeLabel,
                                          style: TextStyle(
                                            fontSize:
                                                (w * 0.042).clamp(15.0, 19.0),
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF1A1A1A),
                                          ),
                                        ),
                                      if (activeDescription.isNotEmpty) ...[
                                        SizedBox(height: h * 0.004),
                                        Text(
                                          activeDescription,
                                          style: TextStyle(
                                            fontSize:
                                                (w * 0.034).clamp(12.0, 15.0),
                                            fontWeight: FontWeight.w400,
                                            color: const Color(0xFF666666),
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              TabBar(
                                controller: _tabController,
                                onTap: (index) {
                                  _electionBloc
                                      .add(ChangeElectionTabEvent(index));
                                },
                                isScrollable: true,
                                tabAlignment: TabAlignment.start,
                                padding: EdgeInsets.symmetric(
                                  horizontal: w * 0.01,
                                ),
                                labelPadding: EdgeInsets.symmetric(
                                  horizontal: w * 0.045,
                                ),
                                overlayColor: WidgetStateProperty.all(
                                  Colors.transparent,
                                ),
                                indicatorColor: const Color(0xFFFE3A31),
                                indicatorSize: TabBarIndicatorSize.label,
                                indicatorWeight: (h * 0.003).clamp(2.0, 3.5),
                                dividerColor: ColorScheme.of(context)
                                    .onSurface
                                    .withValues(alpha: 0.15),
                                labelColor: Colors.black,
                                unselectedLabelColor: const Color(0xFF666666),
                                labelStyle: TextStyle(
                                  fontSize: (w * 0.034).clamp(12.0, 15.0),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                                unselectedLabelStyle: TextStyle(
                                  fontSize: (w * 0.034).clamp(12.0, 15.0),
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.3,
                                ),
                                tabs: const [
                                  Tab(text: ElectionPageData.upcomingTab),
                                  Tab(text: ElectionPageData.pastResultTab),
                                ],
                              ),
                              Expanded(
                                child: TabBarView(
                                  controller: _tabController,
                                  children: [
                                    _buildUpcomingTab(state, w, h),
                                    _buildPastTab(state, w, h),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: h * 0.25),
            Center(
              child: Text(
                ElectionPageData.noUpcomingElections,
                style: TextStyle(
                  fontSize: (w * 0.038).clamp(13.0, 16.0),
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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          top: h * 0.012,
          bottom: h * 0.03,
        ),
        itemCount: state.upcomingElections.length + 1,
        itemBuilder: (context, index) {
          if (index >= state.upcomingElections.length) {
            return SizedBox(height: h * 0.063);
          }
          final election = state.upcomingElections[index];
          return ElectionCard(
            election: election,
            isPast: false,
          );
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
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: h * 0.25),
            Center(
              child: Text(
                ElectionPageData.noPastElections,
                style: TextStyle(
                  fontSize: (w * 0.038).clamp(13.0, 16.0),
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
        controller: _pastScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          top: h * 0.012,
          bottom: h * 0.03,
        ),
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
