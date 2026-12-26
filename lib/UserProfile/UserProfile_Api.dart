import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Login Page/Refresh Token/refresh_token.dart';
import '../Login Page/politician_link.dart';
import '../Reusable Functions/reusable_functions.dart' show api;
import 'UserProfile_Data.dart';
import 'UserProfile_Modal.dart';

// class UserProfileApi {
//   final Dio _dio = apiClient;
//
//   Future<UserProfileModal> fetchUserProfile(int id) async {
//     try {
//       final response = await _dio.get(
//         "$api/api/v1/profile/politicians/$id/full",
//       );
//       if (response.statusCode == 200 || response.statusCode == 201) {
//         return UserProfileModal.fromJson(response.data["data"]);
//       }
//       print(response.data);
//       throw Exception("Failed to fetch user profile");
//     } catch (e) {
//       print("Fetch User Profile Error: $e");
//       rethrow;
//     }
//   }
//
//   Future<String> patchPoliticianData(int id, FormData data) async {
//     try {
//       final response = await _dio.patch(
//         "$api/api/v1/profile/politicians/$id/save-all",
//         data: data,
//       );
//       if(response.statusCode!=200 || response.statusCode!=201){
//         pragma(response.data);
//         return "Failed to update user profile";
//       }
//       return "Successfully updated";
//
//     }
//     on DioException catch(e){
//       final msg = e.response?.data?["error"]?["message"];
//
//       return msg?.toString() ??
//           (e.message ?? "Failed to update user profile");
//     }
//     catch (e) {
//       return e.toString();
//     }
//   }
// }


class UserProfileException implements Exception {
  final String message;
  const UserProfileException(this.message);
}

class ProfileAccessDenied extends UserProfileException {
  const ProfileAccessDenied() : super(UserProfileData.denied);
}

class UserProfileApi {
  static Options _profileOptions(String? uuid) => Options(
    extra: {'requiredRole': PoliticianLink.role, 'requiredUserUuid': uuid},
  );

  final Dio _dio;
  UserProfileApi({Dio? dio}) : _dio = dio ?? apiClient;

  // Login and token refresh store auth.role. A politician ID on its own
  // never grants access, and an explicit role from /me must agree.
  static bool canAccess(
    SharedPreferences session, {
    Map<String, dynamic>? account,
  }) {
    final accountRole = account?['role'];
    return session.getBool('isLogged') != false &&
        (session.getString('accessToken')?.trim().isNotEmpty ?? false) &&
        session.getString('role')?.trim() == PoliticianLink.role &&
        (accountRole == null || accountRole == PoliticianLink.role);
  }

  Future<({int? id, String? uuid})> _currentAccount() async {
    final prefs = await SharedPreferences.getInstance();
    if (!canAccess(prefs)) throw const ProfileAccessDenied();

    // Check the active account, never a previous user's cached drawer data.
    final uuid = prefs.getString('userUuid');
    final account = _data(
      await _dio.get('$api/api/v1/profile/me', options: _profileOptions(uuid)),
    );
    if (!canAccess(prefs, account: account) ||
        prefs.getString('userUuid') != uuid ||
        (account['userUuid'] != null && account['userUuid'] != uuid)) {
      throw const ProfileAccessDenied();
    }
    int? id = await PoliticianLink.resolve(prefs, account);
    if (id != null || PoliticianLink.hasLink(account)) {
      return (id: id, uuid: uuid);
    }

    // Fallback for backends where /me, login, and refresh omit politicianId:
    // verify the active session's own JWT or /me/logins userId and match it
    // uniquely against the server's politician or event author records.
    final token = prefs.getString('accessToken');
    id = PoliticianLink.extractPoliticianIdFromJwt(token, expectedUuid: uuid);
    if (id == null) {
      final userId =
          PoliticianLink.toPositiveInt(account['userId']) ??
          PoliticianLink.toPositiveInt(account['id']) ??
          PoliticianLink.extractUserIdFromJwt(token, expectedUuid: uuid) ??
          await _fetchAuthenticatedUserId(uuid) ??
          PoliticianLink.extractNumericSubFromJwt(token, expectedUuid: uuid);
      if (userId != null) {
        id =
            await _lookupPoliticianIdInDirectory(userId, uuid) ??
            await _lookupPoliticianIdInEvents(userId, uuid);
      }
    }

    final latestPrefs = await SharedPreferences.getInstance();
    if (!canAccess(latestPrefs) || latestPrefs.getString('userUuid') != uuid) {
      throw const ProfileAccessDenied();
    }
    return (id: id, uuid: uuid);
  }

  Future<int?> _fetchAuthenticatedUserId(String? uuid) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/me/logins',
        queryParameters: const {'page': 0, 'size': 1},
        options: _profileOptions(uuid),
      );
      final body = response.data;
      if (body is! Map || body['success'] == false) return null;
      final data = body['data'];
      final items = data is Map ? data['items'] : data;
      if (items is! List || items.isEmpty) return null;
      final first = items.first;
      return first is Map
          ? PoliticianLink.toPositiveInt(first['userId'] ?? first['user_id'])
          : null;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _lookupPoliticianIdInDirectory(int userId, String? uuid) async {
    const pageSize = 100;
    const maxPages = 20;
    final matches = <int>{};
    try {
      for (int page = 0; page < maxPages; page++) {
        final response = await _dio.get(
          '$api/api/v1/profile/politicians',
          queryParameters: {'page': page, 'size': pageSize},
          options: _profileOptions(uuid),
        );
        final body = response.data;
        if (body is! Map || body['success'] == false) return null;
        final data = body['data'];
        final items = data is Map ? data['items'] : data;
        if (items is! List || items.isEmpty) break;
        for (final item in items) {
          if (item is! Map) continue;
          final ownerUserId =
              PoliticianLink.toPositiveInt(item['userId']) ??
              PoliticianLink.toPositiveInt(item['user_id']) ??
              (item['user'] is Map
                  ? PoliticianLink.toPositiveInt(item['user']['id'])
                  : null);
          if (ownerUserId == userId) {
            final polId =
                PoliticianLink.toPositiveInt(item['id']) ??
                PoliticianLink.toPositiveInt(item['politicianId']);
            if (polId != null) matches.add(polId);
          }
        }
        if (data is! Map) break;
        final hasNext = data['hasNext'];
        final totalPages = PoliticianLink.toPositiveInt(data['totalPages']);
        final more = hasNext is bool
            ? hasNext
            : (totalPages != null && page + 1 < totalPages);
        if (!more) break;
      }
    } catch (_) {
      return null;
    }
    return matches.length == 1 ? matches.single : null;
  }

  Future<int?> _lookupPoliticianIdInEvents(int userId, String? uuid) async {
    const pageSize = 50;
    const maxPages = 5;
    final matches = <int>{};
    try {
      for (int page = 0; page < maxPages; page++) {
        final response = await _dio.get(
          '$api/api/v1/events',
          queryParameters: {'page': page, 'size': pageSize},
          options: _profileOptions(uuid),
        );
        final body = response.data;
        if (body is! Map || body['success'] == false) return null;
        final data = body['data'];
        final items = data is Map ? data['items'] : data;
        if (items is! List || items.isEmpty) break;
        for (final item in items) {
          if (item is! Map) continue;
          final authorUserId = PoliticianLink.toPositiveInt(
            item['authorUserId'],
          );
          final author = item['author'];
          if (authorUserId == userId &&
              author is Map &&
              author['kind']?.toString().toUpperCase() == 'POLITICIAN') {
            final polId = PoliticianLink.toPositiveInt(author['id']);
            if (polId != null) matches.add(polId);
          }
        }
        if (data is! Map) break;
        final hasNext = data['hasNext'];
        final totalPages = PoliticianLink.toPositiveInt(data['totalPages']);
        final more = hasNext is bool
            ? hasNext
            : (totalPages != null && page + 1 < totalPages);
        if (!more) break;
      }
    } catch (_) {
      return null;
    }
    return matches.length == 1 ? matches.single : null;
  }

  Future<UserProfile> fetchProfile() async {
    try {
      final account = await _currentAccount();
      final id = account.id;
      if (id == null) {
        throw const UserProfileException(UserProfileData.missingLink);
      }
      final response = await _dio.get(
        '$api/api/v1/profile/politicians/$id/full',
        options: _profileOptions(account.uuid),
      );
      final prefs = await SharedPreferences.getInstance();
      if (!canAccess(prefs) || prefs.getString('userUuid') != account.uuid) {
        throw const ProfileAccessDenied();
      }
      final profile = UserProfile.fromJson(_data(response));
      if (profile.id != id) throw const FormatException('Mismatched profile');
      return profile;
    } on DioException catch (e) {
      throw _requestError(e, UserProfileData.loadError);
    }
  }

  Map<String, dynamic> _data(Response response) {
    final body = response.data;
    if (body is! Map ||
        body['success'] == false ||
        body['data'] is! Map<String, dynamic>) {
      throw _error(body, UserProfileData.loadError);
    }
    return body['data'];
  }

  Future<void> patchPolitician(
    UserProfile profile, {
    String? photoPath,
    List<String> bannerPaths = const [],
    PhoneChange? phoneChange,
  }) async {
    final id = profile.id;
    final data = FormData();
    Future<void> attach(String key, String? path) async {
      if (path == null || path.trim().isEmpty) return;
      if (!await File(path).exists()) {
        throw const UserProfileException(
          'Image unavailable. Please select it again.',
        );
      }
      data.files.add(MapEntry(key, await MultipartFile.fromFile(path)));
    }

    await attach('photo', photoPath);
    for (final path in bannerPaths) {
      await attach('banners', path);
    }
    for (final journey in profile.journeys) {
      await attach('journeyFiles', journey.uploadPath);
    }
    data.fields.add(
      MapEntry(
        'data',
        jsonEncode(profile.toSaveJson(phoneChange: phoneChange)),
      ),
    );
    try {
      final account = await _currentAccount();
      if (account.id != id) throw const ProfileAccessDenied();
      final response = await _dio.patch(
        '$api/api/v1/profile/politicians/$id/save-all',
        data: data,
        options: _profileOptions(account.uuid),
      );
      final body = response.data;
      if ((response.statusCode != 200 && response.statusCode != 201) ||
          (body is Map && body['success'] == false)) {
        throw _error(body, UserProfileData.saveError);
      }
    } on DioException catch (e) {
      throw _requestError(e, UserProfileData.saveError);
    }
  }

  UserProfileException _requestError(DioException error, String message) {
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) return const ProfileAccessDenied();
    return _error(error.response?.data, message);
  }

  UserProfileException _error(dynamic body, String message) {
    if (body is Map) {
      final error = body['error'];
      final detail = error is Map ? error['message'] : body['message'];
      if (detail is String && detail.trim().isNotEmpty) {
        return UserProfileException(detail);
      }
    }
    return UserProfileException(message);
  }
}
