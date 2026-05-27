import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/ingredient_scaler.dart';
import '../logic/recipe_engine.dart';
import '../services/app_localizations.dart';
import '../utils/localized_content.dart';
import 'cooking_started_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    this.numGuests = 1,
    this.firestoreService,
    this.authService,
  });
  final Map<String, dynamic> recipe;
  final int numGuests;
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _numGuests;
  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  final TextEditingController _commentController = TextEditingController();
  final GlobalKey _starRowKey = GlobalKey();
  double _selectedRating = 0.0;
  bool _isSubmitting = false;
  bool _hasInitializedReviewForm = false;
  Map<String, dynamic>? _analyzedRecipe;
  bool _isAnalyzing = false;
  bool _isCooking = false;
  final Set<String> _shoppingListIngredientNames = <String>{};

  Future<Set<String>> _fetchShoppingListIngredientNames() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return <String>{};

    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _firestoreService
          .shoppingListStream(userId)
          .first;

      final Set<String> shoppingListNames = <String>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, dynamic> data = doc.data();
        final String name = (data['name'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        if (name.isNotEmpty) {
          shoppingListNames.add(name);
        }
      }
      return shoppingListNames;
    } catch (e) {
      debugPrint('Error loading shopping list: $e');
      return <String>{};
    }
  }

  Future<void> _loadShoppingList() async {
    final Set<String> names = await _fetchShoppingListIngredientNames();
    if (mounted) {
      setState(() {
        _shoppingListIngredientNames.clear();
        _shoppingListIngredientNames.addAll(names);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _numGuests = widget.numGuests;
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();

    _loadShoppingList();

    if (widget.recipe.containsKey('matchingIngredients')) {
      _analyzedRecipe = widget.recipe;
    } else {
      _performAnalysis();
    }
  }

  Future<void> _performAnalysis() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      final Set<String> shoppingListNames =
          await _fetchShoppingListIngredientNames();

      final List<Map<String, dynamic>> pantryItems = await _firestoreService
          .foodsStream(userId)
          .first
          .then(
            (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs.map((
              QueryDocumentSnapshot<Map<String, dynamic>> doc,
            ) {
              final Map<String, dynamic> data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList(),
          );

      final List<String> userAllergies = await _firestoreService
          .getUserAllergiesStream(userId)
          .first;

      final Map<String, double> pantryQuantities = <String, double>{};
      final Set<String> expiringPantryNames = <String>{};
      final DateTime now = DateTime.now();

      for (final Map<String, dynamic> data in pantryItems) {
        final Map<String, String> parsed = RecipeEngine.parseIngredient(data);
        final String name = (parsed['name'] ?? '').toLowerCase().trim();
        if (name.isNotEmpty) {
          final dynamic expRaw = data['expirationDate'];
          DateTime? expirationDate;
          if (expRaw is Timestamp) {
            expirationDate = expRaw.toDate();
          } else if (expRaw is DateTime) {
            expirationDate = expRaw;
          } else if (expRaw is String) {
            expirationDate = DateTime.tryParse(expRaw);
          }

          if (expirationDate != null) {
            final DateTime expDateOnly = DateTime(
              expirationDate.year,
              expirationDate.month,
              expirationDate.day,
            );
            final DateTime todayDateOnly = DateTime(
              now.year,
              now.month,
              now.day,
            );
            if (expDateOnly.isBefore(todayDateOnly)) {
              continue; // Skip expired pantry item
            }
            final int days = expDateOnly.difference(todayDateOnly).inDays;
            if (days >= 0 && days <= 3) {
              expiringPantryNames.add(name);
            }
          }

          final double qty = double.tryParse(parsed['quantity'] ?? '0') ?? 1.0;
          final String unit = parsed['unit'] ?? '';
          final double qtyBase = RecipeEngine.convertToBaseUnit(qty, unit);
          pantryQuantities[name] = (pantryQuantities[name] ?? 0) + qtyBase;
        }
      }

      final Map<String, dynamic> analyzed = RecipeEngine.analyzeRecipe(
        recipe: widget.recipe,
        pantryQuantities: pantryQuantities,
        expiringPantryNames: expiringPantryNames,
        userAllergies: userAllergies,
      );

      if (mounted) {
        setState(() {
          _analyzedRecipe = analyzed;
          _shoppingListIngredientNames.clear();
          _shoppingListIngredientNames.addAll(shoppingListNames);
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      debugPrint('Analysis error: $e');
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('pleaseSelectRating'))));
      return;
    }

    final String comment = _commentController.text.trim();

    final dynamic recipeId = widget.recipe['id'];
    if (recipeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot review a recipe without an ID.')),
      );
      // Note: not translated — unreachable in normal flow, ID always present
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final User? user = _authService.currentUser;
    final String? userId = user?.uid;
    final String? displayName =
        (user?.displayName != null && user!.displayName!.isNotEmpty)
        ? user.displayName
        : (user?.email != null && user!.email!.isNotEmpty)
        ? user.email!.split('@')[0]
        : 'Anonymous Cook';

    final Map<String, Object?> reviewData = <String, Object?>{
      'userId': userId,
      'rating': _selectedRating,
      'comment': comment,
      'authorName': displayName,
      'authorPhotoUrl': user?.photoURL,
      'createdAt': Timestamp.now(),
    };

    try {
      await _firestoreService.addReview(recipeId, reviewData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('reviewSavedSuccessfully'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('failedToSubmitReview')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  double _calculateQuantityToBuy(Map<String, dynamic> ing) {
    final String originalQuantity = (ing['quantity'] ?? '').toString();
    final String scaledQuantityStr = IngredientScaler.scaleQuantity(
      originalQuantity,
      _numGuests,
    );
    final double needed = double.tryParse(scaledQuantityStr) ?? 0.0;

    final dynamic availableQuantityStr =
        ing['availableQty'] ?? ing['availableQuantity'];
    final double available =
        double.tryParse(availableQuantityStr?.toString() ?? '0') ?? 0.0;

    final double toBuy = needed - available;
    if (toBuy <= 0) {
      final double parsedScaled = double.tryParse(scaledQuantityStr) ?? 0.0;
      return parsedScaled > 0
          ? parsedScaled
          : (double.tryParse(originalQuantity) ?? 1.0);
    }
    return toBuy;
  }

  dynamic _getFormattedQuantityToBuy(Map<String, dynamic> ing) {
    final double qty = _calculateQuantityToBuy(ing);
    if (qty == qty.toInt()) {
      return qty.toInt();
    }
    return double.parse(qty.toStringAsFixed(2));
  }

  Future<void> _addIngredientToShoppingList(Map<String, dynamic> ing) async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    final String name = ing['name'] ?? 'Unknown';
    final dynamic qty = _getFormattedQuantityToBuy(ing);
    final String unit = ing['unit'] ?? '';

    try {
      await _firestoreService.addToShoppingList(userId, <String, dynamic>{
        'name': name,
        'quantity': qty,
        'unit': unit,
        'category': 'Other',
        'status': 'From Recipe',
        'addedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        setState(() {
          _shoppingListIngredientNames.add(name.toLowerCase().trim());
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Added $name to shopping list')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to add item: $e')));
      }
    }
  }

  Future<void> _addAllMissingToShoppingList(
    List<Map<String, dynamic>> missing,
  ) async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    final List<Map<String, dynamic>> toAdd = missing.map((
      Map<String, dynamic> ing,
    ) {
      final dynamic qty = _getFormattedQuantityToBuy(ing);
      return <String, dynamic>{
        'name': ing['name'],
        'quantity': qty,
        'unit': ing['unit'] ?? '',
        'category': 'Other',
        'status': 'Missing Ingredient',
      };
    }).toList();

    try {
      await _firestoreService.addMultipleToShoppingList(userId, toAdd);
      if (mounted) {
        setState(() {
          for (final Map<String, dynamic> item in toAdd) {
            final String name = (item['name'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
            if (name.isNotEmpty) {
              _shoppingListIngredientNames.add(name);
            }
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${toAdd.length} items to shopping list'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to add items: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> recipe = widget.recipe;
    final String title = LocalizedContent.text(
      context,
      recipe,
      'title',
      fallback: context.tr('recipeDetail'),
    );
    final Map<String, dynamic> recipeData = _analyzedRecipe ?? widget.recipe;
    final List<Map<String, dynamic>> allIngredients;
    final List<Map<String, dynamic>> missingAndLowToAddToShoppingList =
        <Map<String, dynamic>>[];

    final Map<String, String> rawQuantityByName = <String, String>{};
    final dynamic rawIngs = recipeData['ingredients'];
    if (rawIngs is List) {
      for (final dynamic item in rawIngs) {
        final Map<String, String> parsed = RecipeEngine.parseIngredient(item);
        final String rawName = (parsed['name'] ?? '').toLowerCase().trim();
        if (rawName.isNotEmpty && (parsed['quantity'] ?? '').isNotEmpty) {
          rawQuantityByName[rawName] = parsed['quantity'] ?? '';
        }
      }
    }

    if (recipeData.containsKey('matchingIngredients')) {
      final List<Map<String, dynamic>> matchingIngredients =
          List<Map<String, dynamic>>.from(recipeData['matchingIngredients']);
      final List<Map<String, dynamic>> lowQuantityIngredients =
          List<Map<String, dynamic>>.from(recipeData['lowQuantityIngredients']);
      final List<Map<String, dynamic>> missingIngredients =
          List<Map<String, dynamic>>.from(recipeData['missingIngredients']);

      for (final List<Map<String, dynamic>> list
          in <List<Map<String, dynamic>>>[
            matchingIngredients,
            lowQuantityIngredients,
            missingIngredients,
          ]) {
        for (final Map<String, dynamic> ing in list) {
          if ((ing['quantity'] ?? '').toString().isEmpty) {
            final String key = (ing['name'] ?? '')
                .toString()
                .toLowerCase()
                .trim();
            final String? qty = rawQuantityByName[key];
            if (qty != null) {
              ing['quantity'] = qty;
            }
          }
        }
      }

      allIngredients = <Map<String, dynamic>>[
        ...matchingIngredients,
        ...lowQuantityIngredients,
        ...missingIngredients,
      ];

      for (final Map<String, dynamic> item in lowQuantityIngredients) {
        final String name = (item['name'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        if (!_shoppingListIngredientNames.contains(name)) {
          missingAndLowToAddToShoppingList.add(item);
        }
      }
      for (final Map<String, dynamic> item in missingIngredients) {
        final String name = (item['name'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        if (!_shoppingListIngredientNames.contains(name)) {
          missingAndLowToAddToShoppingList.add(item);
        }
      }
    } else {
      final dynamic rawIngredients = recipeData['ingredients'];
      allIngredients = <Map<String, dynamic>>[];
      if (rawIngredients is List) {
        for (final dynamic item in rawIngredients) {
          allIngredients.add(
            Map<String, dynamic>.from(RecipeEngine.parseIngredient(item)),
          );
        }
      }
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  RepaintBoundary(
                    child: Image.network(
                      (recipe['imageUrl'] != null &&
                              recipe['imageUrl'].toString().isNotEmpty)
                          ? recipe['imageUrl']
                          : 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
                      fit: BoxFit.cover,
                      errorBuilder:
                          (
                            BuildContext context,
                            Object error,
                            StackTrace? stackTrace,
                          ) => _buildImagePlaceholder(),
                      loadingBuilder:
                          (
                            BuildContext context,
                            Widget child,
                            ImageChunkEvent? loadingProgress,
                          ) {
                            if (loadingProgress == null) return child;
                            return Container(
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                              child: Center(
                                child: Icon(
                                  Icons.image_outlined,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface.withAlpha(50),
                                  size: 48,
                                ),
                              ),
                            );
                          },
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.transparent,
                          Colors.black26,
                          Colors.black54,
                        ],
                        stops: <double>[0.6, 0.8, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.surface,
            iconTheme: IconThemeData(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                // Title Section
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),

                // Time & Difficulty
                Row(
                  children: <Widget>[
                    const Icon(Icons.access_time, color: Colors.grey, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.recipe['prepTime'] ?? 30} min',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.grey,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.tr('easy'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      _isAnalyzing
                          ? context.tr('analyzingPantry')
                          : context.tr('inventoryComparisonDone'),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                    if (_isAnalyzing)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                // Guest Selector
                RepaintBoundary(child: _buildGuestSelector()),
                const SizedBox(height: 32),

                // Ingredient Breakdown Text
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.tr('ingredientBreakdown'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (!_isAnalyzing &&
                        _analyzedRecipe != null &&
                        missingAndLowToAddToShoppingList.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => _addAllMissingToShoppingList(
                          missingAndLowToAddToShoppingList,
                        ),
                        icon: const Icon(Icons.add_shopping_cart, size: 18),
                        label: Text(context.tr('addAllMissing')),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((
                BuildContext context,
                int index,
              ) {
                final Map<String, dynamic> ing = allIngredients[index];
                final dynamic name = ing['name'] ?? '';
                final String displayName = LocalizedContent.ingredientName(
                  context,
                  ing,
                );
                final String ingredientQuantity = (ing['quantity'] ?? '')
                    .toString();
                final dynamic unit = ing['unit'] ?? '';
                final dynamic availableQuantityStr =
                    ing['availableQty'] ?? ing['availableQuantity'];

                final String scaledQuantityStr = IngredientScaler.scaleQuantity(
                  ingredientQuantity,
                  _numGuests,
                );

                final double needed = double.tryParse(scaledQuantityStr) ?? 0.0;
                final double available =
                    double.tryParse(availableQuantityStr?.toString() ?? '0') ??
                    0.0;

                bool isMissing = false;
                String status = 'In Pantry';

                if (_isAnalyzing) {
                  status = 'Analyzing...';
                } else {
                  if (availableQuantityStr == null ||
                      availableQuantityStr.toString() == '0') {
                    isMissing = true;
                    status = 'Missing';
                  } else if (needed > 0 && needed > available) {
                    status = 'Low Quantity';
                  }
                }

                return _buildIngredientTile(
                  context: context,
                  ing: ing,
                  name: name.toString(),
                  displayName: displayName,
                  quantity: scaledQuantityStr,
                  unit: unit.toString(),
                  status: status,
                  isMissing: isMissing,
                  availableQuantity: availableQuantityStr?.toString(),
                );
              }, childCount: allIngredients.length),
            ),
          ),
          // Start Cooking Button
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverToBoxAdapter(
              child: _buildStartCookingButton(allIngredients),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: _buildCommunityReviewsSection()),
          ),
        ],
      ),
    );
  }

  Widget _buildStartCookingButton(List<Map<String, dynamic>> allIngredients) {
    final bool canCook =
        !_isAnalyzing &&
        _analyzedRecipe != null &&
        (((_analyzedRecipe!['matchingIngredients'] as List<dynamic>?)
                    ?.isNotEmpty ??
                false) ||
            ((_analyzedRecipe!['lowQuantityIngredients'] as List<dynamic>?)
                    ?.isNotEmpty ??
                false));

    return Column(
      children: <Widget>[
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: canCook && !_isCooking
                ? () => _startCooking(allIngredients)
                : null,
            icon: _isCooking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.restaurant_menu, size: 22),
            label: Text(
              context.tr('startCooking'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.black,
              disabledBackgroundColor: Colors.grey.shade700,
              disabledForegroundColor: Colors.grey.shade500,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('pantryDeduction'),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _startCooking(List<Map<String, dynamic>> allIngredients) async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    setState(() {
      _isCooking = true;
    });

    try {
      // Build deductions from matching + low quantity ingredients (scaled)
      final List<Map<String, dynamic>> matching =
          List<Map<String, dynamic>>.from(
            _analyzedRecipe?['matchingIngredients'] ?? <dynamic>[],
          );
      final List<Map<String, dynamic>> low = List<Map<String, dynamic>>.from(
        _analyzedRecipe?['lowQuantityIngredients'] ?? <dynamic>[],
      );
      final List<Map<String, dynamic>> missing =
          List<Map<String, dynamic>>.from(
            _analyzedRecipe?['missingIngredients'] ?? <dynamic>[],
          );

      if (missing.isNotEmpty) {
        if (mounted) {
          setState(() {
            _isCooking = false;
          });
          showDialog<void>(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(context.tr('error')),
                content: Text(context.tr('cannotStartMissing')),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.tr('cancel')),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _addAllMissingToShoppingList(missing);
                    },
                    child: Text(context.tr('addMissingItems')),
                  ),
                ],
              );
            },
          );
        }
        return;
      }

      if (low.isNotEmpty) {
        if (mounted) {
          final bool? proceed = await showDialog<bool>(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(context.tr('warning')),
                content: Text(context.tr('lowQuantityWarning')),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(context.tr('cancel')),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(context.tr('proceed')),
                  ),
                ],
              );
            },
          );
          if (proceed != true) {
            return;
          }
        }
      }

      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[];
      for (final Map<String, dynamic> ing in <Map<String, dynamic>>[
        ...matching,
        ...low,
      ]) {
        final String name = (ing['name'] ?? '').toString();
        final String originalQty = (ing['quantity'] ?? '0').toString();
        final String unit = (ing['unit'] ?? '').toString();
        final String scaledQty = IngredientScaler.scaleQuantity(
          originalQty,
          _numGuests,
        );
        double qty = double.tryParse(scaledQty) ?? 0.0;
        if (qty <= 0.0) qty = 1.0; // Default to 1 if quantity is unknown

        if (name.isNotEmpty) {
          deductions.add(<String, dynamic>{
            'name': name,
            'quantity': qty,
            'unit': unit,
          });
        }
      }

      final List<Map<String, dynamic>> results = await _firestoreService
          .startCooking(userId, deductions);

      // Extract instructions from recipe
      final List<String> instructions = <String>[];
      final dynamic rawInstructions =
          widget.recipe['instructions'] ?? widget.recipe['description'];
      if (rawInstructions is List) {
        for (final dynamic step in rawInstructions) {
          instructions.add(step.toString());
        }
      } else if (rawInstructions is String && rawInstructions.isNotEmpty) {
        // Split by periods to create separate steps, or newlines if present
        if (rawInstructions.contains('. ')) {
          final Iterable<String> sentences = rawInstructions
              .split('. ')
              .map((String s) => s.trim())
              .where((String s) => s.isNotEmpty);
          for (final String sentence in sentences) {
            // Re-add the period that was removed during split, unless it's the last one and already has it
            instructions.add(sentence.endsWith('.') ? sentence : '$sentence.');
          }
        } else if (rawInstructions.contains('\n')) {
          instructions.addAll(
            rawInstructions
                .split('\n')
                .where((String s) => s.trim().isNotEmpty),
          );
        } else {
          instructions.add(rawInstructions);
        }
      }

      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => CookingStartedScreen(
              recipeName: LocalizedContent.text(
                context,
                widget.recipe,
                'title',
              ),
              deductionResults: results,
              missingIngredients: missing,
              instructions: instructions,
            ),
          ),
        );

        // Re-analyze pantry after returning since quantities changed
        _performAnalysis();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCooking = false;
        });
      }
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant,
        size: 80,
        color: Colors.grey.withAlpha(100),
      ),
    );
  }

  Widget _buildGuestSelector() {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(100),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.people_outline, color: colorScheme.primary),
              const SizedBox(width: 12),
              Text(
                context.tr('guests'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              _buildRoundButton(
                icon: Icons.remove,
                onPressed: _numGuests > 1
                    ? () => setState(() => _numGuests--)
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '$_numGuests',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildRoundButton(
                icon: Icons.add,
                onPressed: () => setState(() => _numGuests++),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton({required IconData icon, VoidCallback? onPressed}) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: onPressed != null
                  ? colorScheme.primary.withAlpha(100)
                  : Colors.grey.withAlpha(50),
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: onPressed != null ? colorScheme.primary : Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _buildIngredientTile({
    required BuildContext context,
    required Map<String, dynamic> ing,
    required String name,
    required String displayName,
    required String quantity,
    required String unit,
    required String status,
    required bool isMissing,
    String? availableQuantity,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color color;
    final IconData icon;
    final Color backgroundColor;

    final String nameLower = name.toLowerCase().trim();
    final bool isInShoppingList = _shoppingListIngredientNames.contains(
      nameLower,
    );

    if (isMissing) {
      if (isInShoppingList) {
        color = colors.secondary;
        icon = Icons.shopping_cart_checkout;
        backgroundColor = color.withAlpha(20);
      } else {
        color = colors.error;
        icon = Icons.cancel_outlined;
        backgroundColor = color.withAlpha(20);
      }
    } else if (status == 'Low Quantity') {
      if (isInShoppingList) {
        color = colors.secondary;
        icon = Icons.shopping_cart_checkout;
        backgroundColor = color.withAlpha(20);
      } else {
        color = colors.tertiary;
        icon = Icons.warning_amber_rounded;
        backgroundColor = color.withAlpha(20);
      }
    } else if (status == 'Analyzing...') {
      color = Colors.grey;
      icon = Icons.sync;
      backgroundColor = color.withAlpha(20);
    } else {
      color = colors.secondary;
      icon = Icons.check_circle_outline;
      backgroundColor = color.withAlpha(20);
    }

    final String displayQuantity = quantity;

    final double available =
        double.tryParse(availableQuantity?.toString() ?? '0') ?? 0.0;
    final String displayAvailable = available == available.toInt()
        ? available.toInt().toString()
        : available.toString();

    final String quantityText = displayQuantity.isNotEmpty
        ? '$displayAvailable/$displayQuantity ${unit.isNotEmpty ? unit : ''}'
              .trim()
        : '$displayAvailable ${unit.isNotEmpty ? unit : ''}'.trim();

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(30), width: 1),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: backgroundColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    quantityText,
                    style: TextStyle(
                      color: isMissing && !isInShoppingList
                          ? colors.error
                          : (status == 'Low Quantity' && !isInShoppingList
                                ? colors.tertiary
                                : colors.secondary),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status == 'In Pantry'
                    ? context.tr('inPantry')
                    : isInShoppingList
                    ? context.tr('addedToShoppingList')
                    : status == 'Missing'
                    ? context.tr('missing')
                    : status == 'Low Quantity'
                    ? context.tr('lowQuantity')
                    : status,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (isMissing || status == 'Low Quantity')
              isInShoppingList
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        Icons.shopping_cart_checkout,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    )
                  : IconButton(
                      onPressed: () => _addIngredientToShoppingList(ing),
                      icon: const Icon(Icons.add_shopping_cart_outlined),
                      color: color,
                      tooltip: context.tr('addMissing'),
                    ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityReviewsSection() {
    final dynamic recipeId = widget.recipe['id'];

    if (recipeId == null) {
      return const SizedBox.shrink(); // Hide if no real ID is available
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _firestoreService.getRecipeStream(recipeId),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
          ) {
            if (snapshot.hasError) {
              return const Center(child: Text('Error loading reviews'));
            }

            final Map<String, dynamic>? data = snapshot.data?.data();

            // If data is null, fallback to the initial recipe data just in case
            final dynamic reviewsRaw =
                data?['reviews'] ?? widget.recipe['reviews'] ?? <dynamic>[];
            final List<Map<String, dynamic>> reviews =
                List<Map<String, dynamic>>.from(reviewsRaw);

            // Sort reviews newest first
            reviews.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
              final Timestamp? tA = a['createdAt'] as Timestamp?;
              final Timestamp? tB = b['createdAt'] as Timestamp?;
              if (tA != null && tB != null) {
                return tB.compareTo(tA);
              }
              return 0;
            });

            final double averageRating =
                (data?['averageRating'] ??
                        widget.recipe['averageRating'] ??
                        0.0)
                    .toDouble();
            final int reviewCount = reviews.length;

            // Check if current user has already reviewed
            final String? currentUserId = _authService.currentUser?.uid;
            final Map<String, dynamic> existingReview = reviews.firstWhere(
              (Map<String, dynamic> r) => r['userId'] == currentUserId,
              orElse: () => <String, dynamic>{},
            );
            final bool hasExistingReview = existingReview.isNotEmpty;

            // Pre-fill the form once if an existing review is found
            if (hasExistingReview && !_hasInitializedReviewForm) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    _selectedRating = (existingReview['rating'] ?? 0.0)
                        .toDouble();
                    _commentController.text = existingReview['comment'] ?? '';
                    _hasInitializedReviewForm = true;
                  });
                }
              });
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.tr('communityReviews'),
                  key: const ValueKey<String>('community_reviews'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),

                // Rating Overview
                if (reviewCount > 0)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        averageRating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _buildStarRating(averageRating, size: 20),
                          const SizedBox(height: 4),
                          Text(
                            'Based on $reviewCount review${reviewCount == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Text(
                    context.tr('noReviewsYet'),
                    style: const TextStyle(color: Colors.grey),
                  ),

                const SizedBox(height: 24),

                // Write Review Card
                Container(
                  key: const ValueKey<String>('write_review_card'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            hasExistingReview
                                ? context.tr('editYourReview')
                                : context.tr('rateThisRecipe'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Flexible(
                            child: GestureDetector(
                              onTapUp: (TapUpDetails details) {
                                _updateRatingFromPosition(
                                  details.localPosition.dx,
                                );
                              },
                              onPanStart: (DragStartDetails details) {
                                _updateRatingFromPosition(
                                  details.localPosition.dx,
                                );
                              },
                              onPanUpdate: (DragUpdateDetails details) {
                                _updateRatingFromPosition(
                                  details.localPosition.dx,
                                );
                              },
                              child: LayoutBuilder(
                                builder:
                                    (
                                      BuildContext context,
                                      BoxConstraints constraints,
                                    ) {
                                      final double starSize =
                                          ((constraints.maxWidth - 6 - 30) / 5)
                                              .clamp(16.0, 30.0);
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Row(
                                            key: _starRowKey,
                                            children: List<Widget>.generate(5, (
                                              int index,
                                            ) {
                                              return Icon(
                                                _selectedRating > index &&
                                                        _selectedRating <
                                                            index + 1
                                                    ? Icons.star_half
                                                    : (_selectedRating >=
                                                              index + 1
                                                          ? Icons.star
                                                          : Icons.star_border),
                                                color: _selectedRating > index
                                                    ? Colors.amber
                                                    : Colors.grey,
                                                size: starSize,
                                              );
                                            }),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            _selectedRating > 0
                                                ? _selectedRating
                                                      .toStringAsFixed(1)
                                                : '',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: _selectedRating > 0
                                                  ? Colors.amber.shade700
                                                  : Colors.grey,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _commentController,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: context.tr('leaveCommentHint'),
                          hintMaxLines: 2,
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                          filled: true,
                          fillColor: Theme.of(
                            context,
                          ).colorScheme.onSurface.withAlpha(5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade800),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade800),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                        maxLines: 3,
                        minLines: 1,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitReview,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : Text(
                                  hasExistingReview
                                      ? context.tr('updateReview')
                                      : context.tr('submitReview'),
                                  key: const ValueKey<String>('submit_review'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Review List
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reviews.length,
                  itemBuilder: (BuildContext context, int index) {
                    return _buildReviewItem(reviews[index]);
                  },
                ),
              ],
            );
          },
    );
  }

  void _updateRatingFromPosition(double localX) {
    final RenderBox? renderBox =
        _starRowKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final double starWidth = renderBox.size.width / 5;
    final double rawRating = localX / starWidth;
    final double rounded = (rawRating * 2).roundToDouble() / 2;
    setState(() {
      _selectedRating = rounded.clamp(0.5, 5.0);
    });
  }

  Widget _buildStarRating(double rating, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (int index) {
        if (index < rating.floor()) {
          return Icon(Icons.star, color: Colors.amber, size: size);
        } else if (index == rating.floor() && rating % 1 != 0) {
          return Icon(Icons.star_half, color: Colors.amber, size: size);
        } else {
          return Icon(
            Icons.star_border,
            color: Colors.grey.shade600,
            size: size,
          );
        }
      }),
    );
  }

  Widget _buildReviewAvatar(Map<String, dynamic> review, String avatarText) {
    final String? reviewUserId = review['userId'] as String?;
    final String? currentUserId = _authService.currentUser?.uid;
    final String? reviewPhotoURL = review['authorPhotoUrl'] as String?;

    if (reviewUserId == null) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Text(
          avatarText,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder:
          (BuildContext context, AsyncSnapshot<SharedPreferences> snapshot) {
            String? photoURL = reviewPhotoURL;

            if (reviewUserId == currentUserId && snapshot.hasData) {
              final String? localPhoto = snapshot.data!.getString(
                'profile_pic_$currentUserId',
              );
              if (localPhoto != null && localPhoto.isNotEmpty) {
                photoURL = localPhoto;
              }
            }

            Widget avatarContent;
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
                avatarContent = Center(
                  child: Text(
                    avatarText,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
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
              avatarContent = Center(
                child: Text(
                  avatarText,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              );
            }

            return Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: ClipOval(child: avatarContent),
            );
          },
    );
  }

  Widget _buildReviewItem(Map<String, dynamic> review) {
    final double rating = (review['rating'] ?? 0).toDouble();
    final String comment = review['comment'] ?? '';
    final String authorName = review['authorName'] ?? 'Anonymous';

    // Format timestamp to "X days ago" string
    String timeAgoStr = 'Just now';
    if (review['createdAt'] is Timestamp) {
      final DateTime date = (review['createdAt'] as Timestamp).toDate();
      final Duration diff = DateTime.now().difference(date);
      if (diff.inDays > 0) {
        timeAgoStr = '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
      } else if (diff.inHours > 0) {
        timeAgoStr = '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
      } else if (diff.inMinutes > 0) {
        timeAgoStr =
            '${diff.inMinutes} minute${diff.inMinutes == 1 ? '' : 's'} ago';
      }
    }

    final String avatarText = authorName.isNotEmpty
        ? authorName.substring(0, 1).toUpperCase()
        : 'A';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade800)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    _buildReviewAvatar(review, avatarText),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            authorName,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            timeAgoStr,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildStarRating(rating, size: 14),
            ],
          ),
          if (comment.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              comment,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
