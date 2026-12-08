import 'dart:convert';

String parseElectionText(dynamic raw) {
  if (raw == null) return '';
  if (raw is Map) {
    final ops = raw['ops'];
    if (ops is List) {
      return ops
          .whereType<Map>()
          .map((op) => op['insert']?.toString() ?? '')
          .join()
          .replaceAll(RegExp(r'[{}]'), '')
          .trim();
    }
    for (final key in const [
      'text',
      'description',
      'content',
      'label',
      'value',
      'message',
      'en',
    ]) {
      if (raw[key] != null) {
        final extracted = parseElectionText(raw[key]);
        if (extracted.isNotEmpty) return extracted;
      }
    }
    return raw.values
        .map(parseElectionText)
        .where((v) => v.isNotEmpty)
        .join(' ')
        .trim();
  }
  if (raw is List) {
    final hasOps = raw.any((e) => e is Map && e.containsKey('insert'));
    if (hasOps) {
      return raw
          .whereType<Map>()
          .map((op) => op['insert']?.toString() ?? '')
          .join()
          .replaceAll(RegExp(r'[{}]'), '')
          .trim();
    }
    return raw
        .map(parseElectionText)
        .where((v) => v.isNotEmpty)
        .join(' ')
        .trim();
  }

  final text = raw.toString().trim();
  if (text.isEmpty) return '';

  if (text.startsWith('{') || text.startsWith('[')) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map || decoded is List) {
        return parseElectionText(decoded);
      }
    } catch (_) {
      // Not valid JSON; fall through to strip literal curly brackets.
    }
  }

  return text.replaceAll(RegExp(r'[{}]'), '').trim();
}

class ElectionResultModel {
  final int partyId;
  final int seatsWon;
  final int partySeqNo;
  final String? name;
  final String? winnerPartyLogoUrl;

  const ElectionResultModel({
    required this.partyId,
    required this.seatsWon,
    required this.partySeqNo,
    this.name,
    this.winnerPartyLogoUrl,
  });

  factory ElectionResultModel.fromJson(Map<String, dynamic> json) {
    return ElectionResultModel(
      partyId: (json['partyId'] as num?)?.toInt() ?? 0,
      seatsWon: (json['seatsWon'] as num?)?.toInt() ?? 0,
      partySeqNo: (json['partySeqNo'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString(),
      winnerPartyLogoUrl: json['winnerPartyLogoUrl']?.toString(),
    );
  }
}

class ElectionModel {
  final int id;
  final String state;
  final String typeOfElection;
  final String date;
  final int? seat;
  final String image;
  final String bgColour;
  final String? headerName;
  final String? description;
  final List<String> winLogos;
  final List<ElectionResultModel> results;
  final String? createdAt;
  final String? updatedAt;

  const ElectionModel({
    required this.id,
    required this.state,
    required this.typeOfElection,
    required this.date,
    this.seat,
    required this.image,
    required this.bgColour,
    this.headerName,
    this.description,
    this.winLogos = const [],
    this.results = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory ElectionModel.fromJson(Map<String, dynamic> json) {
    final parsedWinLogos = (json['winLogos'] as List? ?? [])
        .map((e) => e?.toString() ?? '')
        .where((e) => e.trim().isNotEmpty)
        .toList();

    final parsedResults = (json['results'] as List? ?? [])
        .whereType<Map>()
        .map((e) => ElectionResultModel.fromJson(Map<String, dynamic>.from(e)))
        .toList()
      ..sort((a, b) => a.partySeqNo.compareTo(b.partySeqNo));

    final parsedDescription = parseElectionText(json['description']);

    return ElectionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      state: json['state']?.toString() ?? '',
      typeOfElection: json['typeOfElection']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      seat: (json['seat'] as num?)?.toInt(),
      image: json['image']?.toString() ?? '',
      bgColour: json['bgColour']?.toString() ?? '',
      headerName: json['headerName']?.toString(),
      description: parsedDescription.isEmpty ? null : parsedDescription,
      winLogos: parsedWinLogos,
      results: parsedResults,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class ElectionListResponseModel {
  final String label;
  final String description;
  final List<ElectionModel> elections;
  final int page;
  final int size;
  final int totalItems;
  final int totalPages;
  final bool hasNext;

  const ElectionListResponseModel({
    required this.label,
    required this.description,
    required this.elections,
    this.page = 0,
    this.size = 20,
    this.totalItems = 0,
    this.totalPages = 0,
    this.hasNext = false,
  });

  factory ElectionListResponseModel.fromJson(Map<String, dynamic> json) {
    final electionsList = (json['elections'] as List? ?? [])
        .whereType<Map>()
        .map((e) => ElectionModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return ElectionListResponseModel(
      label: parseElectionText(json['label']),
      description: parseElectionText(json['description']),
      elections: electionsList,
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 20,
      totalItems: (json['totalItems'] as num?)?.toInt() ?? electionsList.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      hasNext: json['hasNext'] == true,
    );
  }
}
