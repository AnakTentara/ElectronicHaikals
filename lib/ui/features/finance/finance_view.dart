import 'package:e_haikals/data/models/debt_model.dart';
import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:e_haikals/ui/features/finance/savings_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FinanceView extends StatefulWidget {
  const FinanceView({
    super.key,
    required this.viewModel,
    this.initialSubTab = 0,
  });

  final FinanceViewModel viewModel;
  final int initialSubTab;

  static void showAddGoalSheet(
    BuildContext context,
    FinanceViewModel vm, {
    SavingsGoal? existingGoal,
  }) {
    final isEdit = existingGoal != null;
    final titleCtrl = TextEditingController(text: existingGoal?.title ?? '');
    final catCtrl = TextEditingController(text: existingGoal?.category ?? 'Tech / Harian');
    final targetCtrl = TextEditingController(
      text: existingGoal != null && existingGoal.targetAmount > 0
          ? AppFormatters.formatThousands(existingGoal.targetAmount)
          : '',
    );
    final currentCtrl = TextEditingController(
      text: existingGoal != null && existingGoal.currentAmount > 0
          ? AppFormatters.formatThousands(existingGoal.currentAmount)
          : '',
    );
    String? errorMsg;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: isEdit ? 'Edit Target Tabungan' : 'Target Tabungan Baru',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayTextField(
                controller: titleCtrl,
                labelText: 'Nama Target (misal: Upgrade GPU / Dana Darurat)',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: catCtrl,
                labelText: 'Kategori',
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: targetCtrl,
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: const [ThousandsSeparatorInputFormatter()],
                labelText: 'Nominal Target',
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: currentCtrl,
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: const [ThousandsSeparatorInputFormatter()],
                labelText: 'Saldo Saat Ini',
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: Fib.f8),
                Text(errorMsg!, style: AppTypography.body(ctx, size: 12, color: AppColors.rose)),
              ],
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  final title = titleCtrl.text.trim();
                  final target = AppFormatters.parseRupiah(targetCtrl.text);
                  final current = AppFormatters.parseRupiah(currentCtrl.text);
                  if (title.isEmpty || target <= 0) {
                    setModalState(() => errorMsg = 'Isi nama target dan nominal target > 0.');
                    return;
                  }
                  await vm.addOrUpdateGoal(
                    id: existingGoal?.id,
                    title: title,
                    category: catCtrl.text.trim().isEmpty ? 'Umum' : catCtrl.text.trim(),
                    targetAmount: target,
                    currentAmount: current,
                    colorHex: existingGoal?.colorHex ?? '#3B82F6',
                    completed: existingGoal?.completed ?? false,
                    completedAt: existingGoal?.completedAt,
                    completionNote: existingGoal?.completionNote ?? '',
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  isEdit ? 'Simpan Perubahan' : 'Simpan Target',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<bool> showCompleteGoalSheet(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final noteCtrl = TextEditingController();
    var spendBalance = true;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: 'Selesaikan Tabungan?',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayCard(
                accented: true,
                padding: const EdgeInsets.all(Fib.f13),
                borderRadius: 16,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: AppColors.emerald.withValues(alpha: 0.16),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.emerald,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: Fib.f13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.title,
                            style: AppTypography.heading(ctx, size: 15),
                          ),
                          Text(
                            'Terkumpul ${AppFormatters.rupiah(goal.currentAmount)} / ${AppFormatters.rupiah(goal.targetAmount)}',
                            style: AppTypography.mono(
                              ctx,
                              size: 11,
                              color: AppColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: noteCtrl,
                labelText: 'Catatan pencapaian (misal: Sudah dibeli & dipakai)',
              ),
              const SizedBox(height: Fib.f8),
              SwitchListTile(
                value: spendBalance,
                contentPadding: EdgeInsets.zero,
                onChanged: (v) => setModalState(() => spendBalance = v),
                title: Text(
                  'Saldo tabungan sudah dipakai',
                  style: AppTypography.body(ctx, size: 13, weight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Catat riwayat pemakaian & arsipkan sebagai target tercapai.',
                  style: AppTypography.body(ctx, size: 11, color: AppColors.mutedOf(ctx)),
                ),
              ),
              const SizedBox(height: Fib.f13),
              Row(
                children: [
                  Expanded(
                    child: NeumorphicButton(
                      minHeight: ThumbRule.minTarget,
                      borderRadius: 14,
                      onTap: () => Navigator.pop(ctx, false),
                      child: Text('Batal', style: AppTypography.heading(ctx, size: 13)),
                    ),
                  ),
                  const SizedBox(width: Fib.f8),
                  Expanded(
                    flex: 2,
                    child: NeumorphicButton(
                      isPrimary: true,
                      minHeight: ThumbRule.minTarget,
                      borderRadius: 14,
                      onTap: () => Navigator.pop(ctx, true),
                      child: Text(
                        'Selesaikan & Arsipkan',
                        style: AppTypography.heading(ctx, size: 13, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      await vm.completeGoal(
        goal,
        note: noteCtrl.text.trim(),
        spendBalance: spendBalance,
      );
      return true;
    }
    return false;
  }

  static Future<bool> confirmDeleteGoal(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Hapus Target Tabungan?',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tabungan "${goal.title}" dengan saldo ${AppFormatters.rupiah(goal.currentAmount)} akan dihapus.',
              style: AppTypography.body(ctx, size: 13.5, color: AppColors.secondaryTextOf(ctx)),
            ),
            const SizedBox(height: Fib.f21),
            Row(
              children: [
                Expanded(
                  child: NeumorphicButton(
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    onTap: () => Navigator.pop(ctx, false),
                    child: Text('Batal', style: AppTypography.heading(ctx, size: 13)),
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: NeumorphicButton(
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    color: AppColors.rose,
                    onTap: () => Navigator.pop(ctx, true),
                    child: Text(
                      'Ya, Hapus',
                      style: AppTypography.heading(ctx, size: 13, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await vm.deleteGoal(goal);
      return true;
    }
    return false;
  }

  static void showSavingsTxSheet(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
    String type,
  ) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final isDeposit = type == 'deposit';
    String? errorMsg;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: '${isDeposit ? "Setor ke" : "Tarik dari"} ${goal.title}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo saat ini: ${AppFormatters.rupiah(goal.currentAmount)} • Target: ${AppFormatters.rupiah(goal.targetAmount)}',
                style: AppTypography.mono(ctx, size: 11, color: AppColors.mutedOf(ctx)),
              ),
              const SizedBox(height: Fib.f13),
              Wrap(
                spacing: Fib.f8,
                runSpacing: Fib.f8,
                children: {
                  10000,
                  25000,
                  50000,
                  100000,
                  if (isDeposit && goal.remainingToTarget > 0) goal.remainingToTarget,
                }.map((v) {
                  final isExactRemaining = isDeposit && v == goal.remainingToTarget;
                  return GestureDetector(
                    onTap: () => amountCtrl.text = AppFormatters.formatThousands(v),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isExactRemaining
                            ? AppColors.emerald.withValues(alpha: 0.16)
                            : AppColors.insetSurfaceOf(ctx),
                      ),
                      child: Text(
                        isExactRemaining
                            ? 'Penuhi (${AppFormatters.rupiah(v)})'
                            : AppFormatters.rupiah(v),
                        style: AppTypography.mono(
                          ctx,
                          size: 11.5,
                          color: isExactRemaining
                              ? AppColors.emerald
                              : AppColors.accentInkOf(ctx),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: amountCtrl,
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: const [ThousandsSeparatorInputFormatter()],
                labelText: 'Nominal',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: noteCtrl,
                labelText: 'Catatan (opsional)',
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: Fib.f8),
                Text(errorMsg!, style: AppTypography.body(ctx, size: 12, color: AppColors.rose)),
              ],
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  final amt = AppFormatters.parseRupiah(amountCtrl.text);
                  if (amt <= 0) {
                    setModalState(() => errorMsg = 'Masukkan nominal > 0.');
                    return;
                  }
                  if (!isDeposit && amt > goal.currentAmount) {
                    setModalState(
                      () => errorMsg = 'Nominal tarik melebihi saldo (${AppFormatters.rupiah(goal.currentAmount)}).',
                    );
                    return;
                  }
                  await vm.mutateSavings(
                    goal: goal,
                    amount: amt,
                    type: type,
                    note: noteCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  isDeposit ? 'Konfirmasi Setor' : 'Konfirmasi Tarik',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void showAddDebtSheet(
    BuildContext context,
    FinanceViewModel vm, {
    String initialDirection = 'owed_to_me',
    DebtEntry? existingDebt,
  }) {
    final isEdit = existingDebt != null;
    final personCtrl = TextEditingController(text: existingDebt?.personName ?? '');
    final amountCtrl = TextEditingController(
      text: existingDebt != null && existingDebt.amount > 0
          ? AppFormatters.formatThousands(existingDebt.amount)
          : '',
    );
    final noteCtrl = TextEditingController(text: existingDebt?.note ?? '');
    final dueCtrl = TextEditingController(text: existingDebt?.dueDate ?? '');
    var direction = existingDebt?.direction ?? initialDirection;
    String? errorMsg;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: isEdit
              ? 'Edit Catatan Pinjaman'
              : (direction == 'owed_to_me' ? 'Simpan Hutang Orang' : 'Simpan Hutang Saya'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _DirectionPill(
                      label: 'Hutang Orang',
                      selected: direction == 'owed_to_me',
                      accent: AppColors.emerald,
                      onTap: () => setModalState(() => direction = 'owed_to_me'),
                    ),
                  ),
                  const SizedBox(width: Fib.f8),
                  Expanded(
                    child: _DirectionPill(
                      label: 'Hutang Saya',
                      selected: direction == 'i_owe',
                      accent: AppColors.rose,
                      onTap: () => setModalState(() => direction = 'i_owe'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: personCtrl,
                labelText: 'Nama Orang',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: amountCtrl,
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                inputFormatters: const [ThousandsSeparatorInputFormatter()],
                labelText: 'Nominal',
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: noteCtrl,
                labelText: 'Keterangan',
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: dueCtrl,
                labelText: 'Jatuh Tempo (opsional, misal 20 Des 2026)',
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: Fib.f8),
                Text(errorMsg!, style: AppTypography.body(ctx, size: 12, color: AppColors.rose)),
              ],
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  final person = personCtrl.text.trim();
                  final amount = AppFormatters.parseRupiah(amountCtrl.text);
                  if (person.isEmpty || amount <= 0) {
                    setModalState(() => errorMsg = 'Isi nama orang dan nominal > 0.');
                    return;
                  }
                  if (isEdit) {
                    await vm.updateDebt(
                      existingDebt,
                      personName: person,
                      direction: direction,
                      amount: amount,
                      note: noteCtrl.text.trim(),
                      dueDate: dueCtrl.text.trim().isEmpty ? null : dueCtrl.text.trim(),
                    );
                  } else {
                    await vm.addDebt(
                      personName: person,
                      direction: direction,
                      amount: amount,
                      note: noteCtrl.text.trim(),
                      dueDate: dueCtrl.text.trim().isEmpty ? null : dueCtrl.text.trim(),
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  isEdit ? 'Simpan Perubahan' : 'Simpan Catatan',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  State<FinanceView> createState() => _FinanceViewState();
}

class _FinanceViewState extends State<FinanceView> {
  late final PageController _pageCtrl = PageController(initialPage: widget.initialSubTab);
  late int _subTab = widget.initialSubTab;
  int _debtButtonsResetKey = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goToPage(int idx) {
    if (!_pageCtrl.hasClients) return;
    _pageCtrl.animateToPage(
      idx,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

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
            Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f13, Fib.f21, Fib.f8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Keuangan',
                                  style: AppTypography.heading(
                                    context,
                                    size: 22,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Tabungan & pinjaman pribadi',
                                  style: AppTypography.body(context, size: 11.5, color: muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Fib.f8),
                          NeumorphicButton(
                            borderRadius: 14,
                            minHeight: 40,
                            padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                            onTap: vm.syncing ? null : vm.syncNow,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (vm.syncing)
                                  const SizedBox(
                                    width: 13,
                                    height: 13,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                else
                                  Icon(
                                    Icons.cloud_sync_rounded,
                                    size: 16,
                                    color: AppColors.accentOf(context),
                                  ),
                                const SizedBox(width: Fib.f5),
                                Text(
                                  'Sinkron',
                                  style: AppTypography.body(
                                    context,
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (vm.syncStatus != null) ...[
                        const SizedBox(height: Fib.f5),
                        Text(
                          vm.syncStatus!,
                          style: AppTypography.body(
                            context,
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: AppColors.accentOf(context),
                          ),
                        ),
                      ],
                      const SizedBox(height: Fib.f13),

                      // Swipe + Tap Tab Indicator (tanpa tombol pill besar)
                      _FinanceSwipeIndicator(
                        controller: _pageCtrl,
                        initialPage: _subTab,
                        savingsCount: vm.activeGoals.length,
                        debtsCount: vm.debts.where((d) => !d.settled).length,
                        onTapTab: _goToPage,
                      ),
                    ],
                  ),
                ),

                // Swipeable PageView: 0 = Tabungan | 1 = Hutang
                Expanded(
                  child: PageView(
                    controller: _pageCtrl,
                    onPageChanged: (idx) {
                      if (idx != _subTab) {
                        setState(() {
                          _subTab = idx;
                          _debtButtonsResetKey++;
                        });
                      }
                    },
                    physics: const BouncingScrollPhysics(),
                    children: [
                      RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: vm.syncNow,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: EdgeInsets.fromLTRB(
                            Fib.f21,
                            Fib.f8,
                            Fib.f21,
                            MediaQuery.paddingOf(context).bottom + ThumbRule.ctaAboveDock + 68.0,
                          ),
                          children: _buildSavingsSection(context, vm, muted, isDark),
                        ),
                      ),
                      RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: vm.syncNow,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: EdgeInsets.fromLTRB(
                            Fib.f21,
                            Fib.f8,
                            Fib.f21,
                            MediaQuery.paddingOf(context).bottom + ThumbRule.ctaAboveDock + 68.0,
                          ),
                          children: _buildDebtsSection(context, vm, muted, isDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Thumb-Zone Contextual CTA (dinaikkan aman di atas orb bulat tengah Keuangan)
            Positioned(
              left: Fib.f21,
              right: Fib.f21,
              bottom: MediaQuery.paddingOf(context).bottom + ThumbRule.ctaAboveDock,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: _subTab == 0
                    ? NeumorphicButton(
                        key: const ValueKey('cta-savings'),
                        isPrimary: true,
                        minHeight: 50,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 10),
                        onTap: () => FinanceView.showAddGoalSheet(context, vm),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: Fib.f5),
                            Flexible(
                              child: Text(
                                'Tambah Tabungan',
                                style: AppTypography.heading(context, size: 13.5, color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _DynamicDebtButtons(
                        key: const ValueKey('cta-debts'),
                        resetKey: _debtButtonsResetKey,
                        onConfirmOwedToMe: () {
                          setState(() => _debtButtonsResetKey++);
                          FinanceView.showAddDebtSheet(
                            context,
                            vm,
                            initialDirection: 'owed_to_me',
                          );
                        },
                        onConfirmIOwe: () {
                          setState(() => _debtButtonsResetKey++);
                          FinanceView.showAddDebtSheet(
                            context,
                            vm,
                            initialDirection: 'i_owe',
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildSavingsSection(
    BuildContext context,
    FinanceViewModel vm,
    Color muted,
    bool isDark,
  ) {
    final target = vm.totalSavingsTarget;
    final progress = target > 0 ? (vm.totalSavings / target).clamp(0.0, 1.0) : 0.0;
    final activeGoals = vm.activeGoals;
    final completedGoals = vm.completedGoals;

    return [
      ClayCard(
        accented: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL TABUNGAN AKTIF',
                  style: AppTypography.mono(context, size: 10, color: AppColors.accentInkOf(context)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: isDark ? AppColors.emeraldSoftDark : AppColors.emeraldSoftLight,
                  ),
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: AppTypography.mono(context, size: 11, color: AppColors.emerald),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Fib.f8),
            Text(
              AppFormatters.rupiah(vm.totalSavings),
              style: AppTypography.heading(context, size: 28, weight: FontWeight.w800).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: Fib.f3),
            Text(
              'Dari target aktif ${AppFormatters.rupiah(target)}',
              style: AppTypography.body(context, size: 12, color: muted),
            ),
            const SizedBox(height: Fib.f13),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : AppColors.lightSurface2,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emerald),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: Fib.f21),
      if (activeGoals.isEmpty)
        ClayCard(
          padding: const EdgeInsets.all(Fib.f21),
          child: Text(
            completedGoals.isEmpty
                ? 'Belum ada target tabungan. Ketuk tombol di bawah untuk mulai menabung.'
                : 'Semua target tabunganmu sudah tercapai! Buat target impian berikutnya.',
            style: AppTypography.body(context, size: 13, color: muted),
          ),
        )
      else
        ...activeGoals.map(
          (goal) {
            final accent = _parseHexColor(goal.colorHex);
            final remaining = goal.remainingToTarget;
            final pct = (goal.progress * 100).round();
            final isComplete = goal.isTargetReached;
            final barColor = isComplete ? AppColors.emerald : accent;

            return ClayCard(
              margin: const EdgeInsets.only(bottom: Fib.f13),
              borderRadius: Fib.f21,
              accented: isComplete,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SavingsDetailPage(goalId: goal.id, viewModel: vm),
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: barColor),
                      ),
                      const SizedBox(width: Fib.f8),
                      Expanded(
                        child: Text(goal.title, style: AppTypography.heading(context, size: 16)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: isComplete
                              ? (isDark ? AppColors.emeraldSoftDark : AppColors.emeraldSoftLight)
                              : AppColors.insetSurfaceOf(context),
                        ),
                        child: Text(
                          isComplete ? 'TERCAPAI' : goal.category,
                          style: AppTypography.mono(
                            context,
                            size: 10,
                            color: isComplete ? AppColors.emerald : muted,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: Icon(Icons.more_vert_rounded, size: 19, color: muted),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        onSelected: (value) {
                          if (value == 'edit') {
                            FinanceView.showAddGoalSheet(context, vm, existingGoal: goal);
                          } else if (value == 'complete') {
                            FinanceView.showCompleteGoalSheet(context, vm, goal);
                          } else if (value == 'delete') {
                            FinanceView.confirmDeleteGoal(context, vm, goal);
                          }
                        },
                        itemBuilder: (_) => [
                          if (isComplete)
                            const PopupMenuItem(
                              value: 'complete',
                              child: Row(
                                children: [
                                  Icon(Icons.verified_rounded, size: 17, color: AppColors.emerald),
                                  SizedBox(width: 8),
                                  Text('Selesaikan Tabungan'),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_rounded, size: 17),
                                SizedBox(width: 8),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.rose),
                                SizedBox(width: 8),
                                Text('Hapus', style: TextStyle(color: AppColors.rose)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: Fib.f5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppFormatters.rupiah(goal.currentAmount),
                        style: AppTypography.heading(context, size: 16, color: AppColors.emerald)
                            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                      Text(
                        'Target ${AppFormatters.rupiah(goal.targetAmount)}',
                        style: AppTypography.mono(context, size: 11, color: muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: Fib.f8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: goal.progress,
                      minHeight: 6,
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.lightSurface2,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                  const SizedBox(height: Fib.f5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isComplete
                              ? 'Target 100% tercapai! Siap digunakan.'
                              : 'Kurang ${AppFormatters.rupiah(remaining)} lagi biar 100%',
                          style: AppTypography.body(
                            context,
                            size: 11,
                            weight: FontWeight.w600,
                            color: isComplete ? AppColors.emerald : AppColors.accentInkOf(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Fib.f8),
                      Text(
                        '$pct%',
                        style: AppTypography.mono(
                          context,
                          size: 10.5,
                          color: isComplete ? AppColors.emerald : muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Fib.f13),
                  if (goal.isReadyToComplete)
                    GestureDetector(
                      onTap: () => FinanceView.showCompleteGoalSheet(context, vm, goal),
                      child: Container(
                        width: double.infinity,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [AppColors.emerald, Color(0xFF15803D)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.emerald.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.verified_rounded, color: Colors.white, size: 18),
                            const SizedBox(width: Fib.f8),
                            Flexible(
                              child: Text(
                                'Selesaikan Tabungan',
                                style: AppTypography.heading(
                                  context,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: NeumorphicButton(
                            minHeight: 42,
                            borderRadius: 14,
                            onTap: () => FinanceView.showSavingsTxSheet(context, vm, goal, 'deposit'),
                            child: Text(
                              '+ Setor',
                              style: AppTypography.heading(
                                context,
                                size: 12.5,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Fib.f13),
                        Expanded(
                          child: NeumorphicButton(
                            minHeight: 42,
                            borderRadius: 14,
                            onTap: () => FinanceView.showSavingsTxSheet(context, vm, goal, 'withdraw'),
                            child: Text(
                              '- Tarik',
                              style: AppTypography.heading(
                                context,
                                size: 12.5,
                                color: AppColors.rose,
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
      if (completedGoals.isNotEmpty) ...[
        const SizedBox(height: Fib.f13),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Tercapai & Digunakan', style: AppTypography.heading(context, size: 16)),
            Text(
              '${completedGoals.length} selesai',
              style: AppTypography.mono(context, size: 11, color: AppColors.emerald),
            ),
          ],
        ),
        const SizedBox(height: Fib.f8),
        ...completedGoals.map(
          (goal) => ClayCard(
            margin: const EdgeInsets.only(bottom: Fib.f8),
            padding: const EdgeInsets.all(Fib.f13),
            borderRadius: Fib.f21,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SavingsDetailPage(goalId: goal.id, viewModel: vm),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isDark ? AppColors.emeraldSoftDark : AppColors.emeraldSoftLight,
                  ),
                  child: const Icon(Icons.verified_rounded, color: AppColors.emerald, size: 20),
                ),
                const SizedBox(width: Fib.f13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title, style: AppTypography.heading(context, size: 14.5)),
                      Text(
                        goal.completionNote.isNotEmpty
                            ? goal.completionNote
                            : 'Target ${AppFormatters.rupiah(goal.targetAmount)} tercapai',
                        style: AppTypography.body(context, size: 11.5, color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_vert_rounded, size: 18, color: muted),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onSelected: (value) {
                    if (value == 'reopen') {
                      vm.reopenGoal(goal);
                    } else if (value == 'delete') {
                      FinanceView.confirmDeleteGoal(context, vm, goal);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'reopen',
                      child: Row(
                        children: [
                          Icon(Icons.refresh_rounded, size: 17),
                          SizedBox(width: 8),
                          Text('Aktifkan Kembali'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.rose),
                          SizedBox(width: 8),
                          Text('Hapus', style: TextStyle(color: AppColors.rose)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
      if (vm.transactions.isNotEmpty) ...[
        const SizedBox(height: Fib.f13),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Mutasi Terakhir', style: AppTypography.heading(context, size: 16)),
            Text(
              'Ketuk tabungan untuk detail',
              style: AppTypography.body(context, size: 11, color: muted),
            ),
          ],
        ),
        const SizedBox(height: Fib.f8),
        ...vm.transactions.take(3).map((tx) {
          final isDep = tx.type == 'deposit';
          final isDone = tx.type == 'complete';
          final col = isDone
              ? AppColors.accentOf(context)
              : (isDep ? AppColors.emerald : AppColors.rose);
          return ClayCard(
            margin: const EdgeInsets.only(bottom: Fib.f8),
            padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 11),
            borderRadius: 16,
            child: Row(
              children: [
                Icon(
                  isDone
                      ? Icons.verified_rounded
                      : (isDep ? Icons.south_west_rounded : Icons.north_east_rounded),
                  color: col,
                  size: 16,
                ),
                const SizedBox(width: Fib.f13),
                Expanded(
                  child: Text(
                    tx.note.isEmpty
                        ? (isDone ? 'Tabungan tercapai' : (isDep ? 'Setor tabungan' : 'Tarik tabungan'))
                        : tx.note,
                    style: AppTypography.body(context, size: 13),
                  ),
                ),
                Text(
                  '${isDep ? "+" : (isDone ? "" : "-")}${AppFormatters.rupiah(tx.amount)}',
                  style: AppTypography.mono(context, size: 12, color: col),
                ),
              ],
            ),
          );
        }),
      ],
    ];
  }

  List<Widget> _buildDebtsSection(
    BuildContext context,
    FinanceViewModel vm,
    Color muted,
    bool isDark,
  ) {
    final debts = vm.filteredDebts;
    return [
      ClayCard(
        accented: true,
        child: IntrinsicHeight(
          child: GoldenSplitRow(
            major: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NET PINJAMAN',
                  style: AppTypography.mono(context, size: 10, color: AppColors.accentInkOf(context)),
                ),
                const SizedBox(height: Fib.f5),
                Text(
                  AppFormatters.rupiah(vm.netDebtBalance),
                  style: AppTypography.heading(
                    context,
                    size: 24,
                    weight: FontWeight.w800,
                    color: vm.netDebtBalance >= 0 ? AppColors.emerald : AppColors.rose,
                  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
                const SizedBox(height: Fib.f3),
                Text(
                  vm.netDebtBalance >= 0 ? 'Posisi bersih surplus' : 'Posisi bersih minus',
                  style: AppTypography.body(context, size: 11.5, color: muted),
                ),
              ],
            ),
            minor: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Hutang Orang', style: AppTypography.body(context, size: 10.5, color: muted)),
                Text(
                  AppFormatters.rupiah(vm.totalOwedToMe),
                  style: AppTypography.mono(context, size: 12, color: AppColors.emerald),
                ),
                const SizedBox(height: Fib.f8),
                Text('Hutang Saya', style: AppTypography.body(context, size: 10.5, color: muted)),
                Text(
                  AppFormatters.rupiah(vm.totalIOwe),
                  style: AppTypography.mono(context, size: 12, color: AppColors.rose),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: Fib.f13),
      SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final item in const [
              ('all', 'Semua'),
              ('owed_to_me', 'Hutang Orang'),
              ('i_owe', 'Hutang Saya'),
              ('settled', 'Lunas'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: Fib.f8),
                child: GestureDetector(
                  onTap: () => vm.setDebtFilter(item.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: vm.debtFilter == item.$1 ? AppColors.accentGradient : null,
                      color: vm.debtFilter == item.$1 ? null : AppColors.surfaceOf(context),
                    ),
                    child: Center(
                      child: Text(
                        item.$2,
                        style: AppTypography.body(
                          context,
                          size: 12,
                          weight: vm.debtFilter == item.$1 ? FontWeight.w700 : FontWeight.w600,
                          color: vm.debtFilter == item.$1
                              ? Colors.white
                              : AppColors.secondaryTextOf(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: Fib.f13),
      if (debts.isEmpty)
        ClayCard(
          child: Text(
            'Belum ada catatan hutang/piutang di filter ini.',
            style: AppTypography.body(context, size: 13, color: muted),
          ),
        )
      else
        ...debts.map((debt) {
          final isOwed = debt.isOwedToMe;
          final badgeColor = debt.settled
              ? AppColors.accentOf(context)
              : (isOwed ? AppColors.emerald : AppColors.rose);
          final progress = debt.amount > 0 ? (debt.paidAmount / debt.amount).clamp(0.0, 1.0) : 0.0;

          return ClayCard(
            margin: const EdgeInsets.only(bottom: Fib.f13),
            borderRadius: Fib.f21,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      debt.settled
                          ? 'LUNAS'
                          : (isOwed ? 'HUTANG ORANG' : 'HUTANG SAYA'),
                      style: AppTypography.mono(context, size: 10, color: badgeColor),
                    ),
                    const Spacer(),
                    if (debt.dueDate != null && debt.dueDate!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          debt.dueDate!,
                          style: AppTypography.mono(context, size: 10, color: AppColors.amber),
                        ),
                      ),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert_rounded, size: 19, color: muted),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onSelected: (value) {
                        if (value == 'edit') {
                          FinanceView.showAddDebtSheet(context, vm, existingDebt: debt);
                        } else if (value == 'settle') {
                          _confirmSettleDebt(context, vm, debt);
                        } else if (value == 'delete') {
                          _confirmDeleteDebt(context, vm, debt);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 17),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'settle',
                          child: Row(
                            children: [
                              Icon(
                                debt.settled ? Icons.refresh_rounded : Icons.check_circle_outline_rounded,
                                size: 17,
                                color: AppColors.emerald,
                              ),
                              const SizedBox(width: 8),
                              Text(debt.settled ? 'Buka Kembali' : 'Tandai Lunas'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.rose),
                              SizedBox(width: 8),
                              Text('Hapus', style: TextStyle(color: AppColors.rose)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(debt.personName, style: AppTypography.heading(context, size: 16)),
                if (debt.note.isNotEmpty)
                  Text(debt.note, style: AppTypography.body(context, size: 12, color: muted)),
                const SizedBox(height: Fib.f8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sisa ${AppFormatters.rupiah(debt.remainingAmount)}',
                      style: AppTypography.heading(context, size: 16, color: badgeColor),
                    ),
                    Text(
                      'Total ${AppFormatters.rupiah(debt.amount)}',
                      style: AppTypography.mono(context, size: 11, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: Fib.f8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.lightSurface2,
                    valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
                  ),
                ),
                const SizedBox(height: Fib.f13),
                Row(
                  children: [
                    if (!debt.settled)
                      Expanded(
                        child: NeumorphicButton(
                          minHeight: 44,
                          borderRadius: 14,
                          onTap: () => _showInstallmentSheet(context, vm, debt),
                          child: Text('Cicil', style: AppTypography.heading(context, size: 12.5)),
                        ),
                      ),
                    if (!debt.settled) const SizedBox(width: Fib.f13),
                    Expanded(
                      child: NeumorphicButton(
                        minHeight: 44,
                        borderRadius: 14,
                        onTap: () => _confirmSettleDebt(context, vm, debt),
                        child: Text(
                          debt.settled ? 'Buka Lagi' : 'Tandai Lunas',
                          style: AppTypography.heading(
                            context,
                            size: 12.5,
                            color: AppColors.accentOf(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
    ];
  }

  Future<void> _confirmSettleDebt(
    BuildContext context,
    FinanceViewModel vm,
    DebtEntry debt,
  ) async {
    final noteCtrl = TextEditingController();
    final willSettle = !debt.settled;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: willSettle ? 'Tandai Lunas?' : 'Buka Catatan Kembali?',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              willSettle
                  ? 'Konfirmasi pelunasan "${debt.personName}" sebesar ${AppFormatters.rupiah(debt.remainingAmount)}.'
                  : 'Status "${debt.personName}" akan dikembalikan menjadi belum lunas.',
              style: AppTypography.body(ctx, size: 13.5, color: AppColors.secondaryTextOf(ctx)),
            ),
            if (willSettle) ...[
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: noteCtrl,
                labelText: 'Keterangan pelunasan (opsional)',
              ),
            ],
            const SizedBox(height: Fib.f21),
            Row(
              children: [
                Expanded(
                  child: NeumorphicButton(
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    onTap: () => Navigator.pop(ctx, false),
                    child: Text('Batal', style: AppTypography.heading(ctx, size: 13)),
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: NeumorphicButton(
                    isPrimary: willSettle,
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    onTap: () => Navigator.pop(ctx, true),
                    child: Text(
                      willSettle ? 'Konfirmasi Lunas' : 'Buka Lagi',
                      style: AppTypography.heading(
                        ctx,
                        size: 13,
                        color: willSettle ? Colors.white : AppColors.accentOf(ctx),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await vm.toggleSettled(debt, settleNote: noteCtrl.text);
    }
  }

  Future<void> _confirmDeleteDebt(
    BuildContext context,
    FinanceViewModel vm,
    DebtEntry debt,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Hapus Catatan Pinjaman?',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Catatan "${debt.personName}" (${AppFormatters.rupiah(debt.amount)}) akan dihapus.',
              style: AppTypography.body(ctx, size: 13.5, color: AppColors.secondaryTextOf(ctx)),
            ),
            const SizedBox(height: Fib.f21),
            Row(
              children: [
                Expanded(
                  child: NeumorphicButton(
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    onTap: () => Navigator.pop(ctx, false),
                    child: Text('Batal', style: AppTypography.heading(ctx, size: 13)),
                  ),
                ),
                const SizedBox(width: Fib.f8),
                Expanded(
                  child: NeumorphicButton(
                    minHeight: ThumbRule.minTarget,
                    borderRadius: 14,
                    color: AppColors.rose,
                    onTap: () => Navigator.pop(ctx, true),
                    child: Text(
                      'Ya, Hapus',
                      style: AppTypography.heading(ctx, size: 13, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await vm.deleteDebt(debt);
    }
  }

  void _showInstallmentSheet(BuildContext context, FinanceViewModel vm, DebtEntry entry) {
    final amountCtrl = TextEditingController(
      text: entry.remainingAmount > 0
          ? AppFormatters.formatThousands(entry.remainingAmount)
          : '',
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Cicil Pembayaran (${entry.personName})',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClayTextField(
              controller: amountCtrl,
              prefixText: 'Rp ',
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandsSeparatorInputFormatter()],
              labelText: 'Nominal Dibayar',
              autofocus: true,
            ),
            const SizedBox(height: Fib.f13),
            NeumorphicButton(
              isPrimary: true,
              minHeight: ThumbRule.comfortable,
              borderRadius: 16,
              onTap: () async {
                final amt = AppFormatters.parseRupiah(amountCtrl.text);
                if (amt <= 0) return;
                await vm.payInstallment(entry, amt);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(
                'Catat Pembayaran',
                style: AppTypography.heading(ctx, size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _parseHexColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    return AppColors.primary;
  }
}

/// Indikator tab geser + ketuk (tanpa tombol pill berat) — hanya indikator yang rebuild saat swipe.
class _FinanceSwipeIndicator extends StatelessWidget {
  const _FinanceSwipeIndicator({
    required this.controller,
    required this.initialPage,
    required this.savingsCount,
    required this.debtsCount,
    required this.onTapTab,
  });

  final PageController controller;
  final int initialPage;
  final int savingsCount;
  final int debtsCount;
  final ValueChanged<int> onTapTab;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    final activeColor = AppColors.accentOf(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pageOffset = controller.hasClients && controller.position.haveDimensions
            ? (controller.page ?? initialPage.toDouble())
            : initialPage.toDouble();
        final tSavings = (1.0 - pageOffset).clamp(0.0, 1.0);
        final tDebts = pageOffset.clamp(0.0, 1.0);

        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTapTab(0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Tabungan',
                              style: AppTypography.heading(
                                context,
                                size: 14,
                                weight: tSavings > 0.5 ? FontWeight.w800 : FontWeight.w600,
                                color: Color.lerp(muted, activeColor, tSavings),
                              ),
                            ),
                            if (savingsCount > 0) ...[
                              const SizedBox(width: 5),
                              Text(
                                '$savingsCount',
                                style: AppTypography.mono(
                                  context,
                                  size: 11,
                                  color: Color.lerp(muted, activeColor, tSavings),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTapTab(1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Hutang',
                              style: AppTypography.heading(
                                context,
                                size: 14,
                                weight: tDebts > 0.5 ? FontWeight.w800 : FontWeight.w600,
                                color: Color.lerp(muted, activeColor, tDebts),
                              ),
                            ),
                            if (debtsCount > 0) ...[
                              const SizedBox(width: 5),
                              Text(
                                '$debtsCount',
                                style: AppTypography.mono(
                                  context,
                                  size: 11,
                                  color: Color.lerp(muted, activeColor, tDebts),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (context, constraints) {
                final half = constraints.maxWidth / 2;
                final indicatorW = half * 0.52;
                final left = pageOffset.clamp(0.0, 1.0) * half + (half - indicatorW) / 2;
                return Stack(
                  children: [
                    Container(
                      height: 3,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: AppColors.insetSurfaceOf(context),
                      ),
                    ),
                    Positioned(
                      left: left,
                      child: Container(
                        height: 3,
                        width: indicatorW,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: AppColors.accentGradient,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Sepasang tombol 1:1 di kiri & kanan ala DynamicButtons.jsx (PIK-R-ABSEN):
/// - Ketuk 1: memanjang menampilkan label verifikasi.
/// - Ketuk 2: mengeksekusi aksi.
class _DynamicDebtButtons extends StatefulWidget {
  const _DynamicDebtButtons({
    super.key,
    required this.resetKey,
    required this.onConfirmOwedToMe,
    required this.onConfirmIOwe,
  });

  final int resetKey;
  final VoidCallback onConfirmOwedToMe;
  final VoidCallback onConfirmIOwe;

  @override
  State<_DynamicDebtButtons> createState() => _DynamicDebtButtonsState();
}

class _DynamicDebtButtonsState extends State<_DynamicDebtButtons> {
  String? _armed; // null | 'left' | 'right'

  @override
  void didUpdateWidget(covariant _DynamicDebtButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) {
      _armed = null;
    }
  }

  void _press(String side, VoidCallback onConfirm) {
    HapticFeedback.selectionClick();
    if (_armed == side) {
      setState(() => _armed = null);
      onConfirm();
    } else {
      setState(() => _armed = side);
    }
  }

  @override
  Widget build(BuildContext context) {
    const double baseSize = 56;
    const double gap = 12;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final leftW = _armed == 'left' ? (maxW - baseSize - gap).clamp(baseSize, maxW) : baseSize;
        final rightW = _armed == 'right' ? (maxW - baseSize - gap).clamp(baseSize, maxW) : baseSize;

        return SizedBox(
          height: baseSize,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDynBtn(
                width: leftW,
                armed: _armed == 'left',
                label: 'Ketuk lagi: Catat Hutang Orang',
                shortTag: 'Orang',
                icon: Icons.south_west_rounded,
                gradient: const LinearGradient(
                  colors: [AppColors.emerald, Color(0xFF15803D)],
                ),
                shadowColor: AppColors.emerald,
                onTap: () => _press('left', widget.onConfirmOwedToMe),
              ),
              _buildDynBtn(
                width: rightW,
                armed: _armed == 'right',
                label: 'Ketuk lagi: Catat Hutang Saya',
                shortTag: 'Saya',
                icon: Icons.north_east_rounded,
                gradient: const LinearGradient(
                  colors: [AppColors.rose, Color(0xFFB91C1C)],
                ),
                shadowColor: AppColors.rose,
                labelBeforeIcon: true,
                onTap: () => _press('right', widget.onConfirmIOwe),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynBtn({
    required double width,
    required bool armed,
    required String label,
    required String shortTag,
    required IconData icon,
    required LinearGradient gradient,
    required Color shadowColor,
    required VoidCallback onTap,
    bool labelBeforeIcon = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutBack,
        width: width,
        height: 56,
        padding: EdgeInsets.symmetric(horizontal: armed ? 16 : 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: shadowColor.withValues(alpha: armed ? 0.40 : 0.28),
              blurRadius: armed ? 16 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: armed
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: labelBeforeIcon
                    ? [
                        Flexible(
                          child: Text(
                            label,
                            style: AppTypography.heading(context, size: 12.5, color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: Fib.f8),
                        Icon(icon, color: Colors.white, size: 20),
                      ]
                    : [
                        Icon(icon, color: Colors.white, size: 20),
                        const SizedBox(width: Fib.f8),
                        Flexible(
                          child: Text(
                            label,
                            style: AppTypography.heading(context, size: 12.5, color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  Text(
                    shortTag,
                    style: AppTypography.mono(context, size: 8.5, color: Colors.white),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DirectionPill extends StatelessWidget {
  const _DirectionPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.insetSurfaceOf(context),
          border: Border.all(
            color: selected ? accent : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.heading(
              context,
              size: 13,
              color: selected ? accent : AppColors.secondaryTextOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
