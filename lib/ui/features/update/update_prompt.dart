import 'dart:ui' as ui;

import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:flutter/material.dart';

String _fmtMb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

/// Sistem popup & pill unduhan latar belakang gaya Ruang Cerita (`UpdatePrompt.jsx`):
/// - Mode Modal: menampilkan catatan rilis, progres bar, Jeda / Lanjutkan, Unduh di Latar Belakang, atau Pasang 1-tap.
/// - Mode Minimized (Pill Latar Belakang): mengambang rapi tanpa menghalangi layar, lengkap dengan progres bar, Pause/Play, & Maximize.
class UpdatePromptHost extends StatelessWidget {
  const UpdatePromptHost({
    super.key,
    required this.updateService,
  });

  final AppUpdateService updateService;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: updateService,
      builder: (context, _) {
        if (!updateService.shouldShowPrompt) {
          return const SizedBox.shrink();
        }

        if (updateService.minimized) {
          return Positioned(
            top: Fib.f8,
            left: Fib.f13,
            right: Fib.f13,
            child: _BackgroundPill(service: updateService),
          );
        }

        return Positioned.fill(
          child: _UpdateModalOverlay(service: updateService),
        );
      },
    );
  }
}

class _BackgroundPill extends StatelessWidget {
  const _BackgroundPill({required this.service});
  final AppUpdateService service;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final st = service.status;
    final isDownloading = st == UpdateStatus.downloading;
    final isPaused = st == UpdateStatus.paused;
    final isReady = st == UpdateStatus.readyToInstall || st == UpdateStatus.installing;
    final isError = st == UpdateStatus.error;
    final hasKnownTotal = service.totalBytes > 0;
    final pct = hasKnownTotal ? (service.progress * 100).round().clamp(0, 100) : null;

    final title = isReady
        ? 'Pembaruan v${service.latestVersionName} Siap'
        : isPaused
            ? 'Dijeda (${pct ?? 0}%)'
            : isError
                ? 'Unduhan gagal — ketuk untuk ulang'
                : 'Mengunduh v${service.latestVersionName}${pct != null ? " • $pct%" : ""}';

    final subtitle = isReady
        ? 'Ketuk untuk pasang APK'
        : service.receivedBytes > 0
            ? '${_fmtMb(service.receivedBytes)}${hasKnownTotal ? " / ${_fmtMb(service.totalBytes)}" : ""} MB'
            : 'Unduhan di latar belakang';

    return Material(
      color: Colors.transparent,
      child: GlassCard(
        frost: true,
        enableBlur: true,
        borderRadius: 20,
        padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f8, Fib.f8),
        borderColor: AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.25),
        onTap: () => service.setMinimized(false),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: isReady
                        ? const LinearGradient(colors: [AppColors.emerald, Color(0xFF15803D)])
                        : AppColors.accentGradient,
                  ),
                  child: Icon(
                    isReady ? Icons.check_circle_outline_rounded : Icons.system_update_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                const SizedBox(width: Fib.f13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.heading(context, size: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        subtitle,
                        style: AppTypography.mono(
                          context,
                          size: 11,
                          color: AppColors.mutedOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDownloading || isPaused || isError)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: isDownloading ? service.pauseDownload : service.resumeDownload,
                    tooltip: isDownloading ? 'Jeda unduhan' : 'Lanjutkan unduhan',
                    icon: Icon(
                      isDownloading ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: AppColors.accentOf(context),
                      size: 20,
                    ),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => service.setMinimized(false),
                  tooltip: 'Perbesar jendela pembaruan',
                  icon: Icon(
                    Icons.open_in_full_rounded,
                    color: AppColors.mutedOf(context),
                    size: 17,
                  ),
                ),
              ],
            ),
            if (!isReady) ...[
              const SizedBox(height: Fib.f8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: isPaused || hasKnownTotal ? service.progress : null,
                  minHeight: 4,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.lightSurface2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isPaused ? AppColors.amber : AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpdateModalOverlay extends StatelessWidget {
  const _UpdateModalOverlay({required this.service});
  final AppUpdateService service;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final st = service.status;
    final isDownloading = st == UpdateStatus.downloading;
    final isPaused = st == UpdateStatus.paused;
    final isReady = st == UpdateStatus.readyToInstall;
    final isInstalling = st == UpdateStatus.installing;
    final isError = st == UpdateStatus.error;
    final hasKnownTotal = service.totalBytes > 0;
    final pct = hasKnownTotal ? (service.progress * 100).round().clamp(0, 100) : null;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: isReady ? null : () => service.setMinimized(true),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                color: Colors.black.withValues(alpha: isDark ? 0.56 : 0.36),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Fib.f21),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Material(
                color: Colors.transparent,
                child: ClayCard(
                  accented: true,
                  padding: const EdgeInsets.all(Fib.f21),
                  borderRadius: 26,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: AppColors.accentGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.28),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.smartphone_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: Fib.f13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pembaruan Aplikasi Tersedia',
                                  style: AppTypography.heading(
                                    context,
                                    size: 16,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Build ${service.currentVersionCode} → v${service.latestVersionName} (${service.latestVersionCode})',
                                  style: AppTypography.mono(
                                    context,
                                    size: 11,
                                    color: AppColors.accentInkOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isReady && !isInstalling)
                            IconButton(
                              onPressed: () => service.setMinimized(true),
                              tooltip: 'Unduh di latar belakang',
                              icon: Icon(
                                Icons.close_fullscreen_rounded,
                                size: 18,
                                color: AppColors.mutedOf(context),
                              ),
                            )
                          else
                            IconButton(
                              onPressed: service.dismissBanner,
                              tooltip: 'Nanti',
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.mutedOf(context),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: Fib.f13),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Fib.f13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: AppColors.accentSoftOf(context).withValues(alpha: 0.55),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Text(
                          service.releaseNotes,
                          style: AppTypography.body(
                            context,
                            size: 12.5,
                            color: AppColors.textOf(context),
                          ),
                        ),
                      ),

                      const SizedBox(height: Fib.f13),

                      if (isDownloading || isPaused) ...[
                        Container(
                          padding: const EdgeInsets.all(Fib.f13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: AppColors.insetSurfaceOf(context),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isPaused ? 'Unduhan dijeda' : 'Mengunduh pembaruan APK…',
                                    style: AppTypography.body(
                                      context,
                                      size: 12.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    pct != null ? '$pct%' : 'Memulai…',
                                    style: AppTypography.mono(
                                      context,
                                      size: 12,
                                      color: AppColors.accentOf(context),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Fib.f8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: isPaused || hasKnownTotal ? service.progress : null,
                                  minHeight: 7,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.white.withValues(alpha: 0.8),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isPaused ? AppColors.amber : AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: Fib.f8),
                              Text(
                                service.receivedBytes > 0
                                    ? '${_fmtMb(service.receivedBytes)} MB${hasKnownTotal ? " / ${_fmtMb(service.totalBytes)} MB" : ""}'
                                    : 'Menghubungkan ke server…',
                                style: AppTypography.mono(
                                  context,
                                  size: 11,
                                  color: AppColors.mutedOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        Row(
                          children: [
                            Expanded(
                              child: NeumorphicButton(
                                minHeight: ThumbRule.minTarget,
                                borderRadius: 14,
                                onTap: isPaused ? service.resumeDownload : service.pauseDownload,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                      size: 18,
                                      color: AppColors.accentOf(context),
                                    ),
                                    const SizedBox(width: Fib.f5),
                                    Text(
                                      isPaused ? 'Lanjutkan' : 'Jeda',
                                      style: AppTypography.heading(context, size: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Expanded(
                              child: NeumorphicButton(
                                isPrimary: true,
                                minHeight: ThumbRule.minTarget,
                                borderRadius: 14,
                                onTap: () => service.setMinimized(true),
                                child: Text(
                                  'Latar Belakang',
                                  style: AppTypography.heading(
                                    context,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (isReady || isInstalling) ...[
                        Container(
                          padding: const EdgeInsets.all(Fib.f13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: isDark
                                ? AppColors.emeraldSoftDark
                                : AppColors.emeraldSoftLight,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.emerald,
                                size: 20,
                              ),
                              const SizedBox(width: Fib.f8),
                              Expanded(
                                child: Text(
                                  service.needsInstallPermission
                                      ? 'Aktifkan izin instalasi aplikasi lalu ketuk Pasang Sekarang.'
                                      : 'APK terunduh & terverifikasi SHA-256. Siap dipasang.',
                                  style: AppTypography.body(
                                    context,
                                    size: 12.5,
                                    weight: FontWeight.w600,
                                    color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        Row(
                          children: [
                            Expanded(
                              child: NeumorphicButton(
                                minHeight: ThumbRule.comfortable,
                                borderRadius: 14,
                                onTap: service.dismissBanner,
                                child: Text('Nanti', style: AppTypography.heading(context, size: 13)),
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Expanded(
                              flex: 2,
                              child: NeumorphicButton(
                                isPrimary: true,
                                minHeight: ThumbRule.comfortable,
                                borderRadius: 14,
                                onTap: isInstalling ? null : service.installDownloadedUpdate,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.install_mobile_rounded, size: 18),
                                    const SizedBox(width: Fib.f8),
                                    Text(
                                      isInstalling ? 'Membuka…' : 'Pasang Sekarang',
                                      style: AppTypography.heading(
                                        context,
                                        size: 13.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (isError) ...[
                        Container(
                          padding: const EdgeInsets.all(Fib.f13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: isDark ? AppColors.roseSoftDark : AppColors.roseSoftLight,
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.rose, size: 20),
                              const SizedBox(width: Fib.f8),
                              Expanded(
                                child: Text(
                                  service.errorMessage ?? 'Gagal mengunduh pembaruan.',
                                  style: AppTypography.body(context, size: 12, color: AppColors.rose),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        Row(
                          children: [
                            Expanded(
                              child: NeumorphicButton(
                                minHeight: ThumbRule.minTarget,
                                borderRadius: 14,
                                onTap: service.dismissBanner,
                                child: Text('Tutup', style: AppTypography.heading(context, size: 13)),
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Expanded(
                              child: NeumorphicButton(
                                isPrimary: true,
                                minHeight: ThumbRule.minTarget,
                                borderRadius: 14,
                                onTap: service.resumeDownload,
                                child: Text(
                                  'Coba Lagi',
                                  style: AppTypography.heading(
                                    context,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
