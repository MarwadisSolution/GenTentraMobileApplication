import 'ElectionPage_Modal.dart';

abstract class EventsPageEvent {}

class InitializeEventsPageEvent extends EventsPageEvent {
  final bool forceRefresh;
  InitializeEventsPageEvent({this.forceRefresh = false});
}

class LoadEventsPageEvent extends EventsPageEvent {
  final bool loadMore;
  final bool forceRefresh;

  LoadEventsPageEvent({
    this.loadMore = false,
    this.forceRefresh = false,
  });
}

class LoadMyEventsPageEvent extends EventsPageEvent {
  final bool loadMore;

  LoadMyEventsPageEvent({this.loadMore = false});
}

class ChangeEventsPageTabEvent extends EventsPageEvent {
  final EventsTabKind tab;

  ChangeEventsPageTabEvent(this.tab);
}

class SelectEventDateFilterEvent extends EventsPageEvent {
  final DateTime? date;

  SelectEventDateFilterEvent(this.date);
}

class ChangeCalendarMonthEvent extends EventsPageEvent {
  final DateTime month;

  ChangeCalendarMonthEvent(this.month);
}

class JoinUnjoinEventPageEvent extends EventsPageEvent {
  final int eventId;

  JoinUnjoinEventPageEvent(this.eventId);
}

class DeleteEventPageEvent extends EventsPageEvent {
  final int eventId;

  DeleteEventPageEvent(this.eventId);
}

class ClearEventsPageMessagesEvent extends EventsPageEvent {}
