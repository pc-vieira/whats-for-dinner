import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/app_localizations.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/recipe_data.dart';
import 'recipe_detail_screen.dart';
import 'notifications_settings_screen.dart';
import 'expiration_tracker_screen.dart';
import '../utils/expiration_formatter.dart';
import '../utils/localized_content.dart';

class IntelligentRecipeFinderScreen extends StatefulWidget {
  const IntelligentRecipeFinderScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });

  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<IntelligentRecipeFinderScreen> createState() =>
      _IntelligentRecipeFinderScreenState();
}

class _IntelligentRecipeFinderScreenState
    extends State<IntelligentRecipeFinderScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;
  List<Map<String, dynamic>> _suggestions = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _filteredSuggestions = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _otherRecipes = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _filteredOtherRecipes = <Map<String, dynamic>>[];
  List<String> _expiringIngredients = <String>[];
  List<Map<String, dynamic>> _expiringFoods = <Map<String, dynamic>>[];
  bool _isLoading = true;
  String? _error;
  String? _errorKey;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _foodsSubscription;
  StreamSubscription<List<String>>? _allergiesSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _recipesSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _prefsSubscription;

  bool _expirationRemindersEnabled = false;
  int _notifyBeforeDays = 3;
  bool _hasTriggeredNotification = false;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
    _loadSuggestions();

    final String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      _foodsSubscription = _firestoreService.foodsStream(userId).listen((_) {
        _loadSuggestions();
      });
      _allergiesSubscription = _firestoreService
          .getUserAllergiesStream(userId)
          .listen((_) => _loadSuggestions());
      _recipesSubscription = _firestoreService.recipesStream().listen(
        (_) => _loadSuggestions(),
      );
      _prefsSubscription = _firestoreService.userPrefsStream(userId).listen((
        DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
        if (mounted) {
          final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
          final bool newReminders =
              data['expirationReminders'] as bool? ?? false;
          final int newDays = (data['notifyBeforeDays'] as num?)?.toInt() ?? 3;

          // If toggled ON, reset trigger flag to show immediate notification
          if (newReminders && !_expirationRemindersEnabled) {
            _hasTriggeredNotification = false;
          }

          setState(() {
            _expirationRemindersEnabled = newReminders;
            _notifyBeforeDays = newDays;
          });
          _loadSuggestions();
        }
      });
    }
  }

  Future<void> _loadSuggestions() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorKey = 'pleaseSignIn';
        });
      }
      return;
    }

    try {
      final List<Map<String, dynamic>> suggestions = await _firestoreService
          .getSuggestedRecipes(userId);
      final List<String> expiringItems = await _firestoreService
          .getExpiringIngredients(userId);
      final List<Map<String, dynamic>> expiringFoods = await _firestoreService
          .getExpiringFoods(userId, _notifyBeforeDays);

      final List<Map<String, dynamic>> bestMatches = suggestions
          .where(
            (Map<String, dynamic> r) =>
                (r['matchingCount'] as int? ?? 0) > 0 ||
                (r['lowQuantityCount'] as int? ?? 0) > 0,
          )
          .toList();
      final List<Map<String, dynamic>> otherRecipes = suggestions
          .where(
            (Map<String, dynamic> r) =>
                (r['matchingCount'] as int? ?? 0) == 0 &&
                (r['lowQuantityCount'] as int? ?? 0) == 0,
          )
          .toList();

      if (mounted) {
        setState(() {
          _suggestions = bestMatches;
          _filteredSuggestions = bestMatches;
          _otherRecipes = otherRecipes;
          _filteredOtherRecipes = otherRecipes;
          _expiringIngredients = expiringItems;
          _expiringFoods = expiringFoods;
          _isLoading = false;
        });

        _checkAndTriggerPushNotification(userId);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorKey = 'errorLoadingSuggestions';
          _error = 'Error loading suggestions: $e';
        });
      }
    }
  }

  void _checkAndTriggerPushNotification(String userId) {
    if (_expirationRemindersEnabled &&
        _expiringFoods.isNotEmpty &&
        !_hasTriggeredNotification) {
      _hasTriggeredNotification = true;

      final String bodyText = _expiringFoods.length == 1
          ? '${_expiringFoods.first['name']} is expiring soon!'
          : '${_expiringFoods.first['name']} and ${_expiringFoods.length - 1} other items are expiring soon!';

      WidgetsBinding.instance.addPostFrameCallback((_) {
        NotificationService.show(
          context,
          title: 'Expiring Items Alert',
          body: bodyText,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (BuildContext context) => ExpirationTrackerScreen(
                  firestoreService: _firestoreService,
                  authService: _authService,
                ),
              ),
            );
          },
        );
      });
    }
  }

  void _filterRecipes(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredSuggestions = _suggestions;
        _filteredOtherRecipes = _otherRecipes;
      });
      return;
    }

    bool matches(Map<String, dynamic> recipe, String q) {
      final String title = (recipe['title'] ?? '').toString().toLowerCase();
      final String localizedTitle = LocalizedContent.text(
        context,
        recipe,
        'title',
      ).toLowerCase();
      final List<dynamic> ingredients =
          recipe['ingredients'] as List<dynamic>? ?? <dynamic>[];
      final String queryLower = q.toLowerCase();
      final bool matchesTitle =
          title.contains(queryLower) || localizedTitle.contains(queryLower);
      final bool matchesIngredients = ingredients.any((dynamic ing) {
        final String rawIngredient = ing.toString().toLowerCase();
        final String localizedIngredient = ing is Map
            ? LocalizedContent.ingredientName(
                context,
                Map<String, dynamic>.from(ing),
              ).toLowerCase()
            : rawIngredient;
        return rawIngredient.contains(queryLower) ||
            localizedIngredient.contains(queryLower);
      });
      return matchesTitle || matchesIngredients;
    }

    setState(() {
      _filteredSuggestions = _suggestions
          .where((Map<String, dynamic> r) => matches(r, query))
          .toList();
      _filteredOtherRecipes = _otherRecipes
          .where((Map<String, dynamic> r) => matches(r, query))
          .toList();
    });
  }

  String _formatExpirationDays(dynamic expirationDate) {
    return ExpirationFormatter.formatExpirationDays(expirationDate);
  }

  @override
  void dispose() {
    _foodsSubscription?.cancel();
    _allergiesSubscription?.cancel();
    _recipesSubscription?.cancel();
    _prefsSubscription?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String displayError =
        _error ?? (_errorKey != null ? context.tr(_errorKey!) : '');
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : displayError.isNotEmpty
            ? Center(
                child: Text(
                  displayError,
                  style: const TextStyle(color: Colors.red),
                ),
              )
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final String displayName =
        _authService.currentUser?.displayName?.trim().isNotEmpty ?? false
        ? _authService.currentUser!.displayName!.trim()
        : ((_authService.currentUser?.email ?? '').isNotEmpty
              ? _authService.currentUser!.email!.split('@').first
              : context.tr('chef'));

    return RepaintBoundary(
      child: CustomScrollView(
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Header with user name greeting and notification bell
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              context
                                  .tr('helloUser')
                                  .replaceAll('{name}', displayName),
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              context.tr('whatsForDinnerPrompt'),
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Refresh Recipes',
                            onPressed: () async {
                              setState(() {
                                _isLoading = true;
                              });
                              try {
                                await _firestoreService.clearAllRecipes();
                                final List<Map<String, dynamic>> recipes =
                                    RecipeData.getRecipes();
                                await _firestoreService.addRecipes(recipes);
                              } catch (e) {
                                debugPrint('Error re-seeding recipes: $e');
                              }
                              _loadSuggestions();
                            },
                          ),
                          IconButton(
                            key: const ValueKey<String>(
                              'bell_notification_icon',
                            ),
                            icon: Stack(
                              children: <Widget>[
                                const Icon(Icons.notifications_none, size: 28),
                                if (_expiringFoods.isNotEmpty &&
                                    _expirationRemindersEnabled)
                                  Positioned(
                                    right: 2,
                                    top: 2,
                                    child: Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (BuildContext context) =>
                                      NotificationsSettingsScreen(
                                        authService: _authService,
                                      ),
                                ),
                              ).then((_) => _loadSuggestions());
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Search Bar
                  TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: _filterRecipes,
                    decoration: InputDecoration(
                      hintText: context.tr('searchByIngredient'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _filterRecipes('');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // "ITEMS EXPIRING SOON" Banner
                  if (_expiringFoods.isNotEmpty) ...<Widget>[
                    Container(
                      key: const ValueKey<String>('expiring_soon_banner'),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade800,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.orange.shade800.withAlpha(80),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr('itemsExpiringSoonTitle'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context
                                .tr('expiringSummaryBanner')
                                .replaceAll(
                                  '{count}',
                                  _expiringFoods.length.toString(),
                                )
                                .replaceAll(
                                  '{days}',
                                  _notifyBeforeDays.toString(),
                                ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Bullet point list of expiring items
                          ..._expiringFoods.map((Map<String, dynamic> food) {
                            final String formattedDays = _formatExpirationDays(
                              food['expirationDate'],
                            );
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Icon(
                                      Icons.fiber_manual_record,
                                      color: Colors.white,
                                      size: 6,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        text:
                                            '${LocalizedContent.rawName(context, (food['name'] ?? '').toString())} ',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                        children: <TextSpan>[
                                          TextSpan(
                                            text: '($formattedDays)',
                                            style: TextStyle(
                                              color: Colors.orange.shade200,
                                              fontWeight: FontWeight.normal,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 20),
                          // Banner buttons row
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: ElevatedButton(
                                  key: const ValueKey<String>(
                                    'banner_view_all_button',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.orange.shade800,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (BuildContext context) =>
                                            ExpirationTrackerScreen(
                                              firestoreService:
                                                  _firestoreService,
                                              authService: _authService,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    context.tr('viewAll'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  key: const ValueKey<String>(
                                    'banner_find_recipes_button',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: () {
                                    _searchFocusNode.requestFocus();
                                  },
                                  child: Text(
                                    context.tr('findRecipes'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Best Matches Section
                  Text(
                    context.tr('bestMatches'),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (_filteredSuggestions.isEmpty && _filteredOtherRecipes.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  context.tr('noRecipesFound'),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                ),
              ),
            )
          else ...<Widget>[
            if (_filteredSuggestions.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((
                    BuildContext context,
                    int index,
                  ) {
                    final Map<String, dynamic> recipe =
                        _filteredSuggestions[index];
                    return RecipeCard(
                      recipe: recipe,
                      expiringIngredients: _expiringIngredients,
                      firestoreService: _firestoreService,
                      authService: _authService,
                    );
                  }, childCount: _filteredSuggestions.length),
                ),
              ),
            if (_filteredOtherRecipes.isNotEmpty) ...<Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                  child: Text(
                    context.tr('otherRecipes'),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((
                    BuildContext context,
                    int index,
                  ) {
                    final Map<String, dynamic> recipe =
                        _filteredOtherRecipes[index];
                    return RecipeCard(
                      recipe: recipe,
                      expiringIngredients: _expiringIngredients,
                      firestoreService: _firestoreService,
                      authService: _authService,
                    );
                  }, childCount: _filteredOtherRecipes.length),
                ),
              ),
            ],
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.expiringIngredients,
    required this.firestoreService,
    required this.authService,
  });
  final Map<String, dynamic> recipe;
  final List<String> expiringIngredients;
  final FirestoreService firestoreService;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<dynamic> ingredients =
        recipe['ingredients'] as List<dynamic>? ?? <dynamic>[];

    final bool hasExpiring = ingredients.any(
      (dynamic ing) => expiringIngredients.any(
        (String exp) =>
            ing.toString().toLowerCase().contains(exp.toLowerCase()) ||
            exp.toLowerCase().contains(ing.toString().toLowerCase()),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(150),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasExpiring
              ? colorScheme.tertiary.withAlpha(50)
              : colorScheme.onSurface.withAlpha(10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(12),
            child: RepaintBoundary(
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withAlpha(40),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    (recipe['imageUrl'] != null &&
                            recipe['imageUrl'].toString().isNotEmpty)
                        ? recipe['imageUrl']
                        : 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
                    fit: BoxFit.cover,
                    loadingBuilder:
                        (
                          BuildContext context,
                          Widget child,
                          ImageChunkEvent? loadingProgress,
                        ) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: colorScheme.surfaceContainerHighest,
                            child: const Center(
                              child: Icon(
                                Icons.image_outlined,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                    errorBuilder:
                        (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) => Container(
                          color: colorScheme.surfaceContainerHighest,
                          child: const Icon(
                            Icons.restaurant,
                            color: Colors.grey,
                            size: 48,
                          ),
                        ),
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    if (hasExpiring)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: colorScheme.tertiary,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: colorScheme.tertiary.withAlpha(100),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            context.tr('useFirst'),
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    Flexible(
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.access_time,
                            color: Colors.grey.shade500,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${recipe['prepTime'] ?? 20} min',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.local_fire_department,
                            color: Colors.grey.shade500,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              LocalizedContent.rawName(
                                context,
                                (recipe['category'] ?? 'Main').toString(),
                              ),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.star, color: Colors.amber, size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              (recipe['averageRating'] ?? 0.0)
                                  .toDouble()
                                  .toStringAsFixed(1),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Text(
                  LocalizedContent.text(
                    context,
                    recipe,
                    'title',
                    fallback: context.tr('unknownRecipe'),
                  ),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  hasExpiring
                      ? context.tr('perfectForExpiring')
                      : context.tr('recommendedBased'),
                  style: TextStyle(
                    color: hasExpiring
                        ? colorScheme.tertiary.withAlpha(200)
                        : Colors.grey.shade400,
                    fontSize: 14,
                    fontStyle: hasExpiring
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),
                const SizedBox(height: 24),

                InkWell(
                  onTap: () {
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) => RecipeDetailScreen(
                          recipe: recipe,
                          firestoreService: firestoreService,
                          authService: authService,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: colorScheme.primary.withAlpha(100),
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            context.tr('viewDetails'),
                            key: const ValueKey<String>('view_details'),
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
