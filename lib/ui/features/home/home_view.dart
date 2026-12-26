import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/data/models/weather_news_social_models.dart';
import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/ui/core/brand_icons.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:e_haikals/ui/features/home/home_view_model.dart';
import 'package:e_haikals/ui/features/stats/stats_view_model.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.homeVm,
    required this.financeVm,
    required this.statsVm,
    required this.essentialsVm,
    this.updateService,
    required this.onSelectTab,
    required this.onOpenCalculator,
    required this.onOpenEssentials,
    this.onOpenRelation,
    required this.onQuickAddSavings,
    required this.onQuickAddDebt,
  });

  final HomeViewModel homeVm;
  final FinanceViewModel financeVm;
  final StatsViewModel statsVm;
  final EssentialsViewModel essentialsVm;
  final AppUpdateService? updateService;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenCalculator;
  final void Function({int initialPage}) onOpenEssentials;
  final VoidCallback? onOpenRelation;
  final VoidCallback onQuickAddSavings;
  final VoidCallback onQuickAddDebt;

  Future<void> _refreshEverything() async {
    await Future.wait([
      homeVm.refreshAll(forceNetwork: true),
      statsVm.refreshAll(),
      financeVm.syncNow(),
      essentialsVm.syncNow(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.mutedOf(context);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshEverything,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              Fib.f21,
              Fib.f13,
              Fib.f21,
              MediaQuery.paddingOf(context).bottom + ThumbRule.dockHeight + Fib.f34,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 1. Clean Editorial Identity & Top Right Text Link ("Haikaru")
                _TopHeaderBar(
                  updateService: updateService,
                  onOpenHaikaru: onOpenRelation,
                ),
                const SizedBox(height: Fib.f21),

                // 2. Centered Hero Card: Greeting, Clock & Clean Weather Line in 1 Card
                ListenableBuilder(
                  listenable: homeVm,
                  builder: (context, _) {
                    return ClayCard(
                      accented: true,
                      padding: const EdgeInsets.symmetric(horizontal: Fib.f21, vertical: Fib.f21),
                      onTap: () => _showWeatherSheet(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _IsolatedCenteredClockGreeting(
                            clockListenable: homeVm.clockNotifier,
                          ),
                          const SizedBox(height: Fib.f13),
                          _CompactWeatherLine(
                            weather: homeVm.weather,
                            loading: homeVm.weatherLoading,
                            error: homeVm.weatherError,
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: Fib.f21),

                // 3. Social Reach Bento Row
                ListenableBuilder(
                  listenable: homeVm,
                  builder: (context, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          title: 'Social Reach',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (homeVm.socialOffline) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.rose,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Offline',
                                      style: AppTypography.body(
                                        context,
                                        size: 11,
                                        weight: FontWeight.w600,
                                        color: AppColors.rose,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: Fib.f13),
                              ],
                              GestureDetector(
                                onTap: () => homeVm.loadSocial(refresh: true),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (homeVm.socialLoading)
                                        const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(strokeWidth: 1.8),
                                        )
                                      else
                                        Icon(Icons.refresh_rounded, size: 15, color: muted),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Refresh',
                                        style: AppTypography.body(
                                          context,
                                          size: 11.5,
                                          weight: FontWeight.w600,
                                          color: muted,
                                        ),
                                      ),
                                    ],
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
                              child: _SocialMetricTile(
                                stat: homeVm.social['tiktok'],
                                isOffline: homeVm.socialOffline,
                                defaultHandle: '@shakaru25',
                                icon: const BrandIcon.tiktok(size: 20),
                                accent: AppColors.tiktokCyan,
                                onTap: () {
                                  final h = (homeVm.social['tiktok']?.handle ?? '@shakaru25')
                                      .replaceFirst('@', '');
                                  _openUrl('https://www.tiktok.com/@$h');
                                },
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Expanded(
                              child: _SocialMetricTile(
                                stat: homeVm.social['instagram'],
                                isOffline: homeVm.socialOffline,
                                defaultHandle: '@haikal_mabrur',
                                icon: const BrandIcon.instagram(size: 20),
                                accent: AppColors.instagramPink,
                                onTap: () {
                                  final h = (homeVm.social['instagram']?.handle ?? '@haikal_mabrur')
                                      .replaceFirst('@', '');
                                  _openUrl('https://www.instagram.com/$h/');
                                },
                              ),
                            ),
                            const SizedBox(width: Fib.f8),
                            Expanded(
                              child: _SocialMetricTile(
                                stat: homeVm.social['youtube'],
                                isOffline: homeVm.socialOffline,
                                defaultHandle: '@AnakTentaraIDN',
                                icon: const BrandIcon.youtube(size: 20),
                                accent: AppColors.youtubeRed,
                                onTap: () {
                                  final h = (homeVm.social['youtube']?.handle ?? '@AnakTentaraIDN')
                                      .replaceFirst('@', '');
                                  _openUrl('https://www.youtube.com/@$h');
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: Fib.f21),

                // 5. Portrait Tabungan & Baterai Cards + Separated Net Hutang/Piutang Card
                ListenableBuilder(
                  listenable: Listenable.merge([financeVm, statsVm]),
                  builder: (context, _) {
                    final target = financeVm.totalSavingsTarget;
                    final savingsPct =
                        target > 0 ? (financeVm.totalSavings / target).clamp(0.0, 1.0) : 0.0;
                    final savingsRemaining =
                        (target - financeVm.totalSavings).clamp(0, 1 << 60);
                    final b = statsVm.battery;
                    final batPct = (b.level / 100.0).clamp(0.0, 1.0);
                    final batAccent = b.isCharging
                        ? AppColors.primary
                        : (b.level > 25 ? AppColors.emerald : AppColors.rose);
                    final netPositive = financeVm.netDebtBalance >= 0;

                    return Column(
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ClayCard(
                                  padding: const EdgeInsets.all(Fib.f13),
                                  borderRadius: Fib.f21,
                                  onTap: () => onSelectTab(2),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 140),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Icon(
                                              Icons.savings_outlined,
                                              size: 18,
                                              color: AppColors.emerald,
                                            ),
                                            Text(
                                              '${(savingsPct * 100).round()}%',
                                              style: AppTypography.mono(
                                                context,
                                                size: 11,
                                                color: AppColors.emerald,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: Fib.f13),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Tabungan',
                                              style: AppTypography.body(
                                                context,
                                                size: 11.5,
                                                weight: FontWeight.w600,
                                                color: muted,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              AppFormatters.rupiah(financeVm.totalSavings),
                                              style: AppTypography.heading(context, size: 17)
                                                  .copyWith(fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ]),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              target > 0
                                                  ? (savingsRemaining == 0
                                                      ? 'Target tercapai!'
                                                      : 'Kurang ${AppFormatters.rupiah(savingsRemaining)}')
                                                  : 'Belum ada target',
                                              style: AppTypography.mono(
                                                context,
                                                size: 9.5,
                                                color: savingsRemaining == 0 && target > 0
                                                    ? AppColors.emerald
                                                    : muted,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: Fib.f8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: savingsPct,
                                            minHeight: 6,
                                            backgroundColor: isDark
                                                ? Colors.white.withValues(alpha: 0.08)
                                                : AppColors.lightSurface2,
                                            valueColor: const AlwaysStoppedAnimation<Color>(
                                                AppColors.emerald),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: Fib.f13),
                              Expanded(
                                child: ClayCard(
                                  padding: const EdgeInsets.all(Fib.f13),
                                  borderRadius: Fib.f21,
                                  onTap: () => onSelectTab(3),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 140),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Icon(
                                              b.isCharging
                                                  ? Icons.battery_charging_full_rounded
                                                  : Icons.battery_std_rounded,
                                              size: 18,
                                              color: batAccent,
                                            ),
                                            Text(
                                              '${b.temperatureC.toStringAsFixed(0)}°C',
                                              style: AppTypography.mono(
                                                context,
                                                size: 11,
                                                color: AppColors.amber,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: Fib.f13),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Baterai HP',
                                              style: AppTypography.body(
                                                context,
                                                size: 11.5,
                                                weight: FontWeight.w600,
                                                color: muted,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${b.level}%',
                                              style: AppTypography.heading(context, size: 19)
                                                  .copyWith(fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ]),
                                            ),
                                            Text(
                                              '${b.statusLabel} • ${b.pluggedLabel}',
                                              style:
                                                  AppTypography.body(context, size: 10.5, color: muted),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: Fib.f8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: batPct,
                                            minHeight: 6,
                                            backgroundColor: isDark
                                                ? Colors.white.withValues(alpha: 0.08)
                                                : AppColors.lightSurface2,
                                            valueColor: AlwaysStoppedAnimation<Color>(batAccent),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        ClayCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Fib.f13,
                            vertical: Fib.f13,
                          ),
                          borderRadius: Fib.f21,
                          onTap: () => onSelectTab(2),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(Fib.f8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: (netPositive ? AppColors.emerald : AppColors.rose)
                                      .withValues(alpha: 0.14),
                                ),
                                child: Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 18,
                                  color: netPositive ? AppColors.emerald : AppColors.rose,
                                ),
                              ),
                              const SizedBox(width: Fib.f13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Net Saldo Pinjaman',
                                      style: AppTypography.body(
                                        context,
                                        size: 11.5,
                                        weight: FontWeight.w600,
                                        color: muted,
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.rupiah(financeVm.netDebtBalance),
                                      style: AppTypography.heading(
                                        context,
                                        size: 16,
                                        color: netPositive ? AppColors.emerald : AppColors.rose,
                                      ).copyWith(fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ]),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Hutang Orang ${AppFormatters.rupiah(financeVm.totalOwedToMe)}',
                                    style: AppTypography.mono(
                                      context,
                                      size: 10,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                  Text(
                                    'Hutang Saya ${AppFormatters.rupiah(financeVm.totalIOwe)}',
                                    style: AppTypography.mono(
                                      context,
                                      size: 10,
                                      color: AppColors.rose,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: Fib.f21),

                // 6. Square 1:1 Thumb-Reach Quick Actions (muat semua 5 dalam 1 baris tanpa overflow)
                const _SectionHeader(title: 'Aksi Cepat'),
                const SizedBox(height: Fib.f13),
                Row(
                  children: [
                    Expanded(
                      child: _SquareQuickAction(
                        icon: Icons.add_circle_outline_rounded,
                        label: 'Tabung',
                        accent: AppColors.emerald,
                        onTap: onQuickAddSavings,
                      ),
                    ),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: _SquareQuickAction(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Hutang',
                        accent: AppColors.amber,
                        onTap: onQuickAddDebt,
                      ),
                    ),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: ListenableBuilder(
                        listenable: essentialsVm,
                        builder: (context, _) => _SquareQuickAction(
                          icon: Icons.checklist_rounded,
                          label: 'Tasks',
                          accent: AppColors.violet,
                          badgeCount: essentialsVm.activeItems.length,
                          onTap: () => onOpenEssentials(initialPage: 0),
                        ),
                      ),
                    ),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: _SquareQuickAction(
                        icon: Icons.draw_outlined,
                        label: 'Catatan',
                        accent: AppColors.teal,
                        onTap: () => onSelectTab(1),
                      ),
                    ),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: _SquareQuickAction(
                        icon: Icons.calculate_outlined,
                        label: 'Hitung',
                        accent: AppColors.primary,
                        onTap: onOpenCalculator,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: Fib.f21),

                // 7. Editorial News Feed ("Untuk Kamu")
                ListenableBuilder(
                  listenable: homeVm,
                  builder: (context, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          title: 'Untuk Kamu',
                          trailing: Text(
                            '${homeVm.news.length} berita',
                            style: AppTypography.mono(context, size: 11, color: muted),
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        SizedBox(
                          height: 38,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: HomeViewModel.newsCategories.length,
                            separatorBuilder: (_, __) => const SizedBox(width: Fib.f8),
                            itemBuilder: (context, idx) {
                              final cat = HomeViewModel.newsCategories[idx];
                              final active = cat == homeVm.selectedCategory;
                              return _CleanFilterPill(
                                label: cat,
                                active: active,
                                onTap: () => homeVm.selectNewsCategory(cat),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: Fib.f13),
                        if (homeVm.newsLoading && homeVm.news.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: Fib.f34),
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.2),
                              ),
                            ),
                          )
                        else if (homeVm.newsError != null && homeVm.news.isEmpty)
                          ClayCard(
                            padding: const EdgeInsets.all(Fib.f13),
                            borderRadius: Fib.f21,
                            child: Row(
                              children: [
                                Icon(Icons.cloud_off_rounded, color: muted, size: 18),
                                const SizedBox(width: Fib.f13),
                                Expanded(
                                  child: Text(
                                    homeVm.newsError!,
                                    style: AppTypography.body(context, size: 12.5, color: muted),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...homeVm.news.take(10).map((article) {
                            final cleanTitle = AppFormatters.cleanHtml(article.title);
                            final cleanSummary = AppFormatters.cleanHtml(article.summary);
                            final timeAgo = AppFormatters.relativeTimeLabel(article.publishedAt);
                            return ClayCard(
                              margin: const EdgeInsets.only(bottom: Fib.f13),
                              padding: const EdgeInsets.all(Fib.f13),
                              borderRadius: Fib.f21,
                              onTap: () => _openUrl(article.link),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${article.category} · ${article.source}${timeAgo.isNotEmpty ? " · $timeAgo" : ""}',
                                          style: AppTypography.body(
                                            context,
                                            size: 11,
                                            weight: FontWeight.w600,
                                            color: muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.north_east_rounded,
                                        size: 14,
                                        color: muted,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: Fib.f8),
                                  Text(
                                    cleanTitle,
                                    style: AppTypography.heading(context, size: 15),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (cleanSummary.isNotEmpty) ...[
                                    const SizedBox(height: Fib.f5),
                                    Text(
                                      cleanSummary,
                                      style: AppTypography.body(
                                        context,
                                        size: 12,
                                        color: muted,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                      ],
                    );
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showWeatherSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final w = homeVm.weather;
        return ClaySheetFrame(
          title: 'Cuaca ${w?.cityName ?? "Muara Enim"}',
          trailing: TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openUrl('https://be.haikaldev.my.id/dash');
            },
            icon: const Icon(Icons.tune_rounded, size: 15),
            label: const Text('Atur di Web'),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (w != null) ...[
                Text(
                  '${w.temperatureC.toStringAsFixed(1)}°C • ${w.conditionLabel} (Terasa ${w.apparentTempC.toStringAsFixed(1)}°C)',
                  style: AppTypography.body(ctx, size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: Fib.f3),
                Text(
                  'Kelembapan ${w.humidity}% • Angin ${w.windKmh.toStringAsFixed(1)} km/j',
                  style: AppTypography.body(ctx, size: 12.5, color: AppColors.mutedOf(ctx)),
                ),
                if (w.hourly.isNotEmpty) ...[
                  const SizedBox(height: Fib.f13),
                  SizedBox(
                    height: 76,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: w.hourly.length,
                      separatorBuilder: (_, __) => const SizedBox(width: Fib.f8),
                      itemBuilder: (_, i) {
                        final h = w.hourly[i];
                        return Container(
                          width: 68,
                          padding: const EdgeInsets.all(Fib.f8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Fib.f13),
                            color: AppColors.insetSurfaceOf(ctx),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(h.hourLabel, style: AppTypography.mono(ctx, size: 11)),
                              const SizedBox(height: 4),
                              Text(
                                '${h.tempC.round()}°',
                                style: AppTypography.heading(ctx, size: 16),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    this.updateService,
    this.onOpenHaikaru,
  });

  final AppUpdateService? updateService;
  final VoidCallback? onOpenHaikaru;

  @override
  Widget build(BuildContext context) {
    final themeCtrl = AppThemeScope.of(context);

    return Row(
      children: [
        const AppLogoBadge(size: 38, borderRadius: 12),
        const SizedBox(width: Fib.f13),
        Expanded(
          child: Text(
            "E-Haikal's!",
            style: AppTypography.heading(context, size: 20, weight: FontWeight.w800),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (updateService != null)
          ListenableBuilder(
            listenable: updateService!,
            builder: (context, _) {
              final svc = updateService!;
              if (svc.status == UpdateStatus.idle || svc.status == UpdateStatus.checking) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(right: Fib.f8),
                child: GestureDetector(
                  onTap: svc.reopenPrompt,
                  child: Text(
                    svc.status == UpdateStatus.readyToInstall
                        ? 'Update'
                        : '${(svc.progress * 100).round()}%',
                    style: AppTypography.mono(
                      context,
                      size: 11,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              );
            },
          ),
        if (onOpenHaikaru != null)
          TextButton(
            onPressed: onOpenHaikaru,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Haikaru',
              style: AppTypography.heading(
                context,
                size: 14.5,
                weight: FontWeight.w700,
                color: AppColors.accentInkOf(context),
              ),
            ),
          ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: themeCtrl.toggle,
          icon: Icon(
            themeCtrl.isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            size: 19,
            color: themeCtrl.isDark ? AppColors.amber : AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _IsolatedCenteredClockGreeting extends StatelessWidget {
  const _IsolatedCenteredClockGreeting({required this.clockListenable});
  final ValueListenable<DateTime> clockListenable;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);

    return ValueListenableBuilder<DateTime>(
      valueListenable: clockListenable,
      builder: (context, now, _) {
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        final secStr = now.second.toString().padLeft(2, '0');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              AppFormatters.greetingForHour(now.hour),
              textAlign: TextAlign.center,
              style: AppTypography.body(
                context,
                size: 13.5,
                weight: FontWeight.w700,
                color: AppColors.accentOf(context),
              ),
            ),
            const SizedBox(height: Fib.f5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  timeStr,
                  style: AppTypography.heading(context, size: 46, weight: FontWeight.w800).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.05,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  ':$secStr',
                  style: AppTypography.mono(
                    context,
                    size: 14,
                    color: muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Fib.f3),
            Text(
              AppFormatters.indonesianDate(now),
              textAlign: TextAlign.center,
              style: AppTypography.body(context, size: 12, color: muted),
            ),
          ],
        );
      },
    );
  }
}

class _CompactWeatherLine extends StatelessWidget {
  const _CompactWeatherLine({
    required this.weather,
    required this.loading,
    required this.error,
  });

  final WeatherData? weather;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    final w = weather;
    final text = w != null
        ? '${w.temperatureC.round()}°C · ${w.conditionLabel} · ${w.cityName}'
        : (loading ? 'Memuat cuaca...' : (error ?? 'Cuaca offline'));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          w == null
              ? Icons.cloud_queue_rounded
              : (w.isDay ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded),
          size: 14,
          color: w == null
              ? muted
              : (w.isDay ? AppColors.amber : AppColors.primary),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: AppTypography.body(
              context,
              size: 12,
              weight: FontWeight.w500,
              color: muted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTypography.heading(context, size: 17, weight: FontWeight.w800)),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _SocialMetricTile extends StatelessWidget {
  const _SocialMetricTile({
    required this.stat,
    this.isOffline = false,
    required this.defaultHandle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final SocialStat? stat;
  final bool isOffline;
  final String defaultHandle;
  final Widget icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    final followers = stat?.followers ?? 0;
    final handle = (stat?.handle.isNotEmpty ?? false) ? stat!.handle : defaultHandle;
    final offline = isOffline || (stat?.isOffline ?? false) || stat?.source == 'offline';
    final unverifiedZero = followers == 0 && (stat?.source == 'unverified' || stat == null);
    final dotColor = offline
        ? AppColors.rose
        : (unverifiedZero ? AppColors.amber : AppColors.emerald);

    return ClayCard(
      padding: const EdgeInsets.all(Fib.f13),
      borderRadius: Fib.f21,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              icon,
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  boxShadow: offline
                      ? [
                          BoxShadow(
                            color: AppColors.rose.withValues(alpha: 0.45),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: Fib.f8),
          Text(
            followers > 0
                ? AppFormatters.compactNumber(followers)
                : (unverifiedZero ? '—' : '0'),
            style: AppTypography.heading(context, size: 17, weight: FontWeight.w800).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            offline ? 'Offline • $handle' : handle,
            style: AppTypography.body(
              context,
              size: 10.0,
              color: offline ? AppColors.rose : muted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SquareQuickAction extends StatelessWidget {
  const _SquareQuickAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: NeumorphicButton(
              minHeight: 0,
              borderRadius: 16,
              padding: const EdgeInsets.all(4),
              onTap: onTap,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: accent),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: AppTypography.body(context, size: 10.5, weight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: 4,
              right: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: AppColors.primary,
                ),
                child: Text(
                  '$badgeCount',
                  style: AppTypography.mono(context, size: 8.5, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CleanFilterPill extends StatelessWidget {
  const _CleanFilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: active ? AppColors.accentGradient : null,
          color: active ? null : AppColors.surfaceOf(context),
          boxShadow: [
            BoxShadow(
              color: active
                  ? AppColors.primary.withValues(alpha: 0.24)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.body(
              context,
              size: 12,
              weight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? Colors.white : AppColors.secondaryTextOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
