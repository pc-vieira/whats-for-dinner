import 'package:flutter/material.dart';

void main() {
  runApp(const WhatsForDinnerApp());
}

class WhatsForDinnerApp extends StatelessWidget {
  const WhatsForDinnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WhatsForDinner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8673A),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const PantryScreen(),
    );
  }
}

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final List<String> _ingredients = [];
  final TextEditingController _controller = TextEditingController();

  void _addIngredient() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _ingredients.add(text);
      _controller.clear();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🍽️ WhatsForDinner'),
        backgroundColor: const Color(0xFFE8673A),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A minha despensa',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('ingredientInput'),
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Ex: tomate, massa, frango...',
                      border: OutlineInputBorder(),
                      labelText: 'Adicionar ingrediente',
                    ),
                    onSubmitted: (_) => _addIngredient(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  key: const Key('addButton'),
                  onPressed: _addIngredient,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8673A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                  child: const Text('Adicionar'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_ingredients.isEmpty)
              const Center(
                child: Text(
                  'Ainda não tens ingredientes na despensa.',
                  key: Key('emptyMessage'),
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  key: const Key('ingredientList'),
                  itemCount: _ingredients.length,
                  itemBuilder: (context, index) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.kitchen,
                            color: Color(0xFFE8673A)),
                        title: Text(
                          _ingredients[index],
                          key: Key('ingredient_$index'),
                        ),
                        trailing: IconButton(
                          key: Key('delete_$index'),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.grey),
                          onPressed: () {
                            setState(() {
                              _ingredients.removeAt(index);
                            });
                          },
                        ),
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
}