import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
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

  String _getExpirationMessage(BuildContext context, DateTime? expDate) {
    if (expDate == null) return context.tr('noExpirationDate');
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime exp = DateTime(expDate.year, expDate.month, expDate.day);
    final int days = exp.difference(today).inDays;

    if (days < 0) {
      return context.tr('expired');
    } else if (days == 0) {
      return context.tr('expiresToday');
    } else if (days == 1) {
      return context.tr('expiresTomorrow');
    } else if (days < 30) {
      return context.tr('expiresInDays').replaceFirst('{days}', '$days');
    } else {
      final int months = (days / 30).round();
      if (months == 1) {
        return context.tr('expiresInMonth');
      } else {
        return context.tr('expiresInMonths').replaceFirst('{months}', '$months');
      }
    }
  }

  String _formatTimestamp(BuildContext context, DateTime dateTime) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final DateTime date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    final String timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    if (date == today) {
      return context.tr('todayAt').replaceFirst('{time}', timeStr);
    } else if (date == yesterday) {
      return context.tr('yesterdayAt').replaceFirst('{time}', timeStr);
    } else {
      return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}, $timeStr';
    }
  }

  Future<void> _deductStock(
    BuildContext context,
    String userId,
    Food food,
    double amount,
    String description,
    FirestoreService firestoreService,
  ) async {
    final double currentQty = food.quantity ?? 0.0;
    if (amount > currentQty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const ValueKey<String>('error_snackbar'),
          content: Text(context.tr('notEnoughStock')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await firestoreService.logConsumption(
        userId,
        food.id!,
        amount,
        description,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _emptyStock(
    BuildContext context,
    String userId,
    Food food,
    FirestoreService firestoreService,
  ) async {
    final double currentQty = food.quantity ?? 0.0;
    if (currentQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const ValueKey<String>('error_snackbar'),
          content: Text(context.tr('notEnoughStock')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await firestoreService.logConsumption(
        userId,
        food.id!,
        currentQty,
        'Empty',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showCustomDeductionDialog(
    BuildContext context,
    String userId,
    Food food,
    FirestoreService firestoreService,
  ) {
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descController = TextEditingController(
      text: 'Custom Log',
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(context.tr('customAmount')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  key: const ValueKey<String>('custom_amount_input'),
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('quantity'),
                    suffixText: context.tr(food.unit ?? 'units'),
                  ),
                  validator: (String? value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    final double? val = double.tryParse(value);
                    if (val == null || val <= 0) {
                      return 'Please enter a valid positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey<String>('custom_amount_description'),
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              key: const ValueKey<String>('reset_total_btn'),
              onPressed: () async {
                try {
                  await firestoreService.resetTotalQuantity(userId, food.id!);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(
                context.tr('resetTotal'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
            ElevatedButton(
              key: const ValueKey<String>('custom_amount_submit'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final double amount = double.parse(amountController.text);
                final String desc = descController.text.trim();

                final double currentQty = food.quantity ?? 0.0;
                if (amount > currentQty) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      key: const ValueKey<String>('error_snackbar'),
                      content: Text(context.tr('notEnoughStock')),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  await firestoreService.logConsumption(
                    userId,
                    food.id!,
                    amount,
                    desc,
                  );
                  if (context.mounted) {
                    Navigator.pop(ctx);
                  }
                } catch (e) {
                  if (context.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(context.tr('apply')),
            ),
          ],
        );
      },
    );
  }

  void _showCustomRestockDialog(
    BuildContext context,
    String userId,
    Food food,
    FirestoreService firestoreService,
  ) {
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descController = TextEditingController(
      text: 'Restock',
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text(context.tr('restock')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  key: const ValueKey<String>('custom_restock_input'),
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('quantity'),
                    suffixText: context.tr(food.unit ?? 'units'),
                  ),
                  validator: (String? value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    final double? val = double.tryParse(value);
                    if (val == null || val <= 0) {
                      return 'Please enter a valid positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey<String>('custom_restock_description'),
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              key: const ValueKey<String>('reset_total_btn'),
              onPressed: () async {
                try {
                  await firestoreService.resetTotalQuantity(userId, food.id!);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(
                context.tr('resetTotal'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
            ElevatedButton(
              key: const ValueKey<String>('custom_restock_submit'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final double amount = double.parse(amountController.text);
                final String desc = descController.text.trim();

                try {
                  await firestoreService.restock(
                    userId,
                    food.id!,
                    amount,
                    desc,
                  );
                  if (context.mounted) {
                    Navigator.pop(ctx);
                  }
                } catch (e) {
                  if (context.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(context.tr('apply')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService =
        this.firestoreService ?? FirestoreService();
    final AuthService authService = this.authService ?? AuthService();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String? userId = authService.currentUser?.uid;

    if (userId == null || food.id == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('itemDetails'))),
        body: Center(child: Text(context.tr('pleaseSignIn'))),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: firestoreService.foodStream(userId, food.id!),
      builder: (
        BuildContext context,
        AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> foodSnapshot,
      ) {
        if (foodSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('itemDetails'))),
            body: Center(child: Text('Error: ${foodSnapshot.error}')),
          );
        }

        if (foodSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('itemDetails'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final Map<String, dynamic>? data = foodSnapshot.data?.data();
        if (data == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('itemDetails'))),
            body: const Center(child: Text('Food item not found')),
          );
        }

        final Food currentFood = Food.fromMap(food.id!, data);

        // Calculate expiration message and percentage
        final String expMsg = _getExpirationMessage(
          context,
          currentFood.expirationDate,
        );
        final double qty = currentFood.quantity ?? 0.0;
        final double totalQty = currentFood.totalQuantity ?? qty;
        final double remainingPercentage =
            (totalQty > 0) ? (qty / totalQty).clamp(0.0, 1.0) : 0.0;

        // Quick log button properties
        final String unit = currentFood.unit ?? 'units';
        final double quickAmount1;
        final double quickAmount2;
        final String label1 = context.tr('servingLabel');
        final String label2 = context.tr('dinnerPrepLabel');

        if (currentFood.servingSize != null && currentFood.servingSize! > 0) {
          quickAmount1 = currentFood.servingSize!;
        } else if (unit == 'g' ||
            unit == 'kg' ||
            unit == 'ml' ||
            unit == 'L' ||
            unit == 'oz' ||
            unit == 'lb') {
          quickAmount1 = 50.0;
        } else {
          quickAmount1 = 1.0;
        }

        if (currentFood.dinnerPrep != null && currentFood.dinnerPrep! > 0) {
          quickAmount2 = currentFood.dinnerPrep!;
        } else if (unit == 'g' ||
            unit == 'kg' ||
            unit == 'ml' ||
            unit == 'L' ||
            unit == 'oz' ||
            unit == 'lb') {
          quickAmount2 = 250.0;
        } else {
          quickAmount2 = 5.0;
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(context.tr('pantryItem')),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('edit_food_button'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.push<bool>(
                    context,
                    MaterialPageRoute<bool>(
                      builder: (BuildContext context) => AddFoodScreen(
                        foodToEdit: currentFood,
                        firestoreService: firestoreService,
                        authService: authService,
                      ),
                    ),
                  ).then((bool? result) {
                    if (result == true && context.mounted) {
                      // Handled by StreamBuilder automatically
                    }
                  });
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _showDeleteConfirmation(
                  context,
                  firestoreService,
                  authService,
                  currentFood,
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                const SizedBox(height: 16),
                // Item Name
                Text(
                  currentFood.name,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                // Expiration Subtitle
                Text(
                  expMsg,
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
                ),
                if (currentFood.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Text(
                      currentFood.description,
                      style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 32),

                // Circular Progress Ring
                Center(
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 200,
                          height: 200,
                          child: CircularProgressIndicator(
                            value: remainingPercentage,
                            strokeWidth: 12,
                            backgroundColor: colorScheme.primary.withAlpha(25),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: <Widget>[
                                Text(
                                  qty == qty.toInt()
                                      ? '${qty.toInt()}'
                                      : '$qty',
                                  style: const TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  context.tr(unit),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'of ${totalQty == totalQty.toInt() ? totalQty.toInt() : totalQty}${context.tr(unit)} total',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Remaining Percentage Text
                Text(
                  context.tr('remainingLabel').replaceFirst('{percentage}', '${(remainingPercentage * 100).toInt()}'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 36),

                // Log Consumption Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr('logConsumption'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Quick buttons Row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    children: <Widget>[
                      // Button 1
                      Expanded(
                        child: _buildQuickLogButton(
                          context: context,
                          key: 'quick_log_btn_1',
                          title:
                              '-${quickAmount1 == quickAmount1.toInt() ? quickAmount1.toInt() : quickAmount1}${context.tr(unit)}',
                          subtitle: label1,
                          onTap: () => _deductStock(
                            context,
                            userId,
                            currentFood,
                            quickAmount1,
                            label1,
                            firestoreService,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Button 2
                      Expanded(
                        child: _buildQuickLogButton(
                          context: context,
                          key: 'quick_log_btn_2',
                          title:
                              '-${quickAmount2 == quickAmount2.toInt() ? quickAmount2.toInt() : quickAmount2}${context.tr(unit)}',
                          subtitle: label2,
                          onTap: () => _deductStock(
                            context,
                            userId,
                            currentFood,
                            quickAmount2,
                            label2,
                            firestoreService,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Empty Button
                      Expanded(
                        child: _buildEmptyLogButton(
                          context: context,
                          onTap: () => _emptyStock(
                            context,
                            userId,
                            currentFood,
                            firestoreService,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Custom Amount & Restock Buttons Row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    children: <Widget>[
                      // Custom Amount Button
                      Expanded(
                        child: InkWell(
                          key: const ValueKey<String>('custom_amount_btn'),
                          onTap: () => _showCustomDeductionDialog(
                            context,
                            userId,
                            currentFood,
                            firestoreService,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: CustomPaint(
                            painter: DashedRectPainter(
                              color: colorScheme.onSurface.withAlpha(50),
                            ),
                            child: Container(
                              height: 54,
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const Icon(Icons.calculate_outlined, size: 20),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      context.tr('customAmount'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Restock Button
                      Expanded(
                        child: InkWell(
                          key: const ValueKey<String>('restock_btn'),
                          onTap: () => _showCustomRestockDialog(
                            context,
                            userId,
                            currentFood,
                            firestoreService,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: CustomPaint(
                            painter: DashedRectPainter(
                              color: colorScheme.primary.withAlpha(100),
                            ),
                            child: Container(
                              height: 54,
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Icon(Icons.add_shopping_cart, size: 20, color: colorScheme.primary),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      context.tr('restock'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.primary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                // Recent History Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr('recentHistory'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // History Logs List
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: firestoreService.consumptionLogsStream(
                    userId,
                    currentFood.id!,
                  ),
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>>
                        logsSnapshot,
                  ) {
                    if (logsSnapshot.hasError) {
                      return const Center(child: Text('Error loading history'));
                    }
                    if (logsSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                        docs = logsSnapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[];

                    if (docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: Text(
                            'No recent logs available',
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      itemCount: docs.length,
                      itemBuilder: (BuildContext context, int index) {
                        final QueryDocumentSnapshot<Map<String, dynamic>> doc =
                            docs[index];
                        final Map<String, dynamic> logMap = doc.data();
                        final String logId = doc.id;

                        final double amount =
                            (logMap['amount'] as num?)?.toDouble() ?? 0.0;
                        final String description =
                            logMap['description'] as String? ?? 'Custom Log';
                        final bool isRestock = logMap['isRestock'] as bool? ?? false;

                        DateTime timestamp = DateTime.now();
                        final dynamic rawTimestamp = logMap['timestamp'];
                        if (rawTimestamp is Timestamp) {
                          timestamp = rawTimestamp.toDate();
                        } else if (rawTimestamp is String) {
                          timestamp = DateTime.parse(rawTimestamp);
                        }

                        final String formattedTime = _formatTimestamp(
                          context,
                          timestamp,
                        );
                        
                        final double absAmount = amount.abs();
                        final String amountText =
                            absAmount == absAmount.toInt()
                                ? '${absAmount.toInt()}'
                                : '$absAmount';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.onSurface.withAlpha(5),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              // Icon
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: colorScheme.onSurface.withAlpha(10),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isRestock ? Icons.add : Icons.remove,
                                  size: 18,
                                  color: isRestock ? colorScheme.primary : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Log details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      isRestock
                                          ? '${context.tr('restockLabel').replaceAll('{amount}', '$amountText${context.tr(unit)}')} ($description)'
                                          : '${context.tr('consumedLabel').replaceAll('{amount}', '$amountText${context.tr(unit)}')} ($description)',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      formattedTime,
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Undo button
                              TextButton(
                                key: ValueKey<String>('undo_btn_$index'),
                                onPressed: () async {
                                  try {
                                    await firestoreService.undoConsumption(
                                      userId,
                                      currentFood.id!,
                                      logId,
                                    );
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text('Error: $e'),
                                            ),
                                          );
                                    }
                                  }
                                },
                                child: Text(context.tr('undo')),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickLogButton({
    required BuildContext context,
    required String key,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      key: ValueKey<String>(key),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.onSurface.withAlpha(10)),
        ),
        child: Column(
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyLogButton({
    required BuildContext context,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: const ValueKey<String>('quick_log_btn_empty'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.red.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withAlpha(100)),
        ),
        child: Column(
          children: <Widget>[
            const Icon(Icons.delete_outline, color: Colors.red, size: 20),
            const SizedBox(height: 4),
            Text(
              context.tr('empty'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    FirestoreService firestoreService,
    AuthServiceInterface authService,
    Food currentFood,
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
              if (userId != null && currentFood.id != null) {
                await firestoreService.deleteFood(userId, currentFood.id!);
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

class DashedRectPainter extends CustomPainter {
  DashedRectPainter({
    required this.color,
    this.strokeWidth = 1.0,
    this.radius = 12.0,
  });
  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final Path path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));

    final Path dashedPath = Path();
    final double dashWidth = 6.0;
    final double dashSpace = 4.0;
    double distance = 0.0;

    for (final PathMetric pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashedPath.addPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
