import 'package:flutter/material.dart';

import 'ElectionPage_Modal.dart';

enum EventsPageStatus {
  initial,
  loading,
  loaded,
  error,
}

class EventsPageState {
  static const Object _unset = Object();

  final EventsPageStatus status;
  final EventsPageStatus myEventsStatus;

  final List<EventModel> events;
  final List<EventModel> myEvents;
  final EventsUserAccess userAccess;

  final EventsTabKind selectedTab;
  final DateTime? selectedDate;
  final DateTime? focusedMonth;
  final bool isDateFilterActive;

  final int currentPage;
  final int pageSize;
  final bool hasMore;
  final bool isLoadingMore;

  final int myCurrentPage;
  final bool myHasMore;
  final bool isLoadingMoreMy;

  final String? errorMessage;
  final String? myEventsErrorMessage;

  final int? joiningEventId;
  final bool isSuccessInJoining;
  final bool isErrorInJoining;
  final String? joiningActionMessage;

  final bool isEventDeleted;
  final String? actionErrorMessage;
  final DateTime? lastFetchedAt;

  const EventsPageState({
    this.status = EventsPageStatus.initial,
    this.myEventsStatus = EventsPageStatus.initial,
    this.events = const [],
    this.myEvents = const [],
    this.userAccess = const EventsUserAccess(),
    this.selectedTab = EventsTabKind.all,
    this.selectedDate,
    this.focusedMonth,
    this.isDateFilterActive = true,
    this.currentPage = 0,
    this.pageSize = 50,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.myCurrentPage = 0,
    this.myHasMore = false,
    this.isLoadingMoreMy = false,
    this.errorMessage,
    this.myEventsErrorMessage,
    this.joiningEventId,
    this.isSuccessInJoining = false,
    this.isErrorInJoining = false,
    this.joiningActionMessage,
    this.isEventDeleted = false,
    this.actionErrorMessage,
    this.lastFetchedAt,
  });

  DateTime? get effectiveSelectedDate {
    if (!isDateFilterActive) return null;
    if (selectedDate != null) {
      return DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get effectiveFocusedMonth {
    if (focusedMonth != null) {
      return DateTime(focusedMonth!.year, focusedMonth!.month, 1);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  List<EventsTabKind> get availableTabs => userAccess.canShowMyEvents
      ? const [EventsTabKind.all, EventsTabKind.my, EventsTabKind.past]
      : const [EventsTabKind.all, EventsTabKind.past];

  int get selectedTabIndex {
    final idx = availableTabs.indexOf(selectedTab);
    return idx >= 0 ? idx : 0;
  }

  List<EventModel> get filteredEvents {
    final DateTime? activeDate = effectiveSelectedDate;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (selectedTab) {
      case EventsTabKind.all:
        return events
            .where((event) => matchesSelectedDate(event, activeDate))
            .toList();
      case EventsTabKind.my:
        final List<EventModel> source =
            (userAccess.politicianId != null || userAccess.adminPartyId != null)
                ? myEvents
                : events.where(userAccess.canManageEvent).toList();
        return source
            .where((event) => matchesSelectedDate(event, activeDate))
            .toList();
      case EventsTabKind.past:
        // On PAST EVENTS, if the active date is today (the default), show all
        // past events; if the user picks a past date, filter to that date.
        final DateTime? pastFilterDate = (activeDate != null &&
                activeDate.year == today.year &&
                activeDate.month == today.month &&
                activeDate.day == today.day)
            ? null
            : activeDate;
        return events
            .where(
              (event) =>
                  hasEventEnded(event) &&
                  matchesSelectedDate(event, pastFilterDate),
            )
            .toList();
    }
  }

  static bool hasEventEnded(EventModel event) {
    DateTime? endDateTime;
    if (event.eventTo != null) {
      final t = event.timeTo ?? const TimeOfDay(hour: 23, minute: 59);
      endDateTime = DateTime(
        event.eventTo!.year,
        event.eventTo!.month,
        event.eventTo!.day,
        t.hour,
        t.minute,
      );
    } else if (event.eventFrom != null) {
      final t =
          event.timeTo ?? event.timeFrom ?? const TimeOfDay(hour: 23, minute: 59);
      endDateTime = DateTime(
        event.eventFrom!.year,
        event.eventFrom!.month,
        event.eventFrom!.day,
        t.hour,
        t.minute,
      );
    }

    if (endDateTime == null) return false;
    final now = DateTime.now();
    return now.isAfter(endDateTime) || now.isAtSameMomentAs(endDateTime);
  }

  static bool matchesSelectedDate(EventModel event, DateTime? selectedDate) {
    if (selectedDate == null) return true;
    if (event.eventFrom == null) return false;

    final target = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final from = DateTime(
      event.eventFrom!.year,
      event.eventFrom!.month,
      event.eventFrom!.day,
    );

    if (event.eventTo != null) {
      final to = DateTime(
        event.eventTo!.year,
        event.eventTo!.month,
        event.eventTo!.day,
      );
      return !target.isBefore(from) && !target.isAfter(to);
    }

    return target.year == from.year &&
        target.month == from.month &&
        target.day == from.day;
  }

  EventsPageState copyWith({
    EventsPageStatus? status,
    EventsPageStatus? myEventsStatus,
    List<EventModel>? events,
    List<EventModel>? myEvents,
    EventsUserAccess? userAccess,
    EventsTabKind? selectedTab,
    Object? selectedDate = _unset,
    Object? focusedMonth = _unset,
    bool? isDateFilterActive,
    int? currentPage,
    int? pageSize,
    bool? hasMore,
    bool? isLoadingMore,
    int? myCurrentPage,
    bool? myHasMore,
    bool? isLoadingMoreMy,
    Object? errorMessage = _unset,
    Object? myEventsErrorMessage = _unset,
    Object? joiningEventId = _unset,
    bool? isSuccessInJoining,
    bool? isErrorInJoining,
    Object? joiningActionMessage = _unset,
    bool? isEventDeleted,
    Object? actionErrorMessage = _unset,
    Object? lastFetchedAt = _unset,
  }) {
    return EventsPageState(
      status: status ?? this.status,
      myEventsStatus: myEventsStatus ?? this.myEventsStatus,
      events: events ?? this.events,
      myEvents: myEvents ?? this.myEvents,
      userAccess: userAccess ?? this.userAccess,
      selectedTab: selectedTab ?? this.selectedTab,
      selectedDate: identical(selectedDate, _unset)
          ? this.selectedDate
          : selectedDate as DateTime?,
      focusedMonth: identical(focusedMonth, _unset)
          ? this.focusedMonth
          : focusedMonth as DateTime?,
      isDateFilterActive: isDateFilterActive ?? this.isDateFilterActive,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      myCurrentPage: myCurrentPage ?? this.myCurrentPage,
      myHasMore: myHasMore ?? this.myHasMore,
      isLoadingMoreMy: isLoadingMoreMy ?? this.isLoadingMoreMy,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      myEventsErrorMessage: identical(myEventsErrorMessage, _unset)
          ? this.myEventsErrorMessage
          : myEventsErrorMessage as String?,
      joiningEventId: identical(joiningEventId, _unset)
          ? this.joiningEventId
          : joiningEventId as int?,
      isSuccessInJoining: isSuccessInJoining ?? this.isSuccessInJoining,
      isErrorInJoining: isErrorInJoining ?? this.isErrorInJoining,
      joiningActionMessage: identical(joiningActionMessage, _unset)
          ? this.joiningActionMessage
          : joiningActionMessage as String?,
      isEventDeleted: isEventDeleted ?? this.isEventDeleted,
      actionErrorMessage: identical(actionErrorMessage, _unset)
          ? this.actionErrorMessage
          : actionErrorMessage as String?,
      lastFetchedAt: identical(lastFetchedAt, _unset)
          ? this.lastFetchedAt
          : lastFetchedAt as DateTime?,
    );
  }
}
