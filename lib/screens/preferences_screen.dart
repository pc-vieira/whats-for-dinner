import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  List<String> _selectedAllergies = [];
  bool _isLoading = true;

  final List<String> _availableAllergies = [
    'Peanuts',
    'Dairy',
    'Eggs',
    'Gluten',
    'Fish',
    'Shellfish',
    'Soy',
    'Tree Nuts',
    'Sesame',
    'Wheat',
  ];

  @override
  void initState() {
    super.initState();
    _loadAllergies();
  }

  Future<void> _loadAllergies() async {
    final userId = _authService.currentUser?.uid;
    if (userId != null) {
      final allergiesStream = _firestoreService.getUserAllergiesStream(userId);
      allergiesStream.first.then((allergies) {
        if (mounted) {
          setState(() {
            _selectedAllergies = allergies;
            _isLoading = false;
          });
        }
      });
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveAllergies() async {
    final userId = _authService.currentUser?.uid;
    if (userId != null) {
      setState(() => _isLoading = true);
      await _firestoreService.updateUserAllergies(userId, _selectedAllergies);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferences saved successfully')),
        );
        setState(() => _isLoading = false);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Preferences'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preferences'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveAllergies,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Select your allergies so we can filter recipes for you:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._availableAllergies.map((allergy) {
            return CheckboxListTile(
              title: Text(allergy),
              value: _selectedAllergies.contains(allergy),
              onChanged: (bool? value) {
                setState(() {
                  if (value == true) {
                    _selectedAllergies.add(allergy);
                  } else {
                    _selectedAllergies.remove(allergy);
                  }
                });
              },
            );
          }),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saveAllergies,
            child: const Text('Save Preferences'),
          ),
        ],
      ),
    );
  }
}
