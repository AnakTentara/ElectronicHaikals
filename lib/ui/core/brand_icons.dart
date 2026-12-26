import 'package:flutter/material.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// App Logo displaying Haikal's custom PNG icon with graceful vector fallback.
class AppLogoBadge extends StatelessWidget {
  const AppLogoBadge({super.key, this.size = 34, this.borderRadius = 11});

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.26),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppColors.redKiss.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          'icons/haikaldev.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => BrandIcon.ehaikal(size: size),
        ),
      ),
    );
  }
}

/// Custom crisp vector icons for TikTok, Instagram, YouTube, Spotify & E-Haikal's!
class BrandIcon extends StatelessWidget {
  const BrandIcon.tiktok({super.key, this.size = 22}) : type = BrandKind.tiktok;
  const BrandIcon.instagram({super.key, this.size = 22}) : type = BrandKind.instagram;
  const BrandIcon.youtube({super.key, this.size = 22}) : type = BrandKind.youtube;
  const BrandIcon.spotify({super.key, this.size = 22}) : type = BrandKind.spotify;
  const BrandIcon.ehaikal({super.key, this.size = 24}) : type = BrandKind.ehaikal;

  final BrandKind type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      size: Size.square(size),
      painter: _BrandIconPainter(type, isDark: isDark),
    );
  }
}

enum BrandKind { tiktok, instagram, youtube, spotify, ehaikal }

class _BrandIconPainter extends CustomPainter {
  const _BrandIconPainter(this.type, {this.isDark = false});
  final BrandKind type;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (type) {
      case BrandKind.tiktok:
        _drawTikTok(canvas, w, h);
      case BrandKind.instagram:
        _drawInstagram(canvas, w, h);
      case BrandKind.youtube:
        _drawYouTube(canvas, w, h);
      case BrandKind.spotify:
        _drawSpotify(canvas, w, h);
      case BrandKind.ehaikal:
        _drawEHaikal(canvas, w, h);
    }
  }

  void _drawTikTok(Canvas canvas, double w, double h) {
    void note(Offset shift, Color color) {
      final p = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path()
        ..moveTo(w * 0.56 + shift.dx, h * 0.18 + shift.dy)
        ..lineTo(w * 0.56 + shift.dx, h * 0.68 + shift.dy)
        ..arcToPoint(
          Offset(w * 0.25 + shift.dx, h * 0.68 + shift.dy),
          radius: Radius.circular(w * 0.16),
          clockwise: true,
        )
        ..arcToPoint(
          Offset(w * 0.56 + shift.dx, h * 0.62 + shift.dy),
          radius: Radius.circular(w * 0.16),
          clockwise: true,
        );
      canvas.drawPath(path, p);
      final wing = Path()
        ..moveTo(w * 0.56 + shift.dx, h * 0.18 + shift.dy)
        ..quadraticBezierTo(
          w * 0.62 + shift.dx,
          h * 0.34 + shift.dy,
          w * 0.80 + shift.dx,
          h * 0.35 + shift.dy,
        );
      canvas.drawPath(wing, p);
    }

    note(Offset(-w * 0.04, -h * 0.02), AppColors.tiktokCyan);
    note(Offset(w * 0.04, h * 0.02), AppColors.tiktokRed);
    note(Offset.zero, isDark ? Colors.white : AppColors.lightText);
  }

  void _drawInstagram(Canvas canvas, double w, double h) {
    final rect = Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.76, h * 0.76);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976), Color(0xFF962FBF)],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(w * 0.24)),
      paint,
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.18, paint);
    canvas.drawCircle(
      Offset(w * 0.71, h * 0.29),
      w * 0.055,
      Paint()..color = const Color(0xFFFA7E1E),
    );
  }

  void _drawYouTube(Canvas canvas, double w, double h) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.20, w * 0.84, h * 0.60),
      Radius.circular(w * 0.18),
    );
    canvas.drawRRect(rrect, Paint()..color = AppColors.youtubeRed);
    final play = Path()
      ..moveTo(w * 0.42, h * 0.36)
      ..lineTo(w * 0.66, h * 0.50)
      ..lineTo(w * 0.42, h * 0.64)
      ..close();
    canvas.drawPath(play, Paint()..color = Colors.white);
  }

  void _drawSpotify(Canvas canvas, double w, double h) {
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.5),
      w * 0.44,
      Paint()..color = AppColors.spotifyGreen,
    );
    final p = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final y = h * (0.38 + i * 0.12);
      final inset = w * (0.24 + i * 0.04);
      p.strokeWidth = w * (0.085 - i * 0.012);
      final wave = Path()
        ..moveTo(inset, y)
        ..quadraticBezierTo(w * 0.5, y - h * 0.08, w - inset, y + h * 0.02);
      canvas.drawPath(wave, p);
    }
  }

  void _drawEHaikal(Canvas canvas, double w, double h) {
    final rect = Rect.fromLTWH(w * 0.08, h * 0.08, w * 0.84, h * 0.84);
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDeep, AppColors.redKiss],
        stops: [0.0, 0.70, 0.975, 1.0],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(w * 0.28)), bgPaint);

    final bolt = Path()
      ..moveTo(w * 0.55, h * 0.22)
      ..lineTo(w * 0.34, h * 0.53)
      ..lineTo(w * 0.50, h * 0.53)
      ..lineTo(w * 0.44, h * 0.78)
      ..lineTo(w * 0.68, h * 0.46)
      ..lineTo(w * 0.51, h * 0.46)
      ..close();
    canvas.drawPath(bolt, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BrandIconPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.isDark != isDark;
}
