import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';
import '../models/ocr_text_block.dart';
import '../services/ai_provider_router.dart';
import '../services/ocr_service.dart';
import '../services/translation_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/lens_text_overlay.dart';

class NoxLensScreen extends StatefulWidget {
  final AppSettings settings;
  final AiProviderRouter voiceRouter;
  final ValueChanged<String> onSendToHomeSearch;

  const NoxLensScreen({
    super.key,
    required this.settings,
    required this.voiceRouter,
    required this.onSendToHomeSearch,
  });

  @override
  State<NoxLensScreen> createState() => _NoxLensScreenState();
}

class _NoxLensScreenState extends State<NoxLensScreen>
    with SingleTickerProviderStateMixin {
  final OcrService _ocrService = OcrService();
  final TranslationService _translationService = TranslationService();

  CameraController? _cameraController;
  bool _cameraReady = false;
  String? _cameraError;

  bool _flashVisible = false;
  bool _isScanning = false;
  bool _isTranslating = false;
  bool _isSpeaking = false;

  String? _capturedPath;
  Size _imageSize = const Size(1080, 1920);
  List<OcrTextBlock> _blocks = [];
  int? _startIdx;
  int? _endIdx;
  String? _translatedText;

  late final AnimationController _previewBeamController;

  @override
  void initState() {
    super.initState();
    _previewBeamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _cameraError = 'No camera detected on this device.');
        }
        return;
      }

      final backCam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        backCam,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }

      setState(() {
        _cameraController = ctrl;
        _cameraReady = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _cameraError = 'Unable to open camera: $e');
      }
    }
  }

  @override
  void dispose() {
    _previewBeamController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  String get _selectedText {
    if (_blocks.isEmpty) return '';
    if (_startIdx != null && _endIdx != null) {
      final lo = math.min(_startIdx!, _endIdx!).clamp(0, _blocks.length - 1);
      final hi = math.max(_startIdx!, _endIdx!).clamp(0, _blocks.length - 1);
      return _blocks.sublist(lo, hi + 1).map((b) => b.text).join(' ');
    }
    return _blocks.map((b) => b.text).join(' ');
  }

  bool get _hasSelection => _startIdx != null && _endIdx != null;

  Future<void> _captureAndScan() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized || _isScanning) return;

    // Shutter Flash Animation
    setState(() => _flashVisible = true);
    await Future.delayed(const Duration(milliseconds: 110));
    if (mounted) setState(() => _flashVisible = false);

    try {
      final xFile = await ctrl.takePicture();
      if (!mounted) return;

      setState(() {
        _capturedPath = xFile.path;
        _blocks = [];
        _startIdx = null;
        _endIdx = null;
        _translatedText = null;
        _isScanning = true;
      });

      final result = await _ocrService.scanImage(
        imagePath: xFile.path,
        preferredLanguage: widget.settings.defaultLanguage,
      );

      if (!mounted) return;
      setState(() {
        _capturedPath = result.normalizedImagePath;
        _imageSize = result.imageSize;
        _blocks = result.blocks;
        _isScanning = false;
      });

      if (result.blocks.isEmpty) {
        _showSnack('No text detected in this photo. Try again closer.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        _showSnack('Scan failed: $e');
      }
    }
  }

  void _retakePhoto() {
    setState(() {
      _capturedPath = null;
      _blocks = [];
      _startIdx = null;
      _endIdx = null;
      _translatedText = null;
      _isScanning = false;
    });
  }

  void _selectAllText() {
    if (_blocks.isEmpty) return;
    setState(() {
      _startIdx = 0;
      _endIdx = _blocks.length - 1;
      _translatedText = null;
    });
  }

  Future<void> _copySelected() async {
    final text = _selectedText.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('Copied to clipboard');
  }

  Future<void> _listenSelected() async {
    final text = _selectedText.trim();
    if (text.isEmpty) return;

    final result = await widget.voiceRouter.speak(
      text: text,
      settings: widget.settings,
      onSpeakingChanged: (speaking) {
        if (mounted) setState(() => _isSpeaking = speaking);
      },
    );

    if (result.notice != null && mounted) {
      _showSnack(result.notice!);
    }
  }

  Future<void> _translateSelected() async {
    final text = _selectedText.trim();
    if (text.isEmpty || _isTranslating) return;

    setState(() => _isTranslating = true);
    try {
      final targetLang = widget.settings.defaultLanguage == AppLanguage.hindi
          ? AppLanguage.hindi
          : AppLanguage.english;

      final translated = await _translationService.translate(
        text: text,
        targetLanguage: targetLang,
        settings: widget.settings,
      );

      if (mounted) {
        setState(() {
          _translatedText = translated;
          _isTranslating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isTranslating = false);
        _showSnack(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _sendToSearch() {
    final text = _selectedText.trim();
    if (text.isEmpty) return;
    widget.onSendToHomeSearch(text);
    Navigator.of(context).pop();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050811),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar (Screenshot 1 & 2 style)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      if (_capturedPath != null) {
                        _retakePhoto();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Nox Lens',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
                    ),
                    color: const Color(0xFF0F172A),
                    onSelected: (value) {
                      if (value == 'retake') _retakePhoto();
                      if (value == 'select_all') _selectAllText();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'select_all',
                        child: Text(
                          'Select all text',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'retake',
                        child: Text(
                          'Retake photo',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Center Camera OR Captured Image Overlay
            Expanded(
              child: Stack(
                children: [
                  if (_capturedPath == null)
                    _buildLiveCameraView()
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: LensTextOverlay(
                        imagePath: _capturedPath!,
                        imageSize: _imageSize,
                        blocks: _blocks,
                        startIdx: _startIdx,
                        endIdx: _endIdx,
                        isScanning: _isScanning,
                        onSelectionChanged: (s, e) {
                          setState(() {
                            _startIdx = s;
                            _endIdx = e;
                            _translatedText = null;
                          });
                        },
                      ),
                    ),

                  // Floating Action Bar (Screenshot 1 & 2 style)
                  if (_capturedPath != null && !_isScanning && _blocks.isNotEmpty)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: _hasSelection
                          ? _buildSelectionActionPill()
                          : _buildInitialActionRow(),
                    ),

                  // Shutter Flash Overlay
                  if (_flashVisible)
                    AnimatedOpacity(
                      opacity: _flashVisible ? 0.85 : 0.0,
                      duration: const Duration(milliseconds: 100),
                      child: Container(color: Colors.white),
                    ),
                ],
              ),
            ),

            // Bottom Sheet / Capture Controls
            if (_capturedPath == null)
              _buildCaptureFooter()
            else
              _buildResultBottomSheet(),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveCameraView() {
    if (_cameraError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _cameraError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (!_cameraReady || _cameraController == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(_cameraController!),

            // Live Blue Scanner Beam Preview
            AnimatedBuilder(
              animation: _previewBeamController,
              builder: (context, _) {
                return FractionallySizedBox(
                  alignment: Alignment(
                    0,
                    (_previewBeamController.value * 2) - 1,
                  ),
                  heightFactor: 0.008,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Colors.transparent,
                          Color(0xFF38BDF8),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.7),
                          blurRadius: 16,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Hint Badge
            Positioned(
              top: 16,
              left: 0,
              right: 0,
              child: Center(
                child: GlassContainer(
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: const Text(
                    'Point camera at text and capture',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _cameraReady ? _captureAndScan : null,
            child: Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF38BDF8),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF06B6D4)],
                  ),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Screenshot 2 Style: "Select text" pill + Translate circle button
  Widget _buildInitialActionRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _selectAllText,
          child: GlassContainer(
            borderRadius: 28,
            tintColor: const Color(0xFF0F172A),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            child: const Text(
              'Select text',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: _translateSelected,
          child: GlassContainer(
            borderRadius: 28,
            tintColor: const Color(0xFF0F172A),
            padding: const EdgeInsets.all(13),
            child: _isTranslating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF38BDF8),
                    ),
                  )
                : const Icon(
                    Icons.translate_rounded,
                    color: Color(0xFF38BDF8),
                    size: 22,
                  ),
          ),
        ),
      ],
    );
  }

  // Screenshot 1 Style: Copy | Listen | Translate | Search pill
  Widget _buildSelectionActionPill() {
    return GlassContainer(
      borderRadius: 28,
      tintColor: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _pillAction('Copy', Icons.copy_rounded, _copySelected),
          _pillAction(
            _isSpeaking ? 'Speaking' : 'Listen',
            Icons.volume_up_rounded,
            _listenSelected,
          ),
          _pillAction(
            _isTranslating ? '...' : 'Translate',
            Icons.translate_rounded,
            _translateSelected,
          ),
          _pillAction('Search', Icons.search_rounded, _sendToSearch),
        ],
      ),
    );
  }

  Widget _pillAction(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: const Color(0xFF38BDF8)),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultBottomSheet() {
    final displayText = _translatedText ?? _selectedText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: GlassContainer(
        borderRadius: 24,
        tintColor: const Color(0xFF0F172A),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  _translatedText != null
                      ? Icons.translate_rounded
                      : Icons.text_snippet_rounded,
                  size: 17,
                  color: const Color(0xFF38BDF8),
                ),
                const SizedBox(width: 8),
                Text(
                  _isScanning
                      ? 'Scanning image...'
                      : (_translatedText != null
                          ? 'Translated Text'
                          : (_hasSelection ? 'Selected Text' : 'Detected Text')),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF38BDF8),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _retakePhoto,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retake'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 92),
              child: SingleChildScrollView(
                child: Text(
                  _isScanning
                      ? 'Detecting text regions on your photo...'
                      : (displayText.isEmpty
                          ? 'Tap any highlighted line above to select it.'
                          : displayText),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
