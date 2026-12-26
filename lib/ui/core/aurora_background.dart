import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// Warm ambient backdrop matching Ruang Cerita's paper warmth with a Cobalt + 2% Crimson whisper.
/// Uses direct CustomPainter repaint listener (zero setState widget rebuilds) for 60/120 FPS scrolling.
class AuroraMeshBackground extends StatefulWidget {
  const AuroraMeshBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  State<AuroraMeshBackground> createState() => _AuroraMeshBackgroundState();
}

class _AuroraMeshBackgroundState extends State<AuroraMeshBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    );
    if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(covariant AuroraMeshBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnimate = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shouldAnimate = widget.animate && !MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              isComplex: false,
              willChange: shouldAnimate,
              painter: _WarmPaperBackdropPainter(
                animation: _controller,
                isDark: isDark,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _WarmPaperBackdropPainter extends CustomPainter {
  _WarmPaperBackdropPainter({
    required this.animation,
    required this.isDark,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 60% Warm Cream Paper / Warm Espresso linear base (matches Ruang Cerita body::before)
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [AppColors.darkBg, AppColors.darkBg2]
              : const [AppColors.lightBg, AppColors.lightBg2],
        ).createShader(rect),
    );

    final angle = animation.value * 2 * math.pi;

    // Primary Warm Cobalt ambient glow (top-left, subtle eye-friendly opacity)
    final cobaltCenter = Offset(
      size.width * (0.16 + 0.04 * math.sin(angle)),
      size.height * (0.10 + 0.03 * math.cos(angle)),
    );
    final cobaltRadius = size.width * 0.80;
    final cobaltColor = isDark
        ? const Color(0x203B82F6)
        : const Color(0x192563EB);

    canvas.drawCircle(
      cobaltCenter,
      cobaltRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          cobaltCenter,
          cobaltRadius,
          [cobaltColor, cobaltColor.withValues(alpha: 0)],
        ),
    );

    // Website HaikalDev dark ambient violet glow (#8B5CF6) vs Light subtle crimson kiss
    final crimsonCenter = Offset(
      size.width * (0.88 + 0.03 * math.cos(angle)),
      size.height * (0.84 + 0.04 * math.sin(angle)),
    );
    final crimsonRadius = size.width * 0.68;
    final crimsonColor = isDark
        ? const Color(0x1A8B5CF6)
        : const Color(0x0EDC2626);

    canvas.drawCircle(
      crimsonCenter,
      crimsonRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          crimsonCenter,
          crimsonRadius,
          [crimsonColor, crimsonColor.withValues(alpha: 0)],
        ),
    );
  }

  @override
  bool shouldRepaint(_WarmPaperBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
