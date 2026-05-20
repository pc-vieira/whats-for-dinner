import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/theme_provider.dart';
import '../services/firestore_service.dart';
import '../services/recipe_data.dart';
import 'preferences_screen.dart';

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
        title: const Text('Profile'),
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
                    user?.email ?? 'User Email',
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
                    child: const Text(
                      'Premium Member',
                      style: TextStyle(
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

            // Settings Sections
            _buildSection(context, 'Account Settings', <Widget>[
              _buildListTile(context, Icons.person_outline, 'Edit Profile'),
              _buildListTile(
                context,
                Icons.notifications_none,
                'Notifications',
              ),
              _buildListTile(
                context,
                Icons.data_saver_on,
                'Initialize Samples (Reset DB)',
                onTap: () async {
                  final FirestoreService firestore = FirestoreService();
                  try {
                    await firestore.clearAllRecipes();
                    final List<Map<String, dynamic>> recipes = RecipeData.getRecipes();
                    await firestore.addRecipes(recipes);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Database populated with intelligent data!')),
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
            _buildSection(context, 'Preferences', <Widget>[
              Consumer<ThemeProvider>(
                builder:
                    (
                      BuildContext context,
                      ThemeProvider themeProvider,
                      Widget? child,
                    ) {
                      return SwitchListTile(
                        key: const ValueKey<String>('light_mode_switch'),
                        title: const Text('Light Mode'),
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
                'Dietary Preferences',
                subtitle: 'Manage allergies and food restrictions',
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
              _buildListTile(context, Icons.language, 'Language'),
            ]),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => effectiveAuthService.signOut(),
              child: const Text(
                'Sign Out',
                style: TextStyle(color: Colors.red),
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
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: Theme.of(context).brightness == Brightness.light
                ? <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(children: children),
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
