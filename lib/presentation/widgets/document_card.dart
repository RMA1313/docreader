import 'package:flutter/material.dart';
import '../../domain/models/document.dart';

class DocumentCard extends StatelessWidget {
  final Document doc;
  final VoidCallback? onTap;
  const DocumentCard({super.key, required this.doc, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(doc.title, textAlign: TextAlign.right),
        subtitle: Text(
          doc.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
        ),
        onTap: onTap,
      ),
    );
  }
} 