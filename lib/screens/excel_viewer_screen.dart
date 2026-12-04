import 'dart:io';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/material.dart';

class ExcelViewerScreen extends StatefulWidget {
  final String path;
  final String title;
  final String extension;

  const ExcelViewerScreen({
    super.key,
    required this.path,
    required this.title,
    required this.extension,
  });

  @override
  State<ExcelViewerScreen> createState() => _ExcelViewerScreenState();
}

class _ExcelViewerScreenState extends State<ExcelViewerScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  Excel? _excel;
  List<String> _sheets = [];
  int _activeSheet = 0;

  // Synced scroll controllers
  late ScrollController _hData;
  late ScrollController _hHeader;
  late ScrollController _vData;
  late ScrollController _vRowNum;
  bool _hSync = false;
  bool _vSync = false;

  // Selection
  int _selRow = -1;
  int _selCol = -1;

  // Search
  bool _searchVisible = false;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();
  Set<String> _matches = {};

  // Column widths per sheet
  final Map<String, List<double>> _colWidths = {};

  static const double _rnW = 52.0;   // row-number column width
  static const double _chH = 34.0;   // column-header row height
  static const double _rowH = 34.0;  // data row height
  static const double _minW = 80.0;
  static const double _maxW = 220.0;

  @override
  void initState() {
    super.initState();
    _setupScrollControllers();
    _loadFile();
  }

  void _setupScrollControllers() {
    _hData = ScrollController();
    _hHeader = ScrollController();
    _vData = ScrollController();
    _vRowNum = ScrollController();

    _hData.addListener(() {
      if (!_hSync && _hHeader.hasClients) {
        _hSync = true;
        _hHeader.jumpTo(_hData.offset);
        _hSync = false;
      }
    });
    _hHeader.addListener(() {
      if (!_hSync && _hData.hasClients) {
        _hSync = true;
        _hData.jumpTo(_hHeader.offset);
        _hSync = false;
      }
    });
    _vData.addListener(() {
      if (!_vSync && _vRowNum.hasClients) {
        _vSync = true;
        _vRowNum.jumpTo(_vData.offset);
        _vSync = false;
      }
    });
    _vRowNum.addListener(() {
      if (!_vSync && _vData.hasClients) {
        _vSync = true;
        _vData.jumpTo(_vRowNum.offset);
        _vSync = false;
      }
    });
  }

  @override
  void dispose() {
    _hData.dispose();
    _hHeader.dispose();
    _vData.dispose();
    _vRowNum.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFile() async {
    try {
      if (widget.extension.toLowerCase() == 'csv') {
        await _loadCsv();
        return;
      }
      final bytes = await File(widget.path).readAsBytes();
      final excel = Excel.decodeBytes(bytes);
      final sheets = excel.tables.keys.toList();
      for (final s in sheets) { _computeWidths(excel, s); }
      setState(() {
        _excel = excel;
        _sheets = sheets;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCsv() async {
    final content = await File(widget.path).readAsString();
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];
    for (final line in content.split('\n')) {
      if (line.trim().isEmpty) continue;
      sheet.appendRow(line.split(',').map((c) => TextCellValue(c.trim())).toList());
    }
    _computeWidths(excel, 'Sheet1');
    setState(() {
      _excel = excel;
      _sheets = ['Sheet1'];
      _isLoading = false;
    });
  }

  void _computeWidths(Excel excel, String sheetName) {
    final table = excel.tables[sheetName];
    if (table == null || table.rows.isEmpty) return;
    final rows = table.rows;
    final colCount =
        rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    final widths = List<double>.filled(colCount, _minW);
    for (int ci = 0; ci < colCount; ci++) {
      double w = _minW;
      for (int ri = 0; ri < rows.length && ri < 200; ri++) {
        final cell = ci < rows[ri].length ? rows[ri][ci] : null;
        final len = (cell?.value?.toString() ?? '').length;
        final cw = len * 8.0 + 24;
        if (cw > w) w = cw;
      }
      widths[ci] = w.clamp(_minW, _maxW);
    }
    _colWidths[sheetName] = widths;
  }

  void _search(String query) {
    final found = <String>{};
    if (query.isNotEmpty && _excel != null && _sheets.isNotEmpty) {
      final table = _excel!.tables[_sheets[_activeSheet]];
      if (table != null) {
        for (int ri = 0; ri < table.rows.length; ri++) {
          for (int ci = 0; ci < table.rows[ri].length; ci++) {
            final text = table.rows[ri][ci]?.value?.toString() ?? '';
            if (text.toLowerCase().contains(query.toLowerCase())) {
              found.add('$ri,$ci');
            }
          }
        }
      }
    }
    setState(() {
      _searchQuery = query;
      _matches = found;
    });
  }

  void _switchSheet(int idx) {
    if (_hData.hasClients) _hData.jumpTo(0);
    if (_vData.hasClients) _vData.jumpTo(0);
    setState(() {
      _activeSheet = idx;
      _selRow = -1;
      _selCol = -1;
      _matches = {};
      if (_searchQuery.isNotEmpty) _search(_searchQuery);
    });
  }

  String _colLetter(int i) {
    var s = '';
    var n = i;
    while (n >= 0) {
      s = String.fromCharCode(65 + n % 26) + s;
      n = n ~/ 26 - 1;
    }
    return s;
  }

  bool _isNumeric(String text) =>
      text.isNotEmpty &&
      double.tryParse(text.replaceAll(',', '').replaceAll(' ', '')) != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final sheetName = _sheets.isNotEmpty ? _sheets[_activeSheet] : '';
    final table = _excel?.tables[sheetName];
    final rows = table?.rows ?? [];
    final colWidths = _colWidths[sheetName] ?? [];
    final colCount = colWidths.length;
    final totalW = colWidths.fold<double>(0, (s, w) => s + w);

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
                  if (!_isLoading && !_hasError && table != null)
                    Text(
                      '${rows.length} qator · $colCount ustun',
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
                        hintText: 'Hujayradan qidirish...',
                        isDense: true,
                        filled: true,
                        fillColor: cs.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        suffixText: _matches.isNotEmpty
                            ? '${_matches.length} ta'
                            : null,
                        suffixStyle: TextStyle(
                            fontSize: 12,
                            color: cs.primary,
                            fontWeight: FontWeight.w600),
                      ),
                      onChanged: _search,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() {
                    _searchVisible = false;
                    _searchQuery = '';
                    _matches = {};
                    _searchCtrl.clear();
                  }),
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => setState(() => _searchVisible = true),
                ),
              ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? _buildError()
              : Column(
                  children: [
                    if (_selRow >= 0 && _selCol >= 0)
                      _buildFormulaBar(rows, cs),
                    Expanded(
                      child: _buildGrid(rows, colWidths, totalW, colCount, cs),
                    ),
                    if (_sheets.length > 1) _buildSheetTabs(cs),
                    _buildStatusBar(rows, colCount, cs),
                  ],
                ),
    );
  }

  Widget _buildFormulaBar(List<List<Data?>> rows, ColorScheme cs) {
    final sheetName = _sheets[_activeSheet];
    final table = _excel?.tables[sheetName];
    final cellRef = '${_colLetter(_selCol)}${_selRow + 1}';
    var cellValue = '';
    if (table != null && _selRow < table.rows.length) {
      final row = table.rows[_selRow];
      if (_selCol < row.length) {
        cellValue = row[_selCol]?.value?.toString() ?? '';
      }
    }

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          bottom: BorderSide(color: cs.outline.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.4),
              border: Border(
                  right: BorderSide(color: cs.outline.withValues(alpha: 0.25))),
            ),
            child: Text(
              cellRef,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: cs.primary),
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.functions_rounded,
                size: 14, color: cs.onSurface.withValues(alpha: 0.35)),
          ),
          Expanded(
            child: Text(
              cellValue,
              style:
                  TextStyle(fontSize: 13, color: cs.onSurface),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(
    List<List<Data?>> rows,
    List<double> colWidths,
    double totalW,
    int colCount,
    ColorScheme cs,
  ) {
    return Stack(
      children: [
        // ── Data area (scrolls both ways) ──────────────────────────
        Positioned(
          top: _chH,
          left: _rnW,
          right: 0,
          bottom: 0,
          child: SingleChildScrollView(
            controller: _hData,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalW,
              child: ListView.builder(
                controller: _vData,
                itemCount: rows.length,
                itemExtent: _rowH,
                itemBuilder: (ctx, ri) =>
                    _buildDataRow(ri, rows[ri], colWidths, cs),
              ),
            ),
          ),
        ),

        // ── Frozen column headers ──────────────────────────────────
        Positioned(
          top: 0,
          left: _rnW,
          right: 0,
          height: _chH,
          child: SingleChildScrollView(
            controller: _hHeader,
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: SizedBox(
              width: totalW,
              child: Row(
                children: List.generate(colCount, (ci) {
                  final w = ci < colWidths.length ? colWidths[ci] : _minW;
                  final isSelCol = ci == _selCol;
                  return Container(
                    width: w,
                    height: _chH,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelCol
                          ? cs.primaryContainer.withValues(alpha: 0.35)
                          : cs.surfaceContainerLow,
                      border: Border(
                        right: BorderSide(
                            color: cs.outline.withValues(alpha: 0.2), width: 0.5),
                        bottom: BorderSide(
                            color: cs.outline.withValues(alpha: 0.45), width: 1),
                      ),
                    ),
                    child: Text(
                      _colLetter(ci),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelCol
                            ? cs.primary
                            : cs.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),

        // ── Frozen row numbers ─────────────────────────────────────
        Positioned(
          top: _chH,
          left: 0,
          width: _rnW,
          bottom: 0,
          child: ListView.builder(
            controller: _vRowNum,
            itemCount: rows.length,
            itemExtent: _rowH,
            physics: const ClampingScrollPhysics(),
            itemBuilder: (ctx, ri) {
              final isSel = ri == _selRow;
              return Container(
                width: _rnW,
                height: _rowH,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSel
                      ? cs.primaryContainer.withValues(alpha: 0.35)
                      : cs.surfaceContainerLow,
                  border: Border(
                    right: BorderSide(
                        color: cs.outline.withValues(alpha: 0.45), width: 1),
                    bottom: BorderSide(
                        color: cs.outline.withValues(alpha: 0.15), width: 0.5),
                  ),
                ),
                child: Text(
                  '${ri + 1}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isSel
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.45),
                    fontWeight:
                        isSel ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              );
            },
          ),
        ),

        // ── Corner cell ────────────────────────────────────────────
        Positioned(
          top: 0,
          left: 0,
          width: _rnW,
          height: _chH,
          child: Container(
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(
                right: BorderSide(
                    color: cs.outline.withValues(alpha: 0.45), width: 1),
                bottom: BorderSide(
                    color: cs.outline.withValues(alpha: 0.45), width: 1),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataRow(
    int ri,
    List<Data?> row,
    List<double> colWidths,
    ColorScheme cs,
  ) {
    final isSelRow = ri == _selRow;

    return Container(
      height: _rowH,
      color: isSelRow
          ? cs.primaryContainer.withValues(alpha: 0.18)
          : ri.isOdd
              ? cs.surfaceContainerLow.withValues(alpha: 0.6)
              : null,
      child: Row(
        children: List.generate(colWidths.length, (ci) {
          final cell = ci < row.length ? row[ci] : null;
          final text = cell?.value?.toString() ?? '';
          final isSelCell = isSelRow && ci == _selCol;
          final isMatch = _matches.contains('$ri,$ci');
          final isNum = _isNumeric(text);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _selRow = ri;
              _selCol = ci;
            }),
            child: Container(
              width: colWidths[ci],
              height: _rowH,
              alignment: isNum ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: isSelCell
                    ? cs.primary.withValues(alpha: 0.12)
                    : isMatch
                        ? Colors.amber.withValues(alpha: 0.25)
                        : null,
                border: Border(
                  right: BorderSide(
                      color: cs.outline.withValues(alpha: 0.18), width: 0.5),
                  bottom: BorderSide(
                      color: cs.outline.withValues(alpha: 0.12), width: 0.5),
                  left: isSelCell
                      ? BorderSide(color: cs.primary, width: 1.5)
                      : BorderSide.none,
                  top: isSelCell
                      ? BorderSide(color: cs.primary, width: 1.5)
                      : BorderSide.none,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: text.isEmpty
                  ? null
                  : Text(
                      text,
                      style: TextStyle(
                        fontSize: 13,
                        color: isNum
                            ? cs.onSurface
                            : cs.onSurface,
                        fontWeight: ri == 0
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSheetTabs(ColorScheme cs) {
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: cs.outline.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _sheets.length,
              itemBuilder: (ctx, i) {
                final active = i == _activeSheet;
                return GestureDetector(
                  onTap: () => _switchSheet(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: active ? cs.surface : Colors.transparent,
                      border: Border(
                        top: BorderSide(
                          color: active ? cs.primary : Colors.transparent,
                          width: 2,
                        ),
                        right: BorderSide(
                            color: cs.outline.withValues(alpha: 0.15)),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.table_chart_rounded,
                          size: 13,
                          color: active
                              ? cs.primary
                              : cs.onSurface.withValues(alpha: 0.4),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _sheets[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: active
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: active
                                ? cs.primary
                                : cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(
      List<List<Data?>> rows, int colCount, ColorScheme cs) {
    String selInfo = '';
    if (_selRow >= 0 && _selCol >= 0) {
      selInfo = ' · ${_colLetter(_selCol)}${_selRow + 1} tanlandi';
    }
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outline.withValues(alpha: 0.15))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(Icons.table_chart_outlined,
              size: 12, color: cs.onSurface.withValues(alpha: 0.4)),
          const SizedBox(width: 6),
          Text(
            '${rows.length} qator · $colCount ustun$selInfo',
            style: TextStyle(
                fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5)),
          ),
          const Spacer(),
          if (_searchQuery.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _matches.isNotEmpty
                    ? cs.primaryContainer
                    : cs.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _matches.isNotEmpty
                    ? '${_matches.length} ta topildi'
                    : 'Topilmadi',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _matches.isNotEmpty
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
              color: Colors.green.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.table_chart_rounded,
                size: 60, color: Colors.green),
          ),
          const SizedBox(height: 20),
          Text('Excel fayl ochib bo\'lmadi',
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
