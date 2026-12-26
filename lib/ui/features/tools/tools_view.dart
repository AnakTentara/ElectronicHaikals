import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_page.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:e_haikals/ui/features/tools/calculator_widget.dart';
import 'package:e_haikals/ui/features/tools/tools_view_model.dart';

class ToolsView extends StatelessWidget {
  const ToolsView({
    super.key,
    required this.viewModel,
    this.essentialsVm,
    this.updateService,
    this.onOpenCalculator,
    this.onOpenCurrencyConverter,
    this.onOpenEssentials,
    this.onOpenRelation,
  });

  final ToolsViewModel viewModel;
  final EssentialsViewModel? essentialsVm;
  final AppUpdateService? updateService;
  final VoidCallback? onOpenCalculator;
  final VoidCallback? onOpenCurrencyConverter;
  final void Function({int initialPage})? onOpenEssentials;
  final VoidCallback? onOpenRelation;

  Future<void> _handleCheckUpdate(BuildContext context) async {
    final svc = updateService;
    if (svc == null) return;
    final res = await svc.checkManually();
    if (!context.mounted) return;
    if (res == ManualUpdateCheckResult.upToDate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aplikasi sudah menggunakan versi terbaru.')),
      );
    } else if (res == ManualUpdateCheckResult.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memeriksa pembaruan. Coba lagi sebentar.')),
      );
    }
  }

  void _openCalc(BuildContext context, {required bool currencyMode}) {
    final callback = currencyMode ? onOpenCurrencyConverter : onOpenCalculator;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CalculatorPage(initialCurrencyMode: currencyMode),
      ),
    );
  }

  void _openEss(BuildContext context, {int initialPage = 0}) {
    if (onOpenEssentials != null) {
      onOpenEssentials!(initialPage: initialPage);
      return;
    }
    if (essentialsVm == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EssentialsPage(
          viewModel: essentialsVm!,
          initialPage: initialPage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final favs = viewModel.favoriteApps;
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: viewModel.refreshFavorites,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.fromLTRB(
              Fib.f21,
              Fib.f13,
              Fib.f21,
              MediaQuery.paddingOf(context).bottom + ThumbRule.dockHeight + Fib.f34,
            ),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tools & Essentials',
                        style: AppTypography.heading(context, size: 22, weight: FontWeight.w800),
                      ),
                      Text(
                        'All-in-one apps, pengingat, alarm & utilitas',
                        style: AppTypography.body(context, size: 11.5, color: muted),
                      ),
                    ],
                  ),
                  NeumorphicButton(
                    borderRadius: 14,
                    minHeight: 40,
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                    onTap: () => launchUrl(
                      Uri.parse('https://be.haikaldev.my.id/dash'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tune_rounded, size: 15, color: AppColors.accentOf(context)),
                        const SizedBox(width: Fib.f5),
                        Text(
                          'Web Dash',
                          style: AppTypography.body(context, size: 12, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f21),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Shortcut Apps Favorit', style: AppTypography.heading(context, size: 16)),
                  Text(
                    'Atur di /dash',
                    style: AppTypography.mono(context, size: 10.5, color: muted),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f13),
              ClayCard(
                padding: const EdgeInsets.all(Fib.f13),
                borderRadius: Fib.f21,
                child: viewModel.loadingApps && favs.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: Fib.f21),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : favs.isEmpty
                        ? Text(
                            'Belum ada shortcut app favorit. Atur langsung dari be.haikaldev.my.id/dash.',
                            style: AppTypography.body(context, size: 12.5, color: muted),
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: favs.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: Fib.f13,
                              crossAxisSpacing: Fib.f8,
                              childAspectRatio: 0.84,
                            ),
                            itemBuilder: (context, idx) {
                              final app = favs[idx];
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Material(
                                    color: AppColors.insetSurfaceOf(context),
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () async {
                                        final ok = await viewModel.launchApp(app.packageName);
                                        if (!ok && context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content:
                                                  Text('${app.appName} tidak ditemukan di HP ini'),
                                            ),
                                          );
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(Fib.f8),
                                        child: app.iconBytes != null
                                            ? ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Image.memory(
                                                  app.iconBytes!,
                                                  width: 34,
                                                  height: 34,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : Icon(
                                                Icons.launch_rounded,
                                                size: 26,
                                                color: AppColors.accentOf(context),
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: Fib.f5),
                                  Text(
                                    app.appName,
                                    style: AppTypography.body(
                                      context,
                                      size: 10.5,
                                      weight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              );
                            },
                          ),
              ),

              const SizedBox(height: Fib.f21),

              Text('Aktivitas Harian', style: AppTypography.heading(context, size: 16)),
              const SizedBox(height: Fib.f13),
              if (essentialsVm != null)
                ListenableBuilder(
                  listenable: essentialsVm!,
                  builder: (context, _) {
                    final vm = essentialsVm!;
                    return ClayCard(
                      accented: true,
                      padding: const EdgeInsets.all(Fib.f13),
                      borderRadius: Fib.f21,
                      onTap: () => _openEss(context, initialPage: 0),
                      child: Column(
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
                                ),
                                child: const Icon(
                                  Icons.notifications_active_rounded,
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
                                      'Tugas, Pengingat & Alarm',
                                      style: AppTypography.heading(context, size: 15),
                                    ),
                                    Text(
                                      '${vm.pendingTodoCount} tugas • ${vm.activeReminderCount} pengingat • ${vm.activeAlarmCount} alarm',
                                      style: AppTypography.body(context, size: 11.5, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios_rounded, size: 13, color: muted),
                            ],
                          ),
                          const SizedBox(height: Fib.f13),
                          Row(
                            children: [
                              for (final tab in const [
                                (0, 'Tugas', Icons.check_circle_outline_rounded),
                                (1, 'Pengingat', Icons.notifications_none_rounded),
                                (2, 'Alarm', Icons.alarm_rounded),
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(right: tab.$1 == 2 ? 0 : Fib.f8),
                                    child: NeumorphicButton(
                                      minHeight: 38,
                                      borderRadius: 12,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: Fib.f8,
                                        vertical: 6,
                                      ),
                                      onTap: () => _openEss(context, initialPage: tab.$1),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            tab.$3,
                                            size: 14,
                                            color: AppColors.accentOf(context),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            tab.$2,
                                            style: AppTypography.body(
                                              context,
                                              size: 11.5,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

              const SizedBox(height: Fib.f21),

              Text('Utilitas Cepat', style: AppTypography.heading(context, size: 16)),
              const SizedBox(height: Fib.f13),
              Row(
                children: [
                  Expanded(
                    child: _UtilityActionCard(
                      icon: Icons.calculate_rounded,
                      title: 'Kalkulator',
                      subtitle: 'Standar, Scientific & Tahan =',
                      gradient: AppColors.accentGradient,
                      onTap: () => _openCalc(context, currencyMode: false),
                    ),
                  ),
                  const SizedBox(width: Fib.f13),
                  Expanded(
                    child: _UtilityActionCard(
                      icon: Icons.currency_exchange_rounded,
                      title: 'Kurs Mata Uang',
                      subtitle: 'Realtime • Default USD > IDR',
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.emerald, Color(0xFF0F766E)],
                      ),
                      onTap: () => _openCalc(context, currencyMode: true),
                    ),
                  ),
                ],
              ),

              if (onOpenRelation != null) ...[
                const SizedBox(height: Fib.f13),
                _UtilityActionCard(
                  icon: Icons.account_tree_rounded,
                  title: 'Ruang Kita (AI)',
                  subtitle: 'Pohon aturan kiri-ke-kanan, tool_call anti-halusinasi & Import WA',
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.pink, AppColors.redKiss],
                  ),
                  onTap: onOpenRelation!,
                ),
              ],

              if (updateService != null) ...[
                const SizedBox(height: Fib.f21),
                ListenableBuilder(
                  listenable: updateService!,
                  builder: (context, _) {
                    final svc = updateService!;
                    final st = svc.status;
                    final isDownloading = st == UpdateStatus.downloading;
                    final isPaused = st == UpdateStatus.paused;
                    final isReady = st == UpdateStatus.readyToInstall;
                    final isChecking = st == UpdateStatus.checking;

                    final statusDesc = isReady
                        ? 'Pembaruan v${svc.latestVersionName} siap dipasang.'
                        : isPaused
                            ? 'Unduhan dijeda di ${(svc.progress * 100).round()}%.'
                            : isDownloading
                                ? 'Mengunduh v${svc.latestVersionName} (${(svc.progress * 100).round()}%) di latar belakang…'
                                : 'Pembaruan dicek otomatis setiap aplikasi dibuka.';

                    final actionLabel = isReady
                        ? 'Pasang'
                        : (isDownloading || isPaused)
                            ? 'Lihat'
                            : isChecking
                                ? 'Memeriksa…'
                                : 'Cek Update';

                    return ClayCard(
                      padding: const EdgeInsets.all(Fib.f13),
                      borderRadius: Fib.f21,
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: isReady
                                  ? const LinearGradient(
                                      colors: [AppColors.emerald, Color(0xFF15803D)],
                                    )
                                  : AppColors.accentGradient,
                            ),
                            child: const Icon(
                              Icons.system_update_rounded,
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
                                  "Pembaruan E-Haikal's!",
                                  style: AppTypography.heading(context, size: 14.5),
                                ),
                                Text(
                                  statusDesc,
                                  style: AppTypography.body(context, size: 11.5, color: muted),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Fib.f8),
                          NeumorphicButton(
                            isPrimary: isReady,
                            minHeight: 40,
                            borderRadius: 12,
                            padding: const EdgeInsets.symmetric(
                              horizontal: Fib.f13,
                              vertical: Fib.f8,
                            ),
                            onTap: isChecking
                                ? null
                                : isReady
                                    ? svc.installDownloadedUpdate
                                    : (isDownloading || isPaused)
                                        ? svc.reopenPrompt
                                        : () => _handleCheckUpdate(context),
                            child: Text(
                              actionLabel,
                              style: AppTypography.heading(
                                context,
                                size: 12,
                                color: isReady ? Colors.white : AppColors.accentInkOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _UtilityActionCard extends StatelessWidget {
  const _UtilityActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: gradient,
                ),
                child: Icon(icon, color: Colors.white, size: 21),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 13, color: muted),
            ],
          ),
          const SizedBox(height: Fib.f13),
          Text(title, style: AppTypography.heading(context, size: 15)),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.body(context, size: 11, color: muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
