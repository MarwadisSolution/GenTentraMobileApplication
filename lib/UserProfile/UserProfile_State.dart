// ignore_for_file: file_names

import 'UserProfile_Modal.dart';

enum UserProfileStatus {
  initial,
  loading,
  ready,
  saving,
  saved,
  failure,
  denied,
}

class UserProfileState {
  final UserProfileStatus status;
  final UserProfile? profile;
  final String? error;

  const UserProfileState(this.status, {this.profile, this.error});

  bool get busy =>
      status == UserProfileStatus.loading || status == UserProfileStatus.saving;
}
