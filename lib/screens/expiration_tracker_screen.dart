import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'intelligent_recipe_finder_screen.dart';

class ExpirationTrackerScreen extends StatefulWidget {
  const ExpirationTrackerScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });

  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<ExpirationTrackerScreen> createState() =>
      _ExpirationTrackerScreenState();
}

class _ExpirationTrackerScreenState extends State<ExpirationTrackerScreen> {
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
      return const Scaffold(body: Center(child: Text('Please sign in.')));
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Pantry Control',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
            const Text(
              'Expiration Tracker',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.access_time_filled, color: Colors.grey),
            onPressed: () {},
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestoreService.foodsStream(userId),
        builder:
            (
              BuildContext context,
              AsyncSnapshot<QuerySnapshot<Object?>> snapshot,
            ) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              final List<QueryDocumentSnapshot<Object?>> docs =
                  snapshot.data?.docs ?? <QueryDocumentSnapshot<Object?>>[];
              final List<Food> foods = docs
                  .map(
                    (QueryDocumentSnapshot<Object?> d) =>
                        Food.fromMap(d.id, d.data() as Map<String, dynamic>),
                  )
                  .toList();
              final DateTime now = DateTime.now();

              // Categorize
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

              // Sort by closest to expiring
              expiringSoon.sort(
                (Food a, Food b) =>
                    a.expirationDate!.compareTo(b.expirationDate!),
              );
              fresh.sort(
                (Food a, Food b) =>
                    a.expirationDate!.compareTo(b.expirationDate!),
              );

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (expiringSoon.isNotEmpty) ...<Widget>[
                      _buildExpiringBanner(expiringSoon, now),
                      const SizedBox(height: 24),
                    ],

                    if (expiringSoon.isNotEmpty) ...<Widget>[
                      const Text(
                        'Expiring Soon',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...expiringSoon.map(
                        (Food f) => _buildFoodPill(
                          f,
                          colorScheme.tertiary,
                          Icons.warning_amber_rounded,
                          '${f.expirationDate!.difference(now).inDays} days',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    if (fresh.isNotEmpty) ...<Widget>[
                      const Text(
                        'Fresh Items',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...fresh.map(
                        (Food f) => _buildFoodPill(
                          f,
                          colorScheme.secondary,
                          Icons.check_circle_outline,
                          '${f.expirationDate!.difference(now).inDays} days',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    if (expired.isNotEmpty) ...<Widget>[
                      const Text(
                        'Expired',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...expired.map(
                        (Food f) => _buildFoodPill(
                          f,
                          Colors.redAccent,
                          Icons.cancel_outlined,
                          'Expired',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    if (noDate.isNotEmpty) ...<Widget>[
                      const Text(
                        'No Expiration Date',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...noDate.map(
                        (Food f) => _buildFoodPill(
                          f,
                          Colors.grey,
                          Icons.help_outline,
                          '--',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              );
            },
      ),
    );
  }

  Widget _buildExpiringBanner(List<Food> expiringSoon, DateTime now) {
    int maxDays = 0;
    for (final Food f in expiringSoon) {
      final int days = f.expirationDate!.difference(now).inDays;
      maxDays = max(maxDays, days);
    }
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2B2011),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.tertiary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.warning_amber_rounded,
                color: colorScheme.tertiary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'EXPIRING SOON',
                style: TextStyle(
                  color: colorScheme.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.4,
              ),
              children: <InlineSpan>[
                const TextSpan(text: 'You have '),
                TextSpan(
                  text: '${expiringSoon.length} items',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const TextSpan(text: ' that will expire in the next '),
                TextSpan(
                  text: '$maxDays days.',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.surfaceContainerHighest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) =>
                        const IntelligentRecipeFinderScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.restaurant, size: 18),
              label: const Text('Use in Recipes'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodPill(Food food, Color color, IconData icon, String status) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(food.name, style: const TextStyle(fontSize: 16)),
                if (food.quantity != null && food.quantity! > 0)
                  Text(
                    '${food.quantity} ${food.unit}',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.grey),
            onPressed: () async {
              final String? userId = _authService.currentUser?.uid;
              if (userId != null && food.id != null) {
                await _firestoreService.deleteFood(userId, food.id!);
                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Food deleted')));
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
