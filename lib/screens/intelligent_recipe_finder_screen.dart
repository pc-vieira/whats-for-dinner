import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'recipe_detail_screen.dart';

class IntelligentRecipeFinderScreen extends StatefulWidget {
  final FirestoreService? firestoreService;
  final AuthService? authService;

  const IntelligentRecipeFinderScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });

  @override
  State<IntelligentRecipeFinderScreen> createState() =>
      _IntelligentRecipeFinderScreenState();
}

class _IntelligentRecipeFinderScreenState
    extends State<IntelligentRecipeFinderScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;
  List<Map<String, dynamic>> _suggestions = [];
  List<String> _expiringIngredients = [];
  bool _isLoading = true;
  String? _error;
  int _numGuests = 1;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Please sign in to get suggestions';
        });
      }
      return;
    }

    try {
      final suggestions = await _firestoreService.getSuggestedRecipes(userId);
      final expiringItems = await _firestoreService.getExpiringIngredients(
        userId,
      );
      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _expiringIngredients = expiringItems;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Error loading suggestions: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Smart Cooking',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
                  ),
                  const Text(
                    'Recipe Finder',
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
                  color: colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {},
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Search Bar
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search by ingredient or recipe...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 24),

          if (_expiringIngredients.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E242B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.psychology,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SMART INGREDIENT MATCH',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'We prioritized recipes using ingredients\nexpiring soon from your pantry.',
                    style: TextStyle(fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _expiringIngredients
                        .map((name) => _buildPill('$name (expires soon)', true))
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],

          const SizedBox(height: 24),

          // Guest Selector
          _buildGuestSelector(),
          const SizedBox(height: 32),

          // Best Matches Section
          const Text(
            'Best Matches',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          if (_suggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'No recipes found matching your pantry.',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                ),
              ),
            )
          else
            ..._suggestions.map((recipe) => _buildRecipeCard(recipe)),
        ],
      ),
    );
  }

  Widget _buildPill(String text, bool isWarning) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isWarning ? colorScheme.tertiary : colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: isWarning ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildGuestSelector() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(100),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.people_outline, color: colorScheme.primary),
              const SizedBox(width: 12),
              const Text(
                'Number of Guests',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Row(
            children: [
              _buildRoundButton(
                icon: Icons.remove,
                onPressed:
                    _numGuests > 1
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
    final colorScheme = Theme.of(context).colorScheme;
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
              color:
                  onPressed != null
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

  Widget _buildRecipeCard(Map<String, dynamic> recipe) {
    final colorScheme = Theme.of(context).colorScheme;
    final ingredients = recipe['ingredients'] as List<dynamic>? ?? [];

    // Determine if recipe uses any expiring ingredients
    bool hasExpiring = ingredients.any(
      (ing) => _expiringIngredients.any(
        (exp) =>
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
              : Colors.white.withAlpha(10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Premium Rounded Image
          Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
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
                  recipe['imageUrl'] ??
                      'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey.shade900,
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

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Priority Badge & Tags
                Row(
                  children: [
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
                          boxShadow: [
                            BoxShadow(
                              color: colorScheme.tertiary.withAlpha(100),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text(
                          'USE FIRST',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    Icon(
                      Icons.access_time,
                      color: Colors.grey.shade500,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${recipe['prepTime'] ?? 20} min',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.local_fire_department,
                      color: Colors.grey.shade500,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      recipe['category'] ?? 'Main',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  recipe['title'] ?? 'Unknown Recipe',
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
                      ? 'Perfect for using up items expiring soon!'
                      : 'Recommended based on your inventory.',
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
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            RecipeDetailScreen(
                              recipe: recipe,
                              numGuests: _numGuests,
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
                        children: [
                          Text(
                            'View Details',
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
