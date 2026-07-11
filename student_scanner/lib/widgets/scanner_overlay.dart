import 'package:flutter/material.dart';

/// A premium visual overlay for QR scanning.
///
/// Draws a semi-transparent background with a clear rounded cutout in the
/// center, custom neon-colored corner brackets, and a pulsing scanning line.
class ScannerOverlay extends StatelessWidget {
  final Size scanWindowSize;

  const ScannerOverlay({
    super.key,
    this.scanWindowSize = const Size(260, 260),
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Dark overlay with a transparent viewport cutout
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: 0.65),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Container(
                  width: scanWindowSize.width,
                  height: scanWindowSize.height,
                  decoration: BoxDecoration(
                    color: Colors.red, // Blending mask key color
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Glowing Neon Corner Brackets
        Align(
          alignment: Alignment.center,
          child: CustomPaint(
            size: scanWindowSize,
            painter: CornerBorderPainter(
              borderColor: const Color(0xFF6366F1), // Vibrant Indigo
              borderWidth: 4.5,
              borderRadius: 28.0,
              borderLength: 36.0,
            ),
          ),
        ),

        // 3. Sweeping Scanner laser line
        Align(
          alignment: Alignment.center,
          child: ScannerLineAnimation(
            width: scanWindowSize.width - 12,
            height: scanWindowSize.height - 12,
          ),
        ),

        // 4. Instructions/Subtext overlay
        Positioned(
          bottom: 120,
          left: 20,
          right: 20,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.qr_code_scanner, color: Color(0xFF818CF8), size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Position the QR code inside the box',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Custom painter to render neon corners around the viewport.
class CornerBorderPainter extends CustomPainter {
  final Color borderColor;
  final double borderWidth;
  final double borderRadius;
  final double borderLength;

  CornerBorderPainter({
    required this.borderColor,
    required this.borderWidth,
    required this.borderRadius,
    required this.borderLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final r = borderRadius;
    final l = borderLength;

    // Top-Left corner
    path.moveTo(0, l);
    path.lineTo(0, r);
    path.arcToPoint(
      Offset(r, 0),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(l, 0);

    // Top-Right corner
    path.moveTo(w - l, 0);
    path.lineTo(w - r, 0);
    path.arcToPoint(
      Offset(w, r),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(w, l);

    // Bottom-Right corner
    path.moveTo(w, h - l);
    path.lineTo(w, h - r);
    path.arcToPoint(
      Offset(w - r, h),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(w - l, h);

    // Bottom-Left corner
    path.moveTo(l, h);
    path.lineTo(r, h);
    path.arcToPoint(
      Offset(0, h - r),
      radius: Radius.circular(r),
      clockwise: true,
    );
    path.lineTo(0, h - l);

    // Draw neon blur shadow behind actual border
    final shadowPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth + 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);

    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Animated sweeping light bar mimicking a neon laser scanning mechanism.
class ScannerLineAnimation extends StatefulWidget {
  final double width;
  final double height;

  const ScannerLineAnimation({
    super.key,
    required this.width,
    required this.height,
  });

  @override
  State<ScannerLineAnimation> createState() => _ScannerLineAnimationState();
}

class _ScannerLineAnimationState extends State<ScannerLineAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // Calculate offset position
        final positionOffset = _animation.value * widget.height;
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            children: [
              Positioned(
                top: positionOffset,
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF6366F1).withValues(alpha: 0.0),
                        const Color(0xFF6366F1),
                        const Color(0xFF818CF8),
                        const Color(0xFF6366F1),
                        const Color(0xFF6366F1).withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.15, 0.5, 0.85, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.7),
                        blurRadius: 8,
                        spreadRadius: 1.5,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
