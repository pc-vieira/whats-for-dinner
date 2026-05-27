import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/app_localizations.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key, this.firestoreService, this.authService});
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;
  List<String> _selectedAllergies = <String>[];
  bool _isLoading = true;

  final List<String> _availableAllergies = <String>[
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
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
    _loadAllergies();
  }

  Future<void> _loadAllergies() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      final Stream<List<String>> allergiesStream = _firestoreService
          .getUserAllergiesStream(userId);
      allergiesStream.first.then((List<String> allergies) {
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
    final String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      setState(() => _isLoading = true);
      await _firestoreService.updateUserAllergies(userId, _selectedAllergies);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('preferencesSaved'))));
        setState(() => _isLoading = false);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('preferences'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('preferences')),
        actions: <Widget>[
          IconButton(icon: const Icon(Icons.save), onPressed: _saveAllergies),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            context.tr('selectAllergies'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._availableAllergies.map((String allergy) {
            return CheckboxListTile(
              key: ValueKey<String>('allergy_checkbox_$allergy'),
              title: Text(context.tr(allergy)),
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
            key: const ValueKey<String>('save_preferences_button'),
            onPressed: _saveAllergies,
            child: Text(context.tr('savePreferences')),
          ),
        ],
      ),
    );
  }
}
