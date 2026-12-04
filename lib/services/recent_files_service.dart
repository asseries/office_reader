import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document_file.dart';

class RecentFilesService {
  static const _key = 'recent_files';
  static const _maxFiles = 50;

  Future<List<DocumentFile>> getRecentFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];
    final files = <DocumentFile>[];
    for (final json in jsonList) {
      try {
        final file = DocumentFile.fromJson(jsonDecode(json) as Map<String, dynamic>);
        if (File(file.path).existsSync()) {
          files.add(file);
        }
      } catch (_) {}
    }
    files.sort((a, b) => b.openedAt.compareTo(a.openedAt));
    return files;
  }

  Future<void> addFile(DocumentFile file) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];

    final files = <DocumentFile>[];
    for (final json in jsonList) {
      try {
        final f = DocumentFile.fromJson(jsonDecode(json) as Map<String, dynamic>);
        if (f.path != file.path) files.add(f);
      } catch (_) {}
    }

    files.insert(0, file);
    if (files.length > _maxFiles) files.removeLast();

    await prefs.setStringList(_key, files.map((f) => jsonEncode(f.toJson())).toList());
  }

  Future<void> removeFile(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];
    final updated = jsonList.where((json) {
      try {
        final f = DocumentFile.fromJson(jsonDecode(json) as Map<String, dynamic>);
        return f.path != path;
      } catch (_) {
        return false;
      }
    }).toList();
    await prefs.setStringList(_key, updated);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
