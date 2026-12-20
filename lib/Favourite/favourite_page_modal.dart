
import 'dart:convert';

class FavouritePageModal {
  final int id;
  final String name;
  final String partySymbolUrl;
  final String partyInitial;

  const FavouritePageModal({
    required this.id,
    required this.name,
    required this.partySymbolUrl,
    required this.partyInitial,
  });

  factory FavouritePageModal.fromJson(Map<String, dynamic> json) {
    final meta = Map<String, dynamic>.from(json["meta"] ?? {});

    return FavouritePageModal(
      id: int.tryParse(json["targetId"].toString()) ?? 0,
      name: meta["title"] ?? "",
      partySymbolUrl: meta["imageUrl"] ?? "",
      partyInitial: meta["partyInitial"] ?? "",
    );
  }

  static List<FavouritePageModal> decode(String value) {
    final List<dynamic> list = jsonDecode(value);
    return list.map((e) {
      final item = Map<String, dynamic>.from(e);
      return FavouritePageModal(
        id: item["id"] ?? 0,
        name: item["name"] ?? "",
        partySymbolUrl: item["partySymbolUrl"] ?? "",
        partyInitial: item["partyInitial"] ?? "",
      );
    }).toList();
  }
}

///---------------------------- State Page ----------------------------

class FavouriteStateModal {
  final int id;
  final String name;
  final String stateImageUrl;

  const FavouriteStateModal({
    required this.id,
    required this.name,
    required this.stateImageUrl,
  });

  factory FavouriteStateModal.fromJson(Map<String, dynamic> json) {
    final meta = Map<String, dynamic>.from(json["meta"] ?? {});

    return FavouriteStateModal(
      id: int.tryParse(json["targetId"].toString()) ?? 0,
      name: meta["title"] ?? "",
      stateImageUrl: meta["imageUrl"] ?? "",
    );
  }

  static List<FavouriteStateModal> decode(String value) {
    final List<dynamic> list = jsonDecode(value);
    return list.map((e) {
      final item = Map<String, dynamic>.from(e);
      return FavouriteStateModal(
        id: item["id"] ?? 0,
        name: item["name"] ?? "",
        stateImageUrl: item["countryImageUrl"] ?? "",
      );
    }).toList();
  }
}
