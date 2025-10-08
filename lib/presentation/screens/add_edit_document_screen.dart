import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:docx_to_text/docx_to_text.dart' as docx;
import 'package:logger/logger.dart';
import '../../domain/models/document.dart';
import '../providers/document_provider.dart';

class AddEditDocumentScreen extends ConsumerStatefulWidget {
  final Document? initial;
  const AddEditDocumentScreen({super.key, this.initial});

  @override
  ConsumerState<AddEditDocumentScreen> createState() => _AddEditDocumentScreenState();
}

class _AddEditDocumentScreenState extends ConsumerState<AddEditDocumentScreen>
    with SingleTickerProviderStateMixin {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  late final AnimationController _controller;
  final _logger = Logger();

  @override
  void initState() {
    super.initState();
    _titleCtrl.text = widget.initial?.title ?? '';
    _contentCtrl.text = widget.initial?.content ?? '';
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    _controller.forward().then((_) => _controller.reverse());
    final now = DateTime.now().millisecondsSinceEpoch;
    if (widget.initial == null) {
      await ref.read(documentsProvider.notifier).add(
            Document(
              title: _titleCtrl.text.trim(),
              content: _contentCtrl.text,
              createdAtMs: now,
              updatedAtMs: now,
            ),
          );
    } else {
      await ref.read(documentsProvider.notifier).update(
            widget.initial!.copyWith(
              title: _titleCtrl.text.trim(),
              content: _contentCtrl.text,
              updatedAtMs: now,
            ),
          );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _importWordFile() async {
    _logger.i('Starting Word file import process');
    
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['docx', 'doc'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;
        final fileName = result.files.single.name;
        
        _logger.i('Selected file: $fileName at $filePath');
        
        // Extract text from Word document with structure preservation
        final file = File(filePath);
        final bytes = await file.readAsBytes();
        _logger.d('File size: ${bytes.length} bytes');
        
        final rawText = docx.docxToText(bytes);
        _logger.d('Raw text length: ${rawText.length} characters');
        
        // Preserve text structure: convert line breaks and add paragraph spacing
        final text = _preserveTextStructure(rawText);
        _logger.i('Processed text length: ${text.length} characters');
        
        if (text.isNotEmpty) {
          // Pre-fill the form with extracted content
          setState(() {
            if (_titleCtrl.text.isEmpty) {
              _titleCtrl.text = fileName.replaceAll(RegExp(r'\.(docx?|DOCX?)$'), '');
            }
            _contentCtrl.text = text;
          });
          
          _logger.i('Successfully imported and processed Word file: $fileName');
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('فایل Word با موفقیت وارد شد: $fileName'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          _logger.w('No text extracted from file: $fileName');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('نتوانستیم متن را از فایل استخراج کنیم'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      } else {
        _logger.i('File picker cancelled by user');
      }
    } catch (e, stackTrace) {
      _logger.e('Error importing Word file', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در وارد کردن فایل: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Preserves text structure by converting line breaks and adding paragraph spacing
  String _preserveTextStructure(String rawText) {
    if (rawText.isEmpty) return rawText;
    
    // Split by common paragraph separators
    final paragraphs = rawText
        .split(RegExp(r'\n\s*\n')) // Split by double line breaks
        .where((p) => p.trim().isNotEmpty) // Remove empty paragraphs
        .toList();
    
    if (paragraphs.isEmpty) return rawText;
    
    // Join paragraphs with proper spacing and add page simulation
    final structuredText = StringBuffer();
    
    for (int i = 0; i < paragraphs.length; i++) {
      final paragraph = paragraphs[i].trim();
      
      // Add paragraph content
      structuredText.write(paragraph);
      
      // Add spacing between paragraphs
      if (i < paragraphs.length - 1) {
        structuredText.write('\n\n');
      }
      
      // Simulate page breaks every 5 paragraphs for long documents
      if ((i + 1) % 5 == 0 && i < paragraphs.length - 1) {
        structuredText.write('\n\n---\n\n');
      }
    }
    
    return structuredText.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'سند جدید' : 'ویرایش سند'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: _importWordFile,
            tooltip: 'وارد کردن فایل Word',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                labelText: 'عنوان',
                prefixIcon: Icon(Icons.title),
              ),
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            // Import Word button
            if (widget.initial == null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton.icon(
                  onPressed: _importWordFile,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('وارد کردن فایل Word'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            Expanded(
              child: TextField(
                controller: _contentCtrl,
                textAlign: TextAlign.right,
                maxLines: null,
                expands: true,
                decoration: const InputDecoration(
                  labelText: 'متن...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  height: 1.5,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.2).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        ),
        child: FloatingActionButton(
          onPressed: _save,
          child: const Icon(Icons.save),
        ),
      ),
    );
  }
} 