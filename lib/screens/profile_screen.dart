import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/locale_provider.dart';
import '../services/theme_provider.dart';
import 'language_picker_screen.dart';
import '../services/firestore_service.dart';
import '../services/recipe_data.dart';
import 'preferences_screen.dart';
import 'daily_nutrition_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.authService});
  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    final AuthService effectiveAuthService = authService ?? AuthService();
    final User? user = effectiveAuthService.currentUser;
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
            Center(
              child: Column(
                children: <Widget>[
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(30),
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.primary, width: 2),
                    ),
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.email ?? context.tr('userEmail'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withAlpha(30),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      context.tr('premiumMember'),
                      style: const TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            _buildSection(context, context.tr('accountSettings'), <Widget>[
              _buildListTile(
                context,
                Icons.person_outline,
                context.tr('editProfile'),
              ),
              _buildListTile(
                context,
                Icons.notifications_none,
                context.tr('notifications'),
              ),
              _buildListTile(
                context,
                Icons.bar_chart,
                context.tr('dailyNutrition'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const DailyNutritionScreen(),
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
