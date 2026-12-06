import 'package:flutter_riverpod/flutter_riverpod.dart';

final mainNavigationIndexProvider = StateProvider<int>((ref) => 0);

final notificationSettingsRevisionProvider = StateProvider<int>((ref) => 0);

final homeCityRevisionProvider = StateProvider<int>((ref) => 0);

/// A token for the More tab's notification shortcut from other tabs.
final moreNotificationJumpProvider = StateProvider<int>((ref) => 0);
