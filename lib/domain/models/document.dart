import 'package:hive/hive.dart';

@HiveType(typeId: 1)
class Document {
  @HiveField(0)
  final int? id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String content;
  @HiveField(3)
  final String? htmlContent;
  @HiveField(4)
  final String? folder;
  @HiveField(5)
  final List<String> tags;
  @HiveField(6)
  final int createdAtMs;
  @HiveField(7)
  final int updatedAtMs;
  @HiveField(8)
  final String? type; // e.g., note, letter, invoice

  const Document({
    this.id,
    required this.title,
    required this.content,
    this.htmlContent,
    this.folder,
    this.tags = const [],
    required this.createdAtMs,
    required this.updatedAtMs,
    this.type,
  });

  Document copyWith({
    int? id,
    String? title,
    String? content,
    String? htmlContent,
    String? folder,
    List<String>? tags,
    int? createdAtMs,
    int? updatedAtMs,
    String? type,
  }) {
    return Document(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      htmlContent: htmlContent ?? this.htmlContent,
      folder: folder ?? this.folder,
      tags: tags ?? this.tags,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      type: type ?? this.type,
    );
  }
}
