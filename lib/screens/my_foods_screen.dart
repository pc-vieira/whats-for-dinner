import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'add_food_screen.dart';

import 'food_detail_screen.dart';

class MyFoodsScreen extends StatefulWidget {
  final FirestoreService? firestoreService;
  final AuthServiceInterface? authService;

  const MyFoodsScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });

  @override
  State<MyFoodsScreen> createState() => _MyFoodsScreenState();
}

class _MyFoodsScreenState extends State<MyFoodsScreen> {
  late final FirestoreService _firestoreService;
  late final AuthServiceInterface _authService;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;
    final colorScheme = Theme.of(context).colorScheme;

    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view your foods')),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pantry Inventory',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'My Ingredients',
                        style: TextStyle(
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
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestoreService.foodsStream(userId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final foods = docs
                      .map(
                        (doc) => Food.fromMap(
                          doc.id,
                          doc.data() as Map<String, dynamic>,
                        ),
                      )
                      .toList();

                  if (foods.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.no_food, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No foods saved yet',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  // Categorize
                  final now = DateTime.now();
                  final expired = <Food>[];
                  final expiringSoon = <Food>[];
                  final fresh = <Food>[];
                  final noDate = <Food>[];

                  for (final food in foods) {
                    if (food.expirationDate == null) {
                      noDate.add(food);
                      continue;
                    }
                    final daysDiff = food.expirationDate!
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

                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      if (expiringSoon.isNotEmpty) ...[
                        _buildSectionHeader('Expiring Soon'),
                        ...expiringSoon.map(
                          (f) => _buildFoodPill(
                            f,
                            colorScheme.tertiary,
                            Icons.warning_amber_rounded,
                            '${f.expirationDate!.difference(now).inDays} days',
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                      if (fresh.isNotEmpty) ...[
                        _buildSectionHeader('Fresh Items'),
                        ...fresh.map(
                          (f) => _buildFoodPill(
                            f,
                            colorScheme.secondary,
                            Icons.check_circle_outline,
                            '${f.expirationDate!.difference(now).inDays} days',
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                      if (noDate.isNotEmpty) ...[
                        _buildSectionHeader('Added Recently'),
                        ...noDate.map(
                          (f) => _buildFoodPill(
                            f,
                            Colors.grey,
                            Icons.help_outline,
                            '--',
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                      if (expired.isNotEmpty) ...[
                        _buildSectionHeader('Expired'),
                        ...expired.map(
                          (f) => _buildFoodPill(
                            f,
                            Colors.redAccent,
                            Icons.cancel_outlined,
                            'Expired',
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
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

  Widget _buildFoodPill(Food food, Color color, IconData icon, String status) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => FoodDetailScreen(food: food)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withAlpha(5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    food.quantity != null
                        ? '${food.quantity == food.quantity!.toInt() ? food.quantity!.toInt() : food.quantity} ${food.unit}'
                        : 'Quantity not set',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Colors.grey.shade600,
                  size: 16,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToAddFood(BuildContext context) async {
    final result = await Navigator.of(
      context,
    ).push(MaterialPageRoute(
      builder: (context) => AddFoodScreen(
        firestoreService: _firestoreService,
        authService: _authService,
      ),
    ));
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Food saved successfully')));
    }
  }
}
