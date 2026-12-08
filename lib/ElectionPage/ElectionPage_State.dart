import 'ElectionPage_Modal.dart';

enum ElectionStatus {
  initial,
  loading,
  loaded,
  error,
}

class ElectionState {
  static const Object _unset = Object();

  final int selectedTab;

  final ElectionStatus upcomingStatus;
  final String upcomingLabel;
  final String upcomingDescription;
  final List<ElectionModel> upcomingElections;
  final String? upcomingError;

  final ElectionStatus pastStatus;
  final String pastLabel;
  final String pastDescription;
  final List<ElectionModel> pastElections;
  final String? pastError;
  final int pastCurrentPage;
  final bool pastHasMore;
  final bool isLoadingMorePast;

  const ElectionState({
    this.selectedTab = 0,
    this.upcomingStatus = ElectionStatus.initial,
    this.upcomingLabel = '',
    this.upcomingDescription = '',
    this.upcomingElections = const [],
    this.upcomingError,
    this.pastStatus = ElectionStatus.initial,
    this.pastLabel = '',
    this.pastDescription = '',
    this.pastElections = const [],
    this.pastError,
    this.pastCurrentPage = 0,
    this.pastHasMore = true,
    this.isLoadingMorePast = false,
  });

  String get activeLabel => selectedTab == 0 ? upcomingLabel : pastLabel;
  String get activeDescription =>
      selectedTab == 0 ? upcomingDescription : pastDescription;

  ElectionState copyWith({
    int? selectedTab,
    ElectionStatus? upcomingStatus,
    String? upcomingLabel,
    String? upcomingDescription,
    List<ElectionModel>? upcomingElections,
    Object? upcomingError = _unset,
    ElectionStatus? pastStatus,
    String? pastLabel,
    String? pastDescription,
    List<ElectionModel>? pastElections,
    Object? pastError = _unset,
    int? pastCurrentPage,
    bool? pastHasMore,
    bool? isLoadingMorePast,
  }) {
    return ElectionState(
      selectedTab: selectedTab ?? this.selectedTab,
      upcomingStatus: upcomingStatus ?? this.upcomingStatus,
      upcomingLabel: upcomingLabel ?? this.upcomingLabel,
      upcomingDescription: upcomingDescription ?? this.upcomingDescription,
      upcomingElections: upcomingElections ?? this.upcomingElections,
      upcomingError: identical(upcomingError, _unset)
          ? this.upcomingError
          : upcomingError as String?,
      pastStatus: pastStatus ?? this.pastStatus,
      pastLabel: pastLabel ?? this.pastLabel,
      pastDescription: pastDescription ?? this.pastDescription,
      pastElections: pastElections ?? this.pastElections,
      pastError: identical(pastError, _unset)
          ? this.pastError
          : pastError as String?,
      pastCurrentPage: pastCurrentPage ?? this.pastCurrentPage,
      pastHasMore: pastHasMore ?? this.pastHasMore,
      isLoadingMorePast: isLoadingMorePast ?? this.isLoadingMorePast,
    );
  }
}
