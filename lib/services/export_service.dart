import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import 'package:share_plus/share_plus.dart';
import '../domain/models/document.dart';
import '../domain/models/occurrence.dart';

class ExportService {
  static Future<pw.Font> _loadPersianFont() async {
    try {
      final data = await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf');
      return pw.Font.ttf(data);
    } catch (_) {
      return pw.Font.helvetica();
    }
  }

  /// Export a single document to PDF
  static Future<File> exportDocumentToPDF(
    Document document, {
    String? searchQuery,
    List<Occurrence>? highlights,
  }) async {
    try {
      final pdf = pw.Document();

      // Try to load Persian font from assets; fallback to default
      final font = await _loadPersianFont();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Document title
                pw.Text(
                  document.title,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),

                // Document content with proper RTL handling
                pw.Text(
                  document.content,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 14,
                    lineSpacing: 1.5,
                  ),
                  textDirection: pw.TextDirection.rtl,
                ),

                // Add search query info if provided
                if (searchQuery != null) ...[
                  pw.SizedBox(height: 20),
                  pw.Divider(),
                  pw.Text(
                    'جستجو: $searchQuery',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 12,
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      );

      // Save PDF file
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          '${_sanitizeFileName(document.title)}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());

      return file;
    } catch (e) {
      // Fallback to text export if PDF generation fails
      return await exportToText([document]);
    }
  }

  /// Export multiple documents to PDF
  static Future<File> exportDocumentsToPDF(List<Document> documents) async {
    try {
      final pdf = pw.Document();
      final font = await _loadPersianFont();

      for (int i = 0; i < documents.length; i++) {
        final doc = documents[i];

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            textDirection: pw.TextDirection.rtl,
            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Document title
                  pw.Text(
                    'سند ${i + 1}: ${doc.title}',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 20),

                  // Document content
                  pw.Text(
                    doc.content,
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 14,
                      lineSpacing: 1.5,
                    ),
                    textDirection: pw.TextDirection.rtl,
                  ),
                ],
              );
            },
          ),
        );
      }

      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'documents_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());

      return file;
    } catch (e) {
      // Fallback to text export if PDF generation fails
      return await exportToText(documents);
    }
  }

  /// Export search results to PDF
  static Future<File> exportSearchResultsToPDF(
    List<Occurrence> occurrences,
    String searchQuery,
  ) async {
    try {
      final pdf = pw.Document();
      final font = await _loadPersianFont();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Text(
                  'نتایج جستجو برای: "$searchQuery"',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'تعداد نتایج: ${occurrences.length}',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 14,
                  ),
                ),
                pw.SizedBox(height: 20),

                // Group occurrences by document
                ..._buildOccurrenceGroups(occurrences, font),
              ],
            );
          },
        ),
      );

      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'search_results_${_sanitizeFileName(searchQuery)}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());

      return file;
    } catch (e) {
      // Fallback to text export if PDF generation fails
      return await _exportSearchResultsToText(occurrences, searchQuery);
    }
  }

  /// Build occurrence groups for PDF
  static List<pw.Widget> _buildOccurrenceGroups(
      List<Occurrence> occurrences, pw.Font font) {
    final groupedOccurrences = <int, List<Occurrence>>{};
    for (final occurrence in occurrences) {
      groupedOccurrences
          .putIfAbsent(occurrence.documentId, () => [])
          .add(occurrence);
    }

    final widgets = <pw.Widget>[];
    for (final entry in groupedOccurrences.entries) {
      final docOccurrences = entry.value;

      widgets.addAll([
        pw.Text(
          'سند: ${docOccurrences.first.documentTitle}',
          style: pw.TextStyle(
            font: font,
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text(
          'تعداد تکرار: ${docOccurrences.length}',
          style: pw.TextStyle(
            font: font,
            fontSize: 12,
          ),
        ),
        pw.SizedBox(height: 10),
      ]);

      for (final occurrence in docOccurrences) {
        widgets.addAll([
          pw.Text(
            'موقعیت: ${occurrence.formattedPosition}',
            style: pw.TextStyle(
              font: font,
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text(
            occurrence.snippet,
            style: pw.TextStyle(
              font: font,
              fontSize: 11,
            ),
            textDirection: pw.TextDirection.rtl,
          ),
          pw.SizedBox(height: 8),
        ]);
      }

      widgets.add(pw.SizedBox(height: 15));
    }

    return widgets;
  }

  /// Export search results to text file (fallback)
  static Future<File> _exportSearchResultsToText(
    List<Occurrence> occurrences,
    String searchQuery,
  ) async {
    final buffer = StringBuffer();

    buffer.writeln('نتایج جستجو برای: "$searchQuery"');
    buffer.writeln('تعداد نتایج: ${occurrences.length}');
    buffer.writeln('=' * 50);
    buffer.writeln();

    final grouped = <int, List<Occurrence>>{};
    for (final o in occurrences) {
      grouped.putIfAbsent(o.documentId, () => []).add(o);
    }

    for (final entry in grouped.entries) {
      final items = entry.value;
      if (items.isEmpty) continue;
      buffer.writeln('سند: ${items.first.documentTitle}');
      buffer.writeln('تعداد تکرار: ${items.length}');
      buffer.writeln('-' * 30);
      for (final o in items) {
        buffer.writeln('موقعیت: ${o.formattedPosition}');
        buffer.writeln('متن: ${o.snippet}');
        buffer.writeln();
      }
      buffer.writeln();
    }

    final directory = await getApplicationDocumentsDirectory();
    final fileName =
        'search_results_${_sanitizeFileName(searchQuery)}_${DateTime.now().millisecondsSinceEpoch}.txt';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(buffer.toString());

    return file;
  }

  /// Export to plain text
  static Future<File> exportToText(List<Document> documents) async {
    final buffer = StringBuffer();

    for (int i = 0; i < documents.length; i++) {
      final doc = documents[i];
      buffer.writeln('=' * 50);
      buffer.writeln('سند ${i + 1}: ${doc.title}');
      buffer.writeln('=' * 50);
      buffer.writeln();
      buffer.writeln(doc.content);
      buffer.writeln();
      buffer.writeln();
    }

    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'documents_${DateTime.now().millisecondsSinceEpoch}.txt';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(buffer.toString());

    return file;
  }

  /// Share a file using share_plus
  static Future<void> shareFile(File file, {String? text}) async {
    try {
      await Share.shareXFiles(
        [XFile(file.path)],
        text: text ?? 'سند اشتراک‌گذاری شده',
      );
    } catch (e) {
      // Fallback: just show file path
      print('File ready for sharing: ${file.path}');
      print('Text: $text');
    }
  }

  /// Sanitize filename for safe file creation
  static String _sanitizeFileName(String fileName) {
    return fileName
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .substring(0, fileName.length > 50 ? 50 : fileName.length);
  }
}
