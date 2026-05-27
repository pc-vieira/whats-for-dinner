import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/app_localizations.dart';
import 'add_food_screen.dart';

class FoodDetailScreen extends StatelessWidget {
  const FoodDetailScreen({
    super.key,
    required this.food,
    this.firestoreService,
    this.authService,
  });
  final Food food;
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService =
        this.firestoreService ?? FirestoreService();
    final AuthService authService = this.authService ?? AuthService();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final DateTime now = DateTime.now();
    final int? daysToExpire = food.expirationDate?.difference(now).inDays;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('itemDetails')),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push<bool>(
                context,
                MaterialPageRoute<bool>(
                  builder: (BuildContext context) => AddFoodScreen(
                    foodToEdit: food,
                    firestoreService: firestoreService,
                    authService: authService,
                  ),
                ),
              ).then((bool? result) {
                if (result == true && context.mounted) {
                  Navigator.pop(context); // Go back after editing
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () =>
                _showDeleteConfirmation(context, firestoreService, authService),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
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
                children: <Widget>[
                  // Title and Category Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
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
                        ? context.tr('noDescription')
                        : food.description,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Info Grid
                  _buildInfoSection(
                    context,
                    context.tr('quantity'),
                    '${food.quantity != null ? (food.quantity == food.quantity!.toInt() ? food.quantity!.toInt() : food.quantity) : 0} ${context.tr(food.unit ?? 'units')}',
                    Icons.inventory_2_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoSection(
                    context,
                    context.tr('expirationDateOptional'),
                    food.expirationDate != null
                        ? '${food.expirationDate!.day}/${food.expirationDate!.month}/${food.expirationDate!.year}'
                        : context.tr('notSet'),
                    Icons.event_note_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoSection(
                    context,
                    context.tr('addedOn'),
                    '${food.createdAt.day}/${food.createdAt.month}/${food.createdAt.year}',
                    Icons.history_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoSection(
                    context,
                    context.tr('minThreshold'),
                    '${food.minThreshold != null ? (food.minThreshold == food.minThreshold!.toInt() ? food.minThreshold!.toInt() : food.minThreshold) : 0} ${context.tr(food.unit ?? 'units')}',
                    Icons.notifications_active_outlined,
                  ),
                  const SizedBox(height: 32),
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

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    Color color;
    String label;

    if (days < 0) {
      color = Colors.redAccent;
      label = context.tr('expired');
    } else if (days <= 3) {
      color = colorScheme.tertiary;
      label = context.tr('expiringSoon');
    } else {
      color = colorScheme.secondary;
      label = context.tr('freshItems');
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
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.onSurface.withAlpha(10)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withAlpha(5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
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

  void _showDeleteConfirmation(
    BuildContext context,
    FirestoreService firestoreService,
    AuthServiceInterface authService,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(context.tr('deleteItem')),
        content: const Text('Are you sure?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () async {
              final String? userId = authService.currentUser?.uid;
              if (userId != null && food.id != null) {
                await firestoreService.deleteFood(userId, food.id!);
                if (context.mounted) {
                  Navigator.pop(ctx); // Close dialog
                  Navigator.pop(context); // Go back to list
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('itemDeleted'))),
                  );
                }
              }
            },
            child: Text(
              context.tr('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
