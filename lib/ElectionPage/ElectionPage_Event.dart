abstract class ElectionEvent {}

class FetchUpcomingElectionsEvent extends ElectionEvent {}

class FetchPastElectionsEvent extends ElectionEvent {
  final bool loadMore;
  FetchPastElectionsEvent({this.loadMore = false});
}

class ChangeElectionTabEvent extends ElectionEvent {
  final int tabIndex;
  ChangeElectionTabEvent(this.tabIndex);
}
  