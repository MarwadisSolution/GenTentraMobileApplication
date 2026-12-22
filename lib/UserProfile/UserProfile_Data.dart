// ignore_for_file: file_names

abstract final class UserProfileData {
  static const tabs = ['INFO', 'DESCRIPTION', 'JOURNEY'];
  static const genders = {'MALE': 'Male', 'FEMALE': 'Female', 'OTHER': 'Other'};
  static const nameNotice =
      'You cannot change your first name or surname directly.\nPlease contact us.';
  static const dob = 'DOB / AGE';
  static const birthPlace = 'BIRTH PLACE';
  static const constituency = 'CONSTITUENCY';
  static const mobile = 'MOBILE NO.';
  static const address = 'ADDRESS';
  static const info = 'BASIC INFO';
  static const title = 'TITLE';
  static const year = 'YEAR';
  static const description = 'DESCRIPTION';
  static const addJourney = 'Add Journey';
  static const uploadImage = 'UPLOAD IMAGE';
  static const deleteImage = 'DELETE IMAGE';
  static const missingLink =
      'The server did not identify which politician profile belongs to your account. '
      'Please contact support to check the link.';
  static const denied = 'Only politicians can access their own profile.';
  static const loadError = 'Could not load your profile. Please try again.';
  static const saveError = 'Could not save your changes. Please try again.';
  static const refreshError =
      'Changes saved. Reload to see your updated profile.';
  static const saved = 'Changes saved.';
}
