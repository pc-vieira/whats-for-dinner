import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class FoodDetailScreen extends StatelessWidget {
  final Food food;
  final FirestoreService _firestoreService;
  final AuthService _authService;

  FoodDetailScreen({
    super.key,
    required this.food,
    FirestoreService? firestoreService,
    AuthService? authService,
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _authService = authService ?? AuthService();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final daysToExpire = food.expirationDate?.difference(now).inDays;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Item Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              // TODO: Implement Edit
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _showDeleteConfirmation(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image / Icon Header
            Container(
              height: 200,
              width: double.infinity,
              color: colorScheme.surfaceContainerHighest,
              child: food.photoPath != null
                  ? (kIsWeb && food.photoPath!.startsWith('data:')
                        ? Image.memory(
                            base64Decode(food.photoPath!.split(',').last),
                            fit: BoxFit.cover,
                          )
                        : (!kIsWeb && File(food.photoPath!).existsSync()
                              ? Image.file(
                                  File(food.photoPath!),
                                  fit: BoxFit.cover,
                                )
                              : Icon(
                                  Icons.restaurant,
                                  size: 80,
                                  color: Colors.grey.withAlpha(100),
                                )))
                  : Icon(
                      Icons.restaurant,
                      size: 80,
                      color: Colors.grey.withAlpha(100),
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Category Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _buildStatusPill(context, daysToExpire),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    food.description.isEmpty
                        ? 'No description provided.'
                        : food.description,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade400,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Info Grid
                  _buildInfoSection(
                    context,
                    'Quantity',
                    '${food.quantity != null ? (food.quantity == food.quantity!.toInt() ? food.quantity!.toInt() : food.quantity) : 0} ${food.unit ?? 'units'}',
                    Icons.inventory_2_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoSection(
                    context,
                    'Expiration Date',
                    food.expirationDate != null
                        ? '${food.expirationDate!.day}/${food.expirationDate!.month}/${food.expirationDate!.year}'
                        : 'Not set',
                    Icons.event_note_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoSection(
                    context,
                    'Added on',
                    '${food.createdAt.day}/${food.createdAt.month}/${food.createdAt.year}',
                    Icons.history_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(BuildContext context, int? days) {
    if (days == null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    Color color;
    String label;

    if (days < 0) {
      color = Colors.redAccent;
      label = 'Expired';
    } else if (days <= 3) {
      color = colorScheme.tertiary;
      label = 'Expiring Soon';
    } else {
      color = colorScheme.secondary;
      label = 'Fresh';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildInfoSection(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(10)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Item?'),
        content: const Text(
          'Are you sure you want to remove this item from your pantry?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final userId = _authService.currentUser?.uid;
              if (userId != null && food.id != null) {
                await _firestoreService.deleteFood(userId, food.id!);
                if (context.mounted) {
                  Navigator.pop(ctx); // Close dialog
                  Navigator.pop(context); // Go back to list
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Item deleted')));
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
