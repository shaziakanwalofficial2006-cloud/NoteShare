
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ProfilePhotoService {
  static const String _functionUrl =
      'https://ryuodxxkvzmcwtjjiuzv.supabase.co/functions/v1/upload-profile-photo';

  static const String _supabaseKey =
      'sb_publishable_pBu2vBTD6GzeDxP5mL-aWg_1CHmXTIV';

  static Future<String> uploadPhoto(String filePath) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in before uploading a profile photo.');
    }

    final token = await user.getIdToken(true);

    if (token == null) {
      throw Exception('Unable to get your login token. Please log in again.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(_functionUrl),
    );

    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'apikey': _supabaseKey,
    });

    final extension = filePath.split('.').last.toLowerCase();

    final mediaType = switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => throw Exception(
        'Please select a JPG, PNG, or WebP image.',
      ),
    };

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: mediaType,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> data =
    jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error'] ?? 'Profile photo upload failed.');
    }

    final photoURL = data['photoURL'] as String?;

    if (photoURL == null || photoURL.isEmpty) {
      throw Exception('The server did not return a photo URL.');
    }

    return photoURL;
  }
}
