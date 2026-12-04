import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';

class PdfViewerScreen extends StatefulWidget {
  final String path;
  final String title;

  const PdfViewerScreen({super.key, required this.path, required this.title});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PDFViewController? _controller;
  int _currentPage = 0;
  int _totalPages = 0;
  bool _isReady = false;
  bool _hasError = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (_isReady && _totalPages > 0)
              Text(
                '$_currentPage / $_totalPages bet',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          if (_isReady && _totalPages > 1) ...[
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
              onPressed: _currentPage > 1
                  ? () => _controller?.setPage(_currentPage - 2)
                  : null,
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
              onPressed: _currentPage < _totalPages
                  ? () => _controller?.setPage(_currentPage)
                  : null,
            ),
          ],
        ],
      ),
      body: _hasError
          ? _buildError()
          : Stack(
              children: [
                PDFView(
                  filePath: widget.path,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: true,
                  pageSnap: true,
                  fitPolicy: FitPolicy.BOTH,
                  onRender: (pages) => setState(() {
                    _totalPages = pages ?? 0;
                    _isReady = true;
                  }),
                  onError: (_) => setState(() => _hasError = true),
                  onPageError: (page, err) {},
                  onViewCreated: (controller) => _controller = controller,
                  onPageChanged: (page, _) => setState(() {
                    _currentPage = (page ?? 0) + 1;
                  }),
                ),
                if (!_isReady)
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
    );
  }

  Widget _buildError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'PDF ochib bo\'lmadi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Fayl buzilgan yoki o\'qib bo\'lmaydi',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
}
