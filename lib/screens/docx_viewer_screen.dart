import 'dart:io';
import 'package:docx_to_text/docx_to_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DocxViewerScreen extends StatefulWidget {
  final String path;
  final String title;
  const DocxViewerScreen({super.key, required this.path, required this.title});

  @override
  State<DocxViewerScreen> createState() => _DocxViewerScreenState();
}

class _DocxViewerScreenState extends State<DocxViewerScreen> {
  String? _content;
  bool _isLoading = true;
  bool _hasError = false;
  double _fontSize = 15;
  bool _isSerif = false;

  // Search
  bool _searchVisible = false;
  String _searchQuery = '';
  int _matchCount = 0;
  int _currentMatch = 0;
  List<int> _matchPositions = [];
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  // Stats
  int _wordCount = 0;
  int _charCount = 0;
  int _paragraphCount = 0;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFile() async {
    try {
      final bytes = await File(widget.path).readAsBytes();
      final text = docxToText(bytes).trim();
      final words = text.isEmpty
          ? 0
          : text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final paras =
          text.split('\n').where((p) => p.trim().isNotEmpty).length;
      setState(() {
        _content = text.isEmpty ? '(Matn topilmadi)' : text;
        _wordCount = words;
        _charCount = text.length;
        _paragraphCount = paras;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    final positions = <int>[];
    if (query.isNotEmpty && _content != null) {
      final lower = _content!.toLowerCase();
      final lq = query.toLowerCase();
      int idx = 0;
      while (true) {
        final pos = lower.indexOf(lq, idx);
        if (pos == -1) break;
        positions.add(pos);
        idx = pos + 1;
      }
    }
    setState(() {
      _searchQuery = query;
      _matchPositions = positions;
      _matchCount = positions.length;
      _currentMatch = positions.isNotEmpty ? 1 : 0;
    });
    if (positions.isNotEmpty) _scrollToMatch(0);
  }

  void _nextMatch() {
    if (_matchCount == 0) return;
    final next = _currentMatch % _matchCount;
    setState(() => _currentMatch = next + 1);
    _scrollToMatch(next);
  }

  void _prevMatch() {
    if (_matchCount == 0) return;
    final prev = (_currentMatch - 2 + _matchCount) % _matchCount;
    setState(() => _currentMatch = prev + 1);
    _scrollToMatch(prev);
  }

  void _scrollToMatch(int matchIdx) {
    if (matchIdx >= _matchPositions.length || _content == null) return;
    final charPos = _matchPositions[matchIdx];
    final fraction = charPos / _content!.length;
    if (_scrollCtrl.hasClients) {
      final target =
          _scrollCtrl.position.maxScrollExtent * fraction - 200;
      _scrollCtrl.animateTo(
        target.clamp(0, _scrollCtrl.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF111827) : const Color(0xFFEFF2F7),
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: _searchVisible
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (!_isLoading && !_hasError)
                    Text(
                      '$_wordCount so\'z · $_charCount belgi · $_paragraphCount xat boshi',
                      style: TextStyle(
                          fontSize: 10,
                          color: cs.onSurface.withValues(alpha: 0.45)),
                    ),
                ],
              ),
        actions: _searchVisible
            ? [
                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Qidirish...',
                        isDense: true,
                        filled: true,
                        fillColor: cs.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        suffixText: _matchCount > 0
                            ? '$_currentMatch/$_matchCount'
                            : null,
                        suffixStyle: TextStyle(
                            fontSize: 12,
                            color: cs.primary,
                            fontWeight: FontWeight.w600),
                      ),
                      onChanged: _onSearchChanged,
                    ),
                  ),
                ),
                IconButton(
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                    onPressed: _prevMatch),
                IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    onPressed: _nextMatch),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() {
                    _searchVisible = false;
                    _searchQuery = '';
                    _matchCount = 0;
                    _searchCtrl.clear();
                  }),
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  tooltip: 'Qidirish',
                  onPressed: () => setState(() => _searchVisible = true),
                ),
                IconButton(
                  icon: Icon(
                    _isSerif
                        ? Icons.font_download_rounded
                        : Icons.font_download_off_rounded,
                    size: 22,
                  ),
                  tooltip: _isSerif ? 'Sans-serif shrift' : 'Serif shrift',
                  onPressed: () => setState(() => _isSerif = !_isSerif),
                ),
                _fontSizeButton(Icons.text_decrease_rounded,
                    _fontSize > 10 ? () => setState(() => _fontSize--) : null),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text('${_fontSize.toInt()}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                _fontSizeButton(Icons.text_increase_rounded,
                    _fontSize < 32 ? () => setState(() => _fontSize++) : null),
                const SizedBox(width: 4),
              ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? _buildError()
              : Column(
                  children: [
                    Expanded(child: _buildContent(theme)),
                    _buildStatusBar(cs),
                  ],
                ),
    );
  }

  Widget _fontSizeButton(IconData icon, VoidCallback? onPressed) {
    return IconButton(
      icon: Icon(icon, size: 19),
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildContent(ThemeData theme) {
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2433) : Colors.white,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
            child: SelectableText.rich(
              _buildTextSpan(theme),
              style: TextStyle(
                fontSize: _fontSize,
                height: 1.85,
                fontFamily: _isSerif ? 'Georgia' : null,
                color: cs.onSurface,
              ),
              onSelectionChanged: (sel, _) {
                if (!sel.isCollapsed) {
                  final text = _content?.substring(sel.start, sel.end) ?? '';
                  if (text.isNotEmpty) {
                    Clipboard.setData(ClipboardData(text: text));
                  }
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  TextSpan _buildTextSpan(ThemeData theme) {
    final cs = theme.colorScheme;
    final content = _content ?? '';

    if (_searchQuery.isEmpty) return _buildFormattedSpan(content, cs);

    final spans = <InlineSpan>[];
    final lower = content.toLowerCase();
    final lq = _searchQuery.toLowerCase();
    int pos = 0;
    int matchNum = 0;

    while (true) {
      final idx = lower.indexOf(lq, pos);
      if (idx == -1) {
        if (pos < content.length) spans.add(TextSpan(text: content.substring(pos)));
        break;
      }
      if (idx > pos) spans.add(TextSpan(text: content.substring(pos, idx)));
      matchNum++;
      final isCurrent = matchNum == _currentMatch;
      spans.add(TextSpan(
        text: content.substring(idx, idx + _searchQuery.length),
        style: TextStyle(
          backgroundColor: isCurrent ? cs.primary : cs.primaryContainer,
          color: isCurrent ? cs.onPrimary : cs.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ));
      pos = idx + _searchQuery.length;
    }

    return TextSpan(children: spans);
  }

  TextSpan _buildFormattedSpan(String content, ColorScheme cs) {
    final lines = content.split('\n');
    final spans = <InlineSpan>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        spans.add(const TextSpan(text: '\n'));
        continue;
      }

      final prevEmpty = i == 0 || lines[i - 1].trim().isEmpty;
      final nextEmpty =
          i == lines.length - 1 || lines[i + 1].trim().isEmpty;
      final isShort = trimmed.length <= 72;
      final noTrailPunct = !trimmed.endsWith('.') &&
          !trimmed.endsWith(',') &&
          !trimmed.endsWith(';') &&
          !trimmed.endsWith(':');

      final isHeading = prevEmpty && nextEmpty && isShort && noTrailPunct;

      if (isHeading) {
        final isAllCaps = trimmed == trimmed.toUpperCase() &&
            RegExp(r'[A-Z]').hasMatch(trimmed);
        spans.add(TextSpan(
          text: '$trimmed\n',
          style: TextStyle(
            fontSize: isAllCaps ? _fontSize + 1 : _fontSize + 3,
            fontWeight: FontWeight.w700,
            height: 2.4,
            color: cs.onSurface,
            letterSpacing: isAllCaps ? 0.8 : 0,
          ),
        ));
      } else {
        spans.add(TextSpan(text: '$line\n'));
      }
    }

    return TextSpan(children: spans);
  }

  Widget _buildStatusBar(ColorScheme cs) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline.withValues(alpha: 0.15))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(Icons.description_outlined,
              size: 13, color: cs.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 6),
          Text(
            'Word · $_wordCount so\'z · $_charCount belgi',
            style: TextStyle(
                fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5)),
          ),
          const Spacer(),
          if (_searchQuery.isNotEmpty) ...[
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _matchCount > 0
                    ? cs.primaryContainer
                    : cs.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _matchCount > 0 ? '$_matchCount ta topildi' : 'Topilmadi',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _matchCount > 0
                      ? cs.onPrimaryContainer
                      : cs.onErrorContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildError() {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.description_rounded,
                size: 60, color: Colors.blue),
          ),
          const SizedBox(height: 20),
          Text('Word fayl ochib bo\'lmadi',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            'Fayl buzilgan yoki qo\'llab-quvvatlanmaydi',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}
