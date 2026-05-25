import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/nutrition_service.dart';
import '../services/auth_service.dart';
import '../services/app_localizations.dart';

class DailyNutritionScreen extends StatefulWidget {
  const DailyNutritionScreen({
    super.key,
    this.nutritionService,
    this.authService,
  });
  final NutritionService? nutritionService;
  final AuthService? authService;

  @override
  State<DailyNutritionScreen> createState() => _DailyNutritionScreenState();
}

class _DailyNutritionScreenState extends State<DailyNutritionScreen>
    with SingleTickerProviderStateMixin {
  late final NutritionService _nutritionService;
  late final AuthService _authService;
  late DateTime _selectedDate;
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;
  int _calorieGoal = 2000;

  @override
  void initState() {
    super.initState();
    _nutritionService = widget.nutritionService ?? NutritionService();
    _authService = widget.authService ?? AuthService();
    _selectedDate = DateTime.now();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _progressAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );
    _loadCalorieGoal();
  }

  Future<void> _loadCalorieGoal() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;
    final int goal = await _nutritionService.getCalorieGoal(userId);
    if (mounted) {
      setState(() {
        _calorieGoal = goal;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  bool _isToday(DateTime date) {
    final DateTime now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String _formatDate(DateTime date) {
    if (_isToday(date)) {
      return '${context.tr('today')}, ${_monthName(date.month)} ${date.day}';
    }
    return '${_monthName(date.month)} ${date.day}, ${date.year}';
  }

  String _monthName(int month) {
    const List<String> months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return months[month - 1];
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
      _animationController.reset();
      _animationController.forward();
    }
  }

  Future<void> _editCalorieGoal() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    final TextEditingController controller = TextEditingController(
      text: _calorieGoal.toString(),
    );

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(context.tr('editCalorieGoal')),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              suffixText: context.tr('kcal'),
              border: const OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.tr('cancel')),
            ),
            TextButton(
              onPressed: () async {
                final int? newGoal = int.tryParse(controller.text.trim());
                if (newGoal != null && newGoal > 0) {
                  await _nutritionService.setCalorieGoal(userId, newGoal);
                  if (mounted) {
                    setState(() {
                      _calorieGoal = newGoal;
                    });
                  }
                }
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(context.tr('save')),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  IconData _categoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 'beef':
      case 'meat':
        return Icons.restaurant;
      case 'fish':
      case 'seafood':
        return Icons.set_meal;
      case 'chicken':
      case 'poultry':
        return Icons.egg_alt;
      case 'vegetarian':
      case 'vegan':
        return Icons.eco;
      case 'breakfast':
        return Icons.free_breakfast;
      case 'dessert':
        return Icons.cake;
      default:
        return Icons.restaurant_menu;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? userId = _authService.currentUser?.uid;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('dailyNutrition'))),
        body: Center(child: Text(context.tr('pleaseSignIn'))),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _nutritionService.nutritionLogStream(
            userId: userId,
            date: _selectedDate,
          ),
          builder: (
            BuildContext context,
            AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
          ) {
            final List<Map<String, dynamic>> meals;
            if (snapshot.hasData && snapshot.data!.exists) {
              final Map<String, dynamic>? data = snapshot.data!.data();
              meals = List<Map<String, dynamic>>.from(
                data?['meals'] ?? <dynamic>[],
              );
            } else {
              meals = <Map<String, dynamic>>[];
            }

            // Calculate totals
            int totalCalories = 0;
            int totalProtein = 0;
            int totalCarbs = 0;
            int totalFat = 0;
            for (final Map<String, dynamic> meal in meals) {
              totalCalories += (meal['calories'] as int?) ?? 0;
              totalProtein += (meal['protein'] as int?) ?? 0;
              totalCarbs += (meal['carbs'] as int?) ?? 0;
              totalFat += (meal['fat'] as int?) ?? 0;
            }

            final double progress = _calorieGoal > 0
                ? (totalCalories / _calorieGoal).clamp(0.0, 1.0)
                : 0.0;

            // Trigger animation
            if (_animationController.status != AnimationStatus.forward &&
                _animationController.status != AnimationStatus.completed) {
              _animationController.forward();
            }

            return CustomScrollView(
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
                            // Back button
                            Container(
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                key: const ValueKey<String>('back_button'),
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () => Navigator.of(context).pop(),
                                tooltip: context.tr('back'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    _formatDate(_selectedDate),
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    context.tr('dailyNutrition'),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Edit calorie goal button
                            Container(
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                key: const ValueKey<String>(
                                  'edit_goal_button',
                                ),
                                icon: const Icon(Icons.tune),
                                onPressed: _editCalorieGoal,
                                tooltip: context.tr('editCalorieGoal'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Date picker button
                            Container(
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                key: const ValueKey<String>(
                                  'date_picker_button',
                                ),
                                icon: const Icon(Icons.calendar_today),
                                onPressed: _pickDate,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Calorie Ring Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: colorScheme.primary.withAlpha(30),
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              // Ring
                              AnimatedBuilder(
                                animation: _progressAnimation,
                                builder: (
                                  BuildContext context,
                                  Widget? child,
                                ) {
                                  return SizedBox(
                                    width: 180,
                                    height: 180,
                                    child: CustomPaint(
                                      painter: _CalorieRingPainter(
                                        progress: progress *
                                            _progressAnimation.value,
                                        backgroundColor:
                                            colorScheme.onSurface.withAlpha(20),
                                        progressColor: colorScheme.primary,
                                        strokeWidth: 14,
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: <Widget>[
                                            Text(
                                              '${(totalCalories * _progressAnimation.value).toInt()}',
                                              key: const ValueKey<String>(
                                                'total_calories_value',
                                              ),
                                              style: TextStyle(
                                                fontSize: 36,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    colorScheme.onSurface,
                                                height: 1.0,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            GestureDetector(
                                              onTap: _editCalorieGoal,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  Text(
                                                    '/ $_calorieGoal ${context.tr('kcal')}',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.grey.shade500,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    Icons.edit,
                                                    size: 12,
                                                    color: Colors.grey.shade500,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 24),

                              // Macro Breakdown Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: <Widget>[
                                  _buildMacroColumn(
                                    context,
                                    '${totalProtein}g',
                                    context.tr('protein'),
                                    colorScheme.primary,
                                  ),
                                  _buildMacroColumn(
                                    context,
                                    '${totalCarbs}g',
                                    context.tr('carbs'),
                                    colorScheme.secondary,
                                  ),
                                  _buildMacroColumn(
                                    context,
                                    '${totalFat}g',
                                    context.tr('fat'),
                                    colorScheme.tertiary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Meals Logged Header
                        Text(
                          context.tr('mealsLogged'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Meals List
                if (meals.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 40,
                      ),
                      child: Center(
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.restaurant_outlined,
                              size: 60,
                              color: Colors.grey.withAlpha(80),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              context.tr('noMealsLogged'),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) {
                          final Map<String, dynamic> meal = meals[index];
                          return _buildMealCard(context, meal);
                        },
                        childCount: meals.length,
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMacroColumn(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 3,
          width: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildMealCard(BuildContext context, Map<String, dynamic> meal) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String title = meal['title'] ?? '';
    final String category = meal['category'] ?? '';
    final int calories = (meal['calories'] as int?) ?? 0;

    // Determine meal time label
    String mealTimeLabel = context.tr('justAdded');
    if (meal['loggedAt'] is Timestamp) {
      final DateTime loggedTime = (meal['loggedAt'] as Timestamp).toDate();
      final int hour = loggedTime.hour;
      if (hour < 11) {
        mealTimeLabel = context.tr('breakfast');
      } else if (hour < 15) {
        mealTimeLabel = context.tr('lunch');
      } else if (hour < 20) {
        mealTimeLabel = context.tr('dinner');
      } else {
        mealTimeLabel = context.tr('snack');
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.onSurface.withAlpha(10),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _categoryIcon(category),
              color: colorScheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  mealTimeLabel,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.primary.withAlpha(180),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$calories ${context.tr('kcal')}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color backgroundColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width - strokeWidth) / 2;

    // Background circle
    final Paint bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final Paint progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2, // Start from top
      2 * pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}