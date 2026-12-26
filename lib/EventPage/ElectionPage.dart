import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';

import '../Drawer Tabs/Party/Tabs/Event Tab/add_event.dart';
import '../Drawer Tabs/Party/Tabs/Event Tab/apis.dart';
import '../Drawer Tabs/Party/Tabs/Event Tab/event_tab_bloc.dart';
import '../Drawer Tabs/Party/Tabs/Event Tab/full_event_desc.dart';
import '../Drawer Tabs/Party/party_page_data.dart';
import '../Drawer Tabs/Party/reusable_functions.dart';
import '../Reusable Functions/reusable_functions.dart';
import '../Reusable Functions/sliver_app_bar_reusable.dart';
import 'ElectionPage_Data.dart';
import 'ElectionPage_Event.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_State.dart';
import 'EventPage_Block.dart';
import 'EventPage_api.dart';
import 'Reusable_Functions.dart';

class EventPage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const EventPage({
    super.key,
    required this.scaffoldKey,
  });

  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage> {
  late final EventsPageBloc _eventsPageBloc;

  @override
  void initState() {
    super.initState();
    _eventsPageBloc = EventsPageBloc(EventPageApi())
      ..add(InitializeEventsPageEvent());
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final h = MediaQuery.of(context).size.height;
    if (notification.metrics.extentAfter < h * 0.35) {
      final state = _eventsPageBloc.state;
      if (state.selectedTab == EventsTabKind.my) {
        if (state.myEventsStatus == EventsPageStatus.loaded &&
            state.myHasMore &&
            !state.isLoadingMoreMy) {
          _eventsPageBloc.add(LoadMyEventsPageEvent(loadMore: true));
        }
      } else {
        if (state.status == EventsPageStatus.loaded &&
            state.hasMore &&
            !state.isLoadingMore) {
          _eventsPageBloc.add(LoadEventsPageEvent(loadMore: true));
        }
      }
    }
    return false;
  }

  bool _hasEventStarted(EventModel event) {
    if (event.eventFrom == null || event.timeFrom == null) {
      return false;
    }
    final startDateTime = DateTime(
      event.eventFrom!.year,
      event.eventFrom!.month,
      event.eventFrom!.day,
      event.timeFrom!.hour,
      event.timeFrom!.minute,
    );
    final now = DateTime.now();
    return now.isAfter(startDateTime) || now.isAtSameMomentAs(startDateTime);
  }

  Future<void> _shareEvent(EventModel event) async {
    final String shareLink =
        'https://gentantrabackend-production.up.railway.app/event/${event.uuid}';
    await SharePlus.instance.share(
      ShareParams(text: 'Check out this post: \n$shareLink'),
    );
  }

  Future<void> _openCreateEvent(EventsUserAccess access) async {
    if (!access.canShowMyEvents) return;

    final bool? created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => EventsBloc(EventApis()),
          child: AddEvent(
            partyId: access.isPolitician ? 0 : (access.adminPartyId ?? 0),
            fromWhichPage: access.isPolitician ? 'Politician' : 'Party',
            isPolitician: access.isPolitician,
          ),
        ),
      ),
    );

    if (created == true && mounted) {
      _eventsPageBloc.add(InitializeEventsPageEvent(forceRefresh: true));
    }
  }

  Future<void> _openEditEvent(
    EventModel eventData,
    EventsUserAccess access,
  ) async {
    if (_hasEventStarted(eventData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'This event cannot be edited because it has already started.',
          ),
        ),
      );
      return;
    }

    final bool? updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => EventsBloc(EventApis()),
          child: AddEvent(
            partyId: access.isPolitician ? 0 : (access.adminPartyId ?? 0),
            eventToEdit: eventData,
            fromWhichPage: access.isPolitician ? 'Politician' : 'Party',
            isPolitician: access.isPolitician,
          ),
        ),
      ),
    );

    if (updated == true && mounted) {
      _eventsPageBloc.add(InitializeEventsPageEvent(forceRefresh: true));
    }
  }

  Future<bool> _confirmDeleteEvent() async {
    final bool? shouldDelete = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Delete',
      barrierColor: Colors.black.withValues(alpha: 0.25),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, _, _) {
        return popUpMessageForDeleteOrCancel(
          dialogContext,
          PartyPageData.calenderIcon,
          'Would you like to Delete Event?',
          'Once deleted, this event will be permanently removed.',
          () {},
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: child,
        );
      },
    );

    return shouldDelete == true && mounted;
  }

  Future<void> _deleteEvent(EventModel eventData) async {
    if (eventData.id == null) return;
    final confirmed = await _confirmDeleteEvent();
    if (!confirmed) return;
    _eventsPageBloc.add(DeleteEventPageEvent(eventData.id!));
  }

  void _openFullEventDetails(EventModel initialEvent) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pageContext) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: BlocProvider.value(
              value: _eventsPageBloc,
              child: BlocBuilder<EventsPageBloc, EventsPageState>(
                builder: (context, state) {
                  final EventModel liveEvent =
                      _findLiveEvent(state, initialEvent);
                  final bool canManage =
                      state.userAccess.canManageEvent(liveEvent);
                  final bool isPolOwner =
                      canManage && state.userAccess.isPolitician;

                  return FullEventDesc(
                    eventData: liveEvent,
                    partyId: state.userAccess.adminPartyId ?? 0,
                    isAdmin: canManage,
                    fromWhichPage: isPolOwner ? 'Politician' : 'Party',
                    isPolitician: isPolOwner,
                    useParentEventsBloc: false,
                    useSoftJoinedStyle: true,
                    isFullScreen: true,
                    isJoiningOverride: state.joiningEventId == liveEvent.id,
                    onJoinOverride: () {
                      if (liveEvent.id == null) return;
                      _eventsPageBloc
                          .add(JoinUnjoinEventPageEvent(liveEvent.id!));
                    },
                    onEditOverride: () async {
                      if (_hasEventStarted(liveEvent)) {
                        ScaffoldMessenger.of(pageContext).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text(
                              'This event cannot be edited because it has already started.',
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(pageContext);
                      await _openEditEvent(liveEvent, state.userAccess);
                    },
                    onDeleteOverride: () async {
                      if (liveEvent.id == null) return;
                      final confirmed = await _confirmDeleteEvent();
                      if (!confirmed) return;
                      if (pageContext.mounted) {
                        Navigator.pop(pageContext);
                      }
                      _eventsPageBloc.add(DeleteEventPageEvent(liveEvent.id!));
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  EventModel _findLiveEvent(EventsPageState state, EventModel fallback) {
    for (final item in state.events) {
      if (item.id == fallback.id) return item;
    }
    for (final item in state.myEvents) {
      if (item.id == fallback.id) return item;
    }
    return fallback;
  }

  @override
  void dispose() {
    _eventsPageBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return BlocProvider.value(
      value: _eventsPageBloc,
      child: BlocConsumer<EventsPageBloc, EventsPageState>(
        listener: (context, state) {
          if (state.isSuccessInJoining) {
            _eventsPageBloc.add(ClearEventsPageMessagesEvent());
          }

          if (state.isErrorInJoining) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.red,
                content: Text(
                  state.actionErrorMessage ??
                      'Please try again, failed to join the event',
                ),
              ),
            );
            _eventsPageBloc.add(ClearEventsPageMessagesEvent());
          }

          if (state.isEventDeleted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
                content: Text('Event deleted successfully'),
              ),
            );
            _eventsPageBloc.add(ClearEventsPageMessagesEvent());
          } else if (state.actionErrorMessage != null &&
              state.actionErrorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 2),
                content: Text(state.actionErrorMessage!),
              ),
            );
            _eventsPageBloc.add(ClearEventsPageMessagesEvent());
          }
        },
        builder: (context, state) {
// <<<<<<< HEAD
//           return Scaffold(
//             backgroundColor: Colors.white,
//             body: CustomScrollView(
//               physics: const NeverScrollableScrollPhysics(),
//               slivers: [
//                 ReusableSliverAppBar(
//                   title: EventsPageData.title,
//                   automaticallyImplyLeading: false,
//                   height: h * 0.05,
//                   onMenuTap: () {
//                     widget.scaffoldKey.currentState?.openDrawer();
//                   },
//
//                 ),
//                 SliverFillRemaining(
//                   child: Stack(
//                     children: [
//                       Container(
//                         height: h * 0.08,
//                         width: double.infinity,
//                         decoration: const BoxDecoration(
//                           gradient: GradientColorsForBellowAppbar
//                               .gradientBelowAppbar,
//                         ),
//                       ),
//                       Positioned.fill(
//                         top: 0,
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.only(
//                               topLeft: Radius.circular(w * 0.065),
//                               topRight: Radius.circular(w * 0.065),
//                             ),
//                           ),
//                           clipBehavior: Clip.antiAlias,
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               EventCalendarFilter(
//                                 focusedMonth: state.effectiveFocusedMonth,
//                                 selectedDate: state.effectiveSelectedDate,
//                                 events: state.selectedTab == EventsTabKind.my &&
//                                         (state.userAccess.politicianId != null ||
//                                             state.userAccess.adminPartyId !=
//                                                 null)
//                                     ? state.myEvents
//                                     : state.events,
//                                 onDateSelected: (date) {
//                                   _eventsPageBloc.add(
//                                     SelectEventDateFilterEvent(date),
//                                   );
//                                 },
//                                 onMonthChanged: (month) {
//                                   _eventsPageBloc.add(
//                                     ChangeCalendarMonthEvent(month),
//                                   );
//                                 },
//                               ),
//                               EventTabStrip(
//                                 tabs: state.availableTabs,
//                                 selectedTab: state.selectedTab,
//                                 onTabSelected: (tab) {
//                                   _eventsPageBloc.add(
//                                     ChangeEventsPageTabEvent(tab),
//                                   );
//                                 },
//                               ),
//                               Expanded(
//                                 child: _buildEventsBody(state, w, h),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
// =======
          return AnnotatedRegion<SystemUiOverlayStyle>(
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
// <<<<<<< HEAD
//                     child: _buildEventsScrollView(state, w, h),
// //>>>>>>> origin/Punit3
// =======
                    child: _buildEventsLayout(state, w, h),
// >>>>>>> origin/Punit3
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventsLayout(EventsPageState state, double w, double h) {
    return CustomScrollView(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        ReusableSliverAppBar(
          title: EventsPageData.title,
          automaticallyImplyLeading: false,
          height: h * 0.06,
          onMenuTap: () => widget.scaffoldKey.currentState?.openDrawer(),
          actions: [
            IconButton(
              onPressed: () => _openCreateEvent(state.userAccess),
              icon: SvgPicture.asset(EventsPageData.plusIcon),
            ),
            IconButton(
              onPressed: () {},
              icon: SvgPicture.asset(EventsPageData.bellIcon),
            ),
          ],
        ),
        SliverFillRemaining(
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(w * 0.06),
            ),
            clipBehavior: Clip.antiAlias,
            child: _buildEventsScrollView(state, w, h),
          ),
        ),
      ],
    );
  }

  Widget _buildEventsScrollView(EventsPageState state, double w, double h) {
    final useMyEvents = state.selectedTab == EventsTabKind.my &&
        (state.userAccess.politicianId != null ||
            state.userAccess.adminPartyId != null);

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: EventCalendarFilter(
            focusedMonth: state.effectiveFocusedMonth,
            selectedDate: state.effectiveSelectedDate,
            events: useMyEvents ? state.myEvents : state.events,
            onDateSelected: (date) {
              _eventsPageBloc.add(SelectEventDateFilterEvent(date));
            },
            onMonthChanged: (month) {
              _eventsPageBloc.add(ChangeCalendarMonthEvent(month));
            },
          ),
        ),
      ],
      body: Column(
        children: [
          EventTabStrip(
            tabs: state.availableTabs,
            selectedTab: state.selectedTab,
            onTabSelected: (tab) {
              _eventsPageBloc.add(ChangeEventsPageTabEvent(tab));
            },
          ),
          Expanded(
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: _onScroll,
              child: _buildEventsBody(state, w, h),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsBody(EventsPageState state, double w, double h) {
    final bool isMyTab = state.selectedTab == EventsTabKind.my;
    final EventsPageStatus activeStatus =
        isMyTab &&
                (state.userAccess.politicianId != null ||
                    state.userAccess.adminPartyId != null)
            ? state.myEventsStatus
            : state.status;
    final List<EventModel> filteredEvents = state.filteredEvents;
    final bool isLoadingMore =
        isMyTab ? state.isLoadingMoreMy : state.isLoadingMore;

    if ((activeStatus == EventsPageStatus.loading ||
            activeStatus == EventsPageStatus.initial) &&
        filteredEvents.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Color(0xFFFE3A31),
        ),
      );
    }

    if (activeStatus == EventsPageStatus.error && filteredEvents.isEmpty) {
      final String err = (isMyTab
              ? state.myEventsErrorMessage
              : state.errorMessage) ??
          EventsPageData.failedToLoadEvents;
      return _buildErrorView(
        w: w,
        h: h,
        message: err,
        onRetry: () {
          if (isMyTab) {
            _eventsPageBloc.add(LoadMyEventsPageEvent());
          } else {
            _eventsPageBloc.add(LoadEventsPageEvent(forceRefresh: true));
          }
        },
      );
    }

    if (filteredEvents.isEmpty) {
      return RefreshIndicator(
        color: const Color(0xFFFE3A31),
        onRefresh: () async {
          _eventsPageBloc.add(InitializeEventsPageEvent(forceRefresh: true));
        },
        child: ListView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: h * 0.18),
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _emptyMessageForState(state),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: (w * 0.038).clamp(13.0, 16.0),
                        color: const Color(0xFF666666),
                      ),
                    ),
                    if (state.effectiveSelectedDate != null &&
                        state.selectedTab != EventsTabKind.past) ...[
                      SizedBox(height: h * 0.015),
                      TextButton(
                        onPressed: () {
                          _eventsPageBloc.add(
                            SelectEventDateFilterEvent(null),
                          );
                        },
                        child: Text(
                          EventsPageData.allDates,
                          style: TextStyle(
                            fontSize: (w * 0.035).clamp(12.0, 15.0),
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFE3A31),
                          ),
                        ),
                      ),
                    ],
                  ],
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
        _eventsPageBloc.add(InitializeEventsPageEvent(forceRefresh: true));
      },
      child: ListView.separated(
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          top: h * 0.015,
          bottom: h * 0.03,
        ),
        itemCount: filteredEvents.length + 1,
        separatorBuilder: (_, index) {
          if (index >= filteredEvents.length - 1) {
            return const SizedBox.shrink();
          }
          return SizedBox(height: h * 0.018);
        },
        itemBuilder: (context, index) {
          if (index >= filteredEvents.length) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoadingMore)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: h * 0.025),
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

          final eventData = filteredEvents[index];
          final bool canManage = state.userAccess.canManageEvent(eventData);

          return EventPageCardItem(
            key: ValueKey(
              'event_${eventData.id}_${state.effectiveSelectedDate?.toIso8601String() ?? "all"}',
            ),
            eventData: eventData,
            canManage: canManage,
            isPolitician: state.userAccess.isPolitician,
            isJoining: state.joiningEventId == eventData.id,
            onTap: () => _openFullEventDetails(eventData),
            onShare: () => _shareEvent(eventData),
            onJoin: () {
              if (eventData.id == null) return;
              _eventsPageBloc.add(JoinUnjoinEventPageEvent(eventData.id!));
            },
            onEdit: () => _openEditEvent(eventData, state.userAccess),
            onDelete: () => _deleteEvent(eventData),
          );
        },
      ),
    );
  }

  String _emptyMessageForState(EventsPageState state) {
    final DateTime? activeDate = state.effectiveSelectedDate;
    if (activeDate != null && state.selectedTab != EventsTabKind.past) {
      return EventsPageData.noEventsFound;
    }
    switch (state.selectedTab) {
      case EventsTabKind.all:
        return EventsPageData.noEventsFound;
      case EventsTabKind.my:
        return EventsPageData.noMyEventsFound;
      case EventsTabKind.past:
        return EventsPageData.noPastEventsFound;
    }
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
              child: const Text(EventsPageData.retry),
            ),
          ],
        ),
      ),
    );
  }
}
