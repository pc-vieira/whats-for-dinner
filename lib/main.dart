import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'services/theme_provider.dart';
import 'screens/intelligent_recipe_finder_screen.dart';
import 'screens/expiration_tracker_screen.dart';
import 'screens/profile_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey _authWrapperKey = GlobalKey();
final GlobalKey _mainNavKey = GlobalKey();
List<CameraDescription> cameras = <CameraDescription>[];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ThemeProvider themeProvider = ThemeProvider(prefs);

  try {
    cameras = await availableCameras();
  } on CameraException catch (e) {
    debugPrint('Error initializing cameras: $e');
  }
  runApp(
    ChangeNotifierProvider<ThemeProvider>(
      create: (BuildContext _) => themeProvider,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.authService, this.firestoreService});
  final AuthService? authService;
  final FirestoreService? firestoreService;

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      child: AuthWrapper(
        key: _authWrapperKey,
        authService: authService,
        firestoreService: firestoreService,
      ),
      builder:
          (BuildContext context, ThemeProvider themeProvider, Widget? child) {
            return MaterialApp(
              navigatorKey: navigatorKey,
              title: "What's For Dinner",
              debugShowCheckedModeBanner: false,
              themeMode: themeProvider.themeMode,
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF005bb5), // Darker Blue for contrast
                  onPrimary: Colors.white,
                  surface: Color(0xFFF5F5F7), // Light gray background
                  onSurface: Colors.black87,
                  surfaceContainerHighest: Colors.white,
                  secondary: Color(0xFF28a745), // Accessible green
                  tertiary: Color(0xFFe67e22), // Accessible orange
                ),
                scaffoldBackgroundColor: const Color(0xFFF5F5F7),
                appBarTheme: const AppBarTheme(
                  backgroundColor: Color(0xFFF5F5F7),
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  titleTextStyle: TextStyle(
                    color: Colors.black87,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  iconTheme: IconThemeData(color: Colors.black87),
                ),
                elevatedButtonTheme: ElevatedButtonThemeData(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005bb5),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 24,
                    ),
                  ),
                ),
                cardTheme: CardThemeData(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                  shadowColor: Colors.black12,
                ),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIconColor: Colors.grey.shade600,
                ),
                bottomAppBarTheme: const BottomAppBarThemeData(
                  color: Colors.white,
                  elevation: 8,
                  surfaceTintColor: Colors.transparent,
                ),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                colorScheme: const ColorScheme.dark(
                  primary: Color(0xFF007AFF), // Bright Blue
                  onPrimary: Colors.white,
                  surface: Color(0xFF121212),
                  onSurface: Colors.white,
                  surfaceContainerHighest: Color(0xFF1E1E1E),
                  secondary: Color(0xFF34C759), // Green for available
                  tertiary: Color(0xFFFF9500), // Orange for expiring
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 24,
                    ),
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
                bottomAppBarTheme: const BottomAppBarThemeData(
                  color: Color(0xFF1A1A1A),
                  elevation: 0,
                  surfaceTintColor: Colors.transparent,
                ),
              ),
              home: child,
              builder: (BuildContext context, Widget? child) {
                return AnimatedTheme(
                  data: Theme.of(context),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  child: child!,
                );
              },
            );
          },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key, this.authService, this.firestoreService});
  final AuthService? authService;
  final FirestoreService? firestoreService;

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late final AuthService _authService;
  late final FirestoreService _firestoreService;
  bool _showLogin = false;
  bool _showRegister = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _firestoreService = widget.firestoreService ?? FirestoreService();
  }

  @override
  Widget build(BuildContext context) {
    if (_showRegister) {
      return RegisterScreen(
        authService: _authService,
        onNavigateToLogin: () {
          setState(() {
            _showRegister = false;
          });
        },
      );
    }

    if (_showLogin) {
      return LoginScreen(
        authService: _authService,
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
      builder: (BuildContext context, AsyncSnapshot<User?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return MainNavigationWrapper(
            key: _mainNavKey,
            authService: _authService,
            firestoreService: _firestoreService,
          );
        }

        return LoginScreen(
          authService: _authService,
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

class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({
    super.key,
    required this.authService,
    required this.firestoreService,
  });
  final AuthService authService;
  final FirestoreService firestoreService;

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      IntelligentRecipeFinderScreen(
        authService: widget.authService,
        firestoreService: widget.firestoreService,
      ),
      MyFoodsScreen(
        authService: widget.authService,
        firestoreService: widget.firestoreService,
      ),
      ScanReceiptScreen(
        authService: widget.authService,
        firestoreService: widget.firestoreService,
      ),
      const PlaceholderScreen(
        title: 'Shopping List',
        icon: Icons.shopping_cart,
      ),
      ProfileScreen(authService: widget.authService),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: <Widget>[
          _pages[0],
          _pages[1],
          _currentIndex == 2 ? _pages[2] : const SizedBox.shrink(),
          _pages[3],
          _pages[4],
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        height: 75,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            _buildNavItem(
              0,
              Icons.restaurant_menu_outlined,
              Icons.restaurant_menu,
              'Home',
              key: const ValueKey<String>('nav_home'),
            ),
            _buildNavItem(
              1,
              Icons.inventory_2_outlined,
              Icons.inventory_2,
              'Pantry',
              key: const ValueKey<String>('nav_pantry'),
            ),
            // Centered Scan Button (Replaces FAB)
            Semantics(
              button: true,
              label: 'Scan Food',
              child: InkWell(
                onTap: () {
                  setState(() {
                    _currentIndex = 2;
                  });
                },
                borderRadius: BorderRadius.circular(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Transform.translate(
                      offset: const Offset(0, -12),
                      child: Container(
                        height: 54,
                        width: 54,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withAlpha(80),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner,
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -8),
                      child: Text(
                        'Scan',
                        style: TextStyle(
                          color: _currentIndex == 2
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey,
                          fontSize: 12,
                          fontWeight: _currentIndex == 2
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildNavItem(
              3,
              Icons.shopping_cart_outlined,
              Icons.shopping_cart,
              'Shop',
              key: const ValueKey<String>('nav_shop'),
            ),
            _buildNavItem(
              4,
              Icons.person_outline,
              Icons.person,
              'Profile',
              key: const ValueKey<String>('nav_profile'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label, {
    Key? key,
  }) {
    final bool isSelected = _currentIndex == index;
    final Color color = isSelected
        ? Theme.of(context).colorScheme.primary
        : Colors.grey;

    return InkWell(
      key: key,
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(isSelected ? selectedIcon : icon, color: color, size: 26),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 80, color: Colors.grey.withAlpha(100)),
            const SizedBox(height: 16),
            Text(
              '$title coming soon!',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      ),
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
        actions: <Widget>[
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
              children: <Widget>[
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
                  key: const ValueKey<String>('view_recipes_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const DatabaseScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.storage),
                  label: const Text('View Recipes'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey<String>('my_foods_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const MyFoodsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.fastfood),
                  label: const Text('My Foods'),
                ),
                const SizedBox(height: 10),
                // ── Scan Food (barcode scanner feature) ──────────────
                ElevatedButton.icon(
                  key: const ValueKey<String>('scan_receipt_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const ScanReceiptScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.document_scanner),
                  label: const Text('Scan Food'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey<String>('expiration_tracker_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.tertiary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.tertiary,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const ExpirationTrackerScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.access_time_filled),
                  label: const Text('Expiration Tracker'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey<String>('intelligent_finder_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.secondary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.secondary,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const IntelligentRecipeFinderScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.psychology),
                  label: const Text('Intelligent Recipe Finder'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey<String>('preferences_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            const PreferencesScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Preferences'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  key: const ValueKey<String>('populate_db_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.tertiary.withAlpha(40),
                    foregroundColor: Theme.of(context).colorScheme.tertiary,
                  ),
                  onPressed: () async {
                    final FirestoreService firestore = FirestoreService();
                    final bool hasData = await firestore.hasRecipes();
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
                  key: const ValueKey<String>('open_camera_button'),
                  onPressed: () async {
                    try {
                      final List<CameraDescription> cameras =
                          await availableCameras();
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              CameraScreen(cameras: cameras),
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
