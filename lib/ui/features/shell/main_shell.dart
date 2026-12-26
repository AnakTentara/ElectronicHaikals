import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_page.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:e_haikals/ui/features/finance/finance_view.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:e_haikals/ui/features/home/home_view.dart';
import 'package:e_haikals/ui/features/home/home_view_model.dart';
import 'package:e_haikals/ui/features/haikaru/haikaru_assistant_page.dart';
import 'package:e_haikals/ui/features/haikaru/haikaru_view_model.dart';
import 'package:e_haikals/ui/features/relation/relation_page.dart';
import 'package:e_haikals/ui/features/relation/relation_view_model.dart';
import 'package:e_haikals/ui/features/stats/stats_view.dart';
import 'package:e_haikals/ui/features/stats/stats_view_model.dart';
import 'package:e_haikals/ui/features/tools/calculator_widget.dart';
import 'package:e_haikals/ui/features/tools/tools_view.dart';
import 'package:e_haikals/ui/features/tools/tools_view_model.dart';
import 'package:e_haikals/ui/features/update/update_prompt.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view_model.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.homeVm,
    required this.financeVm,
    required this.whiteboardVm,
    required this.essentialsVm,
    required this.statsVm,
    required this.toolsVm,
    this.relationVm,
    this.haikaruVm,
    this.deviceService,
    this.updateService,
  });

  final HomeViewModel homeVm;
  final FinanceViewModel financeVm;
  final WhiteboardViewModel whiteboardVm;
  final EssentialsViewModel essentialsVm;
  final StatsViewModel statsVm;
  final ToolsViewModel toolsVm;
  final RelationViewModel? relationVm;
  final HaikaruViewModel? haikaruVm;
  final AndroidDeviceService? deviceService;
  final AppUpdateService? updateService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  // Urutan nav bar: 0 Beranda | 1 Catatan | 2 Keuangan (Tengah Besar Bulat) | 3 Statistik | 4 Tools
  int _index = 0;
  bool _whiteboardImmersive = false;
  Timer? _batteryMinuteTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startForegroundTimers();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopForegroundTimers();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startForegroundTimers();
      _tickTelemetryIfScreenOn();
    } else {
      _stopForegroundTimers();
    }
  }

  void _startForegroundTimers() {
    widget.homeVm.startForegroundPolling();
    _batteryMinuteTimer?.cancel();
    _batteryMinuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _tickTelemetryIfScreenOn();
    });
  }

  void _stopForegroundTimers() {
    widget.homeVm.stopForegroundPolling();
    _batteryMinuteTimer?.cancel();
    _batteryMinuteTimer = null;
  }

  Future<void> _tickTelemetryIfScreenOn() async {
    final screenOn = widget.deviceService == null
        ? true
        : await widget.deviceService!.isScreenInteractive();
    if (!screenOn) return;
    await widget.statsVm.refreshBatteryOnly();
  }

  void _openHaikaruAssistant() {
    final vm = widget.haikaruVm;
    final devSvc = widget.deviceService;
    if (vm == null || devSvc == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            HaikaruAssistantPage(viewModel: vm, deviceService: devSvc),
      ),
    );
  }

  void _openRelationPage() {
    final relVm = widget.relationVm;
    final devSvc = widget.deviceService;
    if (relVm == null || devSvc == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RelationPage(viewModel: relVm, deviceService: devSvc),
      ),
    );
  }

  void _selectTab(int idx) {
    if (_index == idx) return;
    HapticFeedback.selectionClick();
    setState(() => _index = idx);
  }

  void _openCalculatorPage({bool initialCurrencyMode = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CalculatorPage(initialCurrencyMode: initialCurrencyMode),
      ),
    );
  }

  void _openEssentialsPage({int initialPage = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EssentialsPage(
          viewModel: widget.essentialsVm,
          initialPage: initialPage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
      child: Scaffold(
        extendBody: true,
        body: AuroraMeshBackground(
          child: SafeArea(
            top: !_whiteboardImmersive,
            bottom: false,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                IndexedStack(
                  index: _index,
                  children: [
                    HomeView(
                      homeVm: widget.homeVm,
                      financeVm: widget.financeVm,
                      statsVm: widget.statsVm,
                      essentialsVm: widget.essentialsVm,
                      updateService: widget.updateService,
                      onSelectTab: _selectTab,
                      onOpenCalculator: () => _openCalculatorPage(),
                      onOpenEssentials: ({int initialPage = 0}) =>
                          _openEssentialsPage(initialPage: initialPage),
                      onOpenRelation: widget.haikaruVm != null
                          ? _openHaikaruAssistant
                          : null,
                      onQuickAddSavings: () => FinanceView.showAddGoalSheet(
                          context, widget.financeVm),
                      onQuickAddDebt: () => FinanceView.showAddDebtSheet(
                          context, widget.financeVm),
                    ),
                    WhiteboardView(
                      viewModel: widget.whiteboardVm,
                      deviceService: widget.deviceService,
                      onImmersiveChanged: (imm) {
                        if (_whiteboardImmersive != imm) {
                          setState(() => _whiteboardImmersive = imm);
                        }
                      },
                    ),
                    FinanceView(viewModel: widget.financeVm),
                    StatsView(viewModel: widget.statsVm),
                    ToolsView(
                      viewModel: widget.toolsVm,
                      essentialsVm: widget.essentialsVm,
                      updateService: widget.updateService,
                      onOpenCalculator: () =>
                          _openCalculatorPage(initialCurrencyMode: false),
                      onOpenCurrencyConverter: () =>
                          _openCalculatorPage(initialCurrencyMode: true),
                      onOpenEssentials: ({int initialPage = 0}) =>
                          _openEssentialsPage(initialPage: initialPage),
                      onOpenRelation:
                          widget.relationVm != null ? _openRelationPage : null,
                    ),
                  ],
                ),

                // Floating Warm Clay-Frosted Thumb-Zone Dock
                // Urutan: Beranda | Catatan | [Keuangan Tengah Bulat Besar] | Statistik | Tools
                if (!(_whiteboardImmersive && _index == 1))
                  Positioned(
                    left: ThumbRule.dockMargin,
                    right: ThumbRule.dockMargin,
                    bottom: MediaQuery.paddingOf(context).bottom + Fib.f13,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        LiquidGlassDockSurface(
                          child: SizedBox(
                            height: 60,
                            child: Row(
                              children: [
                                _DockItem(
                                  icon: Icons.home_rounded,
                                  label: 'Beranda',
                                  active: _index == 0,
                                  onTap: () => _selectTab(0),
                                ),
                                _DockItem(
                                  icon: Icons.draw_rounded,
                                  label: 'Catatan',
                                  active: _index == 1,
                                  onTap: () => _selectTab(1),
                                ),
                                // Ruang tengah reserved untuk orb Keuangan bulat menonjol
                                const Expanded(child: SizedBox()),
                                _DockItem(
                                  icon: Icons.insights_rounded,
                                  label: 'Statistik',
                                  active: _index == 3,
                                  onTap: () => _selectTab(3),
                                ),
                                _DockItem(
                                  icon: Icons.grid_view_rounded,
                                  label: 'Tools',
                                  active: _index == 4,
                                  onTap: () => _selectTab(4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          child: _CenterFinanceOrb(
                            active: _index == 2,
                            onTap: () => _selectTab(2),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (widget.updateService != null)
                  UpdatePromptHost(updateService: widget.updateService!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterFinanceOrb extends StatelessWidget {
  const _CenterFinanceOrb({
    required this.active,
    required this.onTap,
  });

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: active ? 1.07 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: active
                    ? AppColors.accentGradient
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xFF161C30), Color(0xFF0D1222)]
                            : const [Color(0xFFFFFFFF), Color(0xFFEBE4DC)],
                      ),
                border: Border.all(
                  color: active
                      ? Colors.white.withValues(alpha: 0.45)
                      : AppColors.primary
                          .withValues(alpha: isDark ? 0.45 : 0.25),
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? AppColors.primary.withValues(alpha: 0.36)
                        : (isDark
                            ? Colors.black.withValues(alpha: 0.45)
                            : AppColors.lightShadowTint
                                .withValues(alpha: 0.26)),
                    blurRadius: active ? 18 : 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 25,
                color: active
                    ? Colors.white
                    : (isDark ? AppColors.primaryInkDark : AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Keuangan',
            style: AppTypography.body(
              context,
              size: 9.5,
              weight: active ? FontWeight.w800 : FontWeight.w600,
              color: active
                  ? (isDark ? AppColors.primaryInkDark : AppColors.primary)
                  : AppColors.mutedOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = AppColors.mutedOf(context);
    final activeColor = isDark ? AppColors.primaryInkDark : AppColors.primary;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: active
                ? (isDark
                    ? AppColors.primary.withValues(alpha: 0.24)
                    : AppColors.primarySoftLight.withValues(alpha: 0.85))
                : Colors.transparent,
            boxShadow: active && !isDark
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Icon(
                  icon,
                  size: 21,
                  color: active ? activeColor : inactiveColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.body(
                  context,
                  size: 10,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? activeColor : inactiveColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
