import 'package:shared_preferences/shared_preferences.dart';

class ProfileSettingsService {
  ProfileSettingsService._();

  static final ProfileSettingsService instance = ProfileSettingsService._();

  static const _notificationsPrefix = 'profile_settings_notifications_';
  static const _privateAccountPrefix = 'profile_settings_private_account_';
  static const _autoPlayPrefix = 'profile_settings_auto_play_';

  Future<ProfileSettings> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return ProfileSettings(
      notificationsEnabled:
          prefs.getBool('$_notificationsPrefix$uid') ?? true,
      privateAccountEnabled:
          prefs.getBool('$_privateAccountPrefix$uid') ?? false,
      autoPlayOnMobileData: prefs.getBool('$_autoPlayPrefix$uid') ?? false,
    );
  }

  Future<void> save({
    required String uid,
    required ProfileSettings settings,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      '$_notificationsPrefix$uid',
      settings.notificationsEnabled,
    );
    await prefs.setBool(
      '$_privateAccountPrefix$uid',
      settings.privateAccountEnabled,
    );
    await prefs.setBool('$_autoPlayPrefix$uid', settings.autoPlayOnMobileData);
  }

  Future<void> reset(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_notificationsPrefix$uid');
    await prefs.remove('$_privateAccountPrefix$uid');
    await prefs.remove('$_autoPlayPrefix$uid');
  }
}

class ProfileSettings {
  const ProfileSettings({
    required this.notificationsEnabled,
    required this.privateAccountEnabled,
    required this.autoPlayOnMobileData,
  });

  ProfileSettings copyWith({
    bool? notificationsEnabled,
    bool? privateAccountEnabled,
    bool? autoPlayOnMobileData,
  }) {
    return ProfileSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      privateAccountEnabled:
          privateAccountEnabled ?? this.privateAccountEnabled,
      autoPlayOnMobileData: autoPlayOnMobileData ?? this.autoPlayOnMobileData,
    );
  }

  final bool notificationsEnabled;
  final bool privateAccountEnabled;
  final bool autoPlayOnMobileData;
}
