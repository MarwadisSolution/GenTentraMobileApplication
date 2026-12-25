import '../../Login Page/Refresh Token/refresh_token.dart';
import '../../Reusable Functions/reusable_functions.dart';
import '../Party/PoliticianProfile/politician_profile_api.dart';
import 'StateProfile/Tabs/UrbanCreators/urban_creator_model.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'country_model.dart';
import 'StateProfile/state_item_model.dart';
import 'StateProfile/state_model.dart';

class CountryProfileRepository {
  final Dio _dio;

  CountryProfileRepository({Dio? dio}) : _dio = dio ?? apiClient;

  Future<UrbanCreatorPageData> fetchUrbanCreators(int stateId, int page) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$api/api/v1/civic/urban-creators/states/$stateId',
      queryParameters: {'page': page, 'size': 20},
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw const FormatException('Unable to load urban creators');
    }
    return UrbanCreatorPageData.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _fetchProfile(String resource, int id) async {
    final response = await _dio.get(
      '$api/api/v1/civic/$resource/$id',
      options: Options(validateStatus: (status) => status != null && status < 500),
    );
    final body = response.data;
    if ((response.statusCode != 200 && response.statusCode != 201) ||
        body is! Map || body['success'] == false) {
      throw Exception('Unable to load profile');
    }
    final data = body.containsKey('data') ? body['data'] : body;
    if (data is! Map || int.tryParse('${data['id']}') != id) {
      throw Exception('Invalid profile response');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<CountryModel> fetchCountryProfile({required int countryId}) async {
    final countryMap = await _fetchProfile('countries', countryId);
    CountryModel country = CountryModel.fromJson(countryMap);

    final hasEmbeddedPosts = countryMap['govPosts'] is List && (countryMap['govPosts'] as List).isNotEmpty;
    final needsSymbols = country.symbols.isEmpty;
    final needsPosts = !hasEmbeddedPosts ||
        country.leaders.any((l) => !l.isCabinetMinister && l.name.isNotEmpty && l.partyLogo == null);
    final needsPlaces = country.placesToVisit == null || country.placesToVisit!.places.isEmpty;

    final (fetchedSymbols, posts, fetchedPlaces) = await (
      needsSymbols
          ? fetchCountrySymbols(country.id).catchError((_) => <SymbolView>[])
          : Future.value(const <SymbolView>[]),
      needsPosts
          ? _loadGovPostsSafely(countryId: country.id, label: 'country')
          : Future<List<NationalLeader>?>.value(null),
      needsPlaces
          ? fetchCountryPlaces(country.id).catchError((_) => <PlaceView>[])
          : Future.value(const <PlaceView>[]),
    ).wait;

    if (fetchedSymbols.isNotEmpty) {
      country = country.copyWith(symbols: fetchedSymbols);
    }

    if (posts != null) {
      final embeddedIds = country.leaders.map((leader) => leader.postId).whereType<int>().toSet();
      final matchingPosts = hasEmbeddedPosts
          ? posts.where((post) => embeddedIds.contains(post.postId)).toList()
          : posts;
      country = country.copyWith(leaders: _mergePosts(country.leaders, matchingPosts));
    }

    if (fetchedPlaces.isNotEmpty) {
      country = country.copyWith(
        placesToVisit: PlacesToVisit(
          description: country.placesToVisit?.description,
          showDetails: country.placesToVisit?.showDetails ?? true,
          places: fetchedPlaces,
        ),
      );
    }

    return country;
  }

  /// [PAGED / LIST COUNTRIES] `GET /api/v1/civic/countries?q=`
  Future<List<CountryModel>> fetchCountriesList({String? q}) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/countries',
        options: Options(validateStatus: (status) => status != null && status < 500),
        queryParameters: q != null && q.isNotEmpty ? {'q': q} : null,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        List items = [];
        if (rawData is List) {
          items = rawData;
        } else if (rawData is Map) {
          items = (rawData['items'] ?? rawData['content'] ?? rawData['countries'] ?? []) as List;
        }

        return items
            .whereType<Map>()
            .map((e) => CountryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching countries list: $e');
    }
    return [];
  }

  /// [SYMBOLS] `GET /api/v1/civic/symbols?ownerType=COUNTRY&ownerId={id}`
  Future<List<SymbolView>> fetchCountrySymbols(int countryId) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/symbols',
        queryParameters: {
          'ownerType': 'COUNTRY',
          'ownerId': countryId,
        },
      );
      return _parseSymbolsResponse(response.data);
    } catch (_) {}

    return [];
  }

  List<SymbolView> _parseSymbolsResponse(dynamic responseData) {
    if (responseData == null) return [];
    final dynamic rawData = responseData is Map<String, dynamic>
        ? (responseData['data'] ?? responseData)
        : responseData;

    List items = [];
    if (rawData is List) {
      items = rawData;
    } else if (rawData is Map) {
      items = (rawData['items'] ??
          rawData['content'] ??
          rawData['symbols'] ??
          rawData['data'] ??
          [rawData]) as List;
    }

    return items
        .whereType<Map>()
        .map((e) => SymbolView.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  List<NationalLeader> _mergePosts(List<NationalLeader> embedded, List<NationalLeader> fetched) {
    final merged = [...embedded];
    for (final post in fetched) {
      final index = merged.indexWhere((existing) =>
          existing.postId != null && post.postId != null
              ? existing.postId == post.postId
              : existing.title == post.title && existing.name == post.name && existing.tenure == post.tenure);
      if (index < 0) {
        merged.add(post);
      } else {
        final original = merged[index];
        merged[index] = NationalLeader(
          postId: post.postId ?? original.postId,
          title: original.title.isEmpty ? post.title : original.title,
          name: original.name.isEmpty ? post.name : original.name,
          isCurrent: post.isCurrent ?? original.isCurrent,
          tenure: post.tenure.isNotEmpty ? post.tenure : original.tenure,
          badge: post.badge.isNotEmpty || post.isCurrent != null ? post.badge : original.badge,
          partyLogo: original.partyLogo ?? post.partyLogo,
          imageUrl: original.imageUrl.isNotEmpty ? original.imageUrl : post.imageUrl,
        );
      }
    }
    return merged;
  }

  Future<List<NationalLeader>?> _loadGovPostsSafely({
    int? countryId,
    int? stateId,
    required String label,
  }) async {
    try {
      return await _fetchGovPosts(countryId: countryId, stateId: stateId);
    } on DioException catch (error) {
      debugPrint('Could not load $label government posts: ${error.type}');
      return null;
    }
  }

  Future<NationalLeader?> _enrichGovPostItem(
    Map<dynamic, dynamic> rawItem, {
    required int? stateId,
    required Map<int, Future<String?>> partySymbolFutures,
    required Map<int, Future<({String? photoUrl, String? partyLogo})?>> politicianFutures,
  }) async {
    final post = Map<String, dynamic>.from(rawItem);
    final jurisdiction = post['jurisdiction']?.toString().toUpperCase();
    if (jurisdiction != null && stateId == null && jurisdiction != 'NATIONAL') {
      return null;
    }
    if (stateId != null && jurisdiction == 'NATIONAL') {
      return null;
    }
    final itemStateId = int.tryParse('${post['stateId']}');
    if (stateId != null && itemStateId != null && itemStateId != stateId) {
      return null;
    }

    final summary = NationalLeader.fromJson(post);
    final hasBulkPortrait = post.containsKey('holderImageUrl') ||
        (post['holder'] is Map && (post['holder'] as Map).containsKey('avatarUrl'));
    final hasBulkPartyLogo = post.containsKey('partySymbolUrl') ||
        post.containsKey('partyLogoUrl') ||
        post.containsKey('partyLogo') ||
        (post['party'] is Map && (post['party'] as Map).containsKey('symbolUrl'));

    // Only call detail endpoint for legacy summary rows missing bulk portrait/party fields.
    if (((summary.imageUrl.isEmpty && !hasBulkPortrait) ||
            (summary.partyLogo == null && !hasBulkPartyLogo)) &&
        post['id'] != null) {
      try {
        final detail = await _dio.get('$api/api/v1/civic/gov-posts/${post['id']}');
        final fields = detail.data['data'];
        if (fields is Map) {
          post.addAll(Map<String, dynamic>.from(fields));
          final merged = NationalLeader.fromJson(post);
          if (merged.imageUrl.isEmpty && summary.imageUrl.isNotEmpty) {
            post['holderImageUrl'] = summary.imageUrl;
          }
          if (merged.partyLogo == null && summary.partyLogo != null) {
            post['partyLogo'] = summary.partyLogo;
          }
        }
      } on DioException {
        // Keep the career row when its detail request fails.
      }
    }

    final holderId = int.tryParse('${post['holderPoliticianId']}');
    final partyId = int.tryParse('${post['partyId']}');
    if (partyId != null && NationalLeader.fromJson(post).partyLogo == null && !hasBulkPartyLogo) {
      post['partyLogo'] = await partySymbolFutures.putIfAbsent(partyId, () async {
        try {
          final response = await _dio.get('$api/api/v1/profile/parties/$partyId');
          final symbol = response.data['data']?['partySymbolUrl'];
          return symbol is String ? symbol.trim() : null;
        } on DioException {
          return null;
        }
      });
    }

    final leader = NationalLeader.fromJson(post);
    final needsPortrait = leader.imageUrl.isEmpty && !hasBulkPortrait;
    final needsParty = leader.partyLogo == null && !hasBulkPartyLogo;
    if (holderId != null && (needsPortrait || needsParty)) {
      final profile = await politicianFutures.putIfAbsent(holderId, () async {
        try {
          final fetched = await PoliticianProfileRepository(dio: _dio).fetchPoliticianProfile(holderId);
          return (photoUrl: fetched.photoUrl, partyLogo: fetched.party?.imageUrl);
        } on Exception {
          return null;
        }
      });
      if (profile != null) {
        if (leader.imageUrl.isEmpty) post['holderImageUrl'] = profile.photoUrl;
        if (leader.partyLogo == null) post['partyLogo'] = profile.partyLogo;
      }
    }

    return NationalLeader.fromJson(post);
  }

  Future<List<NationalLeader>> _fetchGovPosts({int? countryId, int? stateId}) async {
    final leaders = <NationalLeader>[];
    final partySymbolFutures = <int, Future<String?>>{};
    final politicianFutures = <int, Future<({String? photoUrl, String? partyLogo})?>>{};
    for (var page = 0; ; page++) {
      final response = await _dio.get('$api/api/v1/civic/gov-posts', queryParameters: {
        'countryId': ?countryId,
        'stateId': ?stateId,
        'page': page,
        'size': 200,
        'unpaged': true,
      });
      final data = response.data['data'];
      final items = data is List ? data : data is Map ? data['items'] : null;
      if (items is! List) return leaders;

      final enriched = await Future.wait(
        items.whereType<Map>().map(
          (item) => _enrichGovPostItem(
            item,
            stateId: stateId,
            partySymbolFutures: partySymbolFutures,
            politicianFutures: politicianFutures,
          ),
        ),
      );
      leaders.addAll(enriched.whereType<NationalLeader>());

      if (items.isEmpty || data is! Map || data['hasNext'] != true) return leaders;
    }
  }

    /// [PLACES] `GET /api/v1/civic/places?category=COUNTRY&ownerId={id}`
  Future<List<PlaceView>> fetchCountryPlaces(int countryId) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/places',
        queryParameters: {
          'category': 'COUNTRY',
          'ownerId': countryId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        List items = [];
        if (rawData is List) {
          items = rawData;
        } else if (rawData is Map) {
          items = (rawData['items'] ?? rawData['content'] ?? []) as List;
        }

        return items
            .whereType<Map>()
            .map((e) => PlaceView.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // ===========================================================================
  // STATE PROFILE ENDPOINTS
  // ===========================================================================

  /// [PAGED / LIST STATES] `GET /api/v1/civic/states`
  Future<List<StateModel>> fetchStatesList({int? countryId}) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/states',
        options: Options(validateStatus: (status) => status != null && status < 500),
        queryParameters: countryId != null ? {'countryId': countryId} : null,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        List items = [];
        if (rawData is List) {
          items = rawData;
        } else if (rawData is Map) {
          items = (rawData['items'] ?? rawData['content'] ?? rawData['states'] ?? []) as List;
        }

        return items
            .whereType<Map>()
            .map((e) => StateModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching states list: $e');
    }
    return [];
  }

  /// [FETCH COUNTRY STATES LIST]
  /// `GET /api/v1/civic/countries/{countryId}/states`
  /// Fetches state list with `name` and `electoralFootprint` directly from API.
  Future<List<StateItemModel>> fetchCountryStatesList({int countryId = 13}) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/countries/$countryId/states',
        options: Options(validateStatus: (status) => status != null && status < 500),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        List items = [];
        if (rawData is List) {
          items = rawData;
        } else if (rawData is Map) {
          items = (rawData['items'] ?? rawData['content'] ?? rawData['states'] ?? []) as List;
        }

        return items
            .whereType<Map>()
            .map((e) => StateItemModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching country $countryId states: $e');
    }

    return [];
  }

  Future<StateModel> fetchStateProfile(int stateId) async {
    final stateMap = await _fetchProfile('states', stateId);
    StateModel state = StateModel.fromJson(stateMap);

    final hasEmbeddedPosts = stateMap['govPosts'] is List && (stateMap['govPosts'] as List).isNotEmpty;
    final needsSymbols = state.symbols.isEmpty;
    final needsPosts = !hasEmbeddedPosts ||
        state.leaders.any((l) => !l.isCabinetMinister && l.name.isNotEmpty && l.partyLogo == null);
    final needsPlaces = state.placesToVisit == null || state.placesToVisit!.places.isEmpty;

    final (fetchedSymbols, posts, fetchedPlaces) = await (
      needsSymbols
          ? fetchStateSymbols(state.id).catchError((_) => <SymbolView>[])
          : Future.value(const <SymbolView>[]),
      needsPosts
          ? _loadGovPostsSafely(stateId: state.id, label: 'state')
          : Future<List<NationalLeader>?>.value(null),
      needsPlaces
          ? fetchStatePlaces(state.id).catchError((_) => <PlaceView>[])
          : Future.value(const <PlaceView>[]),
    ).wait;

    if (fetchedSymbols.isNotEmpty) {
      state = state.copyWith(symbols: fetchedSymbols);
    }

    if (posts != null) {
      final embeddedIds = state.leaders.map((leader) => leader.postId).whereType<int>().toSet();
      final matchingPosts = hasEmbeddedPosts
          ? posts.where((post) => embeddedIds.contains(post.postId)).toList()
          : posts;
      state = state.copyWith(leaders: _mergePosts(state.leaders, matchingPosts));
    }

    if (fetchedPlaces.isNotEmpty) {
      state = state.copyWith(
        placesToVisit: PlacesToVisit(
          description: state.placesToVisit?.description,
          showDetails: state.placesToVisit?.showDetails ?? true,
          places: fetchedPlaces,
        ),
      );
    }

    return state;
  }

  /// [STATE SYMBOLS] `GET /api/v1/civic/symbols?ownerType=STATE&ownerId={id}`
  Future<List<SymbolView>> fetchStateSymbols(int stateId) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/symbols',
        queryParameters: {
          'ownerType': 'STATE',
          'ownerId': stateId,
        },
      );
      return _parseSymbolsResponse(response.data);
    } catch (_) {}
    return [];
  }

  /// [STATE PLACES] `GET /api/v1/civic/places?category=STATE&ownerId={id}`
  Future<List<PlaceView>> fetchStatePlaces(int stateId) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/places',
        queryParameters: {
          'category': 'STATE',
          'ownerId': stateId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        List items = [];
        if (rawData is List) {
          items = rawData;
        } else if (rawData is Map) {
          items = (rawData['items'] ?? rawData['content'] ?? []) as List;
        }

        return items
            .whereType<Map>()
            .map((e) => PlaceView.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
