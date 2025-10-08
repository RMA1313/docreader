/// Represents a folder for organizing documents.
class Folder {
  final int? id;
  final String name;

  const Folder({this.id, required this.name});

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
      };

  factory Folder.fromMap(Map<String, Object?> map) => Folder(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
      );
} 