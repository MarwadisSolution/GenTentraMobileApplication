import '../../../country_model.dart' show civicText, civicMediaUrls;
import '../../../reusable_functions.dart';

class UrbanCreator {
  final int id;
  final String name;
  final String logo;
  final List<String> images;
  final String city;
  final Map<String, String> statistics;

  UrbanCreator.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = _text(json['builderName']),
      logo = _text(json['logo']),
      images = civicMediaUrls(json['images']),
      city = _text(json['cityName']),
      statistics = {
        'Passion at Work': _text(json['passionateWork']),
        'Projects Delivered': _text(json['projectsDelivered']),
        'National Footprint': _text(json['footprints']),
        'Customers': _text(json['customers']),
      }..removeWhere((_, value) => value.isEmpty);

  static String _text(dynamic value) => civicText(value) ?? '';
}

class UrbanCreatorPageData {
  final List<UrbanCreator> items;
  final int page;
  final bool hasNext;

  UrbanCreatorPageData.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(UrbanCreator.fromJson)
          .toList(),
      page = json['page'] as int,
      hasNext = json['hasNext'] as bool;
}
