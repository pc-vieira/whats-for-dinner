import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'intelligent_recipe_finder_screen.dart';

class ExpirationTrackerScreen extends StatefulWidget {
  const ExpirationTrackerScreen({super.key});

  @override
  State<ExpirationTrackerScreen> createState() =>
      _ExpirationTrackerScreenState();
}

class _ExpirationTrackerScreenState extends State<ExpirationTrackerScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1A1A),
        body: Center(
          child: Text('Please sign in.', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pantry Control',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
            const Text(
              'Expiration Tracker',
              style: TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.access_time_filled, color: Colors.grey),
            onPressed: () {},
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.foodsStream(userId),
        builder: (context, snapshot) {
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

          final docs = snapshot.data?.docs ?? [];
          final foods = docs
              .map((d) => Food.fromMap(d.id, d.data() as Map<String, dynamic>))
              .toList();
          final now = DateTime.now();

          // Categorize
          final expired = <Food>[];
          final expiringSoon = <Food>[];
          final fresh = <Food>[];
          final noDate = <Food>[];

          for (final food in foods) {
            if (food.expirationDate == null) {
              noDate.add(food);
              continue;
            }
            final daysDiff = food.expirationDate!.difference(now).inDays;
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
            (a, b) => a.expirationDate!.compareTo(b.expirationDate!),
          );
          fresh.sort((a, b) => a.expirationDate!.compareTo(b.expirationDate!));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (expiringSoon.isNotEmpty) ...[
                  _buildExpiringBanner(expiringSoon, now),
                  const SizedBox(height: 24),
                ],

                if (expiringSoon.isNotEmpty) ...[
                  const Text(
                    'Expiring Soon',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...expiringSoon.map(
                    (f) => _buildFoodPill(
                      f,
                      Colors.orange,
                      Icons.warning_amber_rounded,
                      '${f.expirationDate!.difference(now).inDays} days',
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (fresh.isNotEmpty) ...[
                  const Text(
                    'Fresh Items',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...fresh.map(
                    (f) => _buildFoodPill(
                      f,
                      Colors.greenAccent,
                      Icons.check_circle_outline,
                      '${f.expirationDate!.difference(now).inDays} days',
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (expired.isNotEmpty) ...[
                  const Text(
                    'Expired',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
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

                if (noDate.isNotEmpty) ...[
                  const Text(
                    'No Expiration Date',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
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
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpiringBanner(List<Food> expiringSoon, DateTime now) {
    int maxDays = 0;
    for (final f in expiringSoon) {
      final days = f.expirationDate!.difference(now).inDays;
      maxDays = max(maxDays, days);
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2B2011),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'EXPIRING SOON',
                style: TextStyle(
                  color: Colors.orange.shade400,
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
              children: [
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
                backgroundColor: const Color(0xFF1E1E1E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const IntelligentRecipeFinderScreen(),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF222222),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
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
              final userId = _authService.currentUser?.uid;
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
