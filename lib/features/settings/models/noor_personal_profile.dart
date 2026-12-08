import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

const noorPersonalProfileKey = 'noor_personal_profile_v1';

class NoorPersonalProfile {
  const NoorPersonalProfile({this.name = '', this.phone = '', this.email = ''});

  final String name, phone, email;

  factory NoorPersonalProfile.read(SharedPreferences prefs) {
    final raw = prefs.getString(noorPersonalProfileKey);
    if (raw != null) {
      try {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          String text(String key) =>
              map[key] is String ? (map[key] as String).trim() : '';
          return NoorPersonalProfile(
            name: text('name'),
            phone: text('phone'),
            email: text('email'),
          );
        }
      } on FormatException {
        // Start with an empty profile if old preferences are damaged.
      }
    }
    return const NoorPersonalProfile();
  }

  Future<bool> save(SharedPreferences prefs) => prefs.setString(
    noorPersonalProfileKey,
    jsonEncode({
      'name': name.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
    }),
  );
}

String? noorAccountName(User? user) {
  if (user == null) return null;
  for (final entry in user.providerData) {
    final name = entry.displayName?.trim();
    if (entry.providerId == 'google.com' && name != null && name.isNotEmpty) {
      return name;
    }
  }
  final name = user.displayName?.trim();
  return name == null || name.isEmpty ? null : name;
}
