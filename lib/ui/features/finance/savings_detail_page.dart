import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/finance/finance_view.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:flutter/material.dart';

class SavingsDetailPage extends StatelessWidget {
  const SavingsDetailPage({
    super.key,
    required this.goalId,
    required this.viewModel,
  });

  final String goalId;
  final FinanceViewModel viewModel;

  String _formatDateLabel(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${AppFormatters.indonesianDate(dt)} • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.mutedOf(context);

    return Scaffold(
      body: AuroraMeshBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) {
              final goal = viewModel.goals.cast<SavingsGoal?>().firstWhere(
                    (g) => g?.id == goalId,
                    orElse: () => null,
                  );

              if (goal == null) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Tabungan tidak ditemukan', style: AppTypography.heading(context, size: 16)),
                      const SizedBox(height: Fib.f13),
                      NeumorphicButton(
                        borderRadius: 14,
                        onTap: () => Navigator.pop(context),
                        child: Text('Kembali', style: AppTypography.heading(context, size: 13)),
                      ),
                    ],
                  ),
                );
              }

              final goalTxs = viewModel.transactionsForGoal(goal.id);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f13, Fib.f21, Fib.f8),
                    child: Row(
                      children: [
                        NeumorphicButton(
                          borderRadius: 14,
                          minHeight: 42,
                          padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
                          onTap: () => Navigator.pop(context),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                            color: AppColors.textOf(context),
                          ),
                        ),
                        const SizedBox(width: Fib.f13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
                                style: AppTypography.heading(context, size: 19, weight: FontWeight.w800),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                goal.completed ? 'Tercapai & Digunakan' : goal.category,
                                style: AppTypography.body(
                                  context,
                                  size: 11.5,
                                  color: goal.completed ? AppColors.emerald : muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert_rounded, color: AppColors.textOf(context)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          onSelected: (value) async {
                            if (value == 'edit') {
                              FinanceView.showAddGoalSheet(context, viewModel, existingGoal: goal);
                            } else if (value == 'complete') {
                              await FinanceView.showCompleteGoalSheet(context, viewModel, goal);
                            } else if (value == 'reopen') {
                              await viewModel.reopenGoal(goal);
                            } else if (value == 'delete') {
                              final deleted = await FinanceView.confirmDeleteGoal(
                                context,
                                viewModel,
                                goal,
                              );
                              if (deleted && context.mounted) {
                                Navigator.pop(context);
                              }
                            }
                          },
                          itemBuilder: (_) => [
                            if (goal.isReadyToComplete)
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
                            if (goal.completed)
                              const PopupMenuItem(
                                value: 'reopen',
                                child: Row(
                                  children: [
                                    Icon(Icons.refresh_rounded, size: 17),
                                    SizedBox(width: 8),
                                    Text('Aktifkan Kembali'),
                                  ],
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_rounded, size: 17),
                                  SizedBox(width: 8),
                                  Text('Edit Tabungan'),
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
                  ),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f8, Fib.f21, Fib.f21),
                      children: [
                        ClayCard(
                          accented: true,
                          padding: const EdgeInsets.all(Fib.f21),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    goal.completed ? 'TARGET TERCAPAI' : 'SALDO TERKUMPUL',
                                    style: AppTypography.mono(
                                      context,
                                      size: 10,
                                      color: goal.completed
                                          ? AppColors.emerald
                                          : AppColors.accentInkOf(context),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: Fib.f8,
                                      vertical: Fib.f2,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(99),
                                      color: isDark
                                          ? AppColors.emeraldSoftDark
                                          : AppColors.emeraldSoftLight,
                                    ),
                                    child: Text(
                                      '${(goal.progress * 100).round()}%',
                                      style: AppTypography.mono(
                                        context,
                                        size: 11,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Fib.f8),
                              Text(
                                AppFormatters.rupiah(goal.currentAmount),
                                style: AppTypography.heading(context, size: 30, weight: FontWeight.w800)
                                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                              ),
                              const SizedBox(height: Fib.f3),
                              Text(
                                goal.completed
                                    ? (goal.completionNote.isNotEmpty
                                        ? goal.completionNote
                                        : 'Keinginan sudah tercapai & digunakan')
                                    : (goal.isTargetReached
                                        ? 'Target ${AppFormatters.rupiah(goal.targetAmount)} tercapai! Siap diselesaikan.'
                                        : 'Target ${AppFormatters.rupiah(goal.targetAmount)} • Kurang ${AppFormatters.rupiah(goal.remainingToTarget)} lagi biar 100%'),
                                style: AppTypography.body(
                                  context,
                                  size: 12,
                                  color: goal.completed || goal.isTargetReached
                                      ? AppColors.emerald
                                      : muted,
                                  weight: goal.isTargetReached ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: Fib.f13),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: goal.progress,
                                  minHeight: 7,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : AppColors.lightSurface2,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emerald),
                                ),
                              ),
                              const SizedBox(height: Fib.f21),
                              if (!goal.completed) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: NeumorphicButton(
                                        isPrimary: !goal.isReadyToComplete,
                                        minHeight: ThumbRule.minTarget,
                                        borderRadius: 16,
                                        onTap: () => FinanceView.showSavingsTxSheet(
                                          context,
                                          viewModel,
                                          goal,
                                          'deposit',
                                        ),
                                        child: Text(
                                          '+ Setor',
                                          style: AppTypography.heading(
                                            context,
                                            size: 13.5,
                                            color: goal.isReadyToComplete
                                                ? AppColors.emerald
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Fib.f13),
                                    Expanded(
                                      child: NeumorphicButton(
                                        minHeight: ThumbRule.minTarget,
                                        borderRadius: 16,
                                        onTap: () => FinanceView.showSavingsTxSheet(
                                          context,
                                          viewModel,
                                          goal,
                                          'withdraw',
                                        ),
                                        child: Text(
                                          '- Tarik',
                                          style: AppTypography.heading(
                                            context,
                                            size: 13.5,
                                            color: AppColors.rose,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (goal.isReadyToComplete) ...[
                                  const SizedBox(height: Fib.f13),
                                  GestureDetector(
                                    onTap: () => FinanceView.showCompleteGoalSheet(
                                      context,
                                      viewModel,
                                      goal,
                                    ),
                                    child: Container(
                                      width: double.infinity,
                                      height: ThumbRule.comfortable,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        gradient: const LinearGradient(
                                          colors: [AppColors.emerald, Color(0xFF15803D)],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.emerald.withValues(alpha: 0.30),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.verified_rounded,
                                              color: Colors.white, size: 20),
                                          const SizedBox(width: Fib.f8),
                                          Text(
                                            'Selesaikan Tabungan (Tercapai!)',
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
                              ] else
                                NeumorphicButton(
                                  minHeight: ThumbRule.minTarget,
                                  borderRadius: 16,
                                  onTap: () => viewModel.reopenGoal(goal),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.refresh_rounded,
                                          size: 18, color: AppColors.accentOf(context)),
                                      const SizedBox(width: Fib.f8),
                                      Text(
                                        'Aktifkan Tabungan Kembali',
                                        style: AppTypography.heading(
                                          context,
                                          size: 13.5,
                                          color: AppColors.accentOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Fib.f21),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Riwayat Tabungan Ini',
                              style: AppTypography.heading(context, size: 16, weight: FontWeight.w800),
                            ),
                            Text(
                              '${goalTxs.length} mutasi',
                              style: AppTypography.mono(context, size: 11, color: muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: Fib.f13),
                        if (goalTxs.isEmpty)
                          ClayCard(
                            padding: const EdgeInsets.all(Fib.f21),
                            child: Text(
                              'Belum ada riwayat setor atau tarik untuk tabungan ini.',
                              style: AppTypography.body(context, size: 13, color: muted),
                            ),
                          )
                        else
                          ...goalTxs.map((tx) {
                            final isDep = tx.type == 'deposit';
                            final isDone = tx.type == 'complete';
                            final col = isDone
                                ? AppColors.accentOf(context)
                                : (isDep ? AppColors.emerald : AppColors.rose);
                            return ClayCard(
                              margin: const EdgeInsets.only(bottom: Fib.f8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: Fib.f13,
                                vertical: Fib.f13,
                              ),
                              borderRadius: 16,
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(11),
                                      color: col.withValues(alpha: 0.14),
                                    ),
                                    child: Icon(
                                      isDone
                                          ? Icons.verified_rounded
                                          : (isDep
                                              ? Icons.south_west_rounded
                                              : Icons.north_east_rounded),
                                      color: col,
                                      size: 17,
                                    ),
                                  ),
                                  const SizedBox(width: Fib.f13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.note.isEmpty
                                              ? (isDone
                                                  ? 'Target tercapai & digunakan'
                                                  : (isDep ? 'Setor tabungan' : 'Tarik tabungan'))
                                              : tx.note,
                                          style: AppTypography.body(
                                            context,
                                            size: 13.5,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          _formatDateLabel(tx.createdAt),
                                          style: AppTypography.mono(
                                            context,
                                            size: 10,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${isDep ? "+" : (isDone ? "" : "-")}${AppFormatters.rupiah(tx.amount)}',
                                    style: AppTypography.mono(
                                      context,
                                      size: 12.5,
                                      color: col,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
