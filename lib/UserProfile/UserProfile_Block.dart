// ignore_for_file: file_names

import 'package:flutter_bloc/flutter_bloc.dart';

import 'UserProfile_Api.dart';
import 'UserProfile_Data.dart';
import 'UserProfile_Event.dart';
import 'UserProfile_State.dart';

class UserProfileBloc extends Bloc<UserProfileEvent, UserProfileState> {
  final UserProfileApi api;

  UserProfileBloc(this.api)
    : super(const UserProfileState(UserProfileStatus.initial)) {
    on<LoadUserProfile>((event, emit) async {
      if (state.busy) return;
      emit(const UserProfileState(UserProfileStatus.loading));
      await _fetch(emit);
    });
    on<SaveUserProfile>(_save);
  }

  Future<void> _fetch(
    Emitter<UserProfileState> emit, {
    bool saved = false,
  }) async {
    try {
      final profile = await api.fetchProfile();
      emit(
        UserProfileState(
          saved ? UserProfileStatus.saved : UserProfileStatus.ready,
          profile: profile,
        ),
      );
    } on ProfileAccessDenied catch (e) {
      emit(UserProfileState(UserProfileStatus.denied, error: e.message));
    } catch (e) {
      // Retry only the GET after a successful PATCH, never the mutation.
      emit(
        UserProfileState(
          UserProfileStatus.failure,
          error: saved
              ? UserProfileData.refreshError
              : e is UserProfileException
              ? e.message
              : UserProfileData.loadError,
        ),
      );
    }
  }

  Future<void> _save(
    SaveUserProfile event,
    Emitter<UserProfileState> emit,
  ) async {
    final current = state.profile;
    if (state.busy || current == null || current.id != event.profile.id) {
      return;
    }
    emit(UserProfileState(UserProfileStatus.saving, profile: current));
    try {
      await api.patchPolitician(
        event.profile,
        photoPath: event.photoPath,
        bannerPaths: event.bannerPaths,
        phoneChange: event.phoneChange,
      );
    } on ProfileAccessDenied catch (e) {
      emit(UserProfileState(UserProfileStatus.denied, error: e.message));
      return;
    } catch (e) {
      emit(
        UserProfileState(
          UserProfileStatus.failure,
          profile: current,
          error: e is UserProfileException
              ? e.message
              : UserProfileData.saveError,
        ),
      );
      return;
    }
    await _fetch(emit, saved: true);
  }
}
