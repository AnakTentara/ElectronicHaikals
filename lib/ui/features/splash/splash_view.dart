import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/brand_icons.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// Warm Claymorphism Splash Screen (Light Cream by default, or Warm Espresso Dark).
/// Features a tactile breathing logo medallion inside a Cobalt-to-2%-Red progress ring.
class SplashLoadingView extends StatefulWidget {
  const SplashLoadingView({
    super.key,
    required this.progress,
    this.statusLabel,
  });

  /// Progress from 0.0 to 1.0
  final double progress;
  final String? statusLabel;

  @override
  State<SplashLoadingView> createState() => _SplashLoadingViewState();
}

class _SplashLoadingViewState extends State<SplashLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  late final Animation<double> _breathScale;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _breathScale = Tween<double>(begin: 0.985, end: 1.045).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  String _stageText(double p) {
    if (widget.statusLabel != null) return widget.statusLabel!;
    if (p < 0.35) return 'Menyiapkan ruang harian…';
    if (p < 0.75) return 'Memuat data lokal…';
    return 'Hampir siap…';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = widget.progress.clamp(0.0, 1.0);
    final pct = (p * 100).round();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      body: AuroraMeshBackground(
        child: SafeArea(
          child: SizedBox.expand(
            child: Column(
              children: [
                const Spacer(flex: Phi.minorFlex),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: Fib.f144,
                        height: Fib.f144,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: p),
                              duration: const Duration(milliseconds: 340),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) {
                                return CustomPaint(
                                  size: const Size.square(Fib.f144),
                                  painter: _ProgressRingPainter(
                                    progress: value,
                                    isDark: isDark,
                                  ),
                                );
                              },
                            ),
                            ScaleTransition(
                              scale: _breathScale,
                              child: Container(
                                width: Fib.f89,
                                height: Fib.f89,
                                padding: const EdgeInsets.all(Fib.f13),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.white.withValues(alpha: 0.92),
                                  ),
                                  boxShadow: isDark
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.46),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ]
                                      : [
                                          BoxShadow(
                                            color: AppColors.lightShadowTint.withValues(alpha: 0.18),
                                            blurRadius: 24,
                                            offset: const Offset(6, 10),
                                          ),
                                          BoxShadow(
                                            color: Colors.white.withValues(alpha: 0.94),
                                            blurRadius: 14,
                                            offset: const Offset(-6, -6),
                                          ),
                                        ],
                                ),
                                child: const Center(
                                  child: AppLogoBadge(size: Fib.f55, borderRadius: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Fib.f34),
                      Text(
                        "E-Haikal's!",
                        style: AppTypography.heading(
                          context,
                          size: 26,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: Fib.f5),
                      Text(
                        'Personal Daily Hub',
                        style: AppTypography.body(
                          context,
                          size: 13,
                          weight: FontWeight.w500,
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                      const SizedBox(height: Fib.f21),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Fib.f13,
                          vertical: Fib.f8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                          boxShadow: [
                            BoxShadow(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.25)
                                  : AppColors.lightShadowTint.withValues(alpha: 0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppColors.accentGradient,
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Text(
                              _stageText(p),
                              style: AppTypography.body(
                                context,
                                size: 12,
                                weight: FontWeight.w600,
                                color: AppColors.secondaryTextOf(context),
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Text(
                              '$pct%',
                              style: AppTypography.mono(
                                context,
                                size: 12,
                                color: AppColors.accentOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: Phi.majorFlex),
                Padding(
                  padding: const EdgeInsets.only(bottom: Fib.f21),
                  child: Text(
                    'Haikal Mabrur • haikaldev.my.id',
                    style: AppTypography.mono(
                      context,
                      size: 11,
                      color: AppColors.mutedOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.isDark,
  });

  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.lightShadowTint.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = progress * 2 * math.pi;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 1.5 * math.pi,
          colors: AppColors.accentRingColors,
          stops: AppColors.accentRingStops,
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
