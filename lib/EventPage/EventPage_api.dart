import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Drawer Tabs/Party/Tabs/Event Tab/apis.dart';
import '../Login Page/Refresh Token/refresh_token.dart';
import '../Login Page/login_apis.dart';
import '../Reusable Functions/reusable_functions.dart';
import 'ElectionPage_Modal.dart';

class EventPageApi {
  final Dio _dio = apiClient;
  final EventApis _partyEventApis = EventApis();

  Future<EventsUserAccess> resolveUserAccess() async {
    final prefs = await SharedPreferences.getInstance();
    final String token = prefs.getString('accessToken') ?? '';
    final Map<String, dynamic> jwtPayload = _decodeJwtPayload(token);

    String role = (prefs.getString('role') ?? '').trim();
    if (role.isEmpty) {
      role = (jwtPayload['role'] ?? '').toString().trim();
    }

    int? adminPartyId =
        _toInt(prefs.get('AdminOfParty')) ??
        _toInt(jwtPayload['partyId']) ??
        _toInt(jwtPayload['party_id']);

    int? politicianId =
        _toInt(prefs.get('politicianId')) ??
        _toInt(jwtPayload['politicianId']) ??
        _toInt(jwtPayload['politician_id']);

    int? userId =
        _toInt(prefs.get('userId')) ??
        _toInt(jwtPayload['userId']) ??
        _toInt(jwtPayload['user_id']) ??
        _toInt(jwtPayload['id']) ??
        _toInt(jwtPayload['sub']);

    final bool isAdminRole = role == 'ROLE_PARTY_ADMIN' || role == 'ROLE_ADMIN';
    final bool isPoliticianRole = role == 'ROLE_POLITICIAN';

    if ((isAdminRole && adminPartyId == null) ||
        (isPoliticianRole && politicianId == null) ||
        userId == null ||
        role.isEmpty) {
      try {
        Map<String, dynamic> profile = await LoginApi().profileData();
        if (profile.containsKey('Error')) {
          profile = {};
        }
        if ((isPoliticianRole &&
                _extractPoliticianId(profile) == null &&
                politicianId == null) ||
            profile.isEmpty) {
          final fresh = await LoginApi().profileData(forceRefresh: true);
          if (!fresh.containsKey('Error')) {
            profile = fresh;
          }
        }

        if (role.isEmpty) {
          role = (profile['role'] ?? '').toString().trim();
        }
        adminPartyId ??= _extractPartyId(profile);
        politicianId ??= _extractPoliticianId(profile);
        userId ??= _toInt(profile['userId']) ?? _toInt(profile['id']);
      } catch (_) {
        // Ignore profile lookup failures and fall back to prefs/JWT values.
      }
    }

    final bool finalIsAdmin =
        role == 'ROLE_PARTY_ADMIN' ||
        role == 'ROLE_ADMIN' ||
        (adminPartyId != null && adminPartyId > 0);
    final bool finalIsPolitician = role == 'ROLE_POLITICIAN';

    if (politicianId != null && politicianId > 0) {
      await prefs.setString('politicianId', politicianId.toString());
    }
    if (userId != null && userId > 0) {
      await prefs.setString('userId', userId.toString());
    }

    return EventsUserAccess(
      isAdmin: finalIsAdmin,
      isPolitician: finalIsPolitician,
      adminPartyId: adminPartyId,
      politicianId: politicianId,
      userId: userId,
      role: role,
    );
  }

  Future<EventPaginationResponse> fetchEvents({
    int? partyId,
    int? politicianId,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final Map<String, dynamic> queryParameters = {
        'page': page,
        'size': size,
      };

      if (politicianId != null && politicianId > 0) {
        queryParameters['politicianId'] = politicianId;
      } else if (partyId != null && partyId > 0) {
        queryParameters['partyId'] = partyId;
      }

      final response = await _dio.get(
        '$api/api/v1/events',
        queryParameters: queryParameters,
      );

      final dynamic rawData = response.data is Map
          ? response.data['data']
          : null;
      if (rawData is! Map) {
        throw Exception('Invalid events response format');
      }

      final Map<String, dynamic> data = Map<String, dynamic>.from(rawData);
      final List<dynamic> rawItems = data['items'] as List? ?? const [];

      final List<EventModel> events = rawItems
          .whereType<Map>()
          .map((item) => EventModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      final int resolvedPage = _toInt(data['page']) ?? page;
      final int resolvedSize = _toInt(data['size']) ?? size;
      final int resolvedTotalItems = _toInt(data['totalItems']) ?? events.length;
      final int resolvedTotalPages = _toInt(data['totalPages']) ?? 1;
      final bool hasNext = data['hasNext'] is bool
          ? data['hasNext'] as bool
          : (resolvedPage + 1 < resolvedTotalPages);

      return EventPaginationResponse(
        items: events,
        page: resolvedPage,
        size: resolvedSize,
        totalItems: resolvedTotalItems,
        totalPages: resolvedTotalPages,
        hasNext: hasNext,
      );
    } on DioException catch (e) {
      final responseData = e.response?.data;
      final String? message = responseData is Map
          ? (responseData['error'] is Map
                ? responseData['error']['message']?.toString()
                : responseData['message']?.toString())
          : null;
      throw Exception(message ?? e.message ?? 'Failed to fetch events');
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<String> joinUnJoinEvent(int eventId) {
    return _partyEventApis.joinUnJoinEvent(eventId);
  }

  Future<AttendeePaginationResponse> attendanceData(
    int eventId, {
    int page = 0,
    int size = 5,
  }) {
    return _partyEventApis.attendanceData(eventId, page, size);
  }

  Future<String> deleteEvent(int eventId) {
    return _partyEventApis.deleteEvent(eventId);
  }

  Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return const {};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final dynamic map = jsonDecode(decoded);
      if (map is Map) {
        return Map<String, dynamic>.from(map);
      }
      return const {};
    } catch (_) {
      return const {};
    }
  }

  int? _extractPoliticianId(Map<String, dynamic> profile) {
    final direct =
        _toInt(profile['politicianId']) ?? _toInt(profile['politician_id']);
    if (direct != null && direct > 0) return direct;
    final dynamic nested = profile['politician'];
    if (nested is Map) {
      return _toInt(nested['id']) ?? _toInt(nested['politicianId']);
    }
    return null;
  }

  int? _extractPartyId(Map<String, dynamic> profile) {
    final direct = _toInt(profile['partyId']) ?? _toInt(profile['party_id']);
    if (direct != null && direct > 0) return direct;
    final dynamic nested = profile['party'];
    if (nested is Map) {
      return _toInt(nested['id']) ?? _toInt(nested['partyId']);
    }
    return null;
  }

  int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }
}
