import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/data/models/web_monitor_models.dart';
import 'package:e_haikals/ui/core/brand_icons.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/stats/stats_view_model.dart';

class StatsView extends StatefulWidget {
  const StatsView({super.key, required this.viewModel});
  final StatsViewModel viewModel;

  @override
  State<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends State<StatsView> {
  int _subTab = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.mutedOf(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return Stack(
          children: [
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: vm.refreshAll,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: EdgeInsets.fromLTRB(
                  Fib.f21,
                  Fib.f13,
                  Fib.f21,
                  MediaQuery.paddingOf(context).bottom + ThumbRule.dockHeight + Fib.f89,
                ),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Statistik',
                              style: AppTypography.heading(context, size: 22, weight: FontWeight.w800),
                            ),
                            Text(
                              _subTab == 0
                                  ? 'Ponsel & Spotify'
                                  : 'Monitor haikaldev.my.id',
                              style: AppTypography.body(context, size: 11.5, color: muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      NeumorphicButton(
                        borderRadius: 14,
                        minHeight: 40,
                        padding: const EdgeInsets.all(Fib.f8),
                        onTap: vm.refreshAll,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: AppColors.accentOf(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Fib.f21),

                  if (_subTab == 0)
                    ..._buildDeviceAndSpotify(context, vm, muted, isDark)
                  else
                    ..._buildWebsiteMonitor(context, vm, muted, isDark),
                ],
              ),
            ),

            // 1:1 Square Floating Switcher di kanan bawah (tampilkan ikon & label tujuan)
            Positioned(
              right: Fib.f21,
              bottom: MediaQuery.paddingOf(context).bottom + ThumbRule.dockHeight + Fib.f21,
              child: Tooltip(
                message: _subTab == 0 ? 'Beralih ke Web Monitor' : 'Beralih ke Ponsel & Spotify',
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _subTab = _subTab == 0 ? 1 : 0);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: AppColors.accentGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.34),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Column(
                          key: ValueKey(_subTab),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _subTab == 0 ? Icons.language_rounded : Icons.smartphone_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            const SizedBox(height: 1),
                            Text(
                              _subTab == 0 ? 'Web' : 'Ponsel',
                              style: AppTypography.mono(
                                context,
                                size: 8.5,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildDeviceAndSpotify(
    BuildContext context,
    StatsViewModel vm,
    Color muted,
    bool isDark,
  ) {
    final b = vm.battery;
    final usage = vm.appUsage;
    final sp = vm.spotify;
    final maxAppMs = usage.apps.isNotEmpty ? usage.apps.first.totalMs : 1;

    final spotifyTracks =
        sp.webApiConnected && sp.webApiTracks.isNotEmpty ? sp.webApiTracks : sp.leaderboard;
    final maxTrackSec = spotifyTracks.isNotEmpty ? spotifyTracks.first.seconds : 1;

    return [
      ClayCard(
        accented: true,
        child: IntrinsicHeight(
          child: GoldenSplitRow(
            major: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      b.isCharging ? Icons.battery_charging_full_rounded : Icons.battery_std_rounded,
                      size: 16,
                      color: b.level > 25 ? AppColors.emerald : AppColors.rose,
                    ),
                    const SizedBox(width: Fib.f5),
                    Text('BATERAI PONSEL', style: AppTypography.mono(context, size: 10, color: muted)),
                  ],
                ),
                const SizedBox(height: Fib.f8),
                Text(
                  '${b.level}%',
                  style: AppTypography.heading(context, size: 34, weight: FontWeight.w800).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '${b.statusLabel} • ${b.pluggedLabel}',
                  style: AppTypography.body(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: AppColors.accentInkOf(context),
                  ),
                ),
              ],
            ),
            minor: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${b.temperatureC.toStringAsFixed(1)}°C',
                  style: AppTypography.mono(context, size: 14, color: AppColors.amber),
                ),
                Text('${b.voltageMv} mV', style: AppTypography.mono(context, size: 11, color: muted)),
                const SizedBox(height: Fib.f5),
                Text('Health: ${b.healthLabel}', style: AppTypography.body(context, size: 11, color: muted)),
                Text(b.technology, style: AppTypography.body(context, size: 10, color: muted)),
              ],
            ),
          ),
        ),
      ),

      const SizedBox(height: Fib.f21),

      // Spotify Tracker & Leaderboard
      ClayCard(
        borderRadius: Fib.f21,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrandIcon.spotify(size: 24),
                const SizedBox(width: Fib.f13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Spotify Tracker', style: AppTypography.heading(context, size: 16)),
                      Text(
                        sp.webApiConnected
                            ? 'Web API: ${sp.webApiDisplayName}'
                            : (sp.listenerGranted
                                ? 'Listener Android Aktif'
                                : 'Listener lokal & Web API'),
                        style: AppTypography.body(
                          context,
                          size: 11.5,
                          weight: FontWeight.w600,
                          color: AppColors.spotifyGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                if (sp.webApiConnected)
                  NeumorphicButton(
                    borderRadius: 12,
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                    onTap: vm.disconnectSpotify,
                    child: Text('Putus', style: AppTypography.body(context, size: 11.5)),
                  )
                else if (vm.spotifyClientId.isNotEmpty)
                  NeumorphicButton(
                    borderRadius: 12,
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                    accentGlow: AppColors.spotifyGreen,
                    onTap: () async {
                      final ok = await vm.connectSpotifyFromRemoteConfig();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Isi Spotify Client ID dulu di be.haikaldev.my.id/dash'),
                          ),
                        );
                      }
                    },
                    child: Text(
                      'Connect',
                      style: AppTypography.heading(
                        context,
                        size: 11.5,
                        color: AppColors.spotifyGreen,
                      ),
                    ),
                  )
                else
                  NeumorphicButton(
                    borderRadius: 12,
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                    onTap: () => launchUrl(
                      Uri.parse('https://be.haikaldev.my.id/dash'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text('Set di Web', style: AppTypography.mono(context, size: 10.5)),
                  ),
              ],
            ),
            const SizedBox(height: Fib.f13),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: 'Dengar Hari Ini',
                    value: sp.todaySeconds > 0
                        ? AppFormatters.durationFromSeconds(sp.todaySeconds)
                        : AppFormatters.durationFromMs(sp.spotifyAppMsToday),
                    accent: AppColors.spotifyGreen,
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: _MetricBox(
                    label: 'Total Tercatat',
                    value: AppFormatters.durationFromSeconds(sp.totalSeconds),
                    accent: AppColors.accentInkOf(context),
                  ),
                ),
              ],
            ),
            if (sp.currentTrack.isNotEmpty) ...[
              const SizedBox(height: Fib.f13),
              Container(
                padding: const EdgeInsets.all(Fib.f13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: AppColors.spotifyGreen.withValues(alpha: 0.12),
                ),
                child: Row(
                  children: [
                    Icon(
                      sp.isPlaying ? Icons.graphic_eq_rounded : Icons.pause_circle_rounded,
                      color: AppColors.spotifyGreen,
                      size: 18,
                    ),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: Text(
                        '${sp.currentTrack} — ${sp.currentArtist}',
                        style: AppTypography.body(context, size: 12.5, weight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!sp.listenerGranted) ...[
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                minHeight: 46,
                onTap: vm.openNotificationPermission,
                child: Text(
                  'Aktifkan Listener Notifikasi Spotify',
                  style: AppTypography.heading(context, size: 12.5, color: AppColors.spotifyGreen),
                ),
              ),
            ],
            const SizedBox(height: Fib.f13),
            Text('Leaderboard Lagu', style: AppTypography.heading(context, size: 14)),
            const SizedBox(height: Fib.f8),
            if (spotifyTracks.isEmpty)
              Text(
                'Belum ada lagu tercatat. Aktifkan listener notifikasi atau isi Client ID Spotify di be.haikaldev.my.id/dash.',
                style: AppTypography.body(context, size: 12, color: muted),
              )
            else
              ...spotifyTracks.take(7).toList().asMap().entries.map((entry) {
                final rank = entry.key + 1;
                final track = entry.value;
                return _LeaderboardRow(
                  rank: rank,
                  title: track.title,
                  subtitle: '${track.artist} • ${track.plays}x',
                  valueLabel: AppFormatters.durationFromSeconds(track.seconds),
                  ratio: maxTrackSec > 0 ? track.seconds / maxTrackSec : 0.0,
                  accent: AppColors.spotifyGreen,
                  isDark: isDark,
                );
              }),
          ],
        ),
      ),

      const SizedBox(height: Fib.f21),

      // Phone Screen Time & App Leaderboard
      ClayCard(
        borderRadius: Fib.f21,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Penggunaan Ponsel', style: AppTypography.heading(context, size: 16)),
                Row(
                  children: [
                    _MiniChip(
                      label: 'Hari Ini',
                      active: vm.usageDays == 1,
                      onTap: () => vm.setUsageDays(1),
                    ),
                    const SizedBox(width: Fib.f5),
                    _MiniChip(
                      label: '7 Hari',
                      active: vm.usageDays == 7,
                      onTap: () => vm.setUsageDays(7),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: Fib.f13),
            if (!usage.granted) ...[
              Text(
                'Aktifkan Akses Penggunaan (Usage Access) untuk membaca screen time dan leaderboard aplikasi.',
                style: AppTypography.body(context, size: 12.5, color: muted),
              ),
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                onTap: vm.openUsagePermission,
                child: Text(
                  'Izinkan Akses Penggunaan',
                  style: AppTypography.heading(context, size: 13, color: Colors.white),
                ),
              ),
            ] else ...[
              Text(
                'Total: ${AppFormatters.durationFromMs(usage.totalScreenTimeMs)}',
                style: AppTypography.heading(
                  context,
                  size: 19,
                  weight: FontWeight.w800,
                  color: AppColors.accentInkOf(context),
                ),
              ),
              const SizedBox(height: Fib.f13),
              if (usage.apps.isEmpty)
                Text('Belum ada data pemakaian.', style: AppTypography.body(context, size: 12, color: muted))
              else
                ...usage.apps.take(10).toList().asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final app = entry.value;
                  return _LeaderboardRow(
                    rank: rank,
                    title: app.appName,
                    subtitle: app.packageName,
                    valueLabel: AppFormatters.durationFromMs(app.totalMs),
                    ratio: maxAppMs > 0 ? app.totalMs / maxAppMs : 0.0,
                    accent: AppColors.accentOf(context),
                    isDark: isDark,
                    leadingIcon: app.iconBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              app.iconBytes!,
                              width: 26,
                              height: 26,
                              fit: BoxFit.cover,
                            ),
                          )
                        : null,
                  );
                }),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildWebsiteMonitor(
    BuildContext context,
    StatsViewModel vm,
    Color muted,
    bool isDark,
  ) {
    final data = vm.webMonitor;
    if (data == null) {
      return [
        ClayCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status Website', style: AppTypography.heading(context, size: 17)),
              const SizedBox(height: Fib.f8),
              Text(
                vm.webError ?? 'Memuat statistik https://haikaldev.my.id…',
                style: AppTypography.body(context, size: 13, color: muted),
              ),
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                onTap: vm.refreshWebMonitor,
                child: Text(
                  'Coba Hubungkan Ulang',
                  style: AppTypography.heading(context, size: 13, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return [
      ClayCard(
        accented: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: data.isUp ? AppColors.emerald : AppColors.rose,
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: Text(data.siteUrl, style: AppTypography.heading(context, size: 16)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.north_east_rounded, size: 18),
                  onPressed: () => launchUrl(
                    Uri.parse(data.siteUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
            Text(
              data.isUp ? 'ONLINE • HTTP ${data.statusCode}' : 'OFFLINE / TIMEOUT',
              style: AppTypography.mono(
                context,
                size: 11,
                color: data.isUp ? AppColors.emerald : AppColors.rose,
              ),
            ),
            const SizedBox(height: Fib.f13),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: 'On-Time',
                    value: '${data.uptimePercent.toStringAsFixed(1)}%',
                    accent: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: _MetricBox(
                    label: 'Latency',
                    value: '${data.latencyMs}ms',
                    accent: AppColors.accentInkOf(context),
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: _MetricBox(
                    label: 'API Uptime',
                    value: AppFormatters.durationFromSeconds(data.backendUptimeSeconds),
                    accent: AppColors.violet,
                  ),
                ),
              ],
            ),
            if (data.recentChecks.isNotEmpty) ...[
              const SizedBox(height: Fib.f13),
              Text(
                'Latency (${data.recentChecks.length} cek • avg ${data.avgLatencyMs}ms)',
                style: AppTypography.body(context, size: 11.5, color: muted),
              ),
              const SizedBox(height: Fib.f8),
              SizedBox(
                height: 68,
                width: double.infinity,
                child: CustomPaint(
                  painter: _SparklinePainter(points: data.recentChecks),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: Fib.f21),
      ClayCard(
        borderRadius: Fib.f21,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Traffic Pengunjung', style: AppTypography.heading(context, size: 16)),
            const SizedBox(height: Fib.f13),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: 'Views Hari Ini',
                    value: data.todayViews.toString(),
                    accent: AppColors.accentInkOf(context),
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: _MetricBox(
                    label: 'Unik Hari Ini',
                    value: data.uniqueVisitorsToday.toString(),
                    accent: AppColors.redKiss,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Fib.f8),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: 'Total Views',
                    value: data.totalViews.toString(),
                    accent: AppColors.teal,
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: _MetricBox(
                    label: 'Downloads',
                    value: data.totalDownloads.toString(),
                    accent: AppColors.amber,
                  ),
                ),
              ],
            ),
            if (data.dailySeries.isNotEmpty) ...[
              const SizedBox(height: Fib.f13),
              Text('Traffic 7 Hari', style: AppTypography.heading(context, size: 14)),
              const SizedBox(height: Fib.f8),
              SizedBox(
                height: 112,
                child: _TrafficBarChart(days: data.dailySeries),
              ),
            ],
            if (data.topPages.isNotEmpty) ...[
              const SizedBox(height: Fib.f13),
              Text('Top Pages', style: AppTypography.heading(context, size: 14)),
              const SizedBox(height: Fib.f8),
              ...data.topPages.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          p.path,
                          style: AppTypography.mono(context, size: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${p.views} views',
                        style: AppTypography.mono(
                          context,
                          size: 12,
                          color: AppColors.accentInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: active ? AppColors.accentGradient : null,
          color: active ? null : AppColors.insetSurfaceOf(context),
        ),
        child: Text(
          label,
          style: AppTypography.body(
            context,
            size: 11,
            weight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? Colors.white : AppColors.secondaryTextOf(context),
          ),
        ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Fib.f13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppColors.insetSurfaceOf(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.body(context, size: 10.5, color: AppColors.mutedOf(context)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.heading(context, size: 15.5, color: accent).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    required this.ratio,
    required this.accent,
    required this.isDark,
    this.leadingIcon,
  });

  final int rank;
  final String title;
  final String subtitle;
  final String valueLabel;
  final double ratio;
  final Color accent;
  final bool isDark;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Fib.f13),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '#$rank',
                  style: AppTypography.mono(
                    context,
                    size: 11,
                    color: rank == 1 ? AppColors.amber : muted,
                  ),
                ),
              ),
              if (leadingIcon != null) ...[
                leadingIcon!,
                const SizedBox(width: Fib.f8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.body(context, size: 13, weight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.body(context, size: 10.5, color: muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Fib.f8),
              Text(valueLabel, style: AppTypography.mono(context, size: 12, color: accent)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.lightSurface2,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.points});
  final List<UptimePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final maxLat = points.map((p) => p.latencyMs).reduce(math.max).clamp(100, 10000);
    final line = Path();
    final area = Path();
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm = (points[i].latencyMs / maxLat).clamp(0.0, 1.0);
      final y = size.height - norm * (size.height - 10) - 5;
      if (i == 0) {
        line.moveTo(x, y);
        area.moveTo(x, size.height);
        area.lineTo(x, y);
      } else {
        line.lineTo(x, y);
        area.lineTo(x, y);
      }
    }
    area.lineTo(size.width, size.height);
    area.close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.25),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) => oldDelegate.points != points;
}

class _TrafficBarChart extends StatelessWidget {
  const _TrafficBarChart({required this.days});
  final List<TrafficDayPoint> days;

  @override
  Widget build(BuildContext context) {
    final maxViews = days.map((d) => d.views).fold<int>(1, math.max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: days.map((d) {
        final h = (d.views / maxViews).clamp(0.08, 1.0);
        final shortDay = d.day.length >= 10 ? d.day.substring(5) : d.day;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('${d.views}', style: AppTypography.mono(context, size: 10)),
                const SizedBox(height: 4),
                Flexible(
                  child: FractionallySizedBox(
                    heightFactor: h,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: const LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            AppColors.primaryDeep,
                            AppColors.primary,
                            AppColors.primaryLight,
                            AppColors.redKissSoft,
                          ],
                          stops: [0.0, 0.72, 0.96, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(shortDay, style: AppTypography.mono(context, size: 9)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
