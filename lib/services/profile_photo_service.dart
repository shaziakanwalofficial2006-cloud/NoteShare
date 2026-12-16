
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ProfilePhotoService {
  static const String _functionUrl =
      'https://ryuodxxkvzmcwtjjiuzv.supabase.co/functions/v1/upload-profile-photo';

  static const String _supabaseKey =
      'sb_publishable_pBu2vBTD6GzeDxP5mL-aWg_1CHmXTIV';

  static const int _maxFileSize = 5 * 1024 * 1024;

  static Future<String> uploadPhoto(String filePath) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in again.');
    }

    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('The selected image could not be found.');
    }

    final fileSize = await file.length();

    if (fileSize > _maxFileSize) {
      throw Exception(
        'Profile picture must be smaller than 5 MB.',
      );
    }

    final extension = filePath.split('.').last.toLowerCase();

    final mediaType = switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => throw Exception(
        'Please select a JPG, PNG, or WebP image.',
      ),
    };

    final token = await user.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('Please log in again.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(_functionUrl),
    );

    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'apikey': _supabaseKey,
    });

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: mediaType,
      ),
    );

    final streamedResponse = await request
        .send()
        .timeout(const Duration(seconds: 45));

    final response = await http.Response
        .fromStream(streamedResponse)
        .timeout(const Duration(seconds: 30));

    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException();
      }

      data = decoded;
    } catch (_) {
      throw Exception(
        'The server returned an invalid response. Please try again.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      switch (response.statusCode) {
        case 401:
          throw Exception('Please log in again.');
        case 403:
          throw Exception(
            'You do not have permission to upload this picture.',
          );
        case 413:
          throw Exception(
            'Profile picture must be smaller than 5 MB.',
          );
        default:
          throw Exception(
            'Profile picture upload failed. Please try again.',
          );
      }
    }

    final photoURL = data['photoURL'] as String?;

    if (photoURL == null || photoURL.isEmpty) {
      throw Exception(
        'The server did not return a valid profile picture.',
      );
    }

    return photoURL;
  }
}
