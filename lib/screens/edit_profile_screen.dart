import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:camera/camera.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/camera_service.dart';
import '../services/firestore_service.dart';
import '../camera_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.authService,
    required this.firestoreService,
    this.cameraService,
  });
  final AuthService authService;
  final FirestoreService firestoreService;
  final CameraService? cameraService;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  late final CameraService _cameraService;

  String? _photoURL;
  bool _isLoading = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _cameraService = widget.cameraService ?? RealCameraService();
    final User? user = widget.authService.currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
      _loadLocalPhoto(user.uid);
    }
  }

  Future<void> _loadLocalPhoto(String uid) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? localPhoto = prefs.getString('profile_pic_$uid');
    if (localPhoto == null) {
      try {
        final Map<String, dynamic>? profile = await widget.firestoreService
            .getUserProfile(uid);
        if (profile != null && profile['photoURL'] != null) {
          localPhoto = profile['photoURL'] as String;
          await prefs.setString('profile_pic_$uid', localPhoto);
        }
      } catch (e) {
        debugPrint('Failed to load profile picture from database: $e');
      }
    }
    if (mounted) {
      setState(() {
        _photoURL = localPhoto ?? widget.authService.currentUser?.photoURL;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool fromCamera) async {
    try {
      String? path;
      if (fromCamera) {
        final List<CameraDescription> cameras = await availableCameras();
        if (!mounted) return;
        path = await Navigator.of(context).push<String?>(
          MaterialPageRoute<String?>(
            builder: (BuildContext context) => CameraScreen(cameras: cameras),
          ),
        );
      } else {
        path = await _cameraService.pickFromGallery();
      }

      if (path != null) {
        if (!path.startsWith('data:image')) {
          final XFile file = XFile(path);
          final Uint8List bytes = await file.readAsBytes();
          final String base64Str = base64Encode(bytes);
          path = 'data:image/png;base64,$base64Str';
        }
        setState(() {
          _photoURL = path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(false);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _nameError = 'Display name is required';
      });
      return;
    } else {
      setState(() {
        _nameError = null;
      });
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final User? user = widget.authService.currentUser;
      if (user != null) {
        // If the photo URL is a massive data URL (Base64), save it locally instead to prevent Firebase limits
        String? firebasePhotoUrl = _photoURL;
        if (_photoURL != null && _photoURL!.length > 1000) {
          final SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('profile_pic_${user.uid}', _photoURL!);
          firebasePhotoUrl = null; // Do not send large string to Firebase
        } else if (_photoURL != null) {
          final SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('profile_pic_${user.uid}', _photoURL!);
        }

        // Update database with display name and photoURL
        await widget.firestoreService.updateUserProfile(
          user.uid,
          displayName: _nameController.text.trim(),
          photoURL: _photoURL,
        );

        await widget.authService.updateProfile(
          displayName: _nameController.text.trim(),
          photoURL: firebasePhotoUrl,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully')),
          );
          Navigator.pop(context, true); // Return true indicating update
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to update profile: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showChangePasswordDialog() {
    final TextEditingController currentPasswordController =
        TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController =
        TextEditingController();

    // Capture the outer widget context before opening the dialog.
    // The dialog builder's own BuildContext (dialogContext) is only valid while
    // the dialog is open; using it after Navigator.pop() would silently swallow
    // any errors because dialogContext.mounted becomes false immediately.
    final BuildContext outerContext = context;

    showDialog<void>(
      context: outerContext,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('current_password_field'),
                  controller: currentPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                ),
                TextField(
                  key: const ValueKey<String>('new_password_field'),
                  controller: newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New Password'),
                ),
                TextField(
                  key: const ValueKey<String>('confirm_password_field'),
                  controller: confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const ValueKey<String>('save_password_button'),
              onPressed: () async {
                final String currentPassword = currentPasswordController.text;
                final String newPassword = newPasswordController.text;
                final String confirmPassword = confirmPasswordController.text;

                if (currentPassword.isEmpty ||
                    newPassword.isEmpty ||
                    confirmPassword.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('All fields are required')),
                  );
                  return;
                }

                if (newPassword != confirmPassword) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('New passwords do not match')),
                  );
                  return;
                }

                Navigator.pop(dialogContext); // Close dialog

                setState(() {
                  _isLoading = true;
                });

                try {
                  await widget.authService.changePassword(
                    currentPassword: currentPassword,
                    newPassword: newPassword,
                  );
                  if (outerContext.mounted) {
                    ScaffoldMessenger.of(outerContext).showSnackBar(
                      const SnackBar(
                        content: Text('Password changed successfully'),
                      ),
                    );
                  }
                } catch (e) {
                  if (outerContext.mounted) {
                    ScaffoldMessenger.of(outerContext).showSnackBar(
                      SnackBar(content: Text('Failed to change password: $e')),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAvatar() {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    Widget avatarContent;
    if (_photoURL != null && _photoURL!.isNotEmpty) {
      if (_photoURL!.startsWith('data:image')) {
        // Remove the data URI scheme prefix for memory image
        final String base64String = _photoURL!.split(',').last;
        avatarContent = Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) =>
                  Icon(Icons.person, size: 60, color: colorScheme.primary),
        );
      } else if (_photoURL!.startsWith('http') ||
          _photoURL!.startsWith('blob:')) {
        avatarContent = Image.network(
          _photoURL!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) =>
                  Icon(Icons.person, size: 60, color: colorScheme.primary),
        );
      } else if (kIsWeb) {
        avatarContent = Icon(
          Icons.person,
          size: 60,
          color: colorScheme.primary,
        );
      } else {
        avatarContent = Image.file(
          File(_photoURL!),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) =>
                  Icon(Icons.person, size: 60, color: colorScheme.primary),
        );
      }
    } else {
      avatarContent = Icon(Icons.person, size: 60, color: colorScheme.primary);
    }

    return Stack(
      alignment: Alignment.bottomRight,
      children: <Widget>[
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: colorScheme.primary.withAlpha(30),
            shape: BoxShape.circle,
            border: Border.all(color: colorScheme.primary, width: 2),
          ),
          child: ClipOval(child: avatarContent),
        ),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
            border: Border.all(
              color: Theme.of(context).scaffoldBackgroundColor,
              width: 3,
            ),
          ),
          child: IconButton(
            icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
            onPressed: _showImagePickerOptions,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(8),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const SizedBox(height: 20),
              _buildAvatar(),
              const SizedBox(height: 40),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Username',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                key: const ValueKey<String>('change_password_button'),
                onPressed: _showChangePasswordDialog,
                child: const Text('Change Password'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey<String>('save_profile_button'),
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
