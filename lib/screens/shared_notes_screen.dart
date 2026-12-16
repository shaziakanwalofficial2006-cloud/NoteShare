
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/supabase_storage_service.dart';
import '../utils/app_error_messages.dart';
import 'uploader_profile_screen.dart';

class SharedNotesScreen extends StatefulWidget {
  const SharedNotesScreen({super.key});

  @override
  State<SharedNotesScreen> createState() => _SharedNotesScreenState();
}

class _SharedNotesScreenState extends State<SharedNotesScreen> {
  static const Color primary = Color(0xFF2563EB);

  static const String supabasePublishableKey =
      'sb_publishable_pBu2vBTD6GzeDxP5mL-aWg_1CHmXTIV';

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _notesStream;

  String _searchQuery = '';
  String _selectedSemester = 'All';

  int? _semesterNumber(dynamic value) {
    if (value == null) return null;

    final match = RegExp(r'\d+').firstMatch(value.toString().trim());
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  @override
  void initState() {
    super.initState();

    _notesStream =
        FirebaseFirestore.instance.collection('notes').snapshots();
  }

  String _formatUploadDate(dynamic uploadedAt) {
    if (uploadedAt == null) return 'Unknown date';

    DateTime date;

    if (uploadedAt is Timestamp) {
      date = uploadedAt.toDate();
    } else if (uploadedAt is DateTime) {
      date = uploadedAt;
    } else {
      return 'Unknown date';
    }

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _defaultAvatar() {
    return const CircleAvatar(
      radius: 23,
      backgroundColor: Color(0xFFE8F0FF),
      child: Icon(
        Icons.person,
        color: primary,
        size: 28,
      ),
    );
  }

  Widget _buildUploaderAvatar(String userId) {
    if (userId.isEmpty) return _defaultAvatar();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final photoURL =
            snapshot.data?.data()?['photoURL']?.toString() ?? '';

        if (photoURL.isEmpty) return _defaultAvatar();

        return CircleAvatar(
          radius: 23,
          backgroundColor: const Color(0xFFE8F0FF),
          backgroundImage: NetworkImage(photoURL),
          onBackgroundImageError: (exception, stackTrace) {},
        );
      },
    );
  }

  Future<void> _toggleFavorite({
    required String noteId,
    required Map<String, dynamic> data,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);

    final favoriteRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(noteId);

    try {
      bool addedToFavorites = false;

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final favoriteSnapshot = await transaction.get(favoriteRef);

        if (favoriteSnapshot.exists) {
          transaction.delete(favoriteRef);
          addedToFavorites = false;
        } else {
          transaction.set(favoriteRef, {
            'noteId': noteId,
            'title': data['title']?.toString() ?? 'Untitled',
            'subject': data['subject']?.toString() ?? 'Not specified',
            'semester': data['semester']?.toString() ?? 'Not specified',
            'description': data['description']?.toString() ?? '',
            'fileName': data['fileName']?.toString() ?? 'Unknown file',
            'storagePath': data['storagePath']?.toString() ?? '',
            'uploaderName':
            data['uploaderName']?.toString() ?? 'Student',
            'uploadedAt': data['uploadedAt'],
            'savedAt': FieldValue.serverTimestamp(),
          });

          addedToFavorites = true;
        }
      });

      if (!mounted) return;

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            addedToFavorites
                ? 'Added to Favorites!'
                : 'Removed from Favorites.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Favorite update error: $e');

      if (!mounted) return;

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'update Favorites',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openNote({
    required String noteId,
    required String storagePath,
    required String fileName,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(minutes: 2),
        content: Row(
          children: [
            SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 14),
            Text('Opening file...'),
          ],
        ),
      ),
    );

    try {
      await SupabaseStorageService.openNote(
        noteId: noteId,
        storagePath: storagePath,
        fileName: fileName,
        supabasePublishableKey: supabasePublishableKey,
      );

      if (!mounted) return;

      messenger.hideCurrentSnackBar();
    } catch (e) {
      debugPrint('Open note error: $e');

      if (!mounted) return;

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'open the file',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _downloadNote({
    required String noteId,
    required String storagePath,
    required String fileName,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(minutes: 2),
        content: Row(
          children: [
            SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 14),
            Text('Downloading file...'),
          ],
        ),
      ),
    );

    String? errorMessage;
    bool downloadSuccessful = false;

    try {
      await SupabaseStorageService.downloadNote(
        noteId: noteId,
        storagePath: storagePath,
        fileName: fileName,
        supabasePublishableKey: supabasePublishableKey,
      ).timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw Exception(
            'Download timed out. Please check your internet connection and try again.',
          );
        },
      );

      downloadSuccessful = true;

      try {
        await FirebaseFirestore.instance
            .collection('notes')
            .doc(noteId)
            .update({
          'downloadCount': FieldValue.increment(1),
        }).timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('Could not update download count: $e');
      }
    } catch (e) {
      debugPrint('Download note error: $e');

      errorMessage = AppErrorMessages.getMessage(
        e,
        action: 'download the file',
      );
    } finally {
      if (mounted) {
        messenger.hideCurrentSnackBar();
      }
    }

    if (!mounted) return;

    if (downloadSuccessful) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'File saved successfully! Check your Downloads folder.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            errorMessage ?? 'Download failed. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _saveNoteOffline({
    required String noteId,
    required String storagePath,
    required String fileName,
    required String title,
    required String subject,
    required String semester,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    if (storagePath.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('File information is unavailable.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    bool loadingShown = false;
    String? resultMessage;
    Color resultColor = Colors.red;

    try {
      // First check whether this note is already saved locally.
      final alreadySaved =
      await SupabaseStorageService.isNoteSavedOffline(noteId)
          .timeout(const Duration(seconds: 5));

      if (alreadySaved) {
        resultMessage = 'This note is already saved offline.';
        resultColor = Colors.blue;
      } else {
        // Check internet before displaying the loading spinner.
        try {
          final result = await InternetAddress.lookup('example.com')
              .timeout(const Duration(seconds: 3));

          if (result.isEmpty || result.first.rawAddress.isEmpty) {
            throw const SocketException('No internet connection');
          }
        } on SocketException {
          throw Exception(
            'No internet connection. Please connect and try again.',
          );
        } on TimeoutException {
          throw Exception(
            'No internet connection. Please connect and try again.',
          );
        }

        if (!mounted) return;

        // Show loading only after the internet check succeeds.
        messenger.showSnackBar(
          const SnackBar(
            duration: Duration(minutes: 2),
            content: Row(
              children: [
                SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 14),
                Text('Saving note for offline use...'),
              ],
            ),
          ),
        );

        loadingShown = true;

        await SupabaseStorageService.saveNoteOffline(
          noteId: noteId,
          storagePath: storagePath,
          fileName: fileName,
          supabasePublishableKey: supabasePublishableKey,
          title: title,
          subject: subject,
          semester: semester,
        ).timeout(
          const Duration(seconds: 45),
          onTimeout: () {
            throw Exception(
              'Saving timed out. Please check your internet connection and try again.',
            );
          },
        );

        resultMessage = 'Note saved for offline use successfully!';
        resultColor = Colors.green;
      }
    } catch (e) {
      debugPrint('Save offline error: $e');

      resultMessage = AppErrorMessages.getMessage(
        e,
        action: 'save the note offline',
      );

      resultColor = Colors.red;
    } finally {
      // Hide only the loading indicator, not the final result message.
      if (mounted && loadingShown) {
        messenger.hideCurrentSnackBar();
      }
    }

    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          resultMessage,
        ),
        backgroundColor: resultColor,
      ),
    );
  }

  void _showDetails(Map<String, dynamic> data) {
    final title = data['title']?.toString() ?? 'Untitled';
    final subject = data['subject']?.toString() ?? 'Not specified';
    final semester = data['semester']?.toString() ?? 'Not specified';
    final description =
        data['description']?.toString() ?? 'No description';
    final fileName = data['fileName']?.toString() ?? 'Unknown file';
    final uploaderName =
        data['uploaderName']?.toString() ?? 'Student';
    final uploadDate = _formatUploadDate(data['uploadedAt']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Note Details',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 20),
                _detailItem('Title', title),
                _detailItem('Subject', subject),
                _detailItem('Semester', semester),
                _detailItem('File Name', fileName),
                _detailItem('Uploaded By', uploaderName),
                _detailItem('Upload Date', uploadDate),
                _detailItem('Description', description),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploaderRow({
    required String userId,
    required String uploaderName,
    required String uploadDate,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: userId.isEmpty
          ? null
          : () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UploaderProfileScreen(
              userId: userId,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            _buildUploaderAvatar(userId),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    uploaderName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Uploaded: $uploadDate',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 15,
              color: primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard({
    required String noteId,
    required Map<String, dynamic> data,
  }) {
    final title = data['title']?.toString() ?? 'Untitled';
    final subject = data['subject']?.toString() ?? 'Not specified';
    final semester = data['semester']?.toString() ?? 'Not specified';
    final description =
        data['description']?.toString() ?? 'No description';
    final fileName = data['fileName']?.toString() ?? 'Unknown file';
    final storagePath = data['storagePath']?.toString() ?? '';
    final userId = data['userId']?.toString() ?? '';
    final uploaderName =
        data['uploaderName']?.toString() ?? 'Student';
    final uploadDate = _formatUploadDate(data['uploadedAt']);

    final currentUser = FirebaseAuth.instance.currentUser;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F0FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.description,
                    color: primary,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Subject: $subject'),
            const SizedBox(height: 6),
            Text('Semester: $semester'),
            const SizedBox(height: 6),
            Text(
              'File: $fileName',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            const Divider(height: 25),
            _buildUploaderRow(
              userId: userId,
              uploaderName: uploaderName,
              uploadDate: uploadDate,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showDetails(data),
                icon: const Icon(Icons.info_outline),
                label: const Text('View Details'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: const BorderSide(color: primary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: storagePath.isEmpty
                        ? null
                        : () {
                      _openNote(
                        noteId: noteId,
                        storagePath: storagePath,
                        fileName: fileName,
                      );
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: storagePath.isEmpty
                        ? null
                        : () {
                      _downloadNote(
                        noteId: noteId,
                        storagePath: storagePath,
                        fileName: fileName,
                      );
                    },
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Download'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: storagePath.isEmpty
                    ? null
                    : () {
                  _saveNoteOffline(
                    noteId: noteId,
                    storagePath: storagePath,
                    fileName: fileName,
                    title: title,
                    subject: subject,
                    semester: semester,
                  );
                },
                icon: const Icon(Icons.download_for_offline),
                label: const Text('Save Offline'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: const BorderSide(color: primary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (currentUser != null) ...[
              const SizedBox(height: 10),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser.uid)
                    .collection('favorites')
                    .doc(noteId)
                    .snapshots(),
                builder: (context, favoriteSnapshot) {
                  final isFavorite =
                      favoriteSnapshot.data?.exists ?? false;

                  return SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: favoriteSnapshot.connectionState ==
                          ConnectionState.waiting
                          ? null
                          : () {
                        _toggleFavorite(
                          noteId: noteId,
                          data: data,
                        );
                      },
                      icon: Icon(
                        isFavorite
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                      ),
                      label: Text(
                        isFavorite
                            ? 'Remove from Favorites'
                            : 'Add to Favorites',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                        isFavorite ? Colors.green : primary,
                        side: BorderSide(
                          color: isFavorite ? Colors.green : primary,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(
        child: Text('Please log in to view shared notes.'),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search notes by title or subject...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: primary,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedSemester,
              decoration: InputDecoration(
                labelText: 'Filter by semester',
                prefixIcon: const Icon(
                  Icons.school,
                  color: primary,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: 'All',
                  child: Text('All Semesters'),
                ),
                ...List.generate(8, (index) {
                  final semester = (index + 1).toString();

                  return DropdownMenuItem(
                    value: semester,
                    child: Text(
                      '$semester${_ordinalSuffix(index + 1)} Semester',
                    ),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedSemester = value ?? 'All';
                });
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _notesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Could not load shared notes. Please try again.',
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text('No shared notes available.'),
                  );
                }

                final notes = snapshot.data!.docs.where((doc) {
                  return doc.data()['userId'] != currentUser.uid;
                }).toList();

                notes.sort((a, b) {
                  final aDate = a.data()['uploadedAt'];
                  final bDate = b.data()['uploadedAt'];

                  final aTime = aDate is Timestamp
                      ? aDate.millisecondsSinceEpoch
                      : 0;

                  final bTime = bDate is Timestamp
                      ? bDate.millisecondsSinceEpoch
                      : 0;

                  return bTime.compareTo(aTime);
                });

                final filteredNotes = notes.where((doc) {
                  final data = doc.data();

                  final title =
                  (data['title'] ?? '').toString().toLowerCase();

                  final subject =
                  (data['subject'] ?? '').toString().toLowerCase();

                  final matchesSearch =
                      title.contains(_searchQuery) ||
                          subject.contains(_searchQuery);

                  final noteSemester = _semesterNumber(data['semester']);
                  final selectedSemester =
                  int.tryParse(_selectedSemester);

                  final matchesSemester =
                      _selectedSemester == 'All' ||
                          (noteSemester != null &&
                              noteSemester == selectedSemester);

                  return matchesSearch && matchesSemester;
                }).toList();

                if (filteredNotes.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.folder_open,
                            size: 65,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No shared notes found.',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try changing your search or semester filter.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 5, 16, 20),
                  itemCount: filteredNotes.length,
                  itemBuilder: (context, index) {
                    final doc = filteredNotes[index];

                    return _buildNoteCard(
                      noteId: doc.id,
                      data: doc.data(),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _ordinalSuffix(int number) {
    if (number == 1) return 'st';
    if (number == 2) return 'nd';
    if (number == 3) return 'rd';
    return 'th';
  }
}
