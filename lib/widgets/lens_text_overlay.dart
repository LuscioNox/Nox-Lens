import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ocr_text_block.dart';

class LensTextOverlay extends StatefulWidget {
  final String imagePath;
  final Size imageSize;
  final List<OcrTextBlock> blocks;
  final int? startIdx;
  final int? endIdx;
  final bool isScanning;
  final void Function(int? start, int? end) onSelectionChanged;

  const LensTextOverlay({
    super.key,
    required this.imagePath,
    required this.imageSize,
    required this.blocks,
    required this.startIdx,
    required this.endIdx,
    required this.isScanning,
    required this.onSelectionChanged,
  });

  @override
  State<LensTextOverlay> createState() => _LensTextOverlayState();
}

class _LensTextOverlayState extends State<LensTextOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanController;
  int? _dragAnchor;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    if (widget.isScanning) _scanController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant LensTextOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning && !_scanController.isAnimating) {
      _scanController.repeat(reverse: true);
    } else if (!widget.isScanning && _scanController.isAnimating) {
      _scanController.stop();
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  bool _isIndexSelected(int index) {
    if (widget.startIdx == null || widget.endIdx == null) return false;
    final lo = math.min(widget.startIdx!, widget.endIdx!);
    final hi = math.max(widget.startIdx!, widget.endIdx!);
    return index >= lo && index <= hi;
  }

  int? _hitTestBlock(Offset localPos, double scale, double ox, double oy) {
    for (int i = 0; i < widget.blocks.length; i++) {
      final b = widget.blocks[i].boundingBox;
      final r = Rect.fromLTWH(
        ox + b.left * scale,
        oy + b.top * scale,
        b.width * scale,
        b.height * scale,
      ).inflate(6);
      if (r.contains(localPos)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final imgW = widget.imageSize.width <= 0 ? 1080.0 : widget.imageSize.width;
        final imgH = widget.imageSize.height <= 0 ? 1920.0 : widget.imageSize.height;

        final scale = math.min(maxW / imgW, maxH / imgH);
        final drawW = imgW * scale;
        final drawH = imgH * scale;
        final offsetX = (maxW - drawW) / 2;
        final offsetY = (maxH - drawH) / 2;

        final imageRect = Rect.fromLTWH(offsetX, offsetY, drawW, drawH);

        int? selStart;
        int? selEnd;
        if (widget.startIdx != null && widget.endIdx != null) {
          selStart = math.min(widget.startIdx!, widget.endIdx!);
          selEnd = math.max(widget.startIdx!, widget.endIdx!);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final idx = _hitTestBlock(
              details.localPosition,
              scale,
              offsetX,
              offsetY,
            );
            if (idx != null) {
              widget.onSelectionChanged(idx, idx);
            } else {
              widget.onSelectionChanged(null, null);
            }
          },
          onPanStart: (details) {
            final idx = _hitTestBlock(
              details.localPosition,
              scale,
              offsetX,
              offsetY,
            );
            if (idx != null) {
              _dragAnchor = idx;
              widget.onSelectionChanged(idx, idx);
            }
          },
          onPanUpdate: (details) {
            if (_dragAnchor == null) return;
            final idx = _hitTestBlock(
              details.localPosition,
              scale,
              offsetX,
              offsetY,
            );
            if (idx != null) {
              widget.onSelectionChanged(_dragAnchor, idx);
            }
          },
          onPanEnd: (_) => _dragAnchor = null,
          child: Stack(
            children: [
              // Captured Photo
              Positioned.fromRect(
                rect: imageRect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(widget.imagePath),
                    fit: BoxFit.fill,
                  ),
                ),
              ),

              // Translucent + Blue Selected Text Boxes (Screenshot 1 & 2 style)
              ...List.generate(widget.blocks.length, (i) {
                final b = widget.blocks[i].boundingBox;
                final selected = _isIndexSelected(i);
                final rect = Rect.fromLTWH(
                  offsetX + b.left * scale,
                  oyVal(offsetY, b.top, scale),
                  math.max(b.width * scale, 12),
                  math.max(b.height * scale, 12),
                );
                return Positioned.fromRect(
                  rect: rect,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF3B82F6).withValues(alpha: 0.44)
                          : Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(4),
                      border: selected
                          ? Border.all(
                              color: const Color(0xFF60A5FA),
                              width: 1.2,
                            )
                          : null,
                    ),
                  ),
                );
              }),

              // Blue Teardrop Handles (Screenshot 1 style)
              if (selStart != null &&
                  selEnd != null &&
                  selStart < widget.blocks.length &&
                  selEnd < widget.blocks.length) ...[
                _buildTeardropHandle(
                  x: offsetX + widget.blocks[selStart].boundingBox.left * scale - 10,
                  y: offsetY + widget.blocks[selStart].boundingBox.top * scale - 22,
                  isStart: true,
                ),
                _buildTeardropHandle(
                  x: offsetX + widget.blocks[selEnd].boundingBox.right * scale - 10,
                  y: offsetY + widget.blocks[selEnd].boundingBox.bottom * scale + 2,
                  isStart: false,
                ),
              ],

              // Rounded Corner Brackets (Screenshot 2 style)
              Positioned.fromRect(
                rect: imageRect,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _CornerBracketsPainter(),
                  ),
                ),
              ),

              // Animated Electric Blue Scan Beam
              if (widget.isScanning)
                Positioned.fromRect(
                  rect: imageRect,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _scanController,
                      builder: (context, _) {
                        final yPos = _scanController.value * drawH;
                        return Stack(
                          children: [
                            Positioned(
                              top: yPos,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Color(0xFF38BDF8),
                                      Color(0xFF60A5FA),
                                      Color(0xFF38BDF8),
                                      Colors.transparent,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF38BDF8)
                                          .withValues(alpha: 0.9),
                                      blurRadius: 18,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  double oyVal(double oy, double top, double scale) => oy + top * scale;

  Widget _buildTeardropHandle({
    required double x,
    required double y,
    required bool isStart,
  }) {
    return Positioned(
      left: x,
      top: y,
      child: IgnorePointer(
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(10),
              topRight: isStart ? const Radius.circular(2) : const Radius.circular(10),
              bottomLeft: isStart ? const Radius.circular(10) : const Radius.circular(2),
              bottomRight: const Radius.circular(10),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.6),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    const len = 26.0;
    const pad = 6.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(pad, pad + len)
        ..lineTo(pad, pad + 10)
        ..quadraticBezierTo(pad, pad, pad + 10, pad)
        ..lineTo(pad + len, pad),
      paint,
    );

    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - len, pad)
        ..lineTo(w - pad - 10, pad)
        ..quadraticBezierTo(w - pad, pad, w - pad, pad + 10)
        ..lineTo(w - pad, pad + len),
      paint,
    );

    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(pad, h - pad - len)
        ..lineTo(pad, h - pad - 10)
        ..quadraticBezierTo(pad, h - pad, pad + 10, h - pad)
        ..lineTo(pad + len, h - pad),
      paint,
    );

    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - len, h - pad)
        ..lineTo(w - pad - 10, h - pad)
        ..quadraticBezierTo(w - pad, h - pad, w - pad, h - pad - 10)
        ..lineTo(w - pad, h - pad - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
