import 'package:flutter/material.dart';

enum DocType { pdf, word, excel, txt, unknown }

class FileUtils {
  static DocType getType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return DocType.pdf;
      case 'doc':
      case 'docx':
        return DocType.word;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return DocType.excel;
      case 'txt':
      case 'log':
        return DocType.txt;
      default:
        return DocType.unknown;
    }
  }

  static IconData getIcon(DocType type) {
    switch (type) {
      case DocType.pdf:
        return Icons.picture_as_pdf_rounded;
      case DocType.word:
        return Icons.description_rounded;
      case DocType.excel:
        return Icons.table_chart_rounded;
      case DocType.txt:
        return Icons.text_snippet_rounded;
      case DocType.unknown:
        return Icons.insert_drive_file_rounded;
    }
  }

  static Color getColor(DocType type) {
    switch (type) {
      case DocType.pdf:
        return const Color(0xFFE53935);
      case DocType.word:
        return const Color(0xFF1E88E5);
      case DocType.excel:
        return const Color(0xFF43A047);
      case DocType.txt:
        return const Color(0xFF757575);
      case DocType.unknown:
        return const Color(0xFFAB47BC);
    }
  }

  static String getLabel(DocType type) {
    switch (type) {
      case DocType.pdf:
        return 'PDF';
      case DocType.word:
        return 'Word';
      case DocType.excel:
        return 'Excel';
      case DocType.txt:
        return 'Text';
      case DocType.unknown:
        return 'Fayl';
    }
  }

  static List<String> getAllowedExtensions() => [
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'csv',
        'txt',
        'log',
      ];

  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
