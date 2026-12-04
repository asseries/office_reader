import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import '../models/document_file.dart';

class IntentService {
  static const _channel = MethodChannel('com.asseries.office_reader/intent');

  static Future<DocumentFile?> getInitialFile() async {
    try {
      final path = await _channel.invokeMethod<String>('getInitialFile');
      if (path == null) return null;
      return _toDocumentFile(path);
    } catch (_) {
      return null;
    }
  }

  static void listenForNewFiles(void Function(DocumentFile) onFile) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNewFile') {
        final path = call.arguments as String?;
        if (path != null) {
          final file = _toDocumentFile(path);
          onFile(file);
        }
      }
    });
  }

  static DocumentFile _toDocumentFile(String path) {
    final file = File(path);
    final name = p.basename(path);
    final ext = p.extension(path).replaceFirst('.', '');
    final size = file.existsSync() ? file.statSync().size : 0;
    return DocumentFile(
      path: path,
      name: name,
      extension: ext,
      size: size,
      openedAt: DateTime.now(),
    );
  }
}
