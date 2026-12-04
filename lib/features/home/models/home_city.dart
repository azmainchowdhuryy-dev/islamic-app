import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeCity {
  final String id;
  final String nameBn;
  final String nameEn;
  final double lat;
  final double lng;

  const HomeCity({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.lat,
    required this.lng,
  });

  factory HomeCity.fromJson(Map<String, dynamic> json) => HomeCity(
        id: json['id'] as String,
        nameBn: json['name_bn'] as String,
        nameEn: json['name_en'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );

  String name(String lang) => lang == 'bn' ? nameBn : nameEn;
}

final homeCitiesProvider = FutureProvider<List<HomeCity>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/cities_bd.json');
  final data = jsonDecode(raw) as List<dynamic>;
  final cities = data
      .map((item) => HomeCity.fromJson(item as Map<String, dynamic>))
      .toList();
  if (cities.isEmpty) {
    throw const FormatException('The Bangladesh city list is empty.');
  }
  return cities;
});
