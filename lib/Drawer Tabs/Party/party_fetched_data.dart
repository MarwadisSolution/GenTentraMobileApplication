import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Development/development_apis.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Development/development_bloc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Development/development_tab.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/add_event.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/apis.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_bloc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/adding_feed.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/adding_quote.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Menifesto/add_menifest.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Menifesto/manifesto_tab.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_apis.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_data.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_modal.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/reusable_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Reusable Functions/reusable_functions.dart';
import 'Tabs/Development/adding_development.dart';
import 'Tabs/Feed Tab/apis.dart';
import 'Tabs/Feed Tab/feed_bloc.dart';
import 'Tabs/Feed Tab/feed_tab.dart';
import 'Tabs/Leadership Tab/leadership_tab.dart';
import 'Tabs/Menifesto/manifesto_apis.dart';
import 'Tabs/Menifesto/manifesto_bloc.dart' show ManifestoBloc;
import 'Tabs/Menifesto/manifesto_event.dart';
import 'Tabs/info_tab.dart';
import 'Tabs/journey_tab.dart';
import 'Tabs/symbol_tab.dart';

class PartyFetchedData extends StatefulWidget {
  final Map<String, dynamic> partyData;

  const PartyFetchedData({super.key, required this.partyData});

  @override
  State<PartyFetchedData> createState() => _PartyFetchedDataState();
}

class _PartyFetchedDataState extends State<PartyFetchedData>
    with SingleTickerProviderStateMixin {
  final apiService = PartyPageApis();
  late Future<Map<String, dynamic>> partyFullFuture;
  late TabController _tabController;

  // int _lastTabIndex = 0;
  bool? isAdmin;
  bool isPolitician = false;
  final ValueNotifier<int> _selectedTabIndex = ValueNotifier<int>(0);
  final ValueNotifier<double> _sheetProgress = ValueNotifier(0.0);

  Future<void> isAdminChecking() async {
    final prefs = await SharedPreferences.getInstance();

    final String? adminPartyId = prefs.getString("AdminOfParty");

    final String currentPartyId = widget.partyData["id"].toString();

    final bool admin = adminPartyId == currentPartyId;

    if (!mounted) return;

    setState(() {
      isAdmin = admin;
    });
  }

  Future<void> checkPolitician() async {
    final prefs = await SharedPreferences.getInstance();
    isPolitician = prefs.getString("role") == "ROLE_POLITICIAN";
  }

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 8, vsync: this);

    isAdminChecking();
    checkPolitician();
    _tabController.addListener(() {
      if (!mounted) return;

      if (!_tabController.indexIsChanging) {
        _selectedTabIndex.value = _tabController.index;
      }
    });

    partyFullFuture = apiService.fetchPartySingleWithIdFull(
      widget.partyData["id"],
    );
  }

  @override
  void dispose() {
    _sheetProgress.dispose();
    _selectedTabIndex.dispose();
    _tabController.dispose();
    isAddSelected.dispose();
    super.dispose();
  }

  Widget _buildTabContent({
    required int index,
    required PartyProfileModel party,
    required SymbolModel symbol,
    required List<JourneyModel> journey,
    required List<LeaderGroupModel> leaders,
    required List<MemberDirectoryModel> members,
    required Map<String, List<MemberDirectoryModel>> membersByRegion,
    required ScrollController scrollController,
  }) {
    switch (index) {
      case 0:
        return InfoTab(party: party);
      case 1:
        return SymbolTab(symbol: symbol);
      case 2:
        return JourneyTab(journeys: journey);
      case 3:
        return LeadershipTab(
          partyState: party.state,
          leaders: leaders,
          members: members,
          membersByRegion: membersByRegion,
        );
      case 4:
        return FeedTab(
          key: const ValueKey('feed_tab'),
          partyId: widget.partyData["id"],
          scrollController: scrollController,
          isVisible: _tabController.index == 4,
          fromWhichPage: "Party",
          politicianId:
          0, //------------------I have kept 0 as in party not needed
        );
      case 5:
        return DevelopmentTab(id: widget.partyData["id"],
            scrollController: scrollController,
            isVisible:  _tabController.index == 5,
            fromWhichPage: "Party"
        );
      case 6:
        return EventTab(
          partyId: widget.partyData["id"],
          scrollController: scrollController,
        );
      case 7:
        return ManifestoTab(
          partyId: widget.partyData["id"],
          scrollController: scrollController,
          isAdmin: isAdmin ?? false,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  final ValueNotifier<bool> isAddSelected = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery
        .of(context)
        .size
        .height;
    print(screenHeight);
    final double defaultSheetRatio = (screenHeight < 500)
        ? 0.45
        : (screenHeight < 800)
        ? 0.28
        : (screenHeight < 900)
        ? 0.247
        : (218.0 / screenHeight).clamp(0.1, 0.85);

    return MultiBlocProvider(
      providers: [
        BlocProvider<FeedBloc>(create: (_) => FeedBloc(FeedApis())),
        BlocProvider<EventsBloc>(create: (_) => EventsBloc(EventApis())),
        BlocProvider<ManifestoBloc>(
          create: (_) => ManifestoBloc(ManifestoApis()),
        ),
        BlocProvider<DevelopmentBloc>(create: (_)=>DevelopmentBloc(DevelopmentApis()),),
      ],
      child: Builder(
        builder: (context) {
          return GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Scaffold(
              backgroundColor: const Color(0xFFebebeb),
              body: Stack(
                children: [
                  ValueListenableBuilder<double>(
                    valueListenable: _sheetProgress,
                    builder: (context, progress, child) {
                      return BannerSection(
                        partyData: widget.partyData,
                        progress: progress,
                      );
                    },
                  ),
                  NotificationListener<DraggableScrollableNotification>(
                    onNotification: ((notification) {
                      final progress =
                      ((notification.extent - defaultSheetRatio) /
                          (0.9 - defaultSheetRatio))
                          .clamp(0.0, 1.0);
                      if ((progress - _sheetProgress.value).abs() > 0.005) {
                        _sheetProgress.value = progress;
                      }
                      return false;
                    }),
                    child: DraggableScrollableSheet(
                      initialChildSize: defaultSheetRatio,
                      minChildSize: defaultSheetRatio,
                      maxChildSize: 0.9,
                      builder: (context, scrollController) {
                        return Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(
                                MediaQuery.of(context).size.width * 0.06,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: MediaQuery.of(context).size.width * 0.03,
                                offset: Offset(
                                  0,
                                  -MediaQuery.of(context).size.height * 0.005,
                                ),
                              ),
                            ],
                          ),

                          child: FutureBuilder<Map<String, dynamic>>(
                            future: partyFullFuture,

                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(30),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Color(0xFFFE3A31),
                                    ),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Center(
                                  child: Text(snapshot.error.toString()),
                                );
                              }

                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }

                              final fullData = snapshot.data!;

                              final PartyProfileModel party =
                              fullData['party'] as PartyProfileModel;

                              final SymbolModel symbol =
                              fullData['symbol'] as SymbolModel;

                              final List<JourneyModel> journey =
                              fullData['journey'] as List<JourneyModel>;

                              final List<LeaderGroupModel> leaders =
                              fullData['leaderGroup'] as List<LeaderGroupModel>;

                              final List<MemberDirectoryModel> members =
                              fullData['members'] as List<MemberDirectoryModel>;

                              final Map<String, List<MemberDirectoryModel>> membersByRegion =
                              fullData['membersByRegion']
                              as Map<String, List<MemberDirectoryModel>>;

                              return CustomScrollView(
                                controller: scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),

                                slivers: [

                                  // 1. Party Details Section
                                  SliverToBoxAdapter(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PartyDetailsSection(
                                          key: const ValueKey('party_details'),
                                          partyData: widget.partyData,
                                          type: "PARTY",
                                        ),

                                        Container(
                                          height: MediaQuery.of(context).size.width *
                                              (6.0 / 375.0),
                                          width: double.infinity,
                                          color: const Color(0xFFEBEBEB),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // 2. Pinned TabBar
                                  SliverPersistentHeader(
                                    pinned: true,

                                    delegate: _SliverTabBarDelegate(
                                      TabBar(
                                        controller: _tabController,

                                        onTap: (index) {
                                          _selectedTabIndex.value = index;
                                        },

                                        tabAlignment: TabAlignment.center,

                                        overlayColor: WidgetStateProperty.all(
                                          Colors.transparent,
                                        ),

                                        padding: EdgeInsets.symmetric(
                                          horizontal: MediaQuery.of(context).size.width * 0.02,
                                        ),

                                        isScrollable: true,

                                        labelStyle:  TextStyle(
                                          ///----------------was 14
                                          fontSize: MediaQuery.of(context).size.width*0.04,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.25,
                                        ),

                                        unselectedLabelStyle:  TextStyle(
                                          ///----------------was 14
                                          fontSize: MediaQuery.of(context).size.width*0.04,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.25,
                                        ),

                                        labelColor: const Color(0xFF000000),

                                        unselectedLabelColor: const Color(0xFF666666),

                                        indicator: SmallTabIndicator(
                                          color: const Color(0xFFFE3A31),
                                          width: MediaQuery.of(context).size.width *
                                              (42.0 / 375.0),
                                          height: MediaQuery.of(context).size.height *
                                              (4.0 / 812.0),
                                          borderRadius: BorderRadius.circular(
                                            MediaQuery.of(context).size.width *
                                                (2.0 / 375.0),
                                          ),
                                        ),

                                        dividerColor: ColorScheme.of(context)
                                            .onSurface
                                            .withValues(alpha: 0.2),

                                        tabs: [
                                          Tab(text: PartyPageData.info),
                                          Tab(text: PartyPageData.symbol),
                                          Tab(text: PartyPageData.journey),
                                          Tab(text: PartyPageData.leadership),
                                          Tab(text: PartyPageData.feed),
                                          Tab(text: PartyPageData.development),
                                          Tab(text: PartyPageData.event),
                                          Tab(text: PartyPageData.manifesto),
                                        ],
                                      ),

                                      dividerHeight: 0,
                                    ),
                                  ),

                                  // 3. Dynamic Tab Content
                                  SliverToBoxAdapter(
                                    child: ValueListenableBuilder<int>(
                                      valueListenable: _selectedTabIndex,
                                      builder: (context, selectedIndex, child) {
                                        return _buildTabContent(
                                          index: selectedIndex,
                                          party: party,
                                          symbol: symbol,
                                          journey: journey,
                                          leaders: leaders,
                                          members: members,
                                          membersByRegion: membersByRegion,
                                          scrollController: scrollController,
                                        );
                                      },
                                    ),
                                  ),

                                  // 4. Bottom Spacing
                                  SliverToBoxAdapter(
                                    child: Container(
                                      color: Colors.white,
                                      height: MediaQuery.of(context).size.height * 0.06,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: _selectedTabIndex,
                    builder: (context, selectedIndex, child) {
                      if ((selectedIndex == 4 ||
                          selectedIndex == 5 ||
                          selectedIndex == 6 || selectedIndex == 7 ) &&
                          isAdmin == true) {
                        return Positioned(
                          bottom: MediaQuery
                              .of(context)
                              .size
                              .height * 0.03,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: InkWell(
                              onTap: () async {
                                isAddSelected.value = true;
                                await showGeneralDialog(
                                  context: context,
                                  barrierDismissible: true,
                                  barrierLabel: 'Close',
                                  barrierColor: Colors.black.withValues(
                                    alpha: 0.4,
                                  ),
                                  pageBuilder: (_, _, _) {
                                    return Stack(
                                      children: [
                                        Positioned(
                                          bottom:
                                          MediaQuery
                                              .of(
                                            context,
                                          )
                                              .size
                                              .height *
                                              0.03 +
                                              MediaQuery
                                                  .of(
                                                context,
                                              )
                                                  .size
                                                  .width *
                                                  0.2 +
                                              20,
                                          left: 0,
                                          right: 0,
                                          child: Center(
                                            child: VerticalActionMenu(

                                              height:
                                              MediaQuery
                                                  .of(
                                                context,
                                              )
                                                  .size
                                                  .height *
                                                  0.45,
                                              items: [
                                                ActionMenuItem(
                                                  imageIcon:
                                                  PartyPageData.addFeedIcon,
                                                  title: PartyPageData.feed,
                                                  onTap: () {
                                                    Navigator.pop(context);

                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) =>
                                                            BlocProvider.value(
                                                              value: context
                                                                  .read<
                                                                  FeedBloc
                                                              >(),
                                                              child: AddingFeed(
                                                                partyId: widget
                                                                    .partyData["id"],
                                                                editFeed: null,
                                                                fromWhichPage:
                                                                "Party",
                                                                politicianId:
                                                                0, //--------I have kept 0 as in party not needed
                                                              ),
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                                ActionMenuItem(
                                                  imageIcon: PartyPageData
                                                      .addquoteIcon,
                                                  title: PartyPageData.quotes,
                                                  onTap: () {
                                                    Navigator.pop(context);

                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) =>
                                                            BlocProvider.value(
                                                              value: context
                                                                  .read<
                                                                  FeedBloc
                                                              >(),
                                                              child: AddingQuote(
                                                                partyId: widget
                                                                    .partyData["id"],
                                                                editQuote: null,
                                                                fromWhichPage:
                                                                "Party",
                                                                politicianId:
                                                                0, //--------I have kept 0 as in party not needed
                                                              ),
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                ),

                                                ActionMenuItem(
                                                  imageIcon:
                                                  PartyPageData.addEventIcon,
                                                  title: PartyPageData.event,
                                                  onTap: () {
                                                    Navigator.pop(context);

                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) =>
                                                            BlocProvider.value(
                                                              value: context
                                                                  .read<
                                                                  EventsBloc
                                                              >(),
                                                              child: AddEvent(
                                                                partyId: widget
                                                                    .partyData["id"],
                                                                fromWhichPage:
                                                                "Party",
                                                                isPolitician: isPolitician,
                                                              ),
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                                ActionMenuItem(
                                                  imageIcon: PartyPageData
                                                      .newGroupIcon,
                                                  title: PartyPageData.development,
                                                  onTap: () {
                                                    Navigator.pop(context);

                                                    final developmentBloc = context.read<DevelopmentBloc>();

                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) => BlocProvider.value(
                                                          value: developmentBloc,
                                                          child: AddingDevelopment(
                                                            partyId: widget.partyData["id"],
                                                            editDevelopment: null,
                                                            fromWhichPage: "Party",
                                                            politicianId: 0,
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                                ActionMenuItem(
                                                  imageIcon: PartyPageData
                                                      .newGroupIcon,
                                                  title: PartyPageData.newGroup,
                                                  onTap: () {
                                                    // New Group action
                                                  },
                                                ),
                                                ActionMenuItem(
                                                  imageIcon: PartyPageData
                                                      .addMenifestoIcon,
                                                  title:
                                                  PartyPageData.manifesto,
                                                  onTap: () async {
                                                    Navigator.pop(context);

                                                    // Get the existing BLoC before navigating.
                                                    final manifestoBloc = context.read<ManifestoBloc>();

                                                    final result = await Navigator.push<bool>(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) => BlocProvider.value(
                                                          value: manifestoBloc,
                                                          child: AddManifest(
                                                            partyId: widget.partyData["id"],
                                                          ),
                                                        ),
                                                      ),
                                                    );

                                                    // Refresh the Manifesto tab after successful publishing.
                                                    if (result == true && mounted) {
                                                      manifestoBloc.add(
                                                        GetManifestosEvent(
                                                          partyId: widget.partyData["id"],
                                                        ),
                                                      );
                                                    }
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                  transitionDuration: const Duration(
                                    milliseconds: 650,
                                  ),
                                  transitionBuilder: (_, animation, _, child) {
                                    return SlideTransition(
                                      position:
                                      Tween<Offset>(
                                        begin: const Offset(0, 1),
                                        end: Offset.zero,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: animation,
                                          curve: Curves.easeInOutCubic,
                                        ),
                                      ),
                                      child: child,
                                    );
                                  },
                                );
                                isAddSelected.value = false;
                              },
                              child: ValueListenableBuilder(
                                valueListenable: isAddSelected,
                                builder: (context, isSelected, child) {
                                  return Container(
                                    height:
                                    MediaQuery
                                        .of(context)
                                        .size
                                        .width *
                                        0.18,
                                    decoration: BoxDecoration(
                                      gradient: GradientColors.primaryGradient,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: SvgPicture.asset(
                                        isSelected
                                            ? PartyPageData.crossIconLight
                                            : PartyPageData.addIconLight,
                                        height:
                                        MediaQuery
                                            .of(context)
                                            .size
                                            .width *
                                            0.06,
                                        width:
                                        MediaQuery
                                            .of(context)
                                            .size
                                            .width *
                                            0.06,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

///--------------Sliver TabBar Delegate
class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;
  final double dividerHeight;


  _SliverTabBarDelegate(
    this.tabBar, {
    this.dividerHeight = 0.0,
  }) : backgroundColor = Colors.white;

  @override
  Widget build(BuildContext context,
      double shrinkOffset,
      bool overlapsContent,) {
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
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.dividerHeight != dividerHeight;
  }
}
class SmallTabIndicator extends Decoration {
  final Color color;
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const SmallTabIndicator({
    required this.color,
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _SmallTabIndicatorPainter(
      color: color,
      width: width,
      height: height,
      borderRadius: borderRadius,
    );
  }
}

class _SmallTabIndicatorPainter extends BoxPainter {
  final Color color;
  final double width;
  final double height;
  final BorderRadius borderRadius;

  _SmallTabIndicatorPainter({
    required this.color,
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  void paint(
      Canvas canvas,
      Offset offset,
      ImageConfiguration configuration,
      ) {
    final Rect rect = Rect.fromLTWH(
      offset.dx + (configuration.size!.width - width) / 2,
      offset.dy + configuration.size!.height - height,
      width,
      height,
    );

    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      borderRadius.toRRect(rect),
      paint,
    );
  }
}