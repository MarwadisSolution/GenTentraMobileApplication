
// ignore_for_file: file_names

import 'UserProfile_Modal.dart';

sealed class UserProfileEvent {
  const UserProfileEvent();
}

class LoadUserProfile extends UserProfileEvent {
  const LoadUserProfile();
}

class SaveUserProfile extends UserProfileEvent {
  final UserProfile profile;
  final String? photoPath;
  final List<String> bannerPaths;
  final PhoneChange? phoneChange;

    const SaveUserProfile(
      this.profile, {
      this.photoPath,
      this.bannerPaths = const [],
      this.phoneChange,
    });
}
