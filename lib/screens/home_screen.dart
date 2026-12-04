import 'dart:io';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../models/document_file.dart';
import '../services/intent_service.dart';
import '../services/recent_files_service.dart';
import '../utils/file_utils.dart';
import '../widgets/file_card.dart';
import 'docx_viewer_screen.dart';
import 'excel_viewer_screen.dart';
import 'pdf_viewer_screen.dart';
import 'txt_viewer_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = RecentFilesService();
  List<DocumentFile> _files = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _handleInitialIntent();
    IntentService.listenForNewFiles(_handleIntentFile);
  }

  Future<void> _handleInitialIntent() async {
    final file = await IntentService.getInitialFile();
    if (file != null && mounted) _handleIntentFile(file);
  }

  void _handleIntentFile(DocumentFile file) {
    _service.addFile(file).then((_) {
      _loadFiles();
      if (mounted) _openFile(file);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFiles() async {
    setState(() => _isLoading = true);
    final files = await _service.getRecentFiles();
    setState(() {
      _files = files;
      _isLoading = false;
    });
  }

  Future<void> _pickFile() async {
    final result = await fp.FilePicker.platform.pickFiles(
      type: fp.FileType.custom,
      allowedExtensions: FileUtils.getAllowedExtensions(),
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.first;
    if (picked.path == null) return;

    final file = File(picked.path!);
    final stat = await file.stat();
    final ext = p.extension(picked.path!).replaceFirst('.', '');

    final doc = DocumentFile(
      path: picked.path!,
      name: picked.name,
      extension: ext,
      size: stat.size,
      openedAt: DateTime.now(),
    );

    await _service.addFile(doc);
    await _loadFiles();
    if (mounted) _openFile(doc);
  }

  void _openFile(DocumentFile file) async {
    await _service.addFile(
      DocumentFile(
        path: file.path,
        name: file.name,
        extension: file.extension,
        size: file.size,
        openedAt: DateTime.now(),
      ),
    );

    if (!mounted) return;

    final type = FileUtils.getType(file.extension);
    Widget screen;

    switch (type) {
      case DocType.pdf:
        screen = PdfViewerScreen(path: file.path, title: file.name);
      case DocType.word:
        screen = DocxViewerScreen(path: file.path, title: file.name);
      case DocType.excel:
        screen = ExcelViewerScreen(
          path: file.path,
          title: file.name,
          extension: file.extension,
        );
      case DocType.txt:
      case DocType.unknown:
        screen = TxtViewerScreen(path: file.path, title: file.name);
    }

    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _loadFiles();
  }

  List<DocumentFile> get _filteredFiles {
    if (_searchQuery.isEmpty) return _files;
    return _files
        .where((f) => f.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredFiles;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Fayl O\'quvchi',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        actions: [
          IconButton(
            icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            tooltip: widget.isDark ? 'Yorug\' rejim' : 'Qorong\'u rejim',
            onPressed: widget.onToggleTheme,
          ),
          if (_files.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) async {
                if (value == 'clear') {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Tarixni tozalash'),
                      content: const Text(
                          'Barcha so\'nggi fayllar ro\'yxatdan o\'chiriladi. '
                          'Fayllarning o\'zi o\'chirmaydi.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Bekor qilish'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Tozalash'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await _service.clearAll();
                    _loadFiles();
                  }
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(Icons.clear_all_rounded, size: 20),
                      SizedBox(width: 10),
                      Text('Tarixni tozalash'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Fayl qidirish...',
              leading: const Icon(Icons.search_rounded),
              trailing: [
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
              ],
              onChanged: (v) => setState(() => _searchQuery = v),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? _buildEmpty(theme)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (context, idx) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => FileCard(
                          file: filtered[i],
                          onTap: () => _openFile(filtered[i]),
                          onDelete: () async {
                            await _service.removeFile(filtered[i].path);
                            _loadFiles();
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pickFile,
        icon: const Icon(Icons.folder_open_rounded),
        label: const Text(
          'Fayl ochish',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.folder_open_rounded,
              size: 50,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _searchQuery.isNotEmpty ? 'Hech narsa topilmadi' : 'Hali fayl ochilmagan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? '"$_searchQuery" bo\'yicha natija yo\'q'
                : 'Pastdagi tugmani bosib fayl oching\nPDF, Word, Excel, TXT qo\'llab-quvvatlanadi',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          _buildFormatChips(theme),
        ],
      ),
    );
  }

  Widget _buildFormatChips(ThemeData theme) {
    final formats = [
      (DocType.pdf, 'PDF'),
      (DocType.word, 'Word'),
      (DocType.excel, 'Excel'),
      (DocType.txt, 'TXT'),
    ];
    return Wrap(
      spacing: 8,
      children: formats.map((item) {
        final color = FileUtils.getColor(item.$1);
        return Chip(
          avatar: Icon(FileUtils.getIcon(item.$1), color: color, size: 18),
          label: Text(item.$2),
          backgroundColor: color.withValues(alpha: 0.1),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
          labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
        );
      }).toList(),
    );
  }
}
