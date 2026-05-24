import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/app_localizations.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

import 'recipe_detail_screen.dart';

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
  bool _isLoading = true;
  String? _error;
  String? _errorKey;
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _foodsSubscription;
  StreamSubscription<List<String>>? _allergiesSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _recipesSubscription;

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
      final QuerySnapshot<Map<String, dynamic>> recipesSnapshot =
          await _firestoreService.recipes.get();
      final List<Map<String, dynamic>> allRecipes = recipesSnapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
        final Map<String, dynamic> data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      final Set<String?> suggestionIds = suggestions
          .map((Map<String, dynamic> r) => r['id'] as String?)
          .toSet();
      final List<Map<String, dynamic>> otherRecipes = allRecipes
          .where((Map<String, dynamic> r) => !suggestionIds.contains(r['id']))
          .toList();

      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _filteredSuggestions = suggestions;
          _otherRecipes = otherRecipes;
          _filteredOtherRecipes = otherRecipes;
          _expiringIngredients = expiringItems;
          _isLoading = false;
        });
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

  void _filterRecipes(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredSuggestions = _suggestions;
        _filteredOtherRecipes = _otherRecipes;
      });
      return;
    }

    bool matches(Map<String, dynamic> recipe, String q) {
      final String title = (recipe['title'] ?? '').toLowerCase();
      final List<dynamic> ingredients =
          recipe['ingredients'] as List<dynamic>? ?? <dynamic>[];
      final bool matchesTitle = title.contains(q.toLowerCase());
      final bool matchesIngredients = ingredients.any(
        (dynamic ing) => ing.toString().toLowerCase().contains(q.toLowerCase()),
      );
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

  @override
  void dispose() {
    _foodsSubscription?.cancel();
    _allergiesSubscription?.cancel();
    _recipesSubscription?.cancel();
    _searchController.dispose();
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
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return RepaintBoundary(
      child: CustomScrollView(
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Header
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              context.tr('smartCooking'),
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              context.tr('recipeFinder'),
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Refresh Recipes',
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                            });
                            _loadSuggestions();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Search Bar
                  TextField(
                    controller: _searchController,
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

                  if (_expiringIngredients.isNotEmpty) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.psychology,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr('smartIngredientMatch'),
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr('prioritizedRecipes'),
                            style: const TextStyle(fontSize: 15, height: 1.4),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _expiringIngredients
                                .map(
                                  (String name) => _buildPill(
                                    '$name ${context.tr('expiresSoon')}',
                                    true,
                                  ),
                                )
                                .toList(),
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

  Widget _buildPill(String text, bool isWarning) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color color = isWarning ? colorScheme.tertiary : colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: isWarning ? FontWeight.bold : FontWeight.normal,
          ),
        ),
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

    // Determine if recipe uses any expiring ingredients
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
          // Premium Rounded Image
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
                // Priority Badge & Tags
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
                              recipe['category'] ?? 'Main',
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

                // Title
                Text(
                  recipe['title'] ?? context.tr('unknownRecipe'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),

                // Description / Subtitle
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

                // Action Button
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
