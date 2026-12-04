import 'dart:io';
import 'package:flutter/material.dart';

class TxtViewerScreen extends StatefulWidget {
  final String path;
  final String title;
  const TxtViewerScreen({super.key, required this.path, required this.title});

  @override
  State<TxtViewerScreen> createState() => _TxtViewerScreenState();
}

class _TxtViewerScreenState extends State<TxtViewerScreen> {
  List<String> _lines = [];
  bool _isLoading = true;
  bool _hasError = false;
  double _fontSize = 13;
  bool _wrapLines = true;
  bool _showLineNums = true;

  // Search
  bool _searchVisible = false;
  String _searchQuery = '';
  int _matchCount = 0;
  int _currentMatch = 0;
  List<(int lineIdx, int charIdx)> _matchPos = [];
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  // Stats
  int _wordCount = 0;
  int _charCount = 0;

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
      final content = await File(widget.path).readAsString();
      final words = content.isEmpty
          ? 0
          : content.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      setState(() {
        _lines = content.split('\n');
        _wordCount = words;
        _charCount = content.length;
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
    final positions = <(int, int)>[];
    if (query.isNotEmpty) {
      final lq = query.toLowerCase();
      for (int li = 0; li < _lines.length; li++) {
        final lower = _lines[li].toLowerCase();
        int idx = 0;
        while (true) {
          final pos = lower.indexOf(lq, idx);
          if (pos == -1) break;
          positions.add((li, pos));
          idx = pos + 1;
        }
      }
    }
    setState(() {
      _searchQuery = query;
      _matchPos = positions;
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

  void _scrollToMatch(int idx) {
    if (idx >= _matchPos.length) return;
    final lineIdx = _matchPos[idx].$1;
    final itemH = _fontSize * 1.6 + 6;
    final target = lineIdx * itemH - 150;
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        target.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _showGoToLine() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Qatorga o\'tish'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '1 – ${_lines.length}',
            border: const OutlineInputBorder(),
            labelText: 'Qator raqami',
          ),
          onSubmitted: (_) => _gotoLine(ctrl.text, ctx),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Bekor')),
          FilledButton(
              onPressed: () => _gotoLine(ctrl.text, ctx),
              child: const Text('O\'tish')),
        ],
      ),
    );
  }

  void _gotoLine(String val, BuildContext ctx) {
    final n = int.tryParse(val.trim());
    if (n != null && n >= 1 && n <= _lines.length) {
      Navigator.pop(ctx);
      final itemH = _fontSize * 1.6 + 6;
      _scrollCtrl.animateTo(
        ((n - 1) * itemH).clamp(0.0, double.infinity),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  double get _lineNumWidth {
    if (!_showLineNums) return 0;
    final digits = _lines.length.toString().length;
    return (digits * 9.0 + 20).clamp(40.0, 72.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: _searchVisible
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  if (!_isLoading && !_hasError)
                    Text(
                      '${_lines.length} qator · $_wordCount so\'z',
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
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
                    _showLineNums
                        ? Icons.format_list_numbered_rounded
                        : Icons.format_list_bulleted_rounded,
                    size: 22,
                  ),
                  tooltip: 'Qator raqamlari',
                  onPressed: () =>
                      setState(() => _showLineNums = !_showLineNums),
                ),
                IconButton(
                  icon: Icon(
                    _wrapLines
                        ? Icons.wrap_text_rounded
                        : Icons.notes_rounded,
                    size: 22,
                  ),
                  tooltip: 'Qatorni burish',
                  onPressed: () => setState(() => _wrapLines = !_wrapLines),
                ),
                IconButton(
                  icon: const Icon(Icons.vertical_align_center_rounded,
                      size: 22),
                  tooltip: 'Qatorga o\'tish',
                  onPressed: _isLoading ? null : _showGoToLine,
                ),
                IconButton(
                  icon: const Icon(Icons.text_decrease_rounded, size: 19),
                  visualDensity: VisualDensity.compact,
                  onPressed:
                      _fontSize > 10 ? () => setState(() => _fontSize--) : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text('${_fontSize.toInt()}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  icon: const Icon(Icons.text_increase_rounded, size: 19),
                  visualDensity: VisualDensity.compact,
                  onPressed:
                      _fontSize < 28 ? () => setState(() => _fontSize++) : null,
                ),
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

  Widget _buildContent(ThemeData theme) {
    final cs = theme.colorScheme;
    final lnW = _lineNumWidth;

    if (_wrapLines) {
      return ListView.builder(
        controller: _scrollCtrl,
        itemCount: _lines.length,
        itemBuilder: (ctx, i) => _buildLine(i, lnW, cs),
      );
    }

    // No-wrap: horizontal scroll wrapping the list
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final maxLen =
            _lines.fold<int>(0, (m, l) => l.length > m ? l.length : m);
        final noWrapW =
            (maxLen * _fontSize * 0.62 + lnW + 32).clamp(constraints.maxWidth, 6000.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: noWrapW,
            child: ListView.builder(
              controller: _scrollCtrl,
              itemCount: _lines.length,
              itemBuilder: (ctx, i) => _buildLine(i, lnW, cs),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLine(int i, double lnW, ColorScheme cs) {
    final line = _lines[i];
    final lineMatches = _searchQuery.isNotEmpty
        ? _matchPos.where((m) => m.$1 == i).map((m) => m.$2).toList()
        : <int>[];
    final isCurLine = _currentMatch > 0 &&
        _currentMatch <= _matchPos.length &&
        _matchPos[_currentMatch - 1].$1 == i;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_showLineNums)
          Container(
            width: lnW,
            padding: EdgeInsets.only(
                right: 10, top: _fontSize * 0.25, bottom: _fontSize * 0.25),
            decoration: BoxDecoration(
              color: isCurLine
                  ? cs.primaryContainer.withValues(alpha: 0.25)
                  : cs.surfaceContainerLow,
              border: Border(
                  right: BorderSide(
                      color: cs.outline.withValues(alpha: 0.2), width: 0.5)),
            ),
            child: Text(
              '${i + 1}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: _fontSize - 2,
                height: 1.6,
                color: isCurLine
                    ? cs.primary.withValues(alpha: 0.8)
                    : cs.onSurface.withValues(alpha: 0.28),
                fontFamily: 'monospace',
              ),
            ),
          ),
        Expanded(
          child: Container(
            color: isCurLine && lineMatches.isNotEmpty
                ? cs.primaryContainer.withValues(alpha: 0.08)
                : null,
            padding: EdgeInsets.only(
              left: _showLineNums ? 12 : 16,
              right: 16,
              top: _fontSize * 0.25,
              bottom: _fontSize * 0.25,
            ),
            child: lineMatches.isEmpty
                ? Text(
                    line.isEmpty ? ' ' : line,
                    style: TextStyle(
                      fontSize: _fontSize,
                      height: 1.6,
                      fontFamily: 'monospace',
                      color: cs.onSurface,
                    ),
                    softWrap: _wrapLines,
                    overflow:
                        _wrapLines ? TextOverflow.visible : TextOverflow.clip,
                  )
                : _buildHighlightedLine(line, lineMatches, i, cs),
          ),
        ),
      ],
    );
  }

  Widget _buildHighlightedLine(
      String line, List<int> starts, int lineIdx, ColorScheme cs) {
    final spans = <InlineSpan>[];
    final qLen = _searchQuery.length;
    int pos = 0;

    for (final start in starts..sort()) {
      if (start > pos) {
        spans.add(TextSpan(text: line.substring(pos, start)));
      }
      final end = (start + qLen).clamp(0, line.length);
      final isCur = _currentMatch > 0 &&
          _currentMatch <= _matchPos.length &&
          _matchPos[_currentMatch - 1].$1 == lineIdx &&
          _matchPos[_currentMatch - 1].$2 == start;
      spans.add(TextSpan(
        text: line.substring(start, end),
        style: TextStyle(
          backgroundColor: isCur ? cs.primary : cs.primaryContainer,
          color: isCur ? cs.onPrimary : cs.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ));
      pos = end;
    }
    if (pos < line.length) spans.add(TextSpan(text: line.substring(pos)));

    return Text.rich(
      TextSpan(children: spans),
      style: TextStyle(
        fontSize: _fontSize,
        height: 1.6,
        fontFamily: 'monospace',
        color: cs.onSurface,
      ),
      softWrap: _wrapLines,
    );
  }

  Widget _buildStatusBar(ColorScheme cs) {
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline.withValues(alpha: 0.15))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(Icons.article_outlined,
              size: 12, color: cs.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 6),
          Text(
            '${_lines.length} qator · $_wordCount so\'z · $_charCount belgi',
            style: TextStyle(
                fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5)),
          ),
          const Spacer(),
          if (_searchQuery.isNotEmpty)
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
              color: Colors.orange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.article_rounded,
                size: 60, color: Colors.orange),
          ),
          const SizedBox(height: 20),
          Text('Fayl ochib bo\'lmadi',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            'Fayl topilmadi yoki o\'qib bo\'lmaydi',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}
