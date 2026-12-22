import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Only the authenticated account can supply the ID used by Settings.
/// The unscoped politicianId used by Events may belong to another session.
abstract final class PoliticianLink {
  static const _key = 'authenticatedPolitician';
  static const role = 'ROLE_POLITICIAN';

  static bool hasLink(Map data) =>
      data.containsKey('politicianId') ||
      data.containsKey('politician_id') ||
      data.containsKey('politician');

  static int? _id(Map data) {
    final nested = data['politician'];
    final raw =
        data['politicianId'] ??
        data['politician_id'] ??
        (nested is Map ? nested['id'] ?? nested['politicianId'] : null);
    final id = toPositiveInt(raw);
    return id;
  }

  static int? toPositiveInt(dynamic value) {
    if (value == null) return null;
    final int? parsed = value is int
        ? value
        : value is num
        ? value.toInt()
        : int.tryParse(value.toString().trim());
    return parsed != null && parsed > 0 ? parsed : null;
  }

  static Map<String, dynamic> decodeJwtPayload(String? token) {
    if (token == null || token.isEmpty) return const {};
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

  static bool _jwtMatchesSession(
    Map<String, dynamic> payload, {
    String? expectedUuid,
  }) {
    if (payload.isEmpty) return false;
    final tokenRole = payload['role'];
    if (tokenRole != null && tokenRole.toString().trim() != role) {
      return false;
    }
    final tokenUuid = payload['userUuid'] ?? payload['uuid'];
    if (expectedUuid != null &&
        expectedUuid.isNotEmpty &&
        tokenUuid != null &&
        tokenUuid.toString().isNotEmpty &&
        tokenUuid.toString() != expectedUuid) {
      return false;
    }
    return true;
  }

  static int? extractPoliticianIdFromJwt(
    String? token, {
    String? expectedUuid,
  }) {
    final payload = decodeJwtPayload(token);
    if (!_jwtMatchesSession(payload, expectedUuid: expectedUuid)) return null;
    return _id(payload);
  }

  static int? extractUserIdFromJwt(String? token, {String? expectedUuid}) {
    final payload = decodeJwtPayload(token);
    if (!_jwtMatchesSession(payload, expectedUuid: expectedUuid)) return null;
    return toPositiveInt(payload['userId']) ??
        toPositiveInt(payload['user_id']) ??
        toPositiveInt(payload['id']);
  }

  static int? extractNumericSubFromJwt(String? token, {String? expectedUuid}) {
    final payload = decodeJwtPayload(token);
    if (!_jwtMatchesSession(payload, expectedUuid: expectedUuid)) return null;
    final sub = payload['sub']?.toString().trim();
    if (sub == null || !RegExp(r'^\d+$').hasMatch(sub)) return null;
    return toPositiveInt(sub);
  }

  static Future<void> clear(SharedPreferences prefs) => prefs.remove(_key);

  /// Phone completion wraps auth in data.auth. Refresh returns data directly.
  static Future<void> capture(
    SharedPreferences prefs,
    Map data, {
    bool refresh = false,
  }) async {
    final auth = data['auth'] is Map ? data['auth'] as Map : data;
    final uuid = auth['userUuid'];
    if (auth['role'] != role || uuid is! String || uuid.isEmpty) {
      return clear(prefs);
    }
    final sources = [
      data,
      auth,
      data['profile'],
    ].whereType<Map>().where(hasLink).toList();
    if (sources.isEmpty) {
      final token = auth['accessToken'];
      final payload = token is String ? decodeJwtPayload(token) : const {};
      if (_jwtMatchesSession(
            Map<String, dynamic>.from(payload),
            expectedUuid: uuid,
          ) &&
          hasLink(payload)) {
        sources.add(payload);
      }
    }
    if (sources.isEmpty && refresh && _forAccount(prefs, uuid) != null) return;
    final ids = sources.map(_id).toSet();
    if (ids.length != 1 || ids.single == null) return clear(prefs);
    await prefs.setString(_key, '$uuid:${ids.single}');
  }

  static int? _forAccount(SharedPreferences prefs, String uuid) {
    final link = prefs.getString(_key);
    if (link == null || !link.startsWith('$uuid:')) return null;
    return toPositiveInt(link.substring(uuid.length + 1));
  }

  static Future<int?> resolve(SharedPreferences prefs, Map account) async {
    if (prefs.getString('role') != role) return null;
    // A fresh /me link, including an explicit unlink, supersedes login.
    if (hasLink(account)) {
      if (prefs.containsKey(_key)) await clear(prefs);
      return _id(account);
    }
    final uuid = prefs.getString('userUuid');
    return uuid == null || uuid.isEmpty ? null : _forAccount(prefs, uuid);
  }
}
