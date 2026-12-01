import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../models/mutoon.dart';
import '../theme/app_theme.dart';
import '../widgets/dark_mode_toggle.dart';

/// Opens a mutoon level's original PDF. On every platform with real file
/// storage (Android/iOS/Windows/macOS/Linux), it opens from a writable
/// local copy — never straight from the read-only asset bundle — so that
/// highlights the user draws can be saved back into the file itself via
/// `PdfViewerController.saveDocument()` and survive closing the app. The
/// web build has no such filesystem (`path_provider` has no web
/// implementation), so there it opens the asset bytes directly in memory
/// and highlighting stays session-only rather than persisted.
class MutoonPdfScreen extends StatefulWidget {
  const MutoonPdfScreen({super.key, required this.level, this.initialPage});

  final MutoonLevel level;
  final int? initialPage;

  @override
  State<MutoonPdfScreen> createState() => _MutoonPdfScreenState();
}

class _MutoonPdfScreenState extends State<MutoonPdfScreen> {
  final _controller = PdfViewerController();
  File? _localFile;
  Uint8List? _memoryBytes;
  int? _activeColorIndex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _prepareSource();
  }

  Future<void> _prepareSource() async {
    if (kIsWeb) {
      final bytes = await rootBundle.load(widget.level.pdfAsset);
      if (!mounted) return;
      setState(() => _memoryBytes = bytes.buffer.asUint8List());
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory('${dir.path}/mutoon_pdfs');
    if (!await pdfDir.exists()) await pdfDir.create(recursive: true);
    final file = File('${pdfDir.path}/${widget.level.id}.pdf');
    if (!await file.exists()) {
      final bytes = await rootBundle.load(widget.level.pdfAsset);
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    }
    if (!mounted) return;
    setState(() => _localFile = file);
  }

  Future<void> _persistAnnotations() async {
    if (_localFile == null || _saving) return;
    _saving = true;
    try {
      final bytes = await _controller.saveDocument();
      await _localFile!.writeAsBytes(bytes, flush: true);
    } finally {
      _saving = false;
    }
  }

  void _pickColor(int index) {
    setState(() => _activeColorIndex = index);
    _controller.annotationMode = PdfAnnotationMode.highlight;
    _controller.annotationSettings.highlight.color = kHighlightColors[index];
  }

  void _stopHighlighting() {
    setState(() => _activeColorIndex = null);
    _controller.annotationMode = PdfAnnotationMode.none;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: const [DarkModeToggle()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: _HighlightBar(
            activeColorIndex: _activeColorIndex,
            onPick: _pickColor,
            onStop: _stopHighlighting,
          ),
        ),
      ),
      body: _buildViewer(),
    );
  }

  Widget _buildViewer() {
    void onLoaded(PdfDocumentLoadedDetails details) {
      if (widget.initialPage != null) {
        _controller.jumpToPage(widget.initialPage!);
      }
    }

    if (_localFile != null) {
      return SfPdfViewer.file(
        _localFile!,
        controller: _controller,
        canShowTextSelectionMenu: true,
        onDocumentLoaded: onLoaded,
        onAnnotationAdded: (annotation) => _persistAnnotations(),
        onAnnotationRemoved: (annotation) => _persistAnnotations(),
      );
    }
    if (_memoryBytes != null) {
      return SfPdfViewer.memory(
        _memoryBytes!,
        controller: _controller,
        canShowTextSelectionMenu: true,
        onDocumentLoaded: onLoaded,
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}

class _HighlightBar extends StatelessWidget {
  const _HighlightBar({
    required this.activeColorIndex,
    required this.onPick,
    required this.onStop,
  });

  final int? activeColorIndex;
  final void Function(int) onPick;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('تظليل:', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 8),
          for (var i = 0; i < kHighlightColors.length; i++)
            GestureDetector(
              onTap: () => onPick(i),
              child: Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: kHighlightColors[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: activeColorIndex == i
                        ? Theme.of(context).colorScheme.primary
                        : Colors.black12,
                    width: activeColorIndex == i ? 3 : 1,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'إيقاف التظليل',
            icon: const Icon(Icons.not_interested),
            color: activeColorIndex == null
                ? Theme.of(context).colorScheme.primary
                : null,
            onPressed: onStop,
          ),
        ],
      ),
    );
  }
}
