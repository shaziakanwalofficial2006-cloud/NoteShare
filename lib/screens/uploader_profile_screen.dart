
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_error_messages.dart';

class UploaderProfileScreen extends StatelessWidget {
  final String userId;

  const UploaderProfileScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      appBar: AppBar(
        title: const Text('Uploader Profile'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('publicProfiles')
            .doc(userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 45,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppErrorMessages.getMessage(
                        snapshot.error!,
                        action: 'load uploader profile',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Profile not found.'),
            );
          }

          final data = snapshot.data!.data()!;

          final name = data['displayName']?.toString() ?? 'Student';
          final photoURL = data['photoURL']?.toString() ?? '';
          final program = data['program']?.toString() ?? 'Not specified';
          final semester = data['semester']?.toString() ?? 'Not specified';

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: primary.withValues(alpha: 0.12),
                    backgroundImage: photoURL.isNotEmpty
                        ? NetworkImage(photoURL)
                        : null,
                    child: photoURL.isEmpty
                        ? const Icon(
                      Icons.person,
                      size: 70,
                      color: primary,
                    )
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),
                  _infoCard(
                    icon: Icons.school,
                    label: 'Program',
                    value: program,
                  ),
                  const SizedBox(height: 12),
                  _infoCard(
                    icon: Icons.menu_book,
                    label: 'Semester',
                    value: semester,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Card(
      elevation: 1,
      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(0xFF2563EB),
        ),
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}
