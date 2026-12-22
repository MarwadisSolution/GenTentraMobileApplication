import 'package:flutter_bloc/flutter_bloc.dart';

import '../Reusable Functions/Drawer/profile_data_cache.dart';
import 'ElectionPage_Event.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_State.dart';
import 'EventPage_api.dart';

class EventsPageBloc extends Bloc<EventsPageEvent, EventsPageState> {
  final EventPageApi api;
  bool _isFetchingAll = false;
  bool _isFetchingMy = false;

  EventsPageBloc(this.api) : super(const EventsPageState()) {
    on<InitializeEventsPageEvent>(_onInitialize);
    on<LoadEventsPageEvent>(_onLoadEvents);
    on<LoadMyEventsPageEvent>(_onLoadMyEvents);
    on<ChangeEventsPageTabEvent>(_onChangeTab);
    on<SelectEventDateFilterEvent>(_onSelectDate);
    on<ChangeCalendarMonthEvent>(_onChangeMonth);
    on<JoinUnjoinEventPageEvent>(_onJoinUnjoin);
    on<DeleteEventPageEvent>(_onDelete);
    on<ClearEventsPageMessagesEvent>(_onClearMessages);
  }

  Future<void> _onInitialize(
    InitializeEventsPageEvent event,
    Emitter<EventsPageState> emit,
  ) async {
    final access = await api.resolveUserAccess();
    final EventsTabKind nextTab =
        (!access.canShowMyEvents && state.selectedTab == EventsTabKind.my)
            ? EventsTabKind.all
            : state.selectedTab;

    emit(
      state.copyWith(
        userAccess: access,
        selectedTab: nextTab,
      ),
    );

    add(LoadEventsPageEvent(forceRefresh: event.forceRefresh));
    if (access.canShowMyEvents) {
      add(LoadMyEventsPageEvent());
    }
  }

  Future<void> _onLoadEvents(
    LoadEventsPageEvent event,
    Emitter<EventsPageState> emit,
  ) async {
    if (_isFetchingAll) return;
    if (event.loadMore && (!state.hasMore || state.isLoadingMore)) return;

    final int targetPage = event.loadMore ? state.currentPage + 1 : 0;

    if (!event.loadMore) {
      emit(
        state.copyWith(
          status: EventsPageStatus.loading,
          errorMessage: null,
          isLoadingMore: false,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isLoadingMore: true,
          errorMessage: null,
        ),
      );
    }

    _isFetchingAll = true;
    try {
      final response = await api.fetchEvents(
        page: targetPage,
        size: state.pageSize,
      );

      final List<EventModel> updatedEvents = event.loadMore
          ? [...state.events, ...response.items]
          : response.items;

      final updatedAccess = _inferPoliticianIdIfNeeded(
        state.userAccess,
        updatedEvents,
      );

      emit(
        state.copyWith(
          status: EventsPageStatus.loaded,
          events: updatedEvents,
          userAccess: updatedAccess,
          currentPage: response.page,
          pageSize: response.size,
          hasMore: response.hasNext,
          isLoadingMore: false,
          errorMessage: null,
          lastFetchedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      if (event.loadMore && state.events.isNotEmpty) {
        emit(
          state.copyWith(
            status: EventsPageStatus.loaded,
            isLoadingMore: false,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: EventsPageStatus.error,
            errorMessage: e.toString().replaceFirst('Exception: ', ''),
            isLoadingMore: false,
          ),
        );
      }
    } finally {
      _isFetchingAll = false;
    }
  }

  Future<void> _onLoadMyEvents(
    LoadMyEventsPageEvent event,
    Emitter<EventsPageState> emit,
  ) async {
    final access = state.userAccess;
    if (!access.canShowMyEvents) return;

    final int? politicianId =
        access.isPolitician ? access.politicianId : null;
    final int? partyId = access.isAdmin ? access.adminPartyId : null;

    if ((politicianId == null || politicianId <= 0) &&
        (partyId == null || partyId <= 0)) {
      emit(
        state.copyWith(
          myEventsStatus: EventsPageStatus.loaded,
          myEvents: state.events.where(access.canManageEvent).toList(),
          myHasMore: false,
          isLoadingMoreMy: false,
        ),
      );
      return;
    }

    if (_isFetchingMy) return;
    if (event.loadMore && (!state.myHasMore || state.isLoadingMoreMy)) return;

    final int targetPage = event.loadMore ? state.myCurrentPage + 1 : 0;

    if (!event.loadMore) {
      emit(
        state.copyWith(
          myEventsStatus: EventsPageStatus.loading,
          myEventsErrorMessage: null,
          isLoadingMoreMy: false,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isLoadingMoreMy: true,
          myEventsErrorMessage: null,
        ),
      );
    }

    _isFetchingMy = true;
    try {
      final response = await api.fetchEvents(
        politicianId: politicianId,
        partyId: partyId,
        page: targetPage,
        size: state.pageSize,
      );

      final List<EventModel> updatedMyEvents = event.loadMore
          ? [...state.myEvents, ...response.items]
          : response.items;

      emit(
        state.copyWith(
          myEventsStatus: EventsPageStatus.loaded,
          myEvents: updatedMyEvents,
          myCurrentPage: response.page,
          myHasMore: response.hasNext,
          isLoadingMoreMy: false,
          myEventsErrorMessage: null,
        ),
      );
    } catch (e) {
      if (event.loadMore && state.myEvents.isNotEmpty) {
        emit(
          state.copyWith(
            myEventsStatus: EventsPageStatus.loaded,
            isLoadingMoreMy: false,
          ),
        );
      } else {
        emit(
          state.copyWith(
            myEventsStatus: EventsPageStatus.error,
            myEventsErrorMessage: e.toString().replaceFirst('Exception: ', ''),
            isLoadingMoreMy: false,
          ),
        );
      }
    } finally {
      _isFetchingMy = false;
    }
  }

  void _onChangeTab(
    ChangeEventsPageTabEvent event,
    Emitter<EventsPageState> emit,
  ) {
    if (event.tab == EventsTabKind.my && !state.userAccess.canShowMyEvents) {
      return;
    }

    emit(state.copyWith(selectedTab: event.tab));

    if (event.tab == EventsTabKind.my &&
        state.myEventsStatus == EventsPageStatus.initial) {
      add(LoadMyEventsPageEvent());
    }
  }

  void _onSelectDate(
    SelectEventDateFilterEvent event,
    Emitter<EventsPageState> emit,
  ) {
    if (event.date == null) {
      emit(
        state.copyWith(
          isDateFilterActive: false,
          selectedDate: null,
        ),
      );
      return;
    }

    final DateTime normalized = DateTime(
      event.date!.year,
      event.date!.month,
      event.date!.day,
    );

    emit(
      state.copyWith(
        isDateFilterActive: true,
        selectedDate: normalized,
        focusedMonth: DateTime(normalized.year, normalized.month, 1),
      ),
    );
  }

  void _onChangeMonth(
    ChangeCalendarMonthEvent event,
    Emitter<EventsPageState> emit,
  ) {
    final DateTime newMonth = DateTime(event.month.year, event.month.month, 1);
    final DateTime now = DateTime.now();

    DateTime targetDate;
    if (newMonth.year == now.year && newMonth.month == now.month) {
      targetDate = DateTime(now.year, now.month, now.day);
    } else {
      targetDate = DateTime(newMonth.year, newMonth.month, 1);
      final int daysInMonth =
          DateTime(newMonth.year, newMonth.month + 1, 0).day;
      for (int d = 1; d <= daysInMonth; d++) {
        final candidate = DateTime(newMonth.year, newMonth.month, d);
        if (state.events.any(
          (e) => EventsPageState.matchesSelectedDate(e, candidate),
        )) {
          targetDate = candidate;
          break;
        }
      }
    }

    emit(
      state.copyWith(
        focusedMonth: newMonth,
        selectedDate: targetDate,
        isDateFilterActive: true,
      ),
    );
  }

  Future<void> _onJoinUnjoin(
    JoinUnjoinEventPageEvent event,
    Emitter<EventsPageState> emit,
  ) async {
    final EventModel? currentEvent = _findEventById(event.eventId);
    if (currentEvent == null) {
      emit(
        state.copyWith(
          isSuccessInJoining: false,
          isErrorInJoining: true,
          actionErrorMessage: 'Event not found',
        ),
      );
      return;
    }

    final bool wasAttending = currentEvent.isRequestorAttending == true;

    emit(
      state.copyWith(
        joiningEventId: event.eventId,
        isSuccessInJoining: false,
        isErrorInJoining: false,
        joiningActionMessage: null,
        actionErrorMessage: null,
      ),
    );

    try {
      await api.joinUnJoinEvent(event.eventId);

      final bool newAttendingStatus = !wasAttending;
      final int oldCount = currentEvent.attendeeCount ?? 0;
      int newCount = newAttendingStatus
          ? oldCount + 1
          : (oldCount > 0 ? oldCount - 1 : 0);
      List<AttendeePreview>? updatedPreview = currentEvent.attendeesPreview;

      try {
        final attendance = await api.attendanceData(
          event.eventId,
          page: 0,
          size: 5,
        );
        updatedPreview = attendance.items;
        if (attendance.totalItems > 0 || !newAttendingStatus) {
          newCount = attendance.totalItems;
        }
      } catch (_) {
        updatedPreview = await _fallbackUpdatedPreview(
          currentPreview: currentEvent.attendeesPreview,
          joined: newAttendingStatus,
          eventId: event.eventId,
          currentUserId: state.userAccess.userId,
        );
      }

      if (newAttendingStatus && (updatedPreview == null || updatedPreview.isEmpty)) {
        updatedPreview = await _fallbackUpdatedPreview(
          currentPreview: currentEvent.attendeesPreview,
          joined: true,
          eventId: event.eventId,
          currentUserId: state.userAccess.userId,
        );
      }

      final updatedEvent = currentEvent.copyWith(
        isRequestorAttending: newAttendingStatus,
        attendeeCount: newCount,
        attendeesPreview: updatedPreview,
      );

      emit(
        state.copyWith(
          joiningEventId: null,
          events: _replaceEventInList(state.events, updatedEvent),
          myEvents: _replaceEventInList(state.myEvents, updatedEvent),
          isSuccessInJoining: true,
          isErrorInJoining: false,
          joiningActionMessage: newAttendingStatus
              ? 'Event joined successfully'
              : 'Event unjoined successfully',
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          joiningEventId: null,
          isSuccessInJoining: false,
          isErrorInJoining: true,
          actionErrorMessage: 'Please try again, failed to join the event',
        ),
      );
    }
  }

  Future<void> _onDelete(
    DeleteEventPageEvent event,
    Emitter<EventsPageState> emit,
  ) async {
    emit(
      state.copyWith(
        isEventDeleted: false,
        actionErrorMessage: null,
      ),
    );

    try {
      await api.deleteEvent(event.eventId);

      final updatedAll = List<EventModel>.from(state.events)
        ..removeWhere((item) => item.id == event.eventId);
      final updatedMy = List<EventModel>.from(state.myEvents)
        ..removeWhere((item) => item.id == event.eventId);

      emit(
        state.copyWith(
          events: updatedAll,
          myEvents: updatedMy,
          isEventDeleted: true,
          actionErrorMessage: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isEventDeleted: false,
          actionErrorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  void _onClearMessages(
    ClearEventsPageMessagesEvent event,
    Emitter<EventsPageState> emit,
  ) {
    emit(
      state.copyWith(
        isSuccessInJoining: false,
        isErrorInJoining: false,
        joiningActionMessage: null,
        isEventDeleted: false,
        actionErrorMessage: null,
      ),
    );
  }

  EventModel? _findEventById(int eventId) {
    for (final item in state.events) {
      if (item.id == eventId) return item;
    }
    for (final item in state.myEvents) {
      if (item.id == eventId) return item;
    }
    return null;
  }

  List<EventModel> _replaceEventInList(
    List<EventModel> list,
    EventModel updated,
  ) {
    return list
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
  }

  Future<List<AttendeePreview>?> _fallbackUpdatedPreview({
    required List<AttendeePreview>? currentPreview,
    required bool joined,
    required int eventId,
    required int? currentUserId,
  }) async {
    final list = List<AttendeePreview>.from(currentPreview ?? const []);
    final profile = await ProfileCache().getProfile();
    final int? profileUserId = currentUserId ??
        int.tryParse((profile?['userId'] ?? profile?['id'] ?? '').toString());

    if (!joined) {
      if (profileUserId != null) {
        list.removeWhere(
          (item) =>
              item.userId == profileUserId || item.user?.id == profileUserId,
        );
      }
      return list;
    }

    if (profileUserId != null &&
        list.any(
          (item) =>
              item.userId == profileUserId || item.user?.id == profileUserId,
        )) {
      return list;
    }

    final String? avatar =
        (profile?['avatarUrl'] ?? profile?['imageUrl'])?.toString();
    final String? name = profile?['firstName']?.toString();
    list.insert(
      0,
      AttendeePreview(
        eventId: eventId,
        userId: profileUserId,
        user: AttendeeUser(
          id: profileUserId,
          name: name,
          imageUrl: avatar,
        ),
      ),
    );
    return list;
  }

  EventsUserAccess _inferPoliticianIdIfNeeded(
    EventsUserAccess access,
    List<EventModel> fetchedEvents,
  ) {
    if (!access.isPolitician ||
        (access.politicianId != null && access.politicianId! > 0) ||
        access.userId == null) {
      return access;
    }

    for (final item in fetchedEvents) {
      if (item.authorUserId == access.userId &&
          item.author?.kind?.toUpperCase() == 'POLITICIAN' &&
          item.author?.id != null &&
          item.author!.id! > 0) {
        return access.copyWith(politicianId: item.author!.id);
      }
    }
    return access;
  }
}
