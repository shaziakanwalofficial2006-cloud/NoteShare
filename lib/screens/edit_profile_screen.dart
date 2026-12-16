
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../services/profile_photo_service.dart';
import '../utils/app_error_messages.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _programController = TextEditingController();

  static const List<String> _semesters = [
    '1st Semester',
    '2nd Semester',
    '3rd Semester',
    '4th Semester',
    '5th Semester',
    '6th Semester',
    '7th Semester',
    '8th Semester',
  ];

  String _selectedSemester = '5th Semester';

  File? _selectedImage;
  String? _photoURL;

  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  final Color primary = const Color(0xFF2563EB);

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    _nameController.text = user?.displayName ?? '';
    _photoURL = user?.photoURL;

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted || !doc.exists) return;

      final data = doc.data()!;
      final savedSemester = data['semester']?.toString() ?? '';

      setState(() {
        _programController.text =
            data['program'] ?? 'BS Computer Science';

        _selectedSemester = _semesters.contains(savedSemester)
            ? savedSemester
            : '5th Semester';

        _photoURL = data['photoURL'] ?? user.photoURL;
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        AppErrorMessages.getMessage(
          e,
          action: 'load your profile',
        ),
      );

      setState(() {
        _programController.text = 'BS Computer Science';
        _selectedSemester = '5th Semester';
      });
    }

    if (_programController.text.isEmpty) {
      _programController.text = 'BS Computer Science';
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = File(image.path);
      });
    } catch (e) {
      _showMessage(
        AppErrorMessages.getMessage(
          e,
          action: 'select your profile picture',
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      String? updatedPhotoURL = _photoURL;

      // Upload selected photo first.
      if (_selectedImage != null) {
        setState(() {
          _isUploadingPhoto = true;
        });

        updatedPhotoURL = await ProfilePhotoService.uploadPhoto(
          _selectedImage!.path,
        );

        await user.updatePhotoURL(updatedPhotoURL);

        if (!mounted) return;

        setState(() {
          _isUploadingPhoto = false;
          _photoURL = updatedPhotoURL;
        });
      }

      final name = _nameController.text.trim();
      final program = _programController.text.trim();
      final semester = _selectedSemester;

      await user.updateDisplayName(name);

      // Save private and public profile information together.
      final batch = FirebaseFirestore.instance.batch();

      final privateProfileRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      final publicProfileRef = FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid);

      batch.set(
        privateProfileRef,
        {
          'uid': user.uid,
          'displayName': name,
          'email': user.email,
          'photoURL': updatedPhotoURL,
          'program': program,
          'semester': semester,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Only public information is saved here.
      batch.set(
        publicProfileRef,
        {
          'displayName': name,
          'photoURL': updatedPhotoURL,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      await user.reload();

      if (!mounted) return;

      _showMessage('Profile updated successfully!');

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        AppErrorMessages.getMessage(
          e,
          action: 'update your profile',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isUploadingPhoto = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _programController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 15),

              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: primary.withValues(alpha: 0.12),
                    backgroundImage: _selectedImage != null
                        ? FileImage(_selectedImage!)
                        : (_photoURL != null && _photoURL!.isNotEmpty
                        ? NetworkImage(_photoURL!)
                        : null) as ImageProvider?,
                    child: _selectedImage == null &&
                        (_photoURL == null || _photoURL!.isEmpty)
                        ? Icon(
                      Icons.person,
                      size: 70,
                      color: primary,
                    )
                        : null,
                  ),
                  Material(
                    color: primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _isSaving ? null : _pickImage,
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              TextButton.icon(
                onPressed: _isSaving ? null : _pickImage,
                icon: const Icon(Icons.photo_library),
                label: const Text('Choose Profile Picture'),
              ),

              const SizedBox(height: 25),

              _buildField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person_outline,
              ),

              const SizedBox(height: 16),

              TextFormField(
                initialValue: user?.email ?? '',
                readOnly: true,
                decoration: _decoration(
                  'Email Address',
                  Icons.email_outlined,
                ),
              ),

              const SizedBox(height: 16),

              _buildField(
                controller: _programController,
                label: 'Program',
                icon: Icons.school_outlined,
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _selectedSemester,
                decoration: _decoration(
                  'Semester',
                  Icons.menu_book_outlined,
                ),
                items: _semesters.map((semester) {
                  return DropdownMenuItem<String>(
                    value: semester,
                    child: Text(semester),
                  );
                }).toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                  if (value != null) {
                    setState(() {
                      _selectedSemester = value;
                    });
                  }
                },
                validator: (value) {
                  if (value == null || !_semesters.contains(value)) {
                    return 'Please select a valid semester';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 28),

              if (_isUploadingPhoto)
                const Padding(
                  padding: EdgeInsets.only(bottom: 15),
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 8),
                      Text('Uploading profile picture...'),
                    ],
                  ),
                ),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text(
                    'SAVE PROFILE',
                    style: TextStyle(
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      decoration: _decoration(label, icon),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter $label';
        }
        return null;
      },
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primary),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
