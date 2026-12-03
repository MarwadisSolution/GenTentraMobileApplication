import '../Drawer Tabs/Party/PoliticianProfile/politician_profile_api.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../Login Page/Refresh Token/refresh_token.dart';
import '../Reusable Functions/reusable_functions.dart';
import 'Country_model.dart';
import 'State_item_model.dart';
import 'State_model.dart';
import 'urban_creator_model.dart';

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
    required int countryId,required int stateId, required fromWhichPage,
  }) async {
    final response = await _dio.get('$api/api/v1/civic/countries/$countryId');
    return _parseAndEnrich(response.data);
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

    // Fetch symbols separately if not embedded in the country detail response
    if (country.symbols.isEmpty) {
      try {
        final fetchedSymbols = await fetchCountrySymbols(country.id);
        if (fetchedSymbols.isNotEmpty) {
          country = country.copyWith(symbols: fetchedSymbols);
        }
      } catch (_) {}
    }

    if (country.leaders.isEmpty || country.leaders.any((leader) => leader.partyLogo == null)) {
    try {
      final posts = await _fetchGovPosts(countryId: country.id);
      country = country.copyWith(leaders: _mergePosts(country.leaders, posts));
    } on DioException catch (error) {
      debugPrint('Could not load country government posts: ${error.type}');
    }

    }

    // Fetch places separately if not embedded in placesToVisit
    if (country.placesToVisit == null || country.placesToVisit!.places.isEmpty) {
      try {
        final fetchedPlaces = await fetchCountryPlaces(country.id);
        if (fetchedPlaces.isNotEmpty) {
          country = country.copyWith(
            placesToVisit: PlacesToVisit(
              description: country.placesToVisit?.description,
              showDetails: country.placesToVisit?.showDetails ?? true,
              places: fetchedPlaces,
            ),
          );
        }
      } catch (_) {}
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
          postId: post.postId, title: original.title, name: original.name,
          tenure: post.tenure.isNotEmpty ? post.tenure : original.tenure, badge: post.badge, partyLogo: post.partyLogo ?? original.partyLogo,
          imageUrl: post.imageUrl.isNotEmpty ? post.imageUrl : original.imageUrl,
        );
      }
    }
    return merged;
  }

  Future<List<NationalLeader>> _fetchGovPosts({int? countryId, int? stateId}) async {
    final leaders = <NationalLeader>[];
    final partySymbols = <int, String?>{};
    for (var page = 0; ; page++) {
      final response = await _dio.get('$api/api/v1/civic/gov-posts', queryParameters: {
        'countryId': ?countryId,
        'stateId': ?stateId,
        'page': page,
      });
      final data = response.data['data'];
      final items = data is List ? data : data is Map ? data['items'] : null;
      if (items is! List) return leaders;
      for (final item in items.whereType<Map>()) {
        var post = Map<String, dynamic>.from(item);
        // Search returns career rows. The post detail contains the holder portrait.
        final summary = NationalLeader.fromJson(post);
        if ((summary.imageUrl.isEmpty || summary.partyLogo == null) && post['id'] != null) {
          try {
            final detail = await _dio.get('$api/api/v1/civic/gov-posts/${post['id']}');
            final fields = detail.data['data'];
            if (fields is Map) {
              post.addAll(Map<String, dynamic>.from(fields));
              final detail = NationalLeader.fromJson(post);
              if (detail.imageUrl.isEmpty) post['holderImageUrl'] = summary.imageUrl;
              if (detail.partyLogo == null) post['partyLogo'] = summary.partyLogo;
            }
          } on DioException {
            // Keep the career row when its detail request fails.
          }
        }
        final jurisdiction = post['jurisdiction']?.toString().toUpperCase();
        if (jurisdiction != null && stateId == null && jurisdiction != 'NATIONAL') continue;
        if (stateId != null && post['stateId'] != null && post['stateId'] != stateId) continue;
        final holderId = int.tryParse('${post['holderPoliticianId']}');
        final partyId = int.tryParse('${post['partyId']}');
        if (partyId != null && NationalLeader.fromJson(post).partyLogo == null) {
          if (!partySymbols.containsKey(partyId)) {
            try {
              final response = await _dio.get('$api/api/v1/profile/parties/$partyId');
              final symbol = response.data['data']?['partySymbolUrl'];
              partySymbols[partyId] = symbol is String ? symbol.trim() : null;
            } on DioException {
              // Fall back to the holder profile when party data is unavailable.
            }
          }
          post['partyLogo'] = partySymbols[partyId];
        }
        final leader = NationalLeader.fromJson(post);
        if (holderId != null && (leader.imageUrl.isEmpty || leader.partyLogo == null)) {
          try {
            final profile = await PoliticianProfileRepository(dio: _dio).fetchPoliticianProfile(holderId);
            if (leader.imageUrl.isEmpty) post['holderImageUrl'] = profile.photoUrl;
            if (leader.partyLogo == null) post['partyLogo'] = profile.party?.imageUrl;
          } on Exception {
            // The office and holder still belong in Info when a profile is unavailable.
          }
        }
        leaders.add(NationalLeader.fromJson(post));
      }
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
  Future<List<StateItemModel>> fetchCountryStatesList({required int countryId}) async {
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
    final response = await _dio.get('$api/api/v1/civic/states/$stateId');
    final body = response.data;
    return _parseAndEnrichState(body is Map ? body['data'] ?? body : body);
  }

  /// Parses state response data and enriches with supplementary state symbols, places, leaders.
  Future<StateModel> _parseAndEnrichState(dynamic rawData) async {
    if (rawData is! Map) {
      throw Exception('Invalid state profile response format');
    }

    final stateMap = Map<String, dynamic>.from(rawData);
    StateModel state = StateModel.fromJson(stateMap);

    // Fetch state symbols separately if empty
    if (state.symbols.isEmpty) {
      try {
        final fetchedSymbols = await fetchStateSymbols(state.id);
        if (fetchedSymbols.isNotEmpty) {
          state = state.copyWith(symbols: fetchedSymbols);
        }
      } catch (_) {}
    }

    try {
      final posts = await _fetchGovPosts(stateId: state.id);
      state = state.copyWith(leaders: _mergePosts(state.leaders, posts));
    } on DioException catch (error) {
      debugPrint('Could not load state government posts: ${error.type}');
    }

    // Fetch state places separately if empty
    if (state.placesToVisit == null || state.placesToVisit!.places.isEmpty) {
      try {
        final fetchedPlaces = await fetchStatePlaces(state.id);
        if (fetchedPlaces.isNotEmpty) {
          state = state.copyWith(
            placesToVisit: PlacesToVisit(
              description: state.placesToVisit?.description,
              showDetails: state.placesToVisit?.showDetails ?? true,
              places: fetchedPlaces,
            ),
          );
        }
      } catch (_) {}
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
