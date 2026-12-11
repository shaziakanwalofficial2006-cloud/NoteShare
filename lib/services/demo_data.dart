import '../models/note.dart';

class DemoData {
  static String userName = 'Shazia Kanwal';
  static String userEmail = 'student@example.com';

  static final List<Note> notes = [
    Note(
      id: '1',
      title: 'Introduction to Artificial Intelligence',
      subject: 'Artificial Intelligence',
      semester: '5th Semester',
      description: 'AI fundamentals, intelligent agents and search algorithms.',
      uploader: 'Shazia Kanwal',
      fileName: 'AI_Introduction.pdf',
    ),
    Note(
      id: '2',
      title: 'Database Management System',
      subject: 'DBMS',
      semester: '5th Semester',
      description: 'Database concepts, SQL and normalization notes.',
      uploader: 'Computer Science Student',
      fileName: 'DBMS_Notes.pdf',
    ),
    Note(
      id: '3',
      title: 'Web Engineering Fundamentals',
      subject: 'Web Engineering',
      semester: '5th Semester',
      description: 'HTML, CSS and basic web design principles.',
      uploader: 'Computer Science Student',
      fileName: 'Web_Engineering.pdf',
    ),
  ];
}