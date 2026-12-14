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

  /// [FETCH COUNTRY PROFILE] `GET /api/v1/civic/countries/{id}`
  /// Directly fetches the specific country profile by ID.
  Future<CountryModel> fetchCountryProfile({
    required int countryId,
  }) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/countries/$countryId',
        options: Options(validateStatus: (status) => status != null && status < 500),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        print(response);
        return await _parseAndEnrich(response.data);
      }

      // If requested ID returned 404, discover the active country ID from the list
      if (response.statusCode == 404 || response.statusCode == 400) {
        final countries = await fetchCountriesList();
        if (countries.isNotEmpty) {
          final matched = countries.firstWhere(
            (c) =>
                c.id == countryId ||
                c.registrationCode?.toUpperCase() == 'IND' ||
                c.name.toLowerCase().contains('india'),
            orElse: () => countries.first,
          );
          final res = await _dio.get(
            '$api/api/v1/civic/countries/${matched.id}',
            options: Options(validateStatus: (s) => s != null && s < 500),
          );
          if (res.statusCode == 200 || res.statusCode == 201) {
            return await _parseAndEnrich(res.data);
          }
          return matched;
        }

        // Try common civic IDs on the backend
        for (final tryId in [1, 2, 3, 4, 5, 13]) {
          try {
            final r = await _dio.get(
              '$api/api/v1/civic/countries/$tryId',
              options: Options(validateStatus: (s) => s != null && s < 500),
            );
            if (r.statusCode == 200 || r.statusCode == 201) {
              return await _parseAndEnrich(r.data);
            }
          } catch (_) {}
        }
      }

      throw Exception('Failed to load country profile (${response.statusCode})');
    } on DioException catch (e) {
      throw Exception(e.message ?? 'Failed to fetch country profile');
    }
  }

  /// Parses response data and enriches with symbols + places via supplementary calls.
  Future<CountryModel> _parseAndEnrich(dynamic responseData) async {
    // Unwrap standard { success, data, traceId, ts } response envelope
    final dynamic rawData = responseData is Map<String, dynamic>
        ? (responseData['data'] ?? responseData)
        : responseData;

    if (rawData is! Map) {
      throw Exception('Invalid country profile response format');
    }

    final countryMap = Map<String, dynamic>.from(rawData);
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
        final status = post.isCurrent ?? original.isCurrent;
        var tenure = post.tenure.isEmpty ||
                (post.isCurrent == null && original.tenure.isNotEmpty)
            ? original.tenure
            : post.tenure;
        if (status == true) {
          final year = RegExp(r'^\d{4}');
          final start = year.firstMatch(tenure) ?? year.firstMatch(original.tenure) ??
              year.firstMatch(post.tenure);
          tenure = start == null ? 'Present' : '${start.group(0)} - Present';
        } else if (status == false && post.tenure.isEmpty) {
          tenure = tenure.replaceFirst(RegExp(r'( - )?Present$'), '');
        }
        merged[index] = NationalLeader(
          postId: post.postId ?? original.postId,
          title: original.title.isEmpty ? post.title : original.title,
          name: original.name.isEmpty ? post.name : original.name,
          isCurrent: status,
          tenure: tenure,
          badge: post.isCurrent == null ? original.badge : post.badge,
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

  /// [FETCH STATE PROFILE]
  /// Directly calls `GET /api/v1/civic/states/{id}` for the user-selected state
  /// and enriches it with state leaders, symbols, and places.
  Future<StateModel> fetchStateProfile(int stateId) async {
    try {
      final response = await _dio.get(
        '$api/api/v1/civic/states/$stateId',
        options: Options(validateStatus: (status) => status != null && status < 500),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        final dynamic rawData = responseData is Map<String, dynamic>
            ? (responseData['data'] ?? responseData)
            : responseData;

        if (rawData is Map) {
          return await _parseAndEnrichState(rawData);
        }
      }
    } catch (e) {
      debugPrint('Error directly fetching state $stateId: $e');
    }

    // Secondary fallback: get basic name and electoralFootprint from state list
    try {
      final allStates = await fetchCountryStatesList();
      final matched = allStates.firstWhere(
        (s) => s.id == stateId,
        orElse: () => StateItemModel(id: stateId, name: '', electoralFootprint: ''),
      );
      if (matched.name.isNotEmpty) {
        return StateModel(
          id: matched.id,
          name: matched.name,
          electoralFootprint: matched.electoralFootprint,
        );
      }
    } catch (e) {
      debugPrint('Error finding state $stateId in list: $e');
    }

    return StateModel(id: stateId, name: '');
  }

  /// Parses state response data and enriches with supplementary state symbols, places, leaders.
  Future<StateModel> _parseAndEnrichState(dynamic rawData) async {
    if (rawData is! Map) {
      throw Exception('Invalid state profile response format');
    }

    final stateMap = Map<String, dynamic>.from(rawData);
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
