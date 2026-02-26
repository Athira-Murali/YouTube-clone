import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../services/auth_service.dart';
import '../../../../services/profile_preferences_service.dart';
import '../../../../services/profile_settings_service.dart';
import '../../../../theme/theme_controller.dart';
import '../../../login/widgets/email_text.dart';
import 'widgets/profile_header_card.dart';
import 'widgets/profile_sign_out_button.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab>
    with AutomaticKeepAliveClientMixin<ProfileTab> {
  final ProfilePreferencesService _profilePrefs =
      ProfilePreferencesService.instance;
  final ProfileSettingsService _settingsService =
      ProfileSettingsService.instance;
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoadingProfile = true;
  bool _isSigningOut = false;
  bool _isSavingProfile = false;
  bool _isSavingSettings = false;
  String _displayName = '';
  String _about = '';
  String _profileImagePath = '';
  ProfileSettings _settings = const ProfileSettings(
    notificationsEnabled: true,
    privateAccountEnabled: false,
    autoPlayOnMobileData: false,
  );

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _displayName = '';
        _about = '';
        _profileImagePath = '';
        _isLoadingProfile = false;
      });
      return;
    }

    final prefs = await _profilePrefs.load(user.uid);
    final settings = await _settingsService.load(user.uid);
    final imagePath = _validateImagePath(prefs.imagePath);
    if (!mounted) return;
    setState(() {
      _displayName = prefs.displayName;
      _about = prefs.about;
      _profileImagePath = imagePath;
      _settings = settings;
      _isLoadingProfile = false;
    });
  }

  String _validateImagePath(String path) {
    if (path.trim().isEmpty) return '';
    return File(path).existsSync() ? path : '';
  }

  Future<String?> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      return picked?.path;
    } catch (_) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to access image picker')),
      );
      return null;
    }
  }

  Future<ImageSource?> _showImageSourceBottomSheet(
    BuildContext context,
  ) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take photo'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );
  }

  String? _validateName(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Display name is required';
    if (text.length < 2) return 'Use at least 2 characters';
    if (text.length > 30) return 'Use at most 30 characters';
    final valid = RegExp(r"^[a-zA-Z0-9 ._\-']+$").hasMatch(text);
    if (!valid) {
      return 'Only letters, numbers, spaces, and . _ - \' are allowed';
    }
    return null;
  }

  String? _validateAbout(String? value) {
    final text = (value ?? '').trim();
    if (text.length > 120) return 'About must be 120 characters or fewer';
    return null;
  }

  Future<void> _confirmAndSignOut() async {
    if (_isSigningOut) return;
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout from this app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldSignOut != true) return;
    setState(() => _isSigningOut = true);
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const EmailAuthPage()),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logout failed')));
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  Future<void> _updateSettings(ProfileSettings nextSettings) async {
    final user = AuthService.instance.currentUser;
    if (user == null || _isSavingSettings) return;
    setState(() {
      _settings = nextSettings;
      _isSavingSettings = true;
    });
    try {
      await _settingsService.save(uid: user.uid, settings: nextSettings);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to save settings')));
    } finally {
      if (mounted) {
        setState(() => _isSavingSettings = false);
      }
    }
  }

  Future<void> _resetSettings() async {
    final user = AuthService.instance.currentUser;
    if (user == null || _isSavingSettings) return;
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset settings?'),
        content: const Text('This will restore your settings to defaults.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (shouldReset != true) return;
    const defaults = ProfileSettings(
      notificationsEnabled: true,
      privateAccountEnabled: false,
      autoPlayOnMobileData: false,
    );
    setState(() {
      _settings = defaults;
      _isSavingSettings = true;
    });
    try {
      await _settingsService.reset(user.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings reset')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to reset settings')));
    } finally {
      if (mounted) {
        setState(() => _isSavingSettings = false);
      }
    }
  }

  Future<void> _clearProfileImage() async {
    if (_isSavingProfile || _profileImagePath.isEmpty) return;
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    setState(() => _isSavingProfile = true);
    try {
      await _profilePrefs.save(
        uid: user.uid,
        displayName: _displayName,
        about: _about,
        imagePath: '',
      );
      if (!mounted) return;
      setState(() => _profileImagePath = '');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile image removed')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to remove profile image')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
      }
    }
  }

  Future<void> _editProfile() async {
    if (_isSavingProfile) return;
    final user = AuthService.instance.currentUser;
    if (user == null) return;

    final nameController = TextEditingController(text: _displayName);
    final aboutController = TextEditingController(text: _about);
    final formKey = GlobalKey<FormState>();
    String draftImagePath = _profileImagePath;

    final result = await Navigator.of(context).push<_ProfileEditResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (pageContext) {
          return StatefulBuilder(
            builder: (context, setPageState) {
              final hasImage = draftImagePath.isNotEmpty;
              return Scaffold(
                appBar: AppBar(
                  title: const Text('Edit profile'),
                  leading: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        if (formKey.currentState?.validate() != true) return;
                        Navigator.of(context).pop(
                          _ProfileEditResult(
                            displayName: nameController.text.trim(),
                            about: aboutController.text.trim(),
                            imagePath: draftImagePath.trim(),
                          ),
                        );
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
                body: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: formKey,
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 48,
                                backgroundImage: hasImage
                                    ? FileImage(File(draftImagePath))
                                    : null,
                                child: hasImage
                                    ? null
                                    : Text(
                                        nameController.text.trim().isNotEmpty
                                            ? nameController.text
                                                  .trim()[0]
                                                  .toUpperCase()
                                            : 'U',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.headlineMedium,
                                      ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Material(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () async {
                                      final source =
                                          await _showImageSourceBottomSheet(
                                            context,
                                          );
                                      if (source == null) return;
                                      final pickedPath = await _pickImage(
                                        source,
                                      );
                                      if (pickedPath == null ||
                                          pickedPath.trim().isEmpty) {
                                        return;
                                      }
                                      setPageState(() {
                                        draftImagePath = pickedPath;
                                      });
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Icon(
                                        Icons.photo_camera_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (hasImage)
                                TextButton.icon(
                                  onPressed: () {
                                    setPageState(() {
                                      draftImagePath = '';
                                    });
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  label: const Text('Remove'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: nameController,
                            textInputAction: TextInputAction.next,
                            maxLength: 30,
                            decoration: const InputDecoration(
                              labelText: 'Display name',
                            ),
                            validator: _validateName,
                            onChanged: (_) => setPageState(() {}),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: aboutController,
                            maxLength: 120,
                            maxLines: 3,
                            decoration: const InputDecoration(labelText: 'About'),
                            validator: _validateAbout,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );

    if (result == null) return;
    final nextImagePath = _validateImagePath(result.imagePath);
    final changed =
        result.displayName != _displayName ||
        result.about != _about ||
        nextImagePath != _profileImagePath;
    if (!changed) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No profile changes')));
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      await _profilePrefs.save(
        uid: user.uid,
        displayName: result.displayName,
        about: result.about,
        imagePath: nextImagePath,
      );
      if (!mounted) return;
      setState(() {
        _displayName = result.displayName;
        _about = result.about;
        _profileImagePath = nextImagePath;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to update profile')));
    } finally {
      if (mounted) {
        setState(() => _isSavingProfile = false);
      }
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final user = AuthService.instance.currentUser;
    final primaryText = _displayName.isNotEmpty
        ? _displayName
        : (user?.email ?? user?.phoneNumber ?? 'Anonymous user');
    final initial = primaryText.isNotEmpty ? primaryText[0] : 'U';

    if (_isLoadingProfile) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      key: const PageStorageKey('profile-tab-list'),
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 12),
        ProfileHeaderCard(
          initial: initial,
          title: primaryText,
          subtitle: user?.email ?? user?.phoneNumber ?? 'No account info',
          imagePath: _profileImagePath,
          isSaving: _isSavingProfile,
          onTap: _editProfile,
          about: _about,
          uid: user?.uid,
        ),

        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Settings management',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 4),
                Consumer<ThemeController>(
                  builder: (context, controller, _) {
                    final isDarkMode = controller.value == ThemeMode.dark;
                    return SwitchListTile(
                      title: const Text('Dark mode'),
                      subtitle: const Text(
                        'Switch between light and dark appearance',
                      ),
                      value: isDarkMode,
                      onChanged: (value) {
                        controller.setThemeMode(
                          value ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                    );
                  },
                ),
                SwitchListTile(
                  title: const Text('Notifications'),
                  subtitle: const Text('Receive alerts about account activity'),
                  value: _settings.notificationsEnabled,
                  onChanged: _isSavingSettings
                      ? null
                      : (value) => _updateSettings(
                          _settings.copyWith(notificationsEnabled: value),
                        ),
                ),
                SwitchListTile(
                  title: const Text('Private account'),
                  subtitle: const Text(
                    'Only approved users can view your data',
                  ),
                  value: _settings.privateAccountEnabled,
                  onChanged: _isSavingSettings
                      ? null
                      : (value) => _updateSettings(
                          _settings.copyWith(privateAccountEnabled: value),
                        ),
                ),
                SwitchListTile(
                  title: const Text('Auto-play on mobile data'),
                  subtitle: const Text(
                    'Allow videos to auto-play on mobile data',
                  ),
                  value: _settings.autoPlayOnMobileData,
                  onChanged: _isSavingSettings
                      ? null
                      : (value) => _updateSettings(
                          _settings.copyWith(autoPlayOnMobileData: value),
                        ),
                ),
                ListTile(
                  leading: const Icon(Icons.image_not_supported_outlined),
                  title: const Text('Clear profile image'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  enabled: _profileImagePath.isNotEmpty && !_isSavingProfile,
                  onTap: _clearProfileImage,
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded),
                  title: const Text('Reset settings'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  enabled: !_isSavingSettings,
                  onTap: _resetSettings,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ProfileSignOutButton(
          isLoading: _isSigningOut,
          onPressed: _confirmAndSignOut,
        ),
      ],
    );
  }
}

class _ProfileEditResult {
  const _ProfileEditResult({
    required this.displayName,
    required this.about,
    required this.imagePath,
  });

  final String displayName;
  final String about;
  final String imagePath;
}
