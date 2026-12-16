
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class SupabaseStorageService {
  static const String _uploadFunctionUrl =
      'https://ryuodxxkvzmcwtjjiuzv.supabase.co/functions/v1/upload-note';

  static const String _downloadFunctionUrl =
      'https://ryuodxxkvzmcwtjjiuzv.supabase.co/functions/v1/get-note-url';

  static const String _deleteFunctionUrl =
      'https://ryuodxxkvzmcwtjjiuzv.supabase.co/functions/v1/delete-note';

  static const String _offlineFolderName = 'offline_notes';
  static const String _offlineIndexName = 'offline_notes_index.json';

  // Check internet before starting a cloud operation.
  static Future<void> _checkInternetConnection() async {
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
  }

  // Get the offline folder.
  static Future<Directory> _getOfflineDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final directory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}$_offlineFolderName',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  // Get offline notes index file.
  static Future<File> _getOfflineIndexFile() async {
    final directory = await _getOfflineDirectory();

    return File(
      '${directory.path}${Platform.pathSeparator}$_offlineIndexName',
    );
  }

  // Read saved offline note information.
  static Future<List<Map<String, dynamic>>> _readOfflineIndex() async {
    final file = await _getOfflineIndexFile();

    if (!await file.exists()) {
      return [];
    }

    final content = await file.readAsString();

    if (content.trim().isEmpty) {
      return [];
    }

    final decoded = jsonDecode(content);

    if (decoded is! List) {
      return [];
    }

    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // Save offline note information.
  static Future<void> _writeOfflineIndex(
      List<Map<String, dynamic>> notes,
      ) async {
    final file = await _getOfflineIndexFile();

    await file.writeAsString(
      jsonEncode(notes),
      flush: true,
    );
  }

  // Upload a note.
  static Future<String> uploadPdf({
    required PlatformFile pdf,
    required String supabasePublishableKey,
  }) async {
    await _checkInternetConnection();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in before uploading a file.');
    }

    if (pdf.path == null) {
      throw Exception('File path is unavailable. Please select it again.');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Could not get your login token.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(_uploadFunctionUrl),
    );

    request.headers.addAll({
      'Authorization': 'Bearer $idToken',
      'apikey': supabasePublishableKey,
    });

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        pdf.path!,
        filename: pdf.name,
      ),
    );

    try {
      final streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 30));

      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 30));

      final Map<String, dynamic> result =
      jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(result['error'] ?? 'File upload failed.');
      }

      return result['path'] as String;
    } on TimeoutException {
      throw Exception(
        'Connection timed out. Please check your internet and try again.',
      );
    } on SocketException {
      throw Exception(
        'No internet connection. Please connect and try again.',
      );
    }
  }

  // Generate a temporary secure download link.
  static Future<String> getSignedUrl({
    required String noteId,
    required String storagePath,
    required String supabasePublishableKey,
  }) async {
    await _checkInternetConnection();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in to access this note.');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Could not get your login token.');
    }

    try {
      final response = await http
          .post(
        Uri.parse(_downloadFunctionUrl),
        headers: {
          'Authorization': 'Bearer $idToken',
          'apikey': supabasePublishableKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'noteId': noteId,
          'storagePath': storagePath,
        }),
      )
          .timeout(const Duration(seconds: 15));

      final Map<String, dynamic> result =
      jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          result['error'] ?? 'Could not generate download link.',
        );
      }

      final signedUrl = result['signedUrl'];

      if (signedUrl == null || signedUrl is! String) {
        throw Exception('Download link was not received.');
      }

      return signedUrl;
    } on TimeoutException {
      throw Exception(
        'Connection timed out. Please check your internet and try again.',
      );
    } on SocketException {
      throw Exception(
        'No internet connection. Please connect and try again.',
      );
    }
  }

  // Delete an uploaded note securely.
  static Future<void> deleteNote({
    required String noteId,
    required String storagePath,
    required String supabasePublishableKey,
  }) async {
    await _checkInternetConnection();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in before deleting a note.');
    }

    final idToken = await user.getIdToken();

    if (idToken == null) {
      throw Exception('Could not get your login token.');
    }

    try {
      final response = await http
          .post(
        Uri.parse(_deleteFunctionUrl),
        headers: {
          'Authorization': 'Bearer $idToken',
          'apikey': supabasePublishableKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'noteId': noteId,
          'storagePath': storagePath,
        }),
      )
          .timeout(const Duration(seconds: 15));

      final Map<String, dynamic> result =
      jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          result['error'] ?? 'Could not delete this note.',
        );
      }
    } on TimeoutException {
      throw Exception(
        'Connection timed out. Please check your internet and try again.',
      );
    } on SocketException {
      throw Exception(
        'No internet connection. Please connect and try again.',
      );
    }
  }

  // Download temporarily for saving or opening.
  static Future<File> _downloadTemporaryFile({
    required String noteId,
    required String storagePath,
    required String fileName,
    required String supabasePublishableKey,
  }) async {
    final signedUrl = await getSignedUrl(
      noteId: noteId,
      storagePath: storagePath,
      supabasePublishableKey: supabasePublishableKey,
    );

    final directory = await getTemporaryDirectory();

    final safeFileName = fileName.replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    final file = File('${directory.path}/$safeFileName');

    try {
      await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
        ),
      ).download(
        signedUrl,
        file.path,
      );

      if (!await file.exists()) {
        throw Exception('Downloaded file could not be found.');
      }

      return file;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw Exception(
          'Download failed. Please check your internet connection and try again.',
        );
      }

      rethrow;
    }
  }

  // Select the correct file type.
  static MimeType _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return MimeType.pdf;
      case 'docx':
        return MimeType.microsoftWord;
      case 'pptx':
        return MimeType.microsoftPresentation;
      case 'xlsx':
        return MimeType.microsoftExcel;
      case 'jpg':
      case 'jpeg':
        return MimeType.jpeg;
      case 'txt':
        return MimeType.text;
      default:
        return MimeType.custom;
    }
  }

  static String? _getCustomMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'doc':
        return 'application/msword';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'xls':
        return 'application/vnd.ms-excel';
      default:
        return null;
    }
  }

  // Save a note directly into the phone's Downloads folder.
  static Future<String> downloadNote({
    required String noteId,
    required String storagePath,
    required String fileName,
    required String supabasePublishableKey,
  }) async {
    final file = await _downloadTemporaryFile(
      noteId: noteId,
      storagePath: storagePath,
      fileName: fileName,
      supabasePublishableKey: supabasePublishableKey,
    );

    try {
      final extension = fileName.contains('.')
          ? fileName.split('.').last.toLowerCase()
          : '';

      final name = extension.isEmpty
          ? fileName
          : fileName.substring(0, fileName.lastIndexOf('.'));

      final savedLocation = await FileSaver.instance.saveToDownloads(
        name: name,
        filePath: file.path,
        fileExtension: extension,
        mimeType: _getMimeType(extension),
        customMimeType: _getCustomMimeType(extension),
      );

      if (savedLocation == null || savedLocation.isEmpty) {
        throw Exception('Could not save the file to Downloads.');
      }

      return savedLocation;
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  // Download a note and save a permanent offline copy.
  static Future<String> saveNoteOffline({
    required String noteId,
    required String storagePath,
    required String fileName,
    required String supabasePublishableKey,
    String title = '',
    String subject = '',
    String semester = '',
  }) async {
    final temporaryFile = await _downloadTemporaryFile(
      noteId: noteId,
      storagePath: storagePath,
      fileName: fileName,
      supabasePublishableKey: supabasePublishableKey,
    );

    try {
      final directory = await _getOfflineDirectory();

      final safeFileName = fileName.replaceAll(
        RegExp(r'[\\/:*?"<>|]'),
        '_',
      );

      final safeNoteId = noteId.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );

      final localFile = File(
        '${directory.path}${Platform.pathSeparator}${safeNoteId}_$safeFileName',
      );

      if (await localFile.exists()) {
        await localFile.delete();
      }

      await temporaryFile.copy(localFile.path);

      final notes = await _readOfflineIndex();

      notes.removeWhere((note) => note['noteId'] == noteId);

      notes.add({
        'noteId': noteId,
        'storagePath': storagePath,
        'fileName': fileName,
        'title': title,
        'subject': subject,
        'semester': semester,
        'localPath': localFile.path,
        'savedAt': DateTime.now().toIso8601String(),
      });

      await _writeOfflineIndex(notes);

      return localFile.path;
    } finally {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }
    }
  }

  // Get all locally saved notes.
  static Future<List<Map<String, dynamic>>> getOfflineNotes() async {
    final notes = await _readOfflineIndex();

    final availableNotes = <Map<String, dynamic>>[];

    for (final note in notes) {
      final localPath = note['localPath'];

      if (localPath is String) {
        final file = File(localPath);

        if (await file.exists()) {
          availableNotes.add(note);
        }
      }
    }

    availableNotes.sort((a, b) {
      final dateA = DateTime.tryParse(a['savedAt']?.toString() ?? '');
      final dateB = DateTime.tryParse(b['savedAt']?.toString() ?? '');

      if (dateA == null || dateB == null) {
        return 0;
      }

      return dateB.compareTo(dateA);
    });

    return availableNotes;
  }

  // Check whether a note is saved offline.
  static Future<bool> isNoteSavedOffline(String noteId) async {
    final notes = await getOfflineNotes();

    return notes.any((note) => note['noteId'] == noteId);
  }

  // Open an already saved offline note.
  static Future<void> openOfflineNote(String localPath) async {
    final file = File(localPath);

    if (!await file.exists()) {
      throw Exception('Offline file could not be found.');
    }

    final result = await OpenFilex.open(file.path);

    if (result.type != ResultType.done) {
      throw Exception(
        result.message.isNotEmpty
            ? result.message
            : 'No compatible app found to open this file.',
      );
    }
  }

  // Remove only the local offline copy.
  static Future<void> removeOfflineNote({
    required String noteId,
  }) async {
    final notes = await _readOfflineIndex();

    final matchingNotes = notes
        .where((note) => note['noteId'] == noteId)
        .toList();

    for (final note in matchingNotes) {
      final localPath = note['localPath'];

      if (localPath is String) {
        final file = File(localPath);

        if (await file.exists()) {
          await file.delete();
        }
      }
    }

    notes.removeWhere((note) => note['noteId'] == noteId);

    await _writeOfflineIndex(notes);
  }

  // Open and download a note from the cloud.
  static Future<void> openNote({
    required String noteId,
    required String storagePath,
    required String fileName,
    required String supabasePublishableKey,
  }) async {
    final file = await _downloadTemporaryFile(
      noteId: noteId,
      storagePath: storagePath,
      fileName: fileName,
      supabasePublishableKey: supabasePublishableKey,
    );

    final result = await OpenFilex.open(file.path);

    if (result.type != ResultType.done) {
      throw Exception(
        result.message.isNotEmpty
            ? result.message
            : 'No compatible app found to open this file.',
      );
    }
  }
}
