import 'package:flutter/material.dart';

/// [DEFENSIVE PARSER] Safely parses integers whether returned as `num` or `String`.
/// Prevents runtime cast exceptions if the API returns stringified IDs or counts.
int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool _parseBool(dynamic value, {bool defaultValue = false}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == 'yes' || lower == '1' || lower == 'y') {
      return true;
    }
    if (lower == 'false' || lower == 'no' || lower == '0' || lower == 'n') {
      return false;
    }
  }
  return defaultValue;
}

String _portraitPath(Map<dynamic, dynamic> data) {
  for (final key in const [
    'holderImageUrl', 'avatarUrl', 'coverImage', 'photoUrl', 'imageUrl', 'imagePath', 'mediaUrl',
    'photo', 'image', 'picture', 'profileUrl', 'avatar', 'url', 'path',
  ]) {
    final value = data[key];
    final path = value is String ? value.trim() : value is Map ? _portraitPath(value) : '';
    if (path.isNotEmpty) return path;
  }
  return '';
}

String? _partyLogo(Map data) {
  final holder = data['holder'];
  for (final source in [data, holder, data['party'], if (holder is Map) holder['party']]) {
    if (source is! Map) continue;
    for (final key in ['partyLogoUrl', 'partySymbolUrl', 'partyLogo', 'partyImage', 'partySymbol',
      if (source == data['party'] || (holder is Map && source == holder['party'])) ...['symbolUrl', 'logoUrl', 'imageUrl']]) {
      final value = source[key];
      final path = value is Map ? _portraitPath(value) : value is String ? value.trim() : '';
      if (path.isNotEmpty) return path;
    }
  }
  return null;
}

class NationalLeader {
  bool get isCabinetMinister {
    final role = title.toLowerCase();
    return role.contains('cabinet') || role.contains('cabinate');
  }

  final int? postId;
  final String title;
  final String name;
  final String tenure;
  final bool? isCurrent;
  final String badge;
  final String imageUrl;
  final String? partyLogo;

  const NationalLeader({
    this.postId,
    this.isCurrent,
    required this.title,
    required this.name,
    required this.tenure,
    required this.badge,
    required this.imageUrl,
    this.partyLogo,
  });

  static String currentBadge(String office) {
    final role = office.trim();
    return switch (role.toLowerCase()) {
      'prime minister' || 'pm' => 'Current PM',
      'chief minister' || 'cm' => 'Current CM',
      '' => 'Current',
      _ => 'Current $role',
    };
  }

  // A profile may identify the incumbent by name even when post history omits status.
  static void includeCurrentHolder(List<NationalLeader> posts, String? holder, String office) {
    final name = holder?.trim() ?? '';
    if (name.isEmpty || posts.any((post) => post.isCurrent == true)) return;
    bool matches(NationalLeader post) => post.name.toLowerCase() == name.toLowerCase();
    final index = posts.indexWhere((post) => matches(post) && post.isCurrent == null);
    final previous = index < 0 ? null : posts.removeAt(index);
    final start = previous?.tenure ?? '';
    posts.insert(0, NationalLeader(
      postId: previous?.postId,
      title: previous?.title ?? office,
      name: previous?.name ?? name,
      isCurrent: true,
      tenure: start.isEmpty ? 'Present' : '$start - Present',
      badge: currentBadge(office),
      imageUrl: previous?.imageUrl ?? '',
      partyLogo: previous?.partyLogo,
    ));
  }

  static String? profileHolderName(dynamic value) {
    final name = value is Map
        ? value['holderName'] ?? value['displayName'] ?? value['name'] ?? value['leaderName']
        : value;
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  static List<NationalLeader> fromGovPostGroups(dynamic groups) {
    if (groups is! List) return [];
    return [
      for (final group in groups.whereType<Map>())
        if (group['posts'] is List)
          for (final post in (group['posts'] as List).whereType<Map>())
            NationalLeader.fromJson({
              ...Map<String, dynamic>.from(post),
              'title': post['title'] ?? group['title'],
            }),
    ];
  }

  factory NationalLeader.fromJson(Map<String, dynamic> json) {
    final holder = json['holder'];
    final avatar = holder is Map ? holder['avatarUrl'] : null;
    final from = json['validFrom'] ?? json['from'] ?? json['startDate'] ?? json['startYear'];
    final to = json['validTo'] ?? json['to'] ?? json['endDate'] ?? json['endYear'];
    final String name = (json['holderName'] ??
        (holder is Map ? holder['displayName'] : null) ??
        json['name'] ??
        json['leaderName'] ??
        json['personName'] ??
        json['fullName'] ??
        json['ministerName'] ??
        ((json['firstName'] != null)
            ? "${json['firstName']} ${json['lastName'] ?? ''}".trim()
            : ''))
        .toString()
        .trim();

    final String title = (json['title'] ??
        json['govpost'] ??
        json['designation'] ??
        json['role'] ??
        json['position'] ??
        json['category'] ??
        json['type'] ??
        '')
        .toString()
        .trim();

    final label = (json['badge'] ?? json['tag'] ?? json['label'] ?? '').toString().trim();
    final term = (json['tenure'] ?? json['term'] ?? json['period'] ?? json['duration'] ?? '').toString().trim();
    final years = RegExp(r'\b\d{4}\b');
    final termYears = years.allMatches(term).map((m) => m.group(0)!).toList();
    final start = years.firstMatch('$from')?.group(0) ?? termYears.firstOrNull;
    final end = years.firstMatch('$to')?.group(0) ?? (termYears.length > 1 ? termYears.last : null);
    final flag = json['current'] ?? json['isCurrent'];
    final openEnd = from != null && (to == null || '$to'.trim().isEmpty) &&
        ['validTo', 'to', 'endDate', 'endYear'].any(json.containsKey);
    final markedCurrent = label.toLowerCase().startsWith('current') ||
        RegExp(r'\b(present|current|ongoing)\b', caseSensitive: false).hasMatch('$term $to');
    final bool? current;
    if (flag != null) {
      current = _parseBool(flag);
    } else if (end != null) {
      current = false;
    } else {
      current = openEnd || markedCurrent ? true : null;
    }
    final tenure = [start, current == true ? 'Present' : end].whereType<String>().join(' - ');
    final badge = label.toLowerCase().startsWith('current') ? label : currentBadge(title);

    return NationalLeader(
      postId: int.tryParse('${json['id']}'),
      title: title,
      name: name,
      isCurrent: current,
      tenure: tenure,
      badge: current == true ? badge : '',
      imageUrl: _portraitPath({
        ...json,
        'holderImageUrl': json['holderImageUrl'],
        'avatarUrl': avatar ?? json['avatarUrl'],
      }),
      partyLogo: _partyLogo(json),
    );
  }
}

/// with customized pastel card background colors.
class CabinetMinister {
  final String firstName;
  final String lastName;
  final String imageUrl;
  final String tenure;
  final String badge;
  final Color backgroundColor;
  final String? partyLogo;

  const CabinetMinister({
    required this.firstName,
    required this.lastName,
    required this.imageUrl,
    this.tenure = '',
    this.badge = '',
    required this.backgroundColor,
    this.partyLogo,
  });

  factory CabinetMinister.fromJson(Map<String, dynamic> json) {
    Color parseColor(dynamic c) {
      if (c is int) return Color(c);
      if (c is String) {
        final hex = c.replaceAll('#', '').trim();
        final val = int.tryParse(hex, radix: 16);
        if (val != null) {
          if (hex.length <= 6) return Color(val | 0xFF000000);
          return Color(val);
        }
      }
      return Colors.transparent;
    }

    String first = (json['firstName'] ?? json['name'] ?? json['ministerName'] ?? '').toString().trim();
    String last = (json['lastName'] ?? json['surname'] ?? '').toString().trim();
    if (last.isEmpty && first.contains(' ')) {
      final parts = first.split(' ');
      first = parts.first;
      last = parts.sublist(1).join(' ');
    }

    final office = NationalLeader.fromJson(json);
    return CabinetMinister(
      tenure: office.tenure,
      badge: office.badge,
      firstName: first,
      lastName: last,
      imageUrl: _portraitPath(json),
      partyLogo: _partyLogo(json),
      backgroundColor: parseColor(json['backgroundColor']),
    );
  }
}

/// returned by `/api/v1/civic/places` or hydrated within `placesToVisit`.
class PlaceView {
  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final int? ownerId;
  final String? category; // 'COUNTRY', 'STATE', 'CITY'

  const PlaceView({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.ownerId,
    this.category,
  });

  factory PlaceView.fromJson(Map<String, dynamic> json) {
    return PlaceView(
      id: _parseInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      ownerId: _parseInt(json['ownerId']),
      category: json['category']?.toString(),
    );
  }
}

class PlacesToVisit {
  final String? description;
  final bool showDetails;
  final List<PlaceView> places;

  const PlacesToVisit({
    this.description,
    this.showDetails = true,
    this.places = const [],
  });

  factory PlacesToVisit.fromJson(Map<String, dynamic> json) {
    final List<PlaceView> placesList = [];
    final rawPlaces = json['place'] ?? json['places'];
    if (rawPlaces != null && rawPlaces is List) {
      for (final p in rawPlaces) {
        if (p is Map) {
          placesList.add(PlaceView.fromJson(Map<String, dynamic>.from(p)));
        }
      }
    }
    return PlacesToVisit(
      description: json['description']?.toString(),
      showDetails: _parseBool(json['showDetails'], defaultValue: true),
      places: placesList,
    );
  }
}

/// returned by `/api/v1/civic/symbols`.
class SymbolView {
  final int id;
  final String? ownerType; // 'COUNTRY', 'STATE', 'PARTY', 'CONSTITUENCY'
  final int? ownerId;
  final String? kind; // 'FLAG', 'MAP', 'EMBLEM', 'SYMBOL', 'LOGO'
  final List<String> urls;
  final String? label;
  final String? description;
  final bool isDefault;
  final bool downloadable;

  const SymbolView({
    required this.id,
    this.ownerType,
    this.ownerId,
    this.kind,
    this.urls = const [],
    this.label,
    this.description,
    this.isDefault = false,
    this.downloadable = false,
  });

  SymbolView copyWith({
    int? id,
    String? ownerType,
    int? ownerId,
    String? kind,
    List<String>? urls,
    String? label,
    String? description,
    bool? isDefault,
    bool? downloadable,
  }) {
    return SymbolView(
      id: id ?? this.id,
      ownerType: ownerType ?? this.ownerType,
      ownerId: ownerId ?? this.ownerId,
      kind: kind ?? this.kind,
      urls: urls ?? this.urls,
      label: label ?? this.label,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      downloadable: downloadable ?? this.downloadable,
    );
  }

  factory SymbolView.fromJson(Map<String, dynamic> json) {
    List<String> urlsList = [];
    final rawUrls = json['urls'] ??
        json['partyLogo'] ??
        json['images'] ??
        json['url'] ??
        json['symbolUrl'] ??
        json['imageUrl'] ??
        json['flagUrl'] ??
        json['emblemUrl'] ??
        json['mediaUrl'];
    if (rawUrls != null && rawUrls is List) {
      urlsList = rawUrls.map((e) => e.toString()).toList();
    } else if (rawUrls is String && rawUrls.isNotEmpty) {
      urlsList = [rawUrls];
    }

    final rawDesc = json['description'] ??
        json['logoDescription'] ??
        json['details'] ??
        json['info'] ??
        json['content'];
    final rawLabel = json['label'] ??
        json['name'] ??
        json['title'] ??
        json['symbolName'];

    String? parsedLabel;
    String? parsedDesc;

    if (rawDesc != null && rawDesc.toString().isNotEmpty) {
      parsedDesc = rawDesc.toString();
      parsedLabel = rawLabel?.toString();
    } else if (rawLabel != null) {
      final labelStr = rawLabel.toString();
      // If label is long paragraph, treat as description
      if (labelStr.length > 50 || labelStr.contains('\n')) {
        parsedDesc = labelStr;
        parsedLabel = json['kind']?.toString() ?? json['type']?.toString();
      } else {
        parsedLabel = labelStr;
      }
    }

    return SymbolView(
      id: _parseInt(json['id']) ?? 0,
      ownerType: json['ownerType']?.toString(),
      ownerId: _parseInt(json['ownerId']),
      kind: (json['kind'] ?? json['type'] ?? json['category'])?.toString(),
      urls: urlsList,
      label: parsedLabel,
      description: parsedDesc,
      isDefault: _parseBool(json['isDefault'], defaultValue: false),
      downloadable: _parseBool(
        json['downloadable'] ?? json['downloadEnabled'],
        defaultValue: false,
      ),
    );
  }
}

/// One entry from a country or state profile's geographies array.
class ProfileGeography {
  final String? mapUrl;
  final String? detail;
  final String? area;
  final String? registrationCode;
  final String? population;

  ProfileGeography.fromJson(Map json)
    : mapUrl = _mapUrl(json['map']),
      detail = _text(json['detail']),
      area = _text(json['area']),
      registrationCode = _text(json['registrationCode']),
      population = _text(json['population']);

  static String? _text(Object? value) {
    if (value is! String && value is! num) return null;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
  }

  static String? _mapUrl(Object? value) {
    if (value is! String) return null;
    final url = value.trim();
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (url.startsWith('/') && !uri.hasAuthority && uri.path.length > 1) {
      return url;
    }
    if ((uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty) {
      return url;
    }
    return null;
  }

  static List<ProfileGeography> fromProfile(
    Map<String, dynamic> profile, {
    required String ownerType,
  }) {
    final entries = profile['geographies'];
    if (entries is! List) return const [];
    final id = _parseInt(profile['id']);
    return [
      for (final entry in entries.whereType<Map>())
        if ((entry['ownerType'] == null ||
                _text(entry['ownerType'])?.toUpperCase() == ownerType) &&
            (id == null ||
                entry['ownerId'] == null ||
                _parseInt(entry['ownerId']) == id))
          ProfileGeography.fromJson(entry),
    ];
  }
}

class CountryModel {
  final int id;
  final String name;
  final String? capital;
  final int? numericCode;
  final String? registrationCode;
  final int? unionTerritories;
  final String? statesCount;
  final String? population;
  final List<ProfileGeography> geographies;
  final String? president;
  final String? primeMinister;
  final String? defenceMinister;
  final String? homeMinister;
  final String? independenceDay;
  final String? nationalAnthem;
  final String? info;
  final String? cultureAndTradition;
  final String? economy;
  final List<String> bannerImages;
  final PlacesToVisit? placesToVisit;
  final List<SymbolView> symbols;
  final List<NationalLeader> leaders;
  final List<CabinetMinister> otherCabinets;

  const CountryModel({
    required this.id,
    required this.name,
    this.capital,
    this.numericCode,
    this.registrationCode,
    this.unionTerritories,
    this.statesCount,
    this.population,
    this.geographies = const [],
    this.president,
    this.primeMinister,
    this.defenceMinister,
    this.homeMinister,
    this.independenceDay,
    this.nationalAnthem,
    this.info,
    this.cultureAndTradition,
    this.economy,
    this.bannerImages = const [],
    this.placesToVisit,
    this.symbols = const [],
    this.leaders = const [],
    this.otherCabinets = const [],
  });

  factory CountryModel.fromJson(Map<String, dynamic> json) {
    // Parse banner images array
    final List<String> banners = [];
    final rawBanners = json['bannerImages'];
    if (rawBanners != null && rawBanners is List) {
      for (final b in rawBanners) {
        banners.add(b.toString());
      }
    }

    // Parse hydrated places
    PlacesToVisit? places;
    if (json['placesToVisit'] != null && json['placesToVisit'] is Map) {
      places = PlacesToVisit.fromJson(
        Map<String, dynamic>.from(json['placesToVisit'] as Map),
      );
    }

    // Parse national symbols
    List<SymbolView> symbolsList = [];
    final rawSymbols = json['symbols'] ?? json['symbol'] ?? json['nationalSymbols'];
    if (rawSymbols != null && rawSymbols is List) {
      symbolsList = rawSymbols
          .whereType<Map>()
          .map(
            (e) => SymbolView.fromJson(Map<String, dynamic>.from(e)),
      )
          .toList();
    } else if (rawSymbols != null && rawSymbols is Map) {
      final items = rawSymbols['items'] ??
          rawSymbols['content'] ??
          rawSymbols['symbols'] ??
          rawSymbols['data'] ??
          [rawSymbols];
      if (items is List) {
        symbolsList = items
            .whereType<Map>()
            .map((e) => SymbolView.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }


    final parsedName = json['name']?.toString() ?? '';
    final parsedPresident = NationalLeader.profileHolderName(json['president']);
    final parsedPrimeMinister = NationalLeader.profileHolderName(json['primeMinister']);
    final parsedDefenceMinister = NationalLeader.profileHolderName(json['defenceMinister'] ?? json['defenseMinister']);
    final parsedHomeMinister = NationalLeader.profileHolderName(json['homeMinister']);

    // Parse leaders if present in json
    final leadersList = NationalLeader.fromGovPostGroups(json['govPosts']);
    final rawLeaders = json['leaders'] ?? json['nationalLeaders'];
    if (leadersList.isEmpty && rawLeaders is List) {
      for (final l in rawLeaders) {
        if (l is Map) {
          leadersList.add(NationalLeader.fromJson(Map<String, dynamic>.from(l)));
        }
      }
    }

    // Parse otherCabinets if present in json
    List<CabinetMinister> cabinetsList = [];
    final rawCabinets = json['otherCabinets'] ??
        json['otherCabinate'] ??
        json['cabinets'] ??
        json['cabinetMinisters'];
    if (rawCabinets != null && rawCabinets is List) {
      for (final c in rawCabinets) {
        if (c is Map) {
          cabinetsList.add(CabinetMinister.fromJson(Map<String, dynamic>.from(c)));
        }
      }
    }

    return CountryModel(
      id: _parseInt(json['id']) ?? 0,
      name: parsedName,
      capital: json['capital']?.toString(),
      numericCode: _parseInt(json['numericCode']),
      registrationCode: json['registrationCode']?.toString(),
      unionTerritories: _parseInt(json['unionTerritories']),
      statesCount: json['states']?.toString() ?? json['statesCount']?.toString(),
      population: json['population']?.toString(),
      geographies: ProfileGeography.fromProfile(json, ownerType: 'COUNTRY'),
      president: parsedPresident,
      primeMinister: parsedPrimeMinister,
      defenceMinister: parsedDefenceMinister,
      homeMinister: parsedHomeMinister,
      independenceDay: json['independenceDay']?.toString(),
      nationalAnthem: json['nationalAnthem']?.toString(),
      info: json['info']?.toString(),
      cultureAndTradition: json['cultureAndTradition']?.toString(),
      economy: json['economy']?.toString(),
      bannerImages: banners,
      placesToVisit: places,
      symbols: symbolsList,
      leaders: leadersList,
      otherCabinets: cabinetsList,
    );
  }

  CountryModel copyWith({
    int? id,
    String? name,
    String? capital,
    int? numericCode,
    String? registrationCode,
    int? unionTerritories,
    String? statesCount,
    String? population,
    List<ProfileGeography>? geographies,
    String? president,
    String? primeMinister,
    String? defenceMinister,
    String? homeMinister,
    String? independenceDay,
    String? nationalAnthem,
    String? info,
    String? cultureAndTradition,
    String? economy,
    List<String>? bannerImages,
    PlacesToVisit? placesToVisit,
    List<SymbolView>? symbols,
    List<NationalLeader>? leaders,
    List<CabinetMinister>? otherCabinets,
  }) {
    return CountryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      capital: capital ?? this.capital,
      numericCode: numericCode ?? this.numericCode,
      registrationCode: registrationCode ?? this.registrationCode,
      unionTerritories: unionTerritories ?? this.unionTerritories,
      statesCount: statesCount ?? this.statesCount,
      population: population ?? this.population,
      geographies: geographies ?? this.geographies,
      president: president ?? this.president,
      primeMinister: primeMinister ?? this.primeMinister,
      defenceMinister: defenceMinister ?? this.defenceMinister,
      homeMinister: homeMinister ?? this.homeMinister,
      independenceDay: independenceDay ?? this.independenceDay,
      nationalAnthem: nationalAnthem ?? this.nationalAnthem,
      info: info ?? this.info,
      cultureAndTradition: cultureAndTradition ?? this.cultureAndTradition,
      economy: economy ?? this.economy,
      bannerImages: bannerImages ?? this.bannerImages,
      placesToVisit: placesToVisit ?? this.placesToVisit,
      symbols: symbols ?? this.symbols,
      leaders: leaders ?? this.leaders,
      otherCabinets: otherCabinets ?? this.otherCabinets,
    );
  }
}
