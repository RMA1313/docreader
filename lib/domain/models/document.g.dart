import 'package:hive/hive.dart';
import 'document.dart';

class DocumentAdapter extends TypeAdapter<Document> {
  @override
  final int typeId = 1;

  @override
  Document read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Document(
      id: fields[0] as int?,
      title: fields[1] as String,
      content: fields[2] as String,
      htmlContent: fields[3] as String?,
      folder: fields[4] as String?,
      tags: (fields[5] as List).cast<String>(),
      createdAtMs: fields[6] as int,
      updatedAtMs: fields[7] as int,
      type: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Document obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.htmlContent)
      ..writeByte(4)
      ..write(obj.folder)
      ..writeByte(5)
      ..write(obj.tags)
      ..writeByte(6)
      ..write(obj.createdAtMs)
      ..writeByte(7)
      ..write(obj.updatedAtMs)
      ..writeByte(8)
      ..write(obj.type);
  }
}
