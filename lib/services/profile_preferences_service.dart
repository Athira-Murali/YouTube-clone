import 'package:shared_preferences/shared_preferences.dart';

class ProfilePreferencesService {
  ProfilePreferencesService._();

  static final ProfilePreferencesService instance =
      ProfilePreferencesService._();

  static const _displayNamePrefix = 'profile_display_name_';
  static const _aboutPrefix = 'profile_about_';
  static const _imagePathPrefix = 'profile_image_path_';

  Future<ProfilePreferences> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return ProfilePreferences(
      displayName: prefs.getString('$_displayNamePrefix$uid') ?? '',
      about: prefs.getString('$_aboutPrefix$uid') ?? '',
      imagePath: prefs.getString('$_imagePathPrefix$uid') ?? '',
    );
  }

  Future<void> save({
    required String uid,
    required String displayName,
    required String about,
    required String imagePath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_displayNamePrefix$uid', displayName.trim());
    await prefs.setString('$_aboutPrefix$uid', about.trim());
    await prefs.setString('$_imagePathPrefix$uid', imagePath.trim());
  }
}

class ProfilePreferences {
  const ProfilePreferences({
    required this.displayName,
    required this.about,
    required this.imagePath,
  });

  final String displayName;
  final String about;
  final String imagePath;
}
