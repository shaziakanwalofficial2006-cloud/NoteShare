
import 'package:flutter/material.dart';

import '../services/supabase_storage_service.dart';
import '../utils/app_error_messages.dart';

class OfflineDownloadsScreen extends StatefulWidget {
  const OfflineDownloadsScreen({super.key});

  @override
  State<OfflineDownloadsScreen> createState() =>
      _OfflineDownloadsScreenState();
}

class _OfflineDownloadsScreenState extends State<OfflineDownloadsScreen> {
  List<Map<String, dynamic>> _offlineNotes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOfflineNotes();
  }

  Future<void> _loadOfflineNotes() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final notes = await SupabaseStorageService.getOfflineNotes();

      if (!mounted) return;

      setState(() {
        _offlineNotes = notes;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Load offline notes error: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'load offline notes',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _openNote(Map<String, dynamic> note) async {
    try {
      final localPath = note['localPath'] as String;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opening offline note...'),
          duration: Duration(seconds: 1),
        ),
      );

      await SupabaseStorageService.openOfflineNote(localPath);
    } catch (e) {
      debugPrint('Open offline note error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'open offline note',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _removeNote(Map<String, dynamic> note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Offline Copy?'),
          content: const Text(
            'This will remove the saved copy from this phone only. '
                'Your original uploaded note will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Remove',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await SupabaseStorageService.removeOfflineNote(
        noteId: note['noteId'].toString(),
      );

      if (!mounted) return;

      setState(() {
        _offlineNotes.removeWhere(
              (item) => item['noteId'].toString() == note['noteId'].toString(),
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Offline copy removed successfully.'),
        ),
      );
    } catch (e) {
      debugPrint('Remove offline note error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorMessages.getMessage(
              e,
              action: 'remove offline copy',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      appBar: AppBar(
        title: const Text(
          'Offline Downloads',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadOfflineNotes,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _offlineNotes.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
        onRefresh: _loadOfflineNotes,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _offlineNotes.length,
          itemBuilder: (context, index) {
            final note = _offlineNotes[index];

            final title =
            note['title']?.toString().isNotEmpty == true
                ? note['title'].toString()
                : note['fileName']?.toString() ??
                'Untitled Note';

            final subject =
                note['subject']?.toString() ?? '';

            final semester =
                note['semester']?.toString() ?? '';

            final fileName =
                note['fileName']?.toString() ?? '';

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F0FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.offline_pin,
                            color: Color(0xFF2563EB),
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                fileName,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (subject.isNotEmpty ||
                        semester.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        [
                          if (subject.isNotEmpty) subject,
                          if (semester.isNotEmpty) semester,
                        ].join(' • '),
                        style: TextStyle(
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openNote(note),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Open'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _removeNote(note),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Remove',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_download_outlined,
              size: 75,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            const Text(
              'No Offline Downloads Yet',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Save notes for offline use and they will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
