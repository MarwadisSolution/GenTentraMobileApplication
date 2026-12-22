// ignore_for_file: file_names

import 'package:country_code_picker/country_code_picker.dart' show codes;

/// The full endpoint includes account and moderation fields that are not
/// editable here. Keep their original values for the save-all request.
class UserProfile {
  final int id;
  final Map<String, dynamic> _details;
  final List<ProfileJourney> journeys;

  UserProfile._(
    this.id,
    Map<String, dynamic> details,
    List<ProfileJourney> items,
  ) : _details = Map.unmodifiable(details),
      journeys = List.unmodifiable(items);

  factory UserProfile.fromJson(Map<String, dynamic> data) {
    final politician = data['politician'];
    final items = data['journeys'];
    if (politician is! Map<String, dynamic> || items is! List) {
      throw const FormatException('Incomplete profile');
    }
    final id = int.tryParse(politician['id'].toString());
    if (id == null || id <= 0) {
      throw const FormatException('Invalid profile ID');
    }
    return UserProfile._(id, politician, [
      for (final item in items) ProfileJourney.fromJson(item),
    ]);
  }

  String get fullName {
    final full = _details['fullName']?.toString().trim();
    if (full != null && full.isNotEmpty) return full;
    return ['title', 'name', 'middleName', 'surname']
        .map((key) => _details[key]?.toString().trim())
        .whereType<String>()
        .where((part) => part.isNotEmpty)
        .join(' ');
  }

  String? get photoUrl => _details['photoUrl'];
  String? get gender => _details['gender'];
  String? get dateOfBirth => _details['dateOfBirth'];
  String? get birthPlace => _details['birthPlace'];
  String? get constituency => _details['constituency'];
  String? get phone => _details['phone'];
  String? get address => _details['address'];
  String? get info => _details['info'];

  // Keep the calling code supplied with the account's phone number.
  late final String dialCode = _readDialCode();

  String _readDialCode() {
    final number = phone?.trim();
    if (number == null || !number.startsWith('+')) return '';
    String prefix = '';
    for (final country in codes) {
      final code = country['dial_code'];
      if (code != null &&
          number.startsWith(code) &&
          (prefix.isEmpty || code.length < prefix.length)) {
        prefix = code;
      }
    }
    return prefix;
  }

  String get mobileNumber => (phone ?? '').trim().substring(dialCode.length);

  UserProfile withInfo({
    required String gender,
    required String? dateOfBirth,
    required String birthPlace,
    required String constituency,
    required String address,
  }) => UserProfile._(id, {
    ..._details,
    'gender': gender,
    'dateOfBirth': dateOfBirth,
    'birthPlace': birthPlace.isEmpty ? null : birthPlace,
    'constituency': constituency.isEmpty ? null : constituency,
    'address': address.isEmpty ? null : address,
  }, journeys);

  UserProfile withDescription(String value) =>
      UserProfile._(id, {..._details, 'info': value}, journeys);

  UserProfile withJourneys(List<ProfileJourney> items) =>
      UserProfile._(id, _details, items);

  Map<String, dynamic> toSaveJson({PhoneChange? phoneChange}) {
    const fields = [
      'uniqueCode',
      'title',
      'name',
      'middleName',
      'surname',
      'gender',
      'dateOfBirth',
      'birthPlace',
      'education',
      'constituency',
      'state',
      'info',
      'locked',
      'hidden',
      'blocked',
      'photoUrl',
      'bannerImages',
      'address',
    ];
    return {
      'politician': {
        for (final key in fields)
          if (_details.containsKey(key)) key: _details[key],
        'position': _details['position'] ?? _details['designation'],
        'partyId': _details['partyId'] ?? _details['party']?['id'],
        if (phoneChange != null) ...{
          'phone': '$dialCode${phoneChange.mobile}',
          'password': phoneChange.password,
        },
      },
      'journeys': [for (final journey in journeys) journey.toJson()],
    };
  }
}

typedef PhoneChange = ({String mobile, String password});

class ProfileJourney {
  final String? title;
  final int? year;
  final String? body;
  final String? mediaUrl;
  final String? uploadPath;

  const ProfileJourney({
    this.title,
    this.year,
    this.body,
    this.mediaUrl,
    this.uploadPath,
  });

  factory ProfileJourney.fromJson(Map<String, dynamic> json) => ProfileJourney(
    title: json['title'],
    year: json['year'] == null ? null : int.parse(json['year'].toString()),
    body: json['body'],
    mediaUrl: json['mediaUrl'],
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'year': year,
    'body': body,
    'mediaUrl': uploadPath ?? mediaUrl,
  };
}
