import 'package:flutter_bloc/flutter_bloc.dart';

import 'ElectionPage_Event.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_State.dart';
import 'ElectionPage_api.dart';

class ElectionBloc extends Bloc<ElectionEvent, ElectionState> {
  final ElectionPageApi apiService;
  final int pageSize = 20;
  bool _isFetchingUpcoming = false;
  bool _isFetchingPast = false;

  ElectionBloc(this.apiService) : super(const ElectionState()) {
    on<FetchUpcomingElectionsEvent>(_fetchUpcomingElections);
    on<FetchPastElectionsEvent>(_fetchPastElections);
    on<ChangeElectionTabEvent>(_changeTab);
  }

  void _changeTab(
    ChangeElectionTabEvent event,
    Emitter<ElectionState> emit,
  ) {
    emit(state.copyWith(selectedTab: event.tabIndex));
  }

  Future<void> _fetchUpcomingElections(
    FetchUpcomingElectionsEvent event,
    Emitter<ElectionState> emit,
  ) async {
    if (_isFetchingUpcoming) return;
    _isFetchingUpcoming = true;

    emit(
      state.copyWith(
        upcomingStatus: ElectionStatus.loading,
        upcomingError: null,
      ),
    );

    try {
      final response = await apiService.fetchUpcomingElections();
      emit(
        state.copyWith(
          upcomingStatus: ElectionStatus.loaded,
          upcomingLabel: response.label,
          upcomingDescription: response.description,
          upcomingElections: response.elections,
          upcomingError: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          upcomingStatus: ElectionStatus.error,
          upcomingError: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    } finally {
      _isFetchingUpcoming = false;
    }
  }

  Future<void> _fetchPastElections(
    FetchPastElectionsEvent event,
    Emitter<ElectionState> emit,
  ) async {
    if (_isFetchingPast) return;
    if (event.loadMore && !state.pastHasMore) return;

    final int targetPage = event.loadMore ? state.pastCurrentPage : 0;

    if (!event.loadMore) {
      emit(
        state.copyWith(
          pastStatus: ElectionStatus.loading,
          pastError: null,
          pastCurrentPage: 0,
          pastHasMore: true,
          isLoadingMorePast: false,
        ),
      );
    } else {
      if (state.pastStatus != ElectionStatus.loaded) return;
      emit(
        state.copyWith(
          isLoadingMorePast: true,
          pastError: null,
        ),
      );
    }

    _isFetchingPast = true;
    try {
      final response = await apiService.fetchPastElections(
        page: targetPage,
        size: pageSize,
      );

      final List<ElectionModel> updatedList = event.loadMore
          ? [...state.pastElections, ...response.elections]
          : response.elections;

      final bool hasMore = response.hasNext && response.elections.isNotEmpty;

      emit(
        state.copyWith(
          pastStatus: ElectionStatus.loaded,
          pastLabel: response.label.isNotEmpty ? response.label : state.pastLabel,
          pastDescription: response.description.isNotEmpty
              ? response.description
              : state.pastDescription,
          pastElections: updatedList,
          pastCurrentPage: targetPage + 1,
          pastHasMore: hasMore,
          isLoadingMorePast: false,
          pastError: null,
        ),
      );
    } catch (e) {
      if (event.loadMore && state.pastElections.isNotEmpty) {
        emit(
          state.copyWith(
            pastStatus: ElectionStatus.loaded,
            isLoadingMorePast: false,
          ),
        );
      } else {
        emit(
          state.copyWith(
            pastStatus: ElectionStatus.error,
            pastError: e.toString().replaceFirst('Exception: ', ''),
            isLoadingMorePast: false,
          ),
        );
      }
    } finally {
      _isFetchingPast = false;
    }
  }
}
