import 'package:e_haikals/data/models/reminder_model.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EssentialsPage extends StatefulWidget {
  const EssentialsPage({
    super.key,
    required this.viewModel,
    this.initialPage = 0,
  });

  final EssentialsViewModel viewModel;
  final int initialPage; // 0 = To-Do, 1 = Pengingat, 2 = Alarm

  static void showEditorSheet(
    BuildContext context,
    EssentialsViewModel vm, {
    String defaultKind = 'todo',
    EssentialReminder? existing,
  }) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    var kind = existing?.kind ?? defaultKind;
    var priority = existing?.priority ?? 'normal';
    var repeatRule = existing?.repeatRule ?? 'none';
    var soundEnabled = existing?.soundEnabled ?? true;
    DateTime? dueAt = existing?.dueDateTime ??
        (kind == 'todo' ? null : DateTime.now().add(const Duration(minutes: 30)));
    String? errorMsg;

    String fmtDue(DateTime? dt) {
      if (dt == null) return 'Tanpa jadwal spesifik';
      final local = dt.toLocal();
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '${AppFormatters.indonesianDate(local)} • $hh:$mm';
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: isEdit
              ? 'Edit ${kind == "alarm" ? "Alarm" : (kind == "reminder" ? "Pengingat" : "To-Do")}'
              : 'Buat Essentials Baru',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (final k in const [
                    ('todo', 'To-Do', Icons.check_circle_outline_rounded),
                    ('reminder', 'Pengingat', Icons.notifications_active_outlined),
                    ('alarm', 'Alarm', Icons.alarm_rounded),
                  ])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: k.$1 == 'alarm' ? 0 : Fib.f8),
                        child: GestureDetector(
                          onTap: () {
                            setModalState(() {
                              kind = k.$1;
                              if (kind != 'todo' && dueAt == null) {
                                dueAt = DateTime.now().add(const Duration(minutes: 30));
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: kind == k.$1 ? AppColors.accentGradient : null,
                              color: kind == k.$1 ? null : AppColors.insetSurfaceOf(ctx),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  k.$3,
                                  size: 15,
                                  color: kind == k.$1 ? Colors.white : AppColors.secondaryTextOf(ctx),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  k.$2,
                                  style: AppTypography.body(
                                    ctx,
                                    size: 11.5,
                                    weight: FontWeight.w700,
                                    color: kind == k.$1
                                        ? Colors.white
                                        : AppColors.secondaryTextOf(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: titleCtrl,
                labelText: kind == 'alarm'
                    ? 'Label Alarm (misal: Bangun & Sholat / Rapat)'
                    : 'Judul Tugas / Pengingat',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f8),
              ClayTextField(
                controller: noteCtrl,
                labelText: 'Catatan tambahan (opsional)',
                maxLines: 2,
              ),
              const SizedBox(height: Fib.f13),

              // Schedule & Quick Time Presets
              Text(
                'Jadwal Notifikasi / Alarm',
                style: AppTypography.body(
                  ctx,
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.secondaryTextOf(ctx),
                ),
              ),
              const SizedBox(height: Fib.f8),
              ClayCard(
                padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
                borderRadius: 16,
                onTap: () async {
                  final now = DateTime.now();
                  final base = dueAt?.toLocal() ?? now;
                  final date = await showDatePicker(
                    context: ctx,
                    initialDate: base.isBefore(now) ? now : base,
                    firstDate: now.subtract(const Duration(days: 1)),
                    lastDate: now.add(const Duration(days: 365 * 3)),
                  );
                  if (date == null || !ctx.mounted) return;
                  final time = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.fromDateTime(base),
                  );
                  if (time == null || !ctx.mounted) return;
                  setModalState(() {
                    dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                  });
                },
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 18, color: AppColors.accentOf(ctx)),
                    const SizedBox(width: Fib.f8),
                    Expanded(
                      child: Text(
                        fmtDue(dueAt),
                        style: AppTypography.body(ctx, size: 13, weight: FontWeight.w600),
                      ),
                    ),
                    if (dueAt != null && kind == 'todo')
                      GestureDetector(
                        onTap: () => setModalState(() => dueAt = null),
                        child: Icon(Icons.close_rounded, size: 16, color: AppColors.mutedOf(ctx)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Fib.f8),
              Wrap(
                spacing: Fib.f8,
                runSpacing: Fib.f8,
                children: [
                  for (final preset in <(String, DateTime Function())>[
                    ('+15m', () => DateTime.now().add(const Duration(minutes: 15))),
                    ('+1 Jam', () => DateTime.now().add(const Duration(hours: 1))),
                    ('+3 Jam', () => DateTime.now().add(const Duration(hours: 3))),
                    (
                      'Besok 05:00',
                      () {
                        final t = DateTime.now().add(const Duration(days: 1));
                        return DateTime(t.year, t.month, t.day, 5, 0);
                      }
                    ),
                    (
                      'Besok 07:00',
                      () {
                        final t = DateTime.now().add(const Duration(days: 1));
                        return DateTime(t.year, t.month, t.day, 7, 0);
                      }
                    ),
                  ])
                    GestureDetector(
                      onTap: () => setModalState(() => dueAt = preset.$2()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: AppColors.insetSurfaceOf(ctx),
                        ),
                        child: Text(
                          preset.$1,
                          style: AppTypography.mono(
                            ctx,
                            size: 11,
                            color: AppColors.accentInkOf(ctx),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Fib.f13),

              // Repeat & Priority
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ulangi',
                          style: AppTypography.body(ctx, size: 11.5, color: AppColors.mutedOf(ctx)),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final r in const [
                              ('none', 'Sekali'),
                              ('daily', 'Harian'),
                              ('weekdays', 'Sen-Jum'),
                            ])
                              ChoiceChip(
                                label: Text(r.$2, style: const TextStyle(fontSize: 11)),
                                selected: repeatRule == r.$1,
                                onSelected: (_) => setModalState(() => repeatRule = r.$1),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f8),
              Row(
                children: [
                  Text(
                    'Prioritas:',
                    style: AppTypography.body(ctx, size: 12, color: AppColors.mutedOf(ctx)),
                  ),
                  const SizedBox(width: Fib.f8),
                  for (final p in const [
                    ('low', 'Santai', AppColors.emerald),
                    ('normal', 'Normal', AppColors.primary),
                    ('high', 'Penting', AppColors.rose),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setModalState(() => priority = p.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: priority == p.$1
                                ? p.$3.withValues(alpha: 0.18)
                                : AppColors.insetSurfaceOf(ctx),
                            border: Border.all(
                              color: priority == p.$1 ? p.$3 : Colors.transparent,
                            ),
                          ),
                          child: Text(
                            p.$2,
                            style: AppTypography.body(
                              ctx,
                              size: 11,
                              weight: FontWeight.w700,
                              color: priority == p.$1 ? p.$3 : AppColors.secondaryTextOf(ctx),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (kind == 'alarm') ...[
                const SizedBox(height: Fib.f5),
                SwitchListTile(
                  value: soundEnabled,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setModalState(() => soundEnabled = v),
                  title: Text('Bunyikan Nada Alarm & Getar', style: AppTypography.body(ctx, size: 13)),
                ),
              ],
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
                  if (title.isEmpty) {
                    setModalState(() => errorMsg = 'Judul tidak boleh kosong.');
                    return;
                  }
                  if ((kind == 'reminder' || kind == 'alarm') && dueAt == null) {
                    setModalState(() => errorMsg = 'Pilih waktu pengingat / alarm dulu.');
                    return;
                  }
                  await vm.addOrUpdate(
                    id: existing?.id,
                    title: title,
                    note: noteCtrl.text.trim(),
                    kind: kind,
                    dueAt: dueAt,
                    repeatRule: repeatRule,
                    priority: priority,
                    completed: existing?.completed ?? false,
                    soundEnabled: soundEnabled,
                    createdAt: existing?.createdAt,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  isEdit ? 'Simpan Perubahan' : 'Jadwalkan Sekarang',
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
  State<EssentialsPage> createState() => _EssentialsPageState();
}

class _EssentialsPageState extends State<EssentialsPage> {
  late final PageController _pageCtrl = PageController(initialPage: widget.initialPage);
  late int _pageIndex = widget.initialPage;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  String get _currentKind => _pageIndex == 1 ? 'reminder' : (_pageIndex == 2 ? 'alarm' : 'todo');

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: AuroraMeshBackground(
        child: SafeArea(
          child: ListenableBuilder(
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
                        child: Row(
                          children: [
                            NeumorphicButton(
                              borderRadius: 14,
                              minHeight: 42,
                              padding: const EdgeInsets.symmetric(
                                horizontal: Fib.f13,
                                vertical: Fib.f8,
                              ),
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
                                    'Tugas & Pengingat',
                                    style: AppTypography.heading(
                                      context,
                                      size: 19,
                                      weight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'To-Do, pengingat & alarm harian',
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
                              padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 6),
                              onTap: () async {
                                await vm.sendTestNotification(asAlarm: _pageIndex == 2);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _pageIndex == 2
                                            ? 'Test notifikasi alarm dikirim!'
                                            : 'Test push notification dikirim!',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_active_rounded,
                                    size: 15,
                                    color: AppColors.accentOf(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Test',
                                    style: AppTypography.body(
                                      context,
                                      size: 12,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Swipe + Tap Tab Indicator (ringkas & anti-overflow)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Fib.f21, vertical: Fib.f5),
                        child: _SwipeTabIndicator(
                          controller: _pageCtrl,
                          initialPage: _pageIndex,
                          labels: const ['Tugas', 'Pengingat', 'Alarm'],
                          counts: [
                            vm.pendingTodoCount,
                            vm.activeReminderCount,
                            vm.activeAlarmCount,
                          ],
                          onTapIndex: (idx) => _pageCtrl.animateToPage(
                            idx,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                      ),

                      if (!vm.notifGranted || !vm.exactAlarmGranted)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f5, Fib.f21, Fib.f5),
                          child: ClayCard(
                            padding: const EdgeInsets.all(Fib.f13),
                            borderRadius: 16,
                            child: Row(
                              children: [
                                const Icon(Icons.notifications_paused_rounded,
                                    color: AppColors.amber, size: 20),
                                const SizedBox(width: Fib.f13),
                                Expanded(
                                  child: Text(
                                    !vm.notifGranted
                                        ? 'Izinkan notifikasi agar pengingat & alarm muncul.'
                                        : 'Aktifkan izin Alarm Tepat Waktu agar berbunyi presisi.',
                                    style: AppTypography.body(context, size: 11.5),
                                  ),
                                ),
                                const SizedBox(width: Fib.f8),
                                NeumorphicButton(
                                  isPrimary: true,
                                  minHeight: 36,
                                  borderRadius: 12,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Fib.f13,
                                    vertical: 6,
                                  ),
                                  onTap: !vm.notifGranted
                                      ? vm.requestNotificationPermission
                                      : vm.openExactAlarmSettings,
                                  child: Text(
                                    'Izinkan',
                                    style: AppTypography.heading(
                                      context,
                                      size: 11.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      Expanded(
                        child: PageView(
                          controller: _pageCtrl,
                          onPageChanged: (idx) {
                            if (idx != _pageIndex) {
                              setState(() => _pageIndex = idx);
                            }
                          },
                          physics: const BouncingScrollPhysics(),
                          children: [
                            _buildKindList(context, vm, 'todo', muted, isDark),
                            _buildKindList(context, vm, 'reminder', muted, isDark),
                            _buildKindList(context, vm, 'alarm', muted, isDark),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Bottom Thumb-Zone CTA
                  Positioned(
                    left: Fib.f21,
                    right: Fib.f21,
                    bottom: Fib.f21,
                    child: Row(
                      children: [
                        if (_pageIndex == 2) ...[
                          NeumorphicButton(
                            minHeight: ThumbRule.comfortable,
                            borderRadius: 18,
                            padding: const EdgeInsets.symmetric(horizontal: Fib.f13),
                            onTap: () {
                              vm.stopActiveAlarm();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Suara alarm aktif dihentikan.')),
                              );
                            },
                            child: const Icon(Icons.volume_off_rounded, color: AppColors.rose),
                          ),
                          const SizedBox(width: Fib.f8),
                        ],
                        Expanded(
                          child: NeumorphicButton(
                            isPrimary: true,
                            minHeight: ThumbRule.comfortable,
                            borderRadius: 18,
                            onTap: () => EssentialsPage.showEditorSheet(
                              context,
                              vm,
                              defaultKind: _currentKind,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                                const SizedBox(width: Fib.f5),
                                Flexible(
                                  child: Text(
                                    _pageIndex == 2
                                        ? 'Pasang Alarm'
                                        : (_pageIndex == 1
                                            ? 'Buat Pengingat'
                                            : 'Tambah Tugas'),
                                    style: AppTypography.heading(
                                      context,
                                      size: 13.5,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

  Widget _buildKindList(
    BuildContext context,
    EssentialsViewModel vm,
    String kind,
    Color muted,
    bool isDark,
  ) {
    final active = vm.itemsForKind(kind, includeCompleted: false);
    final done = vm.itemsForKind(kind).where((e) => e.completed).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: vm.syncNow,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f8, Fib.f21, 96),
        children: [
          if (active.isEmpty && done.isEmpty)
            ClayCard(
              padding: const EdgeInsets.all(Fib.f21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kind == 'alarm'
                        ? 'Belum ada alarm terpasang'
                        : (kind == 'reminder'
                            ? 'Belum ada pengingat terjadwal'
                            : 'Daftar To-Do bersih!'),
                    style: AppTypography.heading(context, size: 16),
                  ),
                  const SizedBox(height: Fib.f5),
                  Text(
                    'Geser kanan/kiri untuk berpindah kategori atau ketuk tombol di bawah untuk menambah baru.',
                    style: AppTypography.body(context, size: 12.5, color: muted),
                  ),
                ],
              ),
            ),
          ...active.map((item) => _buildReminderCard(context, vm, item, muted, isDark)),
          if (done.isNotEmpty) ...[
            const SizedBox(height: Fib.f13),
            Text(
              'Selesai (${done.length})',
              style: AppTypography.heading(context, size: 14, color: muted),
            ),
            const SizedBox(height: Fib.f8),
            ...done.map((item) => _buildReminderCard(context, vm, item, muted, isDark)),
          ],
        ],
      ),
    );
  }

  Widget _buildReminderCard(
    BuildContext context,
    EssentialsViewModel vm,
    EssentialReminder item,
    Color muted,
    bool isDark,
  ) {
    final prioColor = item.priority == 'high'
        ? AppColors.rose
        : (item.priority == 'low' ? AppColors.emerald : AppColors.accentOf(context));
    final due = item.dueDateTime?.toLocal();
    final timeStr = due != null
        ? '${due.hour.toString().padLeft(2, '0')}:${due.minute.toString().padLeft(2, '0')}'
        : null;

    return ClayCard(
      margin: const EdgeInsets.only(bottom: Fib.f13),
      padding: const EdgeInsets.all(Fib.f13),
      borderRadius: Fib.f21,
      onTap: () => EssentialsPage.showEditorSheet(context, vm, existing: item),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              vm.toggleCompleted(item);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(top: 2),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: item.completed ? AppColors.accentGradient : null,
                color: item.completed ? null : AppColors.insetSurfaceOf(context),
                border: Border.all(
                  color: item.completed ? Colors.transparent : prioColor.withValues(alpha: 0.65),
                  width: 1.8,
                ),
              ),
              child: item.completed
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: Fib.f13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (timeStr != null && item.isAlarm) ...[
                      Text(
                        timeStr,
                        style: AppTypography.heading(
                          context,
                          size: 20,
                          weight: FontWeight.w800,
                          color: item.completed ? muted : AppColors.accentOf(context),
                        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                      const SizedBox(width: Fib.f8),
                    ],
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppTypography.heading(
                          context,
                          size: 15,
                          color: item.completed ? muted : null,
                        ).copyWith(
                          decoration: item.completed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.note,
                    style: AppTypography.body(context, size: 12, color: muted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: Fib.f8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (due != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: item.isOverdue
                              ? AppColors.rose.withValues(alpha: 0.14)
                              : AppColors.insetSurfaceOf(context),
                        ),
                        child: Text(
                          item.isOverdue
                              ? 'Terlewat • $timeStr'
                              : '${AppFormatters.relativeTimeLabel(item.dueAt!)} ($timeStr)',
                          style: AppTypography.mono(
                            context,
                            size: 10,
                            color: item.isOverdue ? AppColors.rose : AppColors.accentInkOf(context),
                          ),
                        ),
                      ),
                    if (item.repeatRule != 'none')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: AppColors.accentSoftOf(context),
                        ),
                        child: Text(
                          item.repeatRule == 'daily' ? 'Harian' : 'Sen-Jum',
                          style: AppTypography.mono(
                            context,
                            size: 10,
                            color: AppColors.accentInkOf(context),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: muted),
            onPressed: () async {
              final deletedSnapshot = item;
              await vm.deleteItem(item);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text('"${deletedSnapshot.title}" dihapus'),
                    action: SnackBarAction(
                      label: 'Urungkan',
                      onPressed: () {
                        vm.addOrUpdate(
                          id: deletedSnapshot.id,
                          title: deletedSnapshot.title,
                          note: deletedSnapshot.note,
                          kind: deletedSnapshot.kind,
                          dueAt: deletedSnapshot.dueDateTime,
                          repeatRule: deletedSnapshot.repeatRule,
                          priority: deletedSnapshot.priority,
                          completed: deletedSnapshot.completed,
                          soundEnabled: deletedSnapshot.soundEnabled,
                          createdAt: deletedSnapshot.createdAt,
                        );
                      },
                    ),
                  ),
                );
            },
          ),
        ],
      ),
    );
  }
}

class _SwipeTabIndicator extends StatelessWidget {
  const _SwipeTabIndicator({
    required this.controller,
    required this.initialPage,
    required this.labels,
    required this.counts,
    required this.onTapIndex,
  });

  final PageController controller;
  final int initialPage;
  final List<String> labels;
  final List<int> counts;
  final ValueChanged<int> onTapIndex;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pageOffset = controller.hasClients && controller.position.haveDimensions
            ? (controller.page ?? initialPage.toDouble())
            : initialPage.toDouble();
        return Column(
          children: [
            Row(
              children: List.generate(labels.length, (i) {
                final proximity = (1.0 - (pageOffset - i).abs()).clamp(0.0, 1.0);
                final labelColor = Color.lerp(muted, AppColors.accentOf(context), proximity)!;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTapIndex(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              labels[i],
                              style: AppTypography.heading(
                                context,
                                size: 13.5,
                                weight: proximity > 0.5 ? FontWeight.w800 : FontWeight.w600,
                                color: labelColor,
                              ),
                            ),
                            if (counts[i] > 0) ...[
                              const SizedBox(width: 4),
                              Text(
                                '${counts[i]}',
                                style: AppTypography.mono(
                                  context,
                                  size: 10.5,
                                  color: labelColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 2),
            LayoutBuilder(
              builder: (context, constraints) {
                final segW = constraints.maxWidth / labels.length;
                final left = pageOffset.clamp(0.0, (labels.length - 1).toDouble()) * segW;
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
                      left: left + segW * 0.2,
                      child: Container(
                        height: 3,
                        width: segW * 0.6,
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
