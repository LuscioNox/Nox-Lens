import 'dart:math' as math;
import 'package:flutter/material.dart';

class PremiumSpeakerButton extends StatefulWidget {
  final bool isSpeaking;
  final bool isLoading;
  final VoidCallback onTap;

  const PremiumSpeakerButton({
    super.key,
    required this.isSpeaking,
    required this.isLoading,
    required this.onTap,
  });

  @override
  State<PremiumSpeakerButton> createState() => _PremiumSpeakerButtonState();
}

class _PremiumSpeakerButtonState extends State<PremiumSpeakerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isSpeaking) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant PremiumSpeakerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isSpeaking && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isLoading ? null : widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final pulse = widget.isSpeaking
              ? 1.0 + math.sin(_controller.value * math.pi * 2) * 0.05
              : 1.0;

          return Transform.scale(
            scale: pulse,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF6366F1),
                    Color(0xFF06B6D4),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF06B6D4).withValues(
                      alpha: widget.isSpeaking ? 0.55 : 0.32,
                    ),
                    blurRadius: widget.isSpeaking ? 20 : 12,
                    spreadRadius: widget.isSpeaking ? 2 : 0,
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Center(
                child: widget.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : CustomPaint(
                        size: const Size(26, 26),
                        painter: _SpeakerIconPainter(
                          progress: widget.isSpeaking ? _controller.value : 0.0,
                          isSpeaking: widget.isSpeaking,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SpeakerIconPainter extends CustomPainter {
  final double progress;
  final bool isSpeaking;

  _SpeakerIconPainter({
    required this.progress,
    required this.isSpeaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Premium sculpted speaker cone
    final path = Path()
      ..moveTo(w * 0.14, h * 0.37)
      ..lineTo(w * 0.33, h * 0.37)
      ..lineTo(w * 0.56, h * 0.18)
      ..quadraticBezierTo(w * 0.61, h * 0.16, w * 0.61, h * 0.22)
      ..lineTo(w * 0.61, h * 0.78)
      ..quadraticBezierTo(w * 0.61, h * 0.84, w * 0.56, h * 0.82)
      ..lineTo(w * 0.33, h * 0.63)
      ..lineTo(w * 0.14, h * 0.63)
      ..quadraticBezierTo(w * 0.09, h * 0.63, w * 0.09, h * 0.58)
      ..lineTo(w * 0.09, h * 0.42)
      ..quadraticBezierTo(w * 0.09, h * 0.37, w * 0.14, h * 0.37)
      ..close();

    canvas.drawPath(path, bodyPaint);

    // Animated Sound Arcs
    final arc1Opacity = isSpeaking
        ? (0.45 + 0.55 * math.sin(progress * math.pi * 2).abs())
        : 0.9;
    final arc2Opacity = isSpeaking
        ? (0.35 + 0.65 * math.cos(progress * math.pi * 2).abs())
        : 0.55;

    final arc1Paint = Paint()
      ..color = Colors.white.withValues(alpha: arc1Opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;

    final arc2Paint = Paint()
      ..color = Colors.white.withValues(alpha: arc2Opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;

    final center = Offset(w * 0.58, h * 0.5);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: w * 0.20),
      -0.75,
      1.5,
      false,
      arc1Paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: w * 0.34),
      -0.82,
      1.64,
      false,
      arc2Paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeakerIconPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isSpeaking != isSpeaking;
}
