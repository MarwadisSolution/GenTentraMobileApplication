import 'dart:core';

class UserProfileModal {
  final int id;
  final String name;
  final String? userImage;
  final String? gender;
  final String? dateOfBirth;
  final String? birthPlace;
  final String? constituency;
  final String? mobileNumber;
  final String? address;
  final String? description;
  final List<Journey>? journey;

  const UserProfileModal({
    required this.id,
    required this.name,
    this.userImage,
    this.gender,
    this.dateOfBirth,
    this.birthPlace,
    this.constituency,
    this.mobileNumber,
    this.address,
    this.description,
    this.journey,
  });

  UserProfileModal copyWith({
    int? id,
    String? name,
    String? userImage,
    String? gender,
    String? dateOfBirth,
    String? birthPlace,
    String? constituency,
    String? mobileNumber,
    String? address,
    String? description,
    List<Journey>? journey,
  }) {
    return UserProfileModal(
      id: id ?? this.id,
      name: name ?? this.name,
      userImage: userImage ?? this.userImage,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      birthPlace: birthPlace ?? this.birthPlace,
      constituency: constituency ?? this.constituency,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      address: address ?? this.address,
      description: description ?? this.description,
      journey: journey ?? this.journey,
    );
  }

  factory UserProfileModal.fromJson(Map<String, dynamic> json) {
    return UserProfileModal(
        id: json["politician"]["id"],
        name: json["politician"]["fullName"],
        userImage: json["politician"]["photoUrl"],
        gender: json["politician"]["gender"],
        dateOfBirth: json["politician"]["dateOfBirth"],
        birthPlace: json["politician"]["birthPlace"],
        constituency: json["politician"]["constituency"],
        mobileNumber: json["politician"]["phone"],
        address: json["politician"]["address"],
        description: json["politician"]["info"],
        journey: json["journeys"] != null ?
        (json["journeys"] as List<dynamic>).map((item) =>
            Journey.fromJson(item as Map<String, dynamic>)).toList(): null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "photoUrl": userImage,
      "gender": gender,
      "dateOfBirth": dateOfBirth,
      "birthPlace": birthPlace,
      "constituency": constituency,
      "phone": mobileNumber,
      "address": address,
      "info": description,
      "journey": journey?.map((e)=>e.toJson()).toList(),
    };
  }
}

class Journey {
  final int id;
  final String? title;
  final String? body;
  final int? year;
  final String? journeyImage;

  const Journey({
    required this.id,
    this.title,
    this.body,
    this.year,
    this.journeyImage,
  });

  Journey copyWith({
    int? id,
    String? title,
    String? body,
    int? year,
    String? journeyImage,
  }) {
    return Journey(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      year: year ?? this.year,
      journeyImage: journeyImage ?? this.journeyImage,
    );
  }

  factory Journey.fromJson(Map<String, dynamic>json){
    return Journey(
      id: json["id"],
      title: json["title"],
      body: json["body"],
      year: json["year"],
      journeyImage: json["mediaUrl"],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "title": title,
      "body": body,
      "year": year,
      "mediaUrl": journeyImage,
    };
  }
}
