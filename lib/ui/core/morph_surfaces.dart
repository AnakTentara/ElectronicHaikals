import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// Warm Claymorphism 2.0 Card & Frosted Sheet surface (lightweight, zero list jank).
/// Set [enableBlur] true only on floating overlays/sheets.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Fib.f21),
    this.margin,
    this.borderRadius = Fib.f21,
    this.blurSigma = 16.0,
    this.tintColor,
    this.borderColor,
    this.onTap,
    this.frost = false,
    this.enableBlur = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool frost;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final fillTop = tintColor ??
        (isDark
            ? (frost ? const Color(0xF0111B30) : AppColors.darkSurface)
            : (frost ? const Color(0xFAFCF9F6) : AppColors.lightSurface));
    final fillBottom = tintColor?.withValues(alpha: 0.90) ??
        (isDark
            ? (frost ? const Color(0xEA0A0F1D) : const Color(0xFF0A0F1D))
            : (frost ? const Color(0xF2F7F2EC) : const Color(0xFFF8F4EF)));

    final hairline = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: frost ? 0.11 : 0.06)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.88));

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: hairline, width: 1.0),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [fillTop, fillBottom],
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.lightShadowTint.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(4, 7),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.85),
                  blurRadius: 12,
                  offset: const Offset(-4, -4),
                ),
              ],
      ),
      child: child,
    );

    if (enableBlur) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: surface,
        ),
      );
    }

    if (onTap != null) {
      surface = _CleanTactileWrapper(
        borderRadius: radius,
        onTap: onTap!,
        child: surface,
      );
    }

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }
    return surface;
  }
}

/// Tactile Warm Clay Bento Hero Card matching Ruang Cerita's `--clay` surface.
class ClayCard extends StatelessWidget {
  const ClayCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Fib.f21),
    this.margin,
    this.borderRadius = 24.0,
    this.color,
    this.accented = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? color;
  final bool accented;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final baseTop = color ??
        (isDark ? const Color(0xFF111B30) : AppColors.lightSurface);
    final baseBottom = color?.withValues(alpha: 0.92) ??
        (isDark ? const Color(0xFF0B1120) : const Color(0xFFF6F1EB));

    Widget card = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: accented
              ? AppColors.primary.withValues(alpha: isDark ? 0.34 : 0.22)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.white.withValues(alpha: 0.92)),
          width: 1.0,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseTop, baseBottom],
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.44),
                  offset: const Offset(6, 10),
                  blurRadius: 22,
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.03),
                  offset: const Offset(-4, -4),
                  blurRadius: 12,
                ),
                if (accented)
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    offset: const Offset(0, 6),
                    blurRadius: 20,
                  ),
              ]
            : [
                BoxShadow(
                  color: AppColors.lightShadowTint.withValues(alpha: 0.18),
                  offset: const Offset(6, 9),
                  blurRadius: 20,
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.92),
                  offset: const Offset(-6, -6),
                  blurRadius: 14,
                ),
                if (accented)
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    offset: const Offset(0, 6),
                    blurRadius: 18,
                  ),
              ],
      ),
      child: child,
    );

    if (onTap != null) {
      card = _CleanTactileWrapper(
        borderRadius: radius,
        onTap: onTap!,
        child: card,
      );
    }
    if (margin != null) {
      card = Padding(padding: margin!, child: card);
    }
    return card;
  }
}

/// Soft Clay tactile button (`isPrimary`: Warm Cobalt -> 2% Crimson gradient button).
class NeumorphicButton extends StatefulWidget {
  const NeumorphicButton({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f13),
    this.borderRadius = 16.0,
    this.color,
    this.accentGlow,
    this.isPrimary = false,
    this.minHeight = ThumbRule.minTarget,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? accentGlow;
  final bool isPrimary;
  final double minHeight;

  @override
  State<NeumorphicButton> createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = widget.onTap == null;

    final base = widget.color ??
        (isDark
            ? (_pressed ? const Color(0xFF1E2640) : AppColors.darkSurface2)
            : (_pressed ? const Color(0xFFE9E2DA) : AppColors.lightSurface));

    final borderCol = widget.isPrimary
        ? Colors.white.withValues(alpha: 0.24)
        : widget.accentGlow?.withValues(alpha: 0.36) ??
            (isDark
                ? Colors.white.withValues(alpha: _pressed ? 0.14 : 0.08)
                : Colors.white.withValues(alpha: 0.90));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: disabled
          ? null
          : (_) {
              setState(() => _pressed = false);
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedOpacity(
        opacity: disabled ? 0.55 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutBack,
          child: Container(
            constraints: BoxConstraints(
              minHeight: widget.minHeight,
              minWidth: ThumbRule.minTarget,
            ),
            padding: widget.padding,
            decoration: BoxDecoration(
              gradient: widget.isPrimary ? AppColors.accentGradient : null,
              color: widget.isPrimary ? null : base,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: borderCol, width: 1.0),
              boxShadow: widget.isPrimary
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: _pressed ? 0.18 : 0.32),
                        offset: Offset(0, _pressed ? 2 : 7),
                        blurRadius: _pressed ? 6 : 16,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: widget.accentGlow?.withValues(alpha: _pressed ? 0.10 : 0.18) ??
                            (isDark
                                ? Colors.black.withValues(alpha: _pressed ? 0.16 : 0.30)
                                : AppColors.lightShadowTint.withValues(alpha: _pressed ? 0.08 : 0.16)),
                        offset: Offset(3, _pressed ? 2 : 5),
                        blurRadius: _pressed ? 5 : 12,
                      ),
                      if (!isDark && !_pressed)
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.85),
                          offset: const Offset(-3, -3),
                          blurRadius: 8,
                        ),
                    ],
            ),
            child: DefaultTextStyle.merge(
              style: widget.isPrimary
                  ? const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)
                  : const TextStyle(),
              child: IconTheme.merge(
                data: widget.isPrimary
                    ? const IconThemeData(color: Colors.white)
                    : const IconThemeData(),
                child: Center(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CleanTactileWrapper extends StatefulWidget {
  const _CleanTactileWrapper({
    required this.borderRadius,
    required this.onTap,
    required this.child,
  });

  final BorderRadius borderRadius;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_CleanTactileWrapper> createState() => _CleanTactileWrapperState();
}

class _CleanTactileWrapperState extends State<_CleanTactileWrapper> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Floating Warm Clay-Frosted Navigation Dock (Thumb-Zone Ergonomics).
class LiquidGlassDockSurface extends StatelessWidget {
  const LiquidGlassDockSurface({
    super.key,
    required this.child,
    this.borderRadius = 26.0,
    this.padding = const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f5),
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.11)
                    : Colors.white.withValues(alpha: 0.92),
                width: 1.0,
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const [Color(0xDC0D1222), Color(0xEB070B17)]
                    : const [Color(0xF2FCF9F6), Color(0xE8F1ECE6)],
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.44)
                      : AppColors.lightShadowTint.withValues(alpha: 0.20),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Golden-ratio 61.8% / 38.2% responsive row layout.
class GoldenSplitRow extends StatelessWidget {
  const GoldenSplitRow({
    super.key,
    required this.major,
    required this.minor,
    this.gap = Fib.f13,
    this.majorFirst = true,
  });

  final Widget major;
  final Widget minor;
  final double gap;
  final bool majorFirst;

  @override
  Widget build(BuildContext context) {
    final majorChild = Expanded(flex: Phi.majorFlex, child: major);
    final minorChild = Expanded(flex: Phi.minorFlex, child: minor);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: majorFirst
          ? [majorChild, SizedBox(width: gap), minorChild]
          : [minorChild, SizedBox(width: gap), majorChild],
    );
  }
}

/// Soft Inset Clay TextField replacing sharp Material OutlineInputBorder fields (like Ruang Cerita `.field`).
class ClayTextField extends StatelessWidget {
  const ClayTextField({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.prefixText,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final String? prefixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = AppColors.insetSurfaceOf(context);
    final muted = AppColors.mutedOf(context);

    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.lightShadowTint.withValues(alpha: 0.14),
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        autofocus: autofocus,
        onChanged: onChanged,
        style: AppTypography.body(context, size: 15, weight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: labelText,
          hintText: hintText,
          prefixText: prefixText,
          prefixStyle: AppTypography.mono(
            context,
            size: 14,
            color: AppColors.accentInkOf(context),
          ),
          labelStyle: AppTypography.body(context, size: 13, color: muted),
          hintStyle: AppTypography.body(context, size: 13, color: muted),
          border: InputBorder.none,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppColors.accentOf(context).withValues(alpha: 0.70),
              width: 1.6,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Fib.f13,
            vertical: Fib.f13,
          ),
        ),
      ),
    );
  }
}

/// Warm Clay Bottom Sheet Container with Ruang Cerita's top drag handle pill.
class ClaySheetFrame extends StatelessWidget {
  const ClaySheetFrame({
    super.key,
    required this.child,
    this.title,
    this.trailing,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(Fib.f8, Fib.f13, Fib.f8, Fib.f8),
        padding: EdgeInsets.fromLTRB(
          Fib.f21,
          Fib.f8,
          Fib.f21,
          Fib.f21 + MediaQuery.paddingOf(context).bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.90),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.50 : 0.16),
              blurRadius: 34,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  margin: const EdgeInsets.only(top: Fib.f3, bottom: Fib.f13),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface3 : AppColors.lightSurface3,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              if (title != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title!,
                        style: AppTypography.heading(context, size: Fib.f21, weight: FontWeight.w800),
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
                const SizedBox(height: Fib.f13),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}
