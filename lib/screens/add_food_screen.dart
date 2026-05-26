import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../camera_screen.dart';
import '../models/food.dart';
import '../services/app_localizations.dart';
import '../services/camera_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class AddFoodScreen extends StatefulWidget {
  AddFoodScreen({
    super.key,
    this.foodToEdit,
    CameraService? cameraService,
    this.firestoreService,
    this.authService,
  }) : cameraService = cameraService ?? RealCameraService();
  final Food? foodToEdit;
  final CameraService cameraService;
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );
  final TextEditingController _thresholdController = TextEditingController(
    text: '0',
  );
  final TextEditingController _servingSizeController = TextEditingController();
  final TextEditingController _dinnerPrepController = TextEditingController();
  String _selectedUnit = 'items';
  String _selectedCategory = 'Other';
  final List<String> _units = <String>[
    'items',
    'g',
    'kg',
    'ml',
    'L',
    'cups',
    'tbsp',
    'tsp',
    'oz',
    'lb',
    'slices',
    'pieces',
    'cans',
    'packs',
    'servings',
  ];
  final List<String> _categories = <String>[
    'Dairy',
    'Grains',
    'Vegetables',
    'Meat',
    'Fruits',
    'Other',
  ];
  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  String? _photoPath;
  DateTime? _expirationDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();

    if (widget.foodToEdit != null) {
      _nameController.text = widget.foodToEdit!.name;
      _descriptionController.text = widget.foodToEdit!.description;
      _quantityController.text = widget.foodToEdit!.quantity?.toString() ?? '1';
      _selectedUnit = widget.foodToEdit!.unit ?? 'items';
      _selectedCategory = widget.foodToEdit!.category ?? 'Other';
      _thresholdController.text =
          widget.foodToEdit!.minThreshold?.toString() ?? '0';
      _servingSizeController.text =
          widget.foodToEdit!.servingSize?.toString() ?? '';
      _dinnerPrepController.text =
          widget.foodToEdit!.dinnerPrep?.toString() ?? '';
      _photoPath = widget.foodToEdit!.photoPath;
      _expirationDate = widget.foodToEdit!.expirationDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _quantityController.dispose();
    _thresholdController.dispose();
    _servingSizeController.dispose();
    _dinnerPrepController.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (!mounted) return;
      final String? photoPath = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (BuildContext context) => CameraScreen(cameras: cameras),
        ),
      );
      if (photoPath != null && mounted) {
        setState(() {
          _photoPath = photoPath;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error taking photo: $e')));
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final String? photoPath = await widget.cameraService.pickFromGallery();
      if (photoPath != null) {
        setState(() {
          _photoPath = photoPath;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking photo: $e')));
    }
  }

  Future<void> _selectExpirationDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 3)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (pickedDate != null) {
      setState(() {
        _expirationDate = pickedDate;
      });
    }
  }

  Future<void> _saveFood() async {
    if (!_formKey.currentState!.validate()) return;

    final String? userId = _authService.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('pleaseSignIn'))));
      }
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final double quantity = double.tryParse(_quantityController.text) ?? 1.0;
    final double? servingSize = double.tryParse(_servingSizeController.text);
    final double? dinnerPrep = double.tryParse(_dinnerPrepController.text);
 
    final Food food = Food(
      id: widget.foodToEdit?.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      photoPath: _photoPath,
      userId: userId,
      createdAt: widget.foodToEdit?.createdAt,
      expirationDate: _expirationDate,
      quantity: quantity,
      unit: _selectedUnit,
      minThreshold: double.tryParse(_thresholdController.text) ?? 0.0,
      category: _selectedCategory,
      servingSize: servingSize,
      dinnerPrep: dinnerPrep,
    );

    try {
      if (widget.foodToEdit != null) {
        final String? foodId = widget.foodToEdit!.id;
        if (foodId == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.tr('foodIdMissing'))),
            );
          }
          setState(() {
            _isSaving = false;
          });
          return;
        }
        await _firestoreService.updateFood(userId, foodId, food.toMap());
      } else {
        await _firestoreService.addFood(userId, food.toMap());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
      setState(() {
        _isSaving = false;
      });
      return;
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.foodToEdit != null
              ? context.tr('editFood')
              : context.tr('addNewFood'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildPhotoSection(),
              const SizedBox(height: 24),
              TextFormField(
                key: const ValueKey<String>('food_name_field'),
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: context.tr('foodName'),
                  hintText: context.tr('foodNameHint'),
                  prefixIcon: const Icon(Icons.restaurant),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.tr('foodNameRequired');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('quantity'),
                        prefixIcon: const Icon(Icons.numbers),
                      ),
                      validator: (String? value) {
                        if (value == null || double.tryParse(value) == null) {
                          return context.tr('invalidNumber');
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      key: const ValueKey<String>('unit_dropdown'),
                      isExpanded: true,
                      initialValue: _selectedUnit,
                      decoration: InputDecoration(
                        labelText: context.tr('unit'),
                      ),
                      items: _units.map((String unit) {
                        return DropdownMenuItem<String>(
                          value: unit,
                          child: Text(context.tr(unit)),
                        );
                      }).toList(),
                      onChanged: (String? value) {
                        if (value != null) {
                          setState(() {
                            _selectedUnit = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _thresholdController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('minThreshold'),
                        prefixIcon: const Icon(
                          Icons.notifications_active_outlined,
                        ),
                        hintText: context.tr('autoRefillLimit'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: context.tr('category'),
                      ),
                      items: _categories.map((String cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(context.tr(cat)),
                        );
                      }).toList(),
                      onChanged: (String? value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey<String>('serving_size_input'),
                      controller: _servingSizeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('servingSize'),
                        prefixIcon: const Icon(Icons.room_service_outlined),
                      ),
                      validator: (String? value) {
                        if (value != null && value.isNotEmpty) {
                          final double? val = double.tryParse(value);
                          if (val == null || val <= 0) {
                            return 'Enter a positive number';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey<String>('dinner_prep_input'),
                      controller: _dinnerPrepController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('dinnerPrep'),
                        prefixIcon: const Icon(Icons.restaurant_outlined),
                      ),
                      validator: (String? value) {
                        if (value != null && value.isNotEmpty) {
                          final double? val = double.tryParse(value);
                          if (val == null || val <= 0) {
                            return 'Enter a positive number';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _selectExpirationDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('expirationDateOptional'),
                    prefixIcon: const Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _expirationDate == null
                        ? context.tr('noDateSelected')
                        : '${_expirationDate!.year}-${_expirationDate!.month.toString().padLeft(2, '0')}-${_expirationDate!.day.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: _expirationDate == null
                          ? Colors.grey.shade600
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey<String>('food_description_field'),
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: context.tr('description'),
                  hintText: context.tr('describeMeal'),
                  prefixIcon: const Icon(Icons.description),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                key: const ValueKey<String>('save_food_button'),
                onPressed: _isSaving ? null : _saveFood,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving ? context.tr('saving') : context.tr('saveFood'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.tr('photo'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          key: const ValueKey<String>('photo_preview'),
          onTap: _photoPath != null ? _pickFromGallery : _takePhoto,
          child: Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _photoPath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: kIsWeb && _photoPath!.startsWith('data:')
                        ? Image.memory(
                            base64Decode(_photoPath!.split(',').last),
                            fit: BoxFit.cover,
                          )
                        : Image.file(File(_photoPath!), fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.camera_alt,
                        size: 48,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('tapToTakePhoto'),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            ElevatedButton.icon(
              key: const ValueKey<String>('take_photo_button'),
              onPressed: _takePhoto,
              icon: const Icon(Icons.camera_alt),
              label: Text(context.tr('takePhoto')),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              key: const ValueKey<String>('gallery_button'),
              onPressed: _pickFromGallery,
              icon: const Icon(Icons.photo_library),
              label: Text(context.tr('gallery')),
            ),
          ],
        ),
      ],
    );
  }
}
