
import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppErrorMessages {
  static String getMessage(
      Object error, {
        String action = 'complete this operation',
      }) {
    debugPrint('NoteShare error while trying to $action: $error');

    final details = error.toString().toLowerCase();

    // Internet and network errors
    if (error is SocketException ||
        details.contains('no internet connection') ||
        details.contains('failed host lookup') ||
        details.contains('socketexception') ||
        details.contains('network is unreachable') ||
        details.contains('connection refused') ||
        details.contains('no address associated') ||
        details.contains('connection error') ||
        details.contains('connectionerror') ||
        details.contains('network request failed')) {
      return 'No internet connection. Please connect to the internet and try again.';
    }

    if (error is TimeoutException || details.contains('timeout')) {
      return 'The request took too long. Please check your internet connection and try again.';
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-not-found':
          return 'No account was found with this email.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'weak-password':
          return 'Please choose a stronger password.';
        case 'network-request-failed':
          return 'No internet connection. Please connect and try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'requires-recent-login':
          return 'Please sign in again before making this change.';
        default:
          return 'Unable to complete this account operation. Please try again.';
      }
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this action.';
        case 'unavailable':
          return 'The service is unavailable. Please check your internet connection and try again.';
        case 'not-found':
          return 'The requested information could not be found.';
        case 'unauthenticated':
          return 'Your session has expired. Please sign in again.';
        case 'deadline-exceeded':
          return 'The request took too long. Please try again.';
        default:
          return 'Unable to $action. Please try again.';
      }
    }

    if (error is PlatformException) {
      return 'This operation could not be completed on your device.';
    }

    if (details.contains('permission denied') ||
        details.contains('403')) {
      return 'You do not have permission to perform this action.';
    }

    if (details.contains('401') ||
        details.contains('unauthorized') ||
        details.contains('invalid or expired')) {
      return 'Your session may have expired. Please sign in again.';
    }

    if (details.contains('404') || details.contains('not found')) {
      return 'The requested file or information is no longer available.';
    }

    if (details.contains('unavailable') ||
        details.contains('service unavailable')) {
      return 'The service is unavailable. Please check your internet connection and try again.';
    }

    return 'Unable to $action. Please try again.';
  }
}
