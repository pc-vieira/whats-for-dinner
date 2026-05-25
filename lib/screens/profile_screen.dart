import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/locale_provider.dart';
import '../services/theme_provider.dart';
import 'language_picker_screen.dart';
import '../services/firestore_service.dart';
import '../services/recipe_data.dart';
import 'preferences_screen.dart';
import 'edit_profile_screen.dart';
import 'notifications_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.authService, this.firestoreService});
  final AuthService? authService;
  final FirestoreService? firestoreService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<String?> _loadAvatarPhoto(User user) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? photoURL = prefs.getString('profile_pic_${user.uid}');
    if (photoURL == null) {
      try {
        final Map<String, dynamic>? profile = await widget.firestoreService
            ?.getUserProfile(user.uid);
        if (profile != null && profile['photoURL'] != null) {
          photoURL = profile['photoURL'] as String;
          await prefs.setString('profile_pic_${user.uid}', photoURL);
        }
      } catch (e) {
        debugPrint('Failed to load profile picture from database: $e');
      }
    }
    return photoURL ?? user.photoURL;
  }

  Widget _buildAvatar(User? user, ColorScheme colorScheme) {
    if (user == null) {
      return Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: colorScheme.primary.withAlpha(30),
          shape: BoxShape.circle,
          border: Border.all(color: colorScheme.primary, width: 2),
        ),
        child: ClipOval(
          child: Icon(Icons.person, size: 60, color: colorScheme.primary),
        ),
      );
    }

    return FutureBuilder<String?>(
      future: _loadAvatarPhoto(user),
      builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
        Widget avatarContent;
        final String? photoURL = snapshot.data;

        if (photoURL != null && photoURL.isNotEmpty) {
          if (photoURL.startsWith('data:image')) {
            final String base64String = photoURL.split(',').last;
            avatarContent = Image.memory(
              base64Decode(base64String),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            );
          } else if (photoURL.startsWith('http') ||
              photoURL.startsWith('blob:')) {
            avatarContent = Image.network(
              photoURL,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            );
          } else if (kIsWeb) {
            avatarContent = Icon(
              Icons.person,
              size: 60,
              color: colorScheme.primary,
            );
          } else {
            avatarContent = Image.file(
              File(photoURL),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            );
          }
        } else {
          avatarContent = Icon(
            Icons.person,
            size: 60,
            color: colorScheme.primary,
          );
        }

        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: colorScheme.primary.withAlpha(30),
            shape: BoxShape.circle,
            border: Border.all(color: colorScheme.primary, width: 2),
          ),
          child: ClipOval(child: avatarContent),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthService effectiveAuthService =
        widget.authService ?? AuthService();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('profile')),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => effectiveAuthService.signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 32),
            // User Avatar & Name
            StreamBuilder<User?>(
              stream: effectiveAuthService.authStateChanges,
              builder: (BuildContext context, AsyncSnapshot<User?> snapshot) {
                // Also get current user as fallback since authStateChanges might not fire immediately
                final User? user =
                    snapshot.data ?? effectiveAuthService.currentUser;
                final String displayName =
                    user?.displayName != null && user!.displayName!.isNotEmpty
                    ? user.displayName!
                    : (user?.email ?? 'User Email');

                return Center(
                  child: Column(
                    children: <Widget>[
                      _buildAvatar(user, colorScheme),
                      const SizedBox(height: 16),
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 48),

            // Settings Sections
            _buildSection(context, context.tr('accountSettings'), <Widget>[
              _buildListTile(
                context,
                Icons.person_outline,
                context.tr('editProfile'),
                onTap: () async {
                  final dynamic updated = await Navigator.push(
                    context,
                    MaterialPageRoute<dynamic>(
                      builder: (BuildContext context) => EditProfileScreen(
                        authService: effectiveAuthService,
                        firestoreService:
                            widget.firestoreService ?? FirestoreService(),
                      ),
                    ),
                  );
                  if (updated == true && mounted) {
                    setState(() {});
                  }
                },
              ),
              _buildListTile(
                context,
                Icons.notifications_none,
                context.tr('notifications'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          NotificationsSettingsScreen(
                            authService: effectiveAuthService,
                          ),
                    ),
                  );
                },
              ),
              _buildListTile(
                context,
                Icons.data_saver_on,
                'Initialize Samples (Reset DB)',
                onTap: () async {
                  final FirestoreService firestore = FirestoreService();
                  try {
                    await firestore.clearAllRecipes();
                    final List<Map<String, dynamic>> recipes =
                        RecipeData.getRecipes();
                    await firestore.addRecipes(recipes);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Database populated with intelligent data!',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error populating database: $e')),
                    );
                  }
                },
              ),
            ]),
            const SizedBox(height: 24),
            _buildSection(context, context.tr('preferences'), <Widget>[
              Consumer<ThemeProvider>(
                builder:
                    (
                      BuildContext context,
                      ThemeProvider themeProvider,
                      Widget? child,
                    ) {
                      return SwitchListTile(
                        key: const ValueKey<String>('light_mode_switch'),
                        title: Text(context.tr('lightMode')),
                        secondary: Icon(
                          themeProvider.isDarkMode
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          color: Colors.grey,
                        ),
                        value: !themeProvider.isDarkMode,
                        onChanged: (bool value) {
                          themeProvider.toggleTheme(!value);
                        },
                      );
                    },
              ),
              _buildListTile(
                context,
                Icons.favorite_border,
                context.tr('dietaryPreferences'),
                subtitle: context.tr('dietarySubtitle'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const PreferencesScreen(),
                    ),
                  );
                },
              ),
              _buildListTile(
                context,
                Icons.language,
                context.tr('language'),
                subtitle: context
                    .watch<LocaleProvider>()
                    .locale
                    .languageCode
                    .toUpperCase(),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const LanguagePickerScreen(),
                    ),
                  );
                },
              ),
            ]),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => effectiveAuthService.signOut(),
              child: Text(
                context.tr('signOut'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Material(
            type: MaterialType.card,
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            elevation: Theme.of(context).brightness == Brightness.light ? 2 : 0,
            shadowColor: Colors.black.withAlpha(15),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _buildListTile(
    BuildContext context,
    IconData icon,
    String title, {
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey),
      title: Text(title),
      subtitle: subtitle != null
          ? Text(subtitle, style: const TextStyle(fontSize: 12))
          : null,
      trailing: const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
      onTap: onTap ?? () {},
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}
