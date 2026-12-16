
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/supabase_storage_service.dart';
import '../utils/app_error_messages.dart';

class UploadNoteScreen extends StatefulWidget {
  const UploadNoteScreen({super.key});

  @override
  State<UploadNoteScreen> createState() => _UploadNoteScreenState();
}

class _UploadNoteScreenState extends State<UploadNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  PlatformFile? _selectedFile;
  String _semester = '5th Semester';
  bool _isUploading = false;

  static const String _supabasePublishableKey =
      'sb_publishable_pBu2vBTD6GzeDxP5mL-aWg_1CHmXTIV';

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectFile() async {
    if (_isUploading) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'ppt',
          'pptx',
          'xls',
          'xlsx',
          'txt',
          'jpg',
        ],
        allowMultiple: false,
        withData: false,
      );

      if (!mounted || result == null || result.files.isEmpty) return;

      setState(() {
        _selectedFile = result.files.single;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File selected: ${result.files.single.name}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'select your file',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _submitNote() async {
    if (_isUploading) return;
    if (!_formKey.currentState!.validate()) return;

    final file = _selectedFile;

    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please choose a file first.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in before uploading a note.'),
        ),
      );
      return;
    }

    final uploaderName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : user.email?.split('@').first ?? 'Student';

    setState(() => _isUploading = true);

    var fileUploaded = false;

    try {
      // Step 1: Upload file to Supabase Storage.
      final storagePath = await SupabaseStorageService.uploadPdf(
        pdf: file,
        supabasePublishableKey: _supabasePublishableKey,
      );

      fileUploaded = true;

      // Step 2: Save note details in Firestore.
      final extension = file.extension?.toLowerCase() ??
          file.name.split('.').last.toLowerCase();

      await FirebaseFirestore.instance.collection('notes').add({
        'title': _titleController.text.trim(),
        'subject': _subjectController.text.trim(),
        'semester': _semester,
        'description': _descriptionController.text.trim(),
        'fileName': file.name,
        'fileType': extension,
        'storagePath': storagePath,
        'userId': user.uid,
        'uploaderName': uploaderName,
        'uploadedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      final fileType = extension.toUpperCase();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$fileType uploaded successfully!\n${file.name}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );

      _formKey.currentState!.reset();
      _titleController.clear();
      _subjectController.clear();
      _descriptionController.clear();

      setState(() {
        _selectedFile = null;
        _semester = '5th Semester';
      });
    } catch (e) {
      if (!mounted) return;

      final message = fileUploaded
          ? 'Your file was uploaded, but its note details could not be saved. Please contact support before uploading it again.'
          : AppErrorMessages.getMessage(
        e,
        action: 'upload your note',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 7),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.cloud_upload_outlined,
              size: 65,
              color: Color(0xFF2563EB),
            ),
            const SizedBox(height: 12),
            const Text(
              'Share Your Study Notes',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add details about your study material below.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 28),

            TextFormField(
              controller: _titleController,
              enabled: !_isUploading,
              decoration: _decoration('Note Title', Icons.title),
              validator: (value) =>
              value == null || value.trim().isEmpty
                  ? 'Please enter a note title'
                  : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _subjectController,
              enabled: !_isUploading,
              decoration: _decoration('Subject Name', Icons.subject),
              validator: (value) =>
              value == null || value.trim().isEmpty
                  ? 'Please enter the subject name'
                  : null,
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _semester,
              decoration: _decoration(
                'Semester',
                Icons.school_outlined,
              ),
              items: const [
                '1st Semester',
                '2nd Semester',
                '3rd Semester',
                '4th Semester',
                '5th Semester',
                '6th Semester',
                '7th Semester',
                '8th Semester',
              ].map((semester) {
                return DropdownMenuItem<String>(
                  value: semester,
                  child: Text(semester),
                );
              }).toList(),
              onChanged: _isUploading
                  ? null
                  : (value) {
                if (value != null) {
                  setState(() => _semester = value);
                }
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              enabled: !_isUploading,
              maxLines: 4,
              decoration: _decoration(
                'Description',
                Icons.description_outlined,
              ),
              validator: (value) =>
              value == null || value.trim().isEmpty
                  ? 'Please enter a short description'
                  : null,
            ),
            const SizedBox(height: 18),

            OutlinedButton.icon(
              onPressed: _isUploading ? null : _selectFile,
              icon: const Icon(Icons.attach_file),
              label: Text(
                _selectedFile == null
                    ? 'Choose Document or Image'
                    : _selectedFile!.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _isUploading ? null : _submitNote,
              icon: _isUploading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.cloud_upload),
              label: Text(
                _isUploading ? 'Uploading...' : 'Submit Note',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
