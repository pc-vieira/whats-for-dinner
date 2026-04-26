import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:camera/camera.dart';
import 'firebase_options.dart';
import 'camera_screen.dart';
import 'database_screen.dart';
import 'screens/my_foods_screen.dart';
import 'screens/scan_receipt_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/preferences_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/recipe_data.dart';
import 'screens/intelligent_recipe_finder_screen.dart';
import 'screens/expiration_tracker_screen.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    cameras = await availableCameras();
  } on CameraException catch (e) {
    debugPrint('Error initializing cameras: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "What's For Dinner",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF007AFF), // Bright Blue
          onPrimary: Colors.white,
          surface: const Color(0xFF121212),
          onSurface: Colors.white,
          surfaceContainerHighest: const Color(0xFF1E1E1E),
          secondary: const Color(0xFF34C759), // Green for available
          tertiary: const Color(0xFFFF9500), // Orange for expiring
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF007AFF),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF262626),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          hintStyle: TextStyle(color: Colors.grey.shade600),
          prefixIconColor: Colors.grey.shade500,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _authService = AuthService();
  bool _showLogin = false;
  bool _showRegister = false;

  @override
  Widget build(BuildContext context) {
    if (_showRegister) {
      return RegisterScreen(
        onNavigateToLogin: () {
          setState(() {
            _showRegister = false;
          });
        },
      );
    }

    if (_showLogin) {
      return LoginScreen(
        onNavigateToRegister: () {
          setState(() {
            _showLogin = false;
            _showRegister = true;
          });
        },
      );
    }

    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const HomeScreen();
        }

        return LoginScreen(
          onNavigateToRegister: () {
            setState(() {
              _showRegister = true;
            });
          },
        );
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("What's For Dinner"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 20.0,
              horizontal: 16.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.restaurant_menu,
                  size: 80,
                  color: Color(0xFF007AFF), // Changed from green to blue
                ),
                const SizedBox(height: 20),
                const Text(
                  'Manage your food and recipes',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  key: const ValueKey('view_recipes_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const DatabaseScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.storage),
                  label: const Text('View Recipes'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('my_foods_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const MyFoodsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.fastfood),
                  label: const Text('My Foods'),
                ),
                const SizedBox(height: 10),
                // ── Scan Food (barcode scanner feature) ──────────────
                ElevatedButton.icon(
                  key: const ValueKey('scan_receipt_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const ScanReceiptScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.document_scanner),
                  label: const Text('Scan Food'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('expiration_tracker_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.tertiary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.tertiary,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const ExpirationTrackerScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.access_time_filled),
                  label: const Text('Expiration Tracker'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('intelligent_finder_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.secondary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.secondary,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            const IntelligentRecipeFinderScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.psychology),
                  label: const Text('Intelligent Recipe Finder'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('preferences_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const PreferencesScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Preferences'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('populate_db_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.tertiary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.tertiary,
                  ),
                  onPressed: () async {
                    final firestore = FirestoreService();
                    final hasData = await firestore.hasRecipes();
                    if (hasData) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Database already has recipes!'),
                        ),
                      );
                      return;
                    }

                    try {
                      final recipes = RecipeData.getRecipes();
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
                        SnackBar(
                          content: Text('Error populating database: $e'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.data_saver_on),
                  label: const Text('Initialize Samples'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey('open_camera_button'),
                  onPressed: () async {
                    try {
                      final cameras = await availableCameras();
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => CameraScreen(cameras: cameras),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Open Camera'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
