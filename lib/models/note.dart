class Note {
  final String id;
  String title;
  String subject;
  String semester;
  String description;
  String uploader;
  String fileName;
  final DateTime createdAt;

  Note({
    required this.id,
    required this.title,
    required this.subject,
    required this.semester,
    required this.description,
    required this.uploader,
    required this.fileName,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}