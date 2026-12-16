
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_error_messages.dart';
import 'upload_note_screen.dart';
import 'my_notes_screen.dart';
import 'shared_notes_screen.dart';
import 'profile_screen.dart';
import 'offline_downloads_screen.dart';
import 'favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    _DashboardTab(),
    UploadNoteScreen(),
    SharedNotesScreen(),
    _LibraryTab(),
    ProfileScreen(),
  ];

  final List<String> _titles = const [
    'NoteShare',
    'Upload Notes',
    'Shared Notes',
    'My Library',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();
    _syncPublicProfile();
  }

  // Automatically publish the existing profile information.
  Future<void> _syncPublicProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final profile = userDoc.data() ?? {};

      final profileName =
          profile['displayName']?.toString().trim() ?? '';

      final displayName = profileName.isNotEmpty
          ? profileName
          : (user.displayName ?? '');

      final profilePhoto =
          profile['photoURL']?.toString().trim() ?? '';

      final photoURL = profilePhoto.isNotEmpty
          ? profilePhoto
          : (user.photoURL ?? '');

      final program = profile['program']?.toString().trim() ?? '';
      final semester = profile['semester']?.toString().trim() ?? '';

      final publicData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (displayName.isNotEmpty) {
        publicData['displayName'] = displayName;
      }

      if (photoURL.isNotEmpty) {
        publicData['photoURL'] = photoURL;
      }

      if (program.isNotEmpty) {
        publicData['program'] = program;
      }

      if (semester.isNotEmpty) {
        publicData['semester'] = semester;
      }

      await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid)
          .set(publicData, SetOptions(merge: true));
    } catch (e) {
      AppErrorMessages.getMessage(
        e,
        action: 'synchronize your public profile',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF2563EB);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        labelBehavior:
        NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.upload_file_outlined),
            selectedIcon: Icon(Icons.upload_file),
            label: 'Upload',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Shared',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_library_outlined),
            selectedIcon: Icon(Icons.local_library),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// LIBRARY TAB
// My Notes, Favorites and Offline Downloads are grouped here.
class _LibraryTab extends StatelessWidget {
  const _LibraryTab();

  static const Color primary = Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: primary,
              indicatorWeight: 3,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              tabs: [
                Tab(
                  icon: Icon(Icons.library_books_outlined),
                  text: 'My Notes',
                ),
                Tab(
                  icon: Icon(Icons.bookmark_border),
                  text: 'Favorites',
                ),
                Tab(
                  icon: Icon(Icons.download_for_offline_outlined),
                  text: 'Offline',
                ),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                MyNotesScreen(),
                FavoritesScreen(),
                OfflineDownloadsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// DASHBOARD
class _DashboardTab extends StatefulWidget {
  const _DashboardTab();

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  static const Color primary = Color(0xFF2563EB);

  final TextEditingController _searchController =
  TextEditingController();

  String searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please log in.'),
      );
    }

    final userName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : 'Student';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('notes')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final message = AppErrorMessages.getMessage(
            snapshot.error!,
            action: 'load dashboard notes',
          );

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {});
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primary),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        // Count the user's notes.
        final myNotes = docs.where((doc) {
          return doc.data()['userId'] == user.uid;
        }).length;

        // Count notes uploaded by other users.
        final sharedNotes = docs.where((doc) {
          return doc.data()['userId'] != user.uid;
        }).length;

        // Apply dashboard search.
        final filtered = docs.where((doc) {
          final data = doc.data();

          final title =
          (data['title'] ?? '').toString().toLowerCase();

          final subject =
          (data['subject'] ?? '').toString().toLowerCase();

          return title.contains(searchQuery) ||
              subject.contains(searchQuery);
        }).toList();

        // Latest uploads: newest first.
        final latest = [...filtered];

        latest.sort((a, b) {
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

        // Popular notes: highest download count first.
        final popular = [...filtered];

        popular.sort((a, b) {
          final aCount = a.data()['downloadCount'] is num
              ? (a.data()['downloadCount'] as num).toInt()
              : 0;

          final bCount = b.data()['downloadCount'] is num
              ? (b.data()['downloadCount'] as num).toInt()
              : 0;

          return bCount.compareTo(aCount);
        });

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome banner.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF2563EB),
                      Color(0xFF60A5FA),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome back,',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$userName!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Share. Learn. Grow.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.menu_book_rounded,
                      size: 75,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Your Study Dashboard',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              // Live statistics.
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.description_outlined,
                      title: 'My Notes',
                      value: myNotes.toString(),
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.people_alt_outlined,
                      title: 'Shared',
                      value: sharedNotes.toString(),
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.cloud_upload_outlined,
                      title: 'Total Uploads',
                      value: docs.length.toString(),
                      color: Colors.deepPurple,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // Dashboard search.
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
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
                    searchQuery = value.toLowerCase().trim();
                  });
                },
              ),

              const SizedBox(height: 25),

              // Popular notes.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '🔥 Popular Notes',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${popular.length} found',
                    style: const TextStyle(color: primary),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (popular.isEmpty)
                const Text('No popular notes found.')
              else
                ...popular.take(5).map((doc) {
                  final data = doc.data();

                  final count = data['downloadCount'] is num
                      ? (data['downloadCount'] as num).toInt()
                      : 0;

                  return _dashboardNoteTile(
                    data,
                    subtitle:
                    '${data['subject'] ?? 'Subject not specified'} • $count downloads',
                  );
                }),

              const SizedBox(height: 25),

              // Latest uploads.
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '🕒 Latest Uploads',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${latest.length} found',
                    style: const TextStyle(color: primary),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (latest.isEmpty)
                const Text('No recent uploads found.')
              else
                ...latest.take(5).map((doc) {
                  final data = doc.data();

                  return _dashboardNoteTile(
                    data,
                    subtitle:
                    '${data['subject'] ?? 'Subject not specified'} • ${data['uploaderName'] ?? 'Student'}',
                  );
                }),

              const SizedBox(height: 25),

              const Text(
                'Quick Tips',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const _TipTile(
                icon: Icons.edit_note,
                title: 'Keep notes organized',
                subtitle: 'Use clear titles and subject names.',
              ),

              const _TipTile(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Prepare your study material',
                subtitle:
                'Upload your notes in different file formats.',
              ),

              const _TipTile(
                icon: Icons.people_outline,
                title: 'Learn together',
                subtitle:
                'Share useful study material with classmates.',
              ),
            ],
          ),
        );
      },
    );
  }

  // Dashboard note card.
  Widget _dashboardNoteTile(
      Map<String, dynamic> data, {
        required String subtitle,
      }) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.description,
            color: primary,
            size: 28,
          ),
        ),
        title: Text(
          data['title']?.toString() ?? 'Untitled',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

// STATISTICS CARD
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 30,
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// QUICK TIPS
class _TipTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _TipTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(0xFF2563EB),
          size: 30,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(subtitle),
      ),
    );
  }
}
