import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RamadanUpazila {
  const RamadanUpazila({
    required this.id,
    required this.districtId,
    required this.nameBn,
    required this.nameEn,
    required this.lat,
    required this.lng,
  });

  final String id, districtId, nameBn, nameEn;
  final double lat, lng;

  factory RamadanUpazila.fromJson(Map<String, dynamic> json) => RamadanUpazila(
    id: json['id'] as String,
    districtId: json['district_id'] as String,
    nameBn: json['name_bn'] as String,
    nameEn: json['name_en'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
  );

  String name(String language) => language == 'bn' ? nameBn : nameEn;
}

final ramadanUpazilasProvider = FutureProvider<List<RamadanUpazila>>((
  ref,
) async {
  final raw = await rootBundle.loadString('assets/data/upazilas_bd.json');
  final data = jsonDecode(raw) as Map<String, dynamic>;
  return (data['upazilas'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .map(RamadanUpazila.fromJson)
      .toList(growable: false);
});
