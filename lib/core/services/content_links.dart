import 'package:flutter/services.dart';
import 'first_run_language.dart';

// Keep in sync with the verified Android intent filters and hosting/firebase.json.
const nooriHost = 'noor-prayer-times-dua.web.app';
const linkBridge = MethodChannel('noori/content');
String? publicLink(String path, String locale, {String host = nooriHost}) {
  if (host.isEmpty) return null;
  final lang = locale == 'bn' ? 'bn' : 'en';
  final uri = Uri.https(host, '/share/$lang/$path/');
  return readLink(uri.toString(), host: host) == null ? null : uri.toString();
}

String? readLink(String raw, {String host = nooriHost}) {
  if (host.isEmpty ||
      raw.length > 1024 ||
      raw.contains('%2F') ||
      raw.contains('%2f'))
    return null;
  final u = Uri.tryParse(raw);
  if (u == null ||
      u.scheme != 'https' ||
      u.host != host ||
      u.userInfo.isNotEmpty ||
      u.port != 443)
    return null;
  final p = u.pathSegments.toList();
  if (p.isNotEmpty && p.last.isEmpty) p.removeLast();
  if (p.length < 4 || p[0] != 'share' || !appLanguages.containsKey(p[1]))
    return null;
  final route = p.skip(2).join('/');
  if (!RegExp(
    r'^(quran/[1-9][0-9]{0,2}(/[1-9][0-9]{0,2})?|(hadith|dua)/[a-z0-9-]{1,100})$',
  ).hasMatch(route))
    return null;
  return route;
}
