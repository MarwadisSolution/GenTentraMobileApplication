import '../Country_model.dart';
import '../Country_reusable_functions.dart';

int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

/// [STATE PROFILE MODEL]
/// Defines data structures for State screens matching `GET /api/v1/civic/states`.
class StateModel {
  final int id;
  final int? countryId;
  final String? code;
  final String? registrationCode;
  final String? urbanCreatorDescription;
  final String name;
  final String? nativeName;
  final String? capital;
  final String? population;
  final String? chiefMinister;
  final String? governor;
  final String? info;
  final String? cultureAndTradition;
  final String? economy;
  final String? symbolInfo;
  final String? districtsCount;
  final String? spokenLanguage;
  final String? rulingParty;
  final String? electoralFootprint;
  final String? lastElection;
  final String? nextElection;
  final List<String> bannerImages;
  final PlacesToVisit? placesToVisit;
  final List<SymbolView> symbols;
  final List<ProfileGeography> geographies;
  final List<NationalLeader> leaders;
  final List<CabinetMinister> otherCabinets;
  final int? favouriteCount;

  const StateModel({
    required this.id,
    this.countryId,
    this.code,
    this.registrationCode,
    this.urbanCreatorDescription,
    required this.name,
    this.nativeName,
    this.capital,
    this.population,
    this.chiefMinister,
    this.governor,
    this.info,
    this.cultureAndTradition,
    this.economy,
    this.symbolInfo,
    this.districtsCount,
    this.spokenLanguage,
    this.rulingParty,
    this.electoralFootprint,
    this.lastElection,
    this.nextElection,
    this.bannerImages = const [],
    this.placesToVisit,
    this.symbols = const [],
    this.geographies = const [],
    this.leaders = const [],
    this.otherCabinets = const [],
    this.favouriteCount,
  });

  factory StateModel.fromJson(Map<String, dynamic> json) {
    // Parse places
    PlacesToVisit? places;
    if (json['placesToVisit'] != null && json['placesToVisit'] is Map) {
      places = PlacesToVisit.fromJson(
        Map<String, dynamic>.from(json['placesToVisit'] as Map),
      );
    }

    final stateId = _parseInt(json['id']);
    final rawSymbols = json['symbols'];
    final symbolsList = <SymbolView>[
      if (rawSymbols is List)
        for (final row in rawSymbols.whereType<Map>())
          if ((row['ownerType'] == null ||
                  civicText(row['ownerType'])?.toUpperCase() == 'STATE') &&
              (row['ownerId'] == null ||
                  (stateId != null && _parseInt(row['ownerId']) == stateId)))
            SymbolView.fromJson(Map<String, dynamic>.from(row)),
    ];

    // Parse leaders
    final leadersList = NationalLeader.fromGovPostGroups(json['govPosts']);
    final rawLeaders = json['leaders'] ?? json['stateLeaders'] ?? json['nationalLeaders'];
    if (leadersList.isEmpty && rawLeaders is List) {
      for (final l in rawLeaders) {
        if (l is Map) {
          leadersList.add(NationalLeader.fromJson(Map<String, dynamic>.from(l)));
        }
      }
    }

    // Parse other cabinets
    List<CabinetMinister> cabinetsList = [];
    final rawCabinets = json['otherCabinets'] ??
        json['otherCabinate'] ??
        json['cabinets'] ??
        json['cabinetMinisters'] ??
        json['currentMinisters'];
    if (rawCabinets != null && rawCabinets is List) {
      for (final c in rawCabinets) {
        if (c is Map) {
          cabinetsList.add(CabinetMinister.fromJson(Map<String, dynamic>.from(c)));
        }
      }
    }

    final rawName = civicText(json['name']) ?? '';

    return StateModel(
      id: stateId ?? 0,
      countryId: _parseInt(json['countryId']),
      code: civicText(json['code']),
      registrationCode: civicText(json['registrationCode']),
      urbanCreatorDescription: civicText(json['urbanCreatorDescription']),
      name: rawName,
      nativeName: civicText(json['nativeName']),
      capital: civicText(json['capital']),
      population: civicText(json['population']),
      chiefMinister: NationalLeader.profileHolderName(json['chiefMinister']),
      governor: NationalLeader.profileHolderName(json['governor']),
      info: civicText(json['info']),
      cultureAndTradition: civicText(json['cultureAndTradition']),
      economy: civicText(json['economy']),
      symbolInfo: civicRichText(json['symbolInfo']),
      districtsCount: civicText(json['districtsCount']) ?? civicText(json['districts']),
      spokenLanguage: civicText(json['spokenLanguage']) ?? civicText(json['language']),
      rulingParty: civicText(json['rulingParty']) ?? civicText(json['party']),
      electoralFootprint: civicText(json['electoralFootprint']),
      lastElection: civicText(json['lastElection']),
      nextElection: civicText(json['nextElection']),
      bannerImages: civicMediaUrls(json['bannerImages']),
      placesToVisit: places,
      symbols: symbolsList,
      geographies: ProfileGeography.fromProfile(json, ownerType: 'STATE'),
      leaders: leadersList,
      otherCabinets: cabinetsList,
      favouriteCount: _parseInt(json['favouriteCount']),
    );
  }

  StateModel copyWith({
    int? id,
    int? countryId,
    String? code,
    String? registrationCode,
    String? urbanCreatorDescription,
    String? name,
    String? nativeName,
    String? capital,
    String? population,
    String? chiefMinister,
    String? governor,
    String? info,
    String? cultureAndTradition,
    String? economy,
    String? symbolInfo,
    String? districtsCount,
    String? spokenLanguage,
    String? rulingParty,
    String? electoralFootprint,
    String? lastElection,
    String? nextElection,
    List<String>? bannerImages,
    PlacesToVisit? placesToVisit,
    List<SymbolView>? symbols,
    List<ProfileGeography>? geographies,
    List<NationalLeader>? leaders,
    List<CabinetMinister>? otherCabinets,
    int? favouriteCount,
  }) {
    return StateModel(
      id: id ?? this.id,
      countryId: countryId ?? this.countryId,
      code: code ?? this.code,
      registrationCode: registrationCode ?? this.registrationCode,
      urbanCreatorDescription: urbanCreatorDescription ?? this.urbanCreatorDescription,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      capital: capital ?? this.capital,
      population: population ?? this.population,
      chiefMinister: chiefMinister ?? this.chiefMinister,
      governor: governor ?? this.governor,
      info: info ?? this.info,
      cultureAndTradition: cultureAndTradition ?? this.cultureAndTradition,
      economy: economy ?? this.economy,
      symbolInfo: symbolInfo ?? this.symbolInfo,
      districtsCount: districtsCount ?? this.districtsCount,
      spokenLanguage: spokenLanguage ?? this.spokenLanguage,
      rulingParty: rulingParty ?? this.rulingParty,
      electoralFootprint: electoralFootprint ?? this.electoralFootprint,
      lastElection: lastElection ?? this.lastElection,
      nextElection: nextElection ?? this.nextElection,
      bannerImages: bannerImages ?? this.bannerImages,
      placesToVisit: placesToVisit ?? this.placesToVisit,
      symbols: symbols ?? this.symbols,
      geographies: geographies ?? this.geographies,
      leaders: leaders ?? this.leaders,
      otherCabinets: otherCabinets ?? this.otherCabinets,
      favouriteCount: favouriteCount ?? this.favouriteCount,
    );
  }

  /// Converts StateModel to CountryModel representation so shared tabs (Flag, Places, Geo)
  /// can be rendered seamlessly without rewriting entire widget trees.
  CountryModel toCountryModel() {
    return CountryModel(
      id: id,
      name: name,
      capital: capital,
      registrationCode: registrationCode,
      population: population,
      info: info,
      symbolInfo: symbolInfo,
      cultureAndTradition: cultureAndTradition,
      economy: economy,
      bannerImages: bannerImages,
      geographies: geographies,
      placesToVisit: placesToVisit,
      symbols: symbols,
      leaders: leaders,
      otherCabinets: otherCabinets,
    );
  }
}
