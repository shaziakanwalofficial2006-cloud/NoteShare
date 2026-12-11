# NoteShare — Student Notes Sharing App

**NoteShare** is a Flutter-based mobile application designed to help students upload, share, download, and manage academic notes. It provides a simple platform where students can access learning materials shared by other students and keep useful notes available offline.

## Project Information

- **Project Name:** NoteShare
- **Platform:** Android
- **Framework:** Flutter
- **Programming Language:** Dart
- **Database:** Firebase Cloud Firestore
- **Authentication:** Firebase Authentication
- **Cloud Storage:** Supabase Storage
- **Degree Program:** BS Computer Science
- **University:** University of Chakwal

## Features

### 1. User Authentication
- User registration and login.
- Forgot password functionality.
- Secure authentication using Firebase Authentication.

### 2. Home Dashboard
- Welcome dashboard.
- View note statistics.
- Search academic notes.
- Browse popular and recently uploaded notes.

### 3. Upload Notes
- Upload academic notes.
- Add title, subject, semester, and description.
- Support for common document and image formats.

### 4. Shared Notes
- Browse notes uploaded by other students.
- Search notes by title or subject.
- Filter notes by semester.
- View uploader profiles.
- Download shared notes.

### 5. My Notes
- View uploaded notes.
- Open and download notes.
- Edit note information.
- Delete uploaded notes.
- View download statistics.

### 6. Favorites
- Save interesting notes to favorites.
- Access favorite notes whenever needed.

### 7. Offline Downloads
- Save downloaded notes for offline access.
- Open saved files without an internet connection.
- Remove offline copies when no longer needed.

### 8. User Profile
- View and update profile information.
- Manage profile details.
- View public uploader information.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Database management |
| Supabase Storage | File storage |
| Supabase Edge Functions | Secure file operations |
| Android Studio | Development environment |
| Git & GitHub | Version control and source code hosting |

## Supported File Formats

PDF, DOC, DOCX, PPT, PPTX, XLS, XLSX, TXT, and JPG.

## Installation and Setup

### Prerequisites
- Flutter SDK
- Dart SDK
- Android Studio
- Git
- Firebase project
- Supabase project

### Steps

1. Clone the repository:

   ```bash
   git clone https://github.com/shaziakanwalofficial2006-cloud/NoteShare.git
   ```

2. Open the project directory:

   ```bash
   cd NoteShare
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Configure Firebase for your own project using FlutterFire CLI and generate the required Firebase configuration files.

5. Configure Supabase credentials and deploy the required Edge Functions for your own backend.

6. Connect an Android device or start an emulator.

7. Run the application:

   ```bash
   flutter run
   ```

### Build APK

To generate a release APK:

```bash
flutter build apk --release
```

The APK will be generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Repository Structure

```text
NoteShare/
├── android/
├── assets/
├── lib/
│   ├── screens/
│   ├── services/
│   ├── widgets/
│   └── main.dart
├── test/
├── pubspec.yaml
└── README.md
```

*Note: The structure above is a simplified overview of the project.*

## Project Purpose

The purpose of NoteShare is to make academic resources easier to access and share among students. It encourages collaborative learning by allowing students to contribute notes and benefit from educational materials shared by others.

## Development Team

This project was developed by:

1. **Shazia Kanwal**
2. **Kanwal Muskan Latif**
3. **Alisha Gull**

**Degree Program:** BS Computer Science  
**University:** University of Chakwal  
**Semester:** 5th Semester
---

**Note:** This project was developed as an academic Mobile Application Development project using Flutter, Firebase, and Supabase.
