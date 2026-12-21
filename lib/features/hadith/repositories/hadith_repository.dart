import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';

import '../models/hadith.dart';

class HadithRepository {
  /// নিয়ম: শুধু verified=true কনটেন্ট UI-তে যাবে। এই ফিল্টার শুধু এখানেই থাকবে।
  Future<List<Hadith>> loadVerified() async {
    final bytes = await rootBundle.load('assets/data/hadith.json');
    return compute(
      _parse,
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  }

  static List<Hadith> _parse(List<int> content) {
    final list =
        (jsonDecode(utf8.decode(content)) as List)
            .map((e) => Hadith.fromJson(e as Map<String, dynamic>))
            .where((h) => h.verified)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    return list;
  }
}
