import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'add_food_screen.dart';
import '../services/app_localizations.dart';
import '../utils/localized_content.dart';

import 'food_detail_screen.dart';

class MyFoodsScreen extends StatefulWidget {
  const MyFoodsScreen({super.key, this.firestoreService, this.authService});
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<MyFoodsScreen> createState() => _MyFoodsScreenState();
}

class _MyFoodsScreenState extends State<MyFoodsScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
  }

  @override
  Widget build(BuildContext context) {
    final String? userId = _authService.currentUser?.uid;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    if (userId == null) {
      return Scaffold(body: Center(child: Text(context.tr('pleaseSignIn'))));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.tr('pantryInventory'),
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        context.tr('myIngredients'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('add_food_button'),
                      icon: Icon(
                        Icons.add,
                        color: colorScheme.primary,
                        size: 28,
                      ),
                      onPressed: () => _navigateToAddFood(context),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestoreService.foodsStream(userId),
                builder:
                    (
                      BuildContext context,
                      AsyncSnapshot<QuerySnapshot<Object?>> snapshot,
                    ) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final List<QueryDocumentSnapshot<Object?>> docs =
                          snapshot.data?.docs ??
                          <QueryDocumentSnapshot<Object?>>[];
                      final List<Food> foods = docs
                          .map(
                            (QueryDocumentSnapshot<Object?> doc) =>
                                Food.fromMap(
                                  doc.id,
                                  doc.data() as Map<String, dynamic>,
                                ),
                          )
                          .toList();

                      if (foods.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.no_food,
                                size: 64,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                context.tr('noFoodsSaved'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final DateTime now = DateTime.now();
                      final List<Food> expired = <Food>[];
                      final List<Food> expiringSoon = <Food>[];
                      final List<Food> fresh = <Food>[];
                      final List<Food> noDate = <Food>[];

                      for (final Food food in foods) {
                        if (food.expirationDate == null) {
                          noDate.add(food);
                          continue;
                        }
                        final int daysDiff = food.expirationDate!
                            .difference(now)
                            .inDays;
                        if (daysDiff < 0) {
                          expired.add(food);
                        } else if (daysDiff <= 3) {
                          expiringSoon.add(food);
                        } else {
                          fresh.add(food);
                        }
                      }

                      // Flatten categories for ListView.builder
                      final List<dynamic> items = <dynamic>[];
                      if (expiringSoon.isNotEmpty) {
                        items.add(context.tr('expiringSoon'));
                        items.addAll(expiringSoon);
                      }
                      if (fresh.isNotEmpty) {
                        items.add(context.tr('freshItems'));
                        items.addAll(fresh);
                      }
                      if (noDate.isNotEmpty) {
                        items.add(context.tr('addedRecently'));
                        items.addAll(noDate);
                      }
                      if (expired.isNotEmpty) {
                        items.add(context.tr('expired'));
                        items.addAll(expired);
                      }

                      return RepaintBoundary(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: items.length,
                          itemBuilder: (BuildContext context, int index) {
                            final dynamic item = items[index];
                            if (item is String) {
                              return _buildSectionHeader(item);
                            }
                            final Food f = item as Food;
                            Color color;
                            IconData icon;
                            String status;

                            if (expiringSoon.contains(f)) {
                              color = colorScheme.tertiary;
                              icon = Icons.warning_amber_rounded;
                              status =
                                  '${f.expirationDate!.difference(now).inDays}${context.tr('days')}';
                            } else if (fresh.contains(f)) {
                              color = colorScheme.secondary;
                              icon = Icons.check_circle_outline;
                              status =
                                  '${f.expirationDate!.difference(now).inDays}${context.tr('days')}';
                            } else if (expired.contains(f)) {
                              color = Colors.redAccent;
                              icon = Icons.cancel_outlined;
                              status = context.tr('expired');
                            } else {
                              color = Colors.grey;
                              icon = Icons.help_outline;
                              status = '--';
                            }

                            return Dismissible(
                              key: ValueKey<String>('food_${f.id ?? f.name}'),
                              direction: DismissDirection.endToStart,
                              background: const SizedBox.shrink(),
                              secondaryBackground:
                                  const _SwipeDeleteBackground(),
                              confirmDismiss: (DismissDirection direction) =>
                                  _deleteFood(userId, f),
                              child: FoodPill(
                                food: f,
                                color: color,
                                icon: icon,
                                status: status,
                                firestoreService: _firestoreService,
                                authService: _authService,
                              ),
                            );
                          },
                        ),
                      );
                    },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Future<void> _navigateToAddFood(BuildContext context) async {
    final dynamic result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (BuildContext context) => AddFoodScreen(
          firestoreService: _firestoreService,
          authService: _authService,
        ),
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('foodSaved'))));
    }
  }

  Future<bool> _deleteFood(String userId, Food food) async {
    final String? foodId = food.id;
    if (foodId == null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('foodIdMissing'))));
      }
      return false;
    }

    try {
      await _firestoreService.deleteFood(userId, foodId);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('foodDeleted'))));
      }
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error')}: $error')),
        );
      }
      return false;
    }
  }
}

class _SwipeDeleteBackground extends StatelessWidget {
  const _SwipeDeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        builder: (BuildContext context, double scale, Widget? child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 30),
      ),
    );
  }
}

class FoodPill extends StatelessWidget {
  const FoodPill({
    super.key,
    required this.food,
    required this.color,
    required this.icon,
    required this.status,
    this.firestoreService,
    this.authService,
  });
  final Food food;
  final Color color;
  final IconData icon;
  final String status;
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (BuildContext context) => FoodDetailScreen(
              food: food,
              firestoreService: firestoreService,
              authService: authService,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.onSurface.withAlpha(5)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withAlpha(10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    LocalizedContent.rawName(context, food.name),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    food.quantity != null
                        ? '${food.quantity == food.quantity!.toInt() ? food.quantity!.toInt() : food.quantity} ${context.tr(food.unit ?? '')}'
                        : context.tr('quantityNotSet'),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
