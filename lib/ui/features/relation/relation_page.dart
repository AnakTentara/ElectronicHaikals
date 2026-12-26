import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_haikals/data/models/relation_models.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/markdown_text.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/relation/neuron_network_view.dart';
import 'package:e_haikals/ui/features/relation/relation_chat_page.dart';
import 'package:e_haikals/ui/features/relation/relation_view_model.dart';

class RelationPage extends StatefulWidget {
  const RelationPage({
    super.key,
    required this.viewModel,
    required this.deviceService,
  });

  final RelationViewModel viewModel;
  final AndroidDeviceService deviceService;

  @override
  State<RelationPage> createState() => _RelationPageState();
}

class _RelationPageState extends State<RelationPage> {
  static const List<String> _bgSwatches = [
    '', // default surface
    '#0D1222', '#161C30', '#1E293B', '#0F172A',
    '#172554', '#1E1B4B', '#312E81', '#064E3B',
    '#14532D', '#451A03', '#7F1D1D', '#831843',
    '#FFFFFF', '#F1F5F9', '#DBEAFE', '#DCFCE7',
    '#FEF3C7', '#FEE2E2', '#FCE7F3', '#EDE9FE',
  ];

  static const List<String> _strokeSwatches = [
    '', // default polarity/category color
    '#2563EB', '#3B82F6', '#06B6D4', '#16A34A',
    '#10B981', '#D97706', '#F59E0B', '#DC2626',
    '#EF4444', '#E11D48', '#EC4899', '#8B5CF6',
    '#6366F1', '#94A3B8', '#FFFFFF', '#0F172A',
  ];

  static const String _kHaikaruDarkPref = 'haikaru_dark_mode_v1';

  int _synapseCount = 0;
  bool _haikaruDark = true; // Independent default Dark Mode for Haikaru

  ThemeData get _localTheme =>
      AppTypography.buildTheme(_haikaruDark ? Brightness.dark : Brightness.light);

  @override
  void initState() {
    super.initState();
    _loadHaikaruTheme();
    widget.viewModel.init();
  }

  Future<void> _loadHaikaruTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_kHaikaruDarkPref);
      if (saved != null && mounted) {
        setState(() => _haikaruDark = saved);
      }
    } catch (_) {}
  }

  Future<void> _toggleHaikaruTheme() async {
    final next = !_haikaruDark;
    setState(() => _haikaruDark = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kHaikaruDarkPref, next);
    } catch (_) {}
  }

  void _showHaikaruSheet(WidgetBuilder builder) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Theme(
        data: _localTheme,
        child: Builder(builder: builder),
      ),
    );
  }

  void _openReorgHistorySheet() {
    final messenger = ScaffoldMessenger.of(context);
    var loading = true;
    String? errText;
    String? busyId;
    List<Map<String, dynamic>> items = const [];

    _showHaikaruSheet(
      (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          if (loading && items.isEmpty && errText == null) {
            Future.microtask(() async {
              try {
                final list = await widget.viewModel.fetchReorgHistory();
                if (!ctx.mounted) return;
                setSheetState(() {
                  items = list;
                  loading = false;
                });
              } catch (e) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  errText = e.toString().replaceFirst('Exception: ', '');
                  loading = false;
                });
              }
            });
          }

          return ClaySheetFrame(
            title: 'Riwayat Reorganisasi Tree',
            child: loading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(Fib.f21),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : errText != null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: Fib.f13),
                        child: Text(errText!, style: AppTypography.body(ctx, size: 12, color: AppColors.rose)),
                      )
                    : items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: Fib.f21),
                            child: Text(
                              'Belum ada riwayat reorganisasi tree oleh AI.',
                              style: AppTypography.body(ctx, size: 12.5, color: AppColors.mutedOf(ctx)),
                            ),
                          )
                        : ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 380),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: Fib.f8),
                              itemBuilder: (_, i) {
                                final h = items[i];
                                final id = (h['reorgId'] ?? '').toString();
                                final reverted = h['reverted'] == true;
                                final changes = (h['changes'] as List<dynamic>? ?? const [])
                                    .map((e) => e.toString())
                                    .toList();
                                final isBusy = busyId == id;
                                final accent = reverted ? AppColors.mutedOf(ctx) : AppColors.emerald;
                                return ClayCard(
                                  padding: const EdgeInsets.all(Fib.f13),
                                  borderRadius: 14,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        reverted ? 'DIURUNGKAN' : 'AKTIF',
                                        style: AppTypography.mono(ctx, size: 9.5, color: accent),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (h['summary'] ?? 'Perapian tree').toString(),
                                        style: AppTypography.body(ctx, size: 12.5, weight: FontWeight.w700),
                                      ),
                                      for (final c in changes)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Text(
                                            '• $c',
                                            style: AppTypography.body(ctx, size: 11.5, color: AppColors.mutedOf(ctx)),
                                          ),
                                        ),
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: NeumorphicButton(
                                          minHeight: 34,
                                          borderRadius: 10,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          onTap: (reverted || isBusy)
                                              ? null
                                              : () async {
                                                  setSheetState(() => busyId = id);
                                                  final err = await widget.viewModel.revertReorg(id);
                                                  if (!ctx.mounted) return;
                                                  setSheetState(() {
                                                    busyId = null;
                                                    if (err == null) {
                                                      items = [
                                                        for (final entry in items)
                                                          if ((entry['reorgId'] ?? '').toString() == id)
                                                            {...entry, 'reverted': true}
                                                          else
                                                            entry,
                                                      ];
                                                    }
                                                  });
                                                  messenger.showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        err ?? 'Reorganisasi berhasil diurungkan!',
                                                      ),
                                                    ),
                                                  );
                                                },
                                          child: Text(
                                            reverted ? 'Sudah diurungkan' : (isBusy ? 'Memulihkan...' : 'Urungkan'),
                                            style: AppTypography.body(
                                              ctx,
                                              size: 11.5,
                                              weight: FontWeight.w700,
                                              color: reverted ? AppColors.mutedOf(ctx) : AppColors.rose,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          );
        },
      ),
    );
  }

  void _openAddRuleSheet() {
    final ctrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    var submitting = false;
    _showHaikaruSheet(
      (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ClaySheetFrame(
          title: 'Tambah Aturan Baru',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tulis bebas dalam bahasa sehari-hari. AI akan mengelompokkan otomatis & menghubungkan neuron yang saling berkaitan.',
                style: AppTypography.body(ctx, size: 12, color: AppColors.mutedOf(ctx)),
              ),
              const SizedBox(height: Fib.f13),
              ClayTextField(
                controller: ctrl,
                maxLines: 3,
                hintText: 'Contoh: Jangan pernah menawarkan, dia gasuka, langsung kasih agar dianggap hadiah.',
              ),
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: 50,
                borderRadius: 16,
                onTap: submitting
                    ? null
                    : () async {
                        final txt = ctrl.text.trim();
                        if (txt.isEmpty) return;
                        setSheetState(() => submitting = true);
                        try {
                          final res = await widget.viewModel.ingestRule(txt);
                          if (ctx.mounted) Navigator.pop(ctx);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Masuk ke kategori "${res.category}"${res.usedAi ? ' (AI)' : ' (lokal)'}',
                              ),
                            ),
                          );
                        } catch (e) {
                          setSheetState(() => submitting = false);
                          messenger.showSnackBar(
                            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                          );
                        }
                      },
                child: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Analisis & Simpan ke Tree',
                        style: AppTypography.heading(ctx, size: 13.5, color: Colors.white),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSearchSheet() {
    final ctrl = TextEditingController();
    var useAi = false;
    var loading = false;
    List<Map<String, dynamic>> hits = const [];
    String? synthesis;

    _showHaikaruSheet(
      (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ClaySheetFrame(
          title: 'Search AI (Rust Hybrid)',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ClayTextField(
                      controller: ctrl,
                      hintText: 'Cari aturan, trigger, chat lama...',
                    ),
                  ),
                  const SizedBox(width: Fib.f8),
                  NeumorphicButton(
                    isPrimary: true,
                    minHeight: 48,
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onTap: loading
                        ? null
                        : () async {
                            setSheetState(() => loading = true);
                            final r = await widget.viewModel.searchAi(ctrl.text.trim(), useAi: useAi);
                            setSheetState(() {
                              hits = r.hits;
                              synthesis = r.synthesis;
                              loading = false;
                            });
                          },
                    child: const Icon(Icons.search_rounded, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f8),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('Ringkas dengan Gemini Helium (1 RPD)', style: AppTypography.body(ctx, size: 12)),
                value: useAi,
                onChanged: (v) => setSheetState(() => useAi = v),
              ),
              if (loading) const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
              if (synthesis != null && synthesis!.isNotEmpty) ...[
                ClayCard(
                  padding: const EdgeInsets.all(12),
                  borderRadius: 14,
                  child: AppMarkdownText(synthesis!, style: AppTypography.body(ctx, size: 12)),
                ),
                const SizedBox(height: Fib.f8),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: hits.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final h = hits[i];
                    return ClayCard(
                      padding: const EdgeInsets.all(10),
                      borderRadius: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h['title']?.toString() ?? '',
                            style: AppTypography.heading(ctx, size: 12.5),
                          ),
                          Text(
                            '${h['doc_type']} • skor ${h['score']}',
                            style: AppTypography.mono(ctx, size: 9.5, color: AppColors.mutedOf(ctx)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openProfileSheet() {
    final p = widget.viewModel.tree.profile;
    final myName = TextEditingController(text: p.haikalName);
    final myStyle = TextEditingController(text: p.haikalStyle);
    final partnerName = TextEditingController(text: p.partnerName);
    final partnerNotes = TextEditingController(text: p.partnerNotes);
    final loveLang = TextEditingController(text: p.loveLanguages);
    final redLines = TextEditingController(text: p.redLines);
    final comfort = TextEditingController(text: p.comfortActions);

    _showHaikaruSheet(
      (ctx) => ClaySheetFrame(
        title: 'Profil Hubungan',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClayTextField(controller: myName, labelText: 'Nama Kamu'),
            const SizedBox(height: 8),
            ClayTextField(controller: myStyle, labelText: 'Gaya Komunikasi Kamu', maxLines: 2),
            const SizedBox(height: 8),
            ClayTextField(controller: partnerName, labelText: 'Panggilan Pacar'),
            const SizedBox(height: 8),
            ClayTextField(controller: loveLang, labelText: 'Love Language Dia'),
            const SizedBox(height: 8),
            ClayTextField(controller: redLines, labelText: 'Pantangan / Red Lines', maxLines: 2),
            const SizedBox(height: 8),
            ClayTextField(controller: comfort, labelText: 'Cara Menenangkan Dia', maxLines: 2),
            const SizedBox(height: 8),
            ClayTextField(controller: partnerNotes, labelText: 'Catatan Karakter Tambahan', maxLines: 2),
            const SizedBox(height: Fib.f13),
            NeumorphicButton(
              isPrimary: true,
              minHeight: 48,
              borderRadius: 14,
              onTap: () async {
                await widget.viewModel.saveProfile(
                  RelationProfile(
                    haikalName: myName.text.trim(),
                    haikalStyle: myStyle.text.trim(),
                    partnerName: partnerName.text.trim(),
                    partnerNotes: partnerNotes.text.trim(),
                    loveLanguages: loveLang.text.trim(),
                    redLines: redLines.text.trim(),
                    comfortActions: comfort.text.trim(),
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text('Simpan Profil', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importWaScreenshots() async {
    final images = await widget.deviceService.pickImages(maxCount: 8);
    if (images.isEmpty || !mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Theme(
        data: _localTheme,
        child: Builder(
          builder: (dCtx) => Center(
            child: Card(
              color: AppColors.surfaceOf(dCtx),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                      'Membaca screenshot WA & mengekstrak aturan...',
                      style: AppTypography.body(dCtx, size: 13, weight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    try {
      final result = await widget.viewModel.uploadWaScreenshots(images);
      if (!mounted) return;
      Navigator.of(context).pop();
      _openWaReviewSheet(result);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _openWaReviewSheet(Map<String, dynamic> result) {
    final messenger = ScaffoldMessenger.of(context);
    final importId = result['importId']?.toString() ?? '';
    final dupes = (result['duplicatesRemoved'] as num?)?.toInt() ?? 0;
    final candidates = (result['candidateRules'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final selected = List<bool>.filled(candidates.length, true);

    _showHaikaruSheet(
      (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ClaySheetFrame(
          title: 'Review Aturan WA (${candidates.length})',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Duplikat dihapus Rust: $dupes pesan. Pilih aturan yang ingin masuk ke pohon Ruang Kita.',
                style: AppTypography.body(ctx, size: 12, color: AppColors.mutedOf(ctx)),
              ),
              const SizedBox(height: Fib.f8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: candidates.isEmpty
                    ? Text('Tidak ada aturan baru yang terdeteksi.', style: AppTypography.body(ctx, size: 12))
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: candidates.length,
                        itemBuilder: (_, i) {
                          final r = candidates[i];
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: selected[i],
                            onChanged: (v) => setSheetState(() => selected[i] = v ?? false),
                            title: Text(r['title']?.toString() ?? '', style: AppTypography.heading(ctx, size: 12.5)),
                            subtitle: Text(
                              '${r['category']} • ${r['polarity']}${r['evidenceQuote'] != null ? '\n"${r['evidenceQuote']}"' : ''}',
                              style: AppTypography.body(ctx, size: 11, color: AppColors.mutedOf(ctx)),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: 48,
                borderRadius: 14,
                onTap: () async {
                  final picked = <Map<String, dynamic>>[];
                  for (var i = 0; i < candidates.length; i++) {
                    if (selected[i]) picked.add(candidates[i]);
                  }
                  final n = await widget.viewModel.commitWaImport(importId, picked);
                  if (ctx.mounted) Navigator.pop(ctx);
                  messenger.showSnackBar(
                    SnackBar(content: Text('$n aturan berhasil disimpan ke Tree!')),
                  );
                },
                child: Text('Simpan Aturan Terpilih', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBlurredPopup({required Widget Function(BuildContext ctx) builder}) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) => Theme(
        data: _localTheme,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(ctx).pop(),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const ColoredBox(color: Colors.transparent),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    20,
                    18,
                    20 + MediaQuery.viewInsetsOf(ctx).bottom,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Builder(builder: builder),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildCardColorPicker({
    required BuildContext ctx,
    required String selectedBg,
    required String selectedStroke,
    required ValueChanged<String> onPickBg,
    required ValueChanged<String> onPickStroke,
  }) {
    Widget swatchRow(String selected, List<String> hexes, ValueChanged<String> onPick) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final hex in hexes)
            GestureDetector(
              onTap: () => onPick(hex),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: hex.isEmpty ? AppColors.insetSurfaceOf(ctx) : _parseHex(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected == hex
                        ? AppColors.primaryLight
                        : AppColors.mutedOf(ctx).withValues(alpha: 0.35),
                    width: selected == hex ? 2.8 : 1.0,
                  ),
                ),
                child: hex.isEmpty
                    ? Icon(Icons.block_rounded, size: 14, color: AppColors.mutedOf(ctx))
                    : (selected == hex
                        ? Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: _parseHex(hex).computeLuminance() > 0.6
                                ? Colors.black
                                : Colors.white,
                          )
                        : null),
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Warna Background Card', style: AppTypography.mono(ctx, size: 10, color: AppColors.mutedOf(ctx))),
        const SizedBox(height: 6),
        swatchRow(selectedBg, _bgSwatches, onPickBg),
        const SizedBox(height: 12),
        Text('Warna Stroke (Garis Tepi)', style: AppTypography.mono(ctx, size: 10, color: AppColors.mutedOf(ctx))),
        const SizedBox(height: 6),
        swatchRow(selectedStroke, _strokeSwatches, onPickStroke),
      ],
    );
  }

  void _showCategoryPopup(RelationCategory cat, List<RelationRule> catRules) {
    final messenger = ScaffoldMessenger.of(context);
    var mode = 'view'; // view | edit_text | edit_color
    final nameCtrl = TextEditingController(text: cat.name);
    var bgHex = cat.bgColorHex;
    var strokeHex = cat.strokeColorHex;
    var saving = false;

    _showBlurredPopup(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setPopupState) {
          final bgColor = bgHex.isNotEmpty ? _parseHex(bgHex) : AppColors.surfaceOf(ctx);
          final strokeColor = strokeHex.isNotEmpty ? _parseHex(strokeHex) : _parseHex(cat.colorHex);
          final darkBg = bgColor.computeLuminance() < 0.45;
          final fgColor = darkBg ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
          final subColor = darkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: strokeColor, width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KATEGORI • ${catRules.length} aturan',
                                style: AppTypography.mono(ctx, size: 9.5, color: strokeColor),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                nameCtrl.text,
                                style: AppTypography.heading(ctx, size: 18, color: fgColor),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Menu Kategori',
                          icon: Icon(Icons.menu_rounded, color: fgColor),
                          onSelected: (val) => setPopupState(() => mode = val),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'view', child: Text('Lihat Isi Kategori')),
                            PopupMenuItem(value: 'edit_text', child: Text('Edit Nama Kategori')),
                            PopupMenuItem(value: 'edit_color', child: Text('Edit Warna Card (BG & Stroke)')),
                          ],
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close_rounded, color: subColor),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (mode == 'edit_text') ...[
                      ClayTextField(controller: nameCtrl, labelText: 'Nama Kategori', maxLines: 2),
                      const SizedBox(height: 12),
                      NeumorphicButton(
                        isPrimary: true,
                        minHeight: 46,
                        borderRadius: 14,
                        onTap: saving
                            ? null
                            : () async {
                                setPopupState(() => saving = true);
                                try {
                                  await widget.viewModel.updateCategory(cat.id, name: nameCtrl.text.trim());
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  messenger.showSnackBar(const SnackBar(content: Text('Kategori diperbarui!')));
                                } catch (e) {
                                  setPopupState(() => saving = false);
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        child: Text('Simpan Nama', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
                      ),
                    ] else if (mode == 'edit_color') ...[
                      _buildCardColorPicker(
                        ctx: ctx,
                        selectedBg: bgHex,
                        selectedStroke: strokeHex,
                        onPickBg: (h) => setPopupState(() => bgHex = h),
                        onPickStroke: (h) => setPopupState(() => strokeHex = h),
                      ),
                      const SizedBox(height: 14),
                      NeumorphicButton(
                        isPrimary: true,
                        minHeight: 46,
                        borderRadius: 14,
                        onTap: saving
                            ? null
                            : () async {
                                setPopupState(() => saving = true);
                                try {
                                  await widget.viewModel.updateCategory(
                                    cat.id,
                                    bgColorHex: bgHex,
                                    strokeColorHex: strokeHex,
                                  );
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  messenger.showSnackBar(const SnackBar(content: Text('Warna kategori disimpan!')));
                                } catch (e) {
                                  setPopupState(() => saving = false);
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        child: Text('Simpan Warna', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
                      ),
                    ] else ...[
                      if (catRules.isEmpty)
                        Text('Belum ada aturan di kategori ini.', style: AppTypography.body(ctx, size: 12.5, color: subColor))
                      else
                        for (final r in catRules) ...[
                          Builder(
                            builder: (_) {
                              final ruleHasBg = r.bgColorHex.isNotEmpty;
                              final ruleBg = ruleHasBg
                                  ? _parseHex(r.bgColorHex)
                                  : (darkBg
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : Colors.black.withValues(alpha: 0.04));
                              final ruleDarkBg = ruleHasBg
                                  ? ruleBg.computeLuminance() < 0.45
                                  : darkBg;
                              final ruleFg = ruleHasBg
                                  ? (ruleDarkBg ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A))
                                  : fgColor;
                              final ruleSub = ruleHasBg
                                  ? (ruleDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569))
                                  : subColor;
                              return GestureDetector(
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  _showRuleDetail(r);
                                },
                                child: Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: ruleBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: r.strokeColorHex.isNotEmpty
                                          ? _parseHex(r.strokeColorHex)
                                          : (r.polarity == 'AVOID'
                                              ? AppColors.rose
                                              : r.polarity == 'MUST'
                                                  ? AppColors.emerald
                                                  : AppColors.amber),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.title,
                                        style: AppTypography.heading(ctx, size: 13, color: ruleFg),
                                      ),
                                      if (r.triggerCondition.isNotEmpty && r.triggerCondition != r.title) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          r.triggerCondition,
                                          style: AppTypography.body(ctx, size: 11.5, color: ruleSub),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRuleDetail(RelationRule rule, {List<NeuronSynapse> linkedSynapses = const []}) {
    final messenger = ScaffoldMessenger.of(context);
    var mode = 'view'; // view | edit_text | edit_color
    final titleCtrl = TextEditingController(text: rule.title);
    final triggerCtrl = TextEditingController(text: rule.triggerCondition);
    final requiredCtrl = TextEditingController(text: rule.requiredAction);
    final forbiddenCtrl = TextEditingController(text: rule.forbiddenAction);
    final exampleCtrl = TextEditingController(text: rule.examplePhrase);
    final catName = widget.viewModel.tree.categories
            .cast<RelationCategory?>()
            .firstWhere((c) => c?.id == rule.categoryId, orElse: () => null)
            ?.name ??
        '';
    final catCtrl = TextEditingController(text: catName);
    var polarity = rule.polarity;
    var severity = rule.severity;
    var bgHex = rule.bgColorHex;
    var strokeHex = rule.strokeColorHex;
    var saving = false;

    _showBlurredPopup(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setPopupState) {
          final defaultStroke = rule.polarity == 'AVOID'
              ? AppColors.rose
              : rule.polarity == 'MUST'
                  ? AppColors.emerald
                  : AppColors.amber;
          final bgColor = bgHex.isNotEmpty ? _parseHex(bgHex) : AppColors.surfaceOf(ctx);
          final strokeColor = strokeHex.isNotEmpty ? _parseHex(strokeHex) : defaultStroke;
          final darkBg = bgColor.computeLuminance() < 0.45;
          final fgColor = darkBg ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
          final subColor = darkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 430,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.80,
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: strokeColor, width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.38),
                    blurRadius: 34,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$polarity • ${rule.moodType} • $severity/5',
                                style: AppTypography.mono(ctx, size: 9.5, color: strokeColor),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                titleCtrl.text,
                                style: AppTypography.heading(ctx, size: 17, color: fgColor),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Menu Aturan',
                          icon: Icon(Icons.menu_rounded, color: fgColor),
                          onSelected: (val) async {
                            if (val == 'delete') {
                              await widget.viewModel.deleteRule(rule.id);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              messenger.showSnackBar(const SnackBar(content: Text('Aturan dihapus.')));
                            } else {
                              setPopupState(() => mode = val);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'view', child: Text('Lihat Detail Penuh')),
                            PopupMenuItem(value: 'edit_text', child: Text('Edit Teks')),
                            PopupMenuItem(value: 'edit_color', child: Text('Edit Warna Card (BG & Stroke)')),
                            PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus Aturan', style: TextStyle(color: AppColors.rose)),
                            ),
                          ],
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close_rounded, color: subColor),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    if (mode == 'edit_text') ...[
                      ClayTextField(controller: titleCtrl, labelText: 'Judul Aturan (Tanpa batas karakter)', maxLines: 4),
                      const SizedBox(height: 8),
                      ClayTextField(controller: catCtrl, labelText: 'Kategori'),
                      const SizedBox(height: 8),
                      ClayTextField(controller: triggerCtrl, labelText: 'Trigger / Kapan Berlaku', maxLines: 3),
                      const SizedBox(height: 8),
                      ClayTextField(controller: requiredCtrl, labelText: 'Yang Wajib Dilakukan', maxLines: 4),
                      const SizedBox(height: 8),
                      ClayTextField(controller: forbiddenCtrl, labelText: 'Yang Dilarang / Hindari', maxLines: 4),
                      const SizedBox(height: 8),
                      ClayTextField(controller: exampleCtrl, labelText: 'Contoh Kalimat / Sikap', maxLines: 3),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final p in const ['MUST', 'AVOID', 'CONTEXT'])
                            ChoiceChip(
                              label: Text(p),
                              selected: polarity == p,
                              onSelected: (_) => setPopupState(() => polarity = p),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      NeumorphicButton(
                        isPrimary: true,
                        minHeight: 46,
                        borderRadius: 14,
                        onTap: saving
                            ? null
                            : () async {
                                setPopupState(() => saving = true);
                                try {
                                  await widget.viewModel.updateRule(
                                    rule.id,
                                    title: titleCtrl.text.trim(),
                                    categoryName: catCtrl.text.trim(),
                                    triggerCondition: triggerCtrl.text.trim(),
                                    requiredAction: requiredCtrl.text.trim(),
                                    forbiddenAction: forbiddenCtrl.text.trim(),
                                    examplePhrase: exampleCtrl.text.trim(),
                                    polarity: polarity,
                                    severity: severity,
                                  );
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  messenger.showSnackBar(const SnackBar(content: Text('Perubahan aturan disimpan!')));
                                } catch (e) {
                                  setPopupState(() => saving = false);
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        child: Text('Simpan Perubahan', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
                      ),
                    ] else if (mode == 'edit_color') ...[
                      _buildCardColorPicker(
                        ctx: ctx,
                        selectedBg: bgHex,
                        selectedStroke: strokeHex,
                        onPickBg: (h) => setPopupState(() => bgHex = h),
                        onPickStroke: (h) => setPopupState(() => strokeHex = h),
                      ),
                      const SizedBox(height: 14),
                      NeumorphicButton(
                        isPrimary: true,
                        minHeight: 46,
                        borderRadius: 14,
                        onTap: saving
                            ? null
                            : () async {
                                setPopupState(() => saving = true);
                                try {
                                  await widget.viewModel.updateRule(
                                    rule.id,
                                    bgColorHex: bgHex,
                                    strokeColorHex: strokeHex,
                                  );
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  messenger.showSnackBar(const SnackBar(content: Text('Warna card aturan disimpan!')));
                                } catch (e) {
                                  setPopupState(() => saving = false);
                                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                                }
                              },
                        child: Text('Simpan Warna Card', style: AppTypography.heading(ctx, size: 13.5, color: Colors.white)),
                      ),
                    ] else ...[
                      if (catCtrl.text.isNotEmpty) ...[
                        Text('KATEGORI: ${catCtrl.text}', style: AppTypography.mono(ctx, size: 10, color: subColor)),
                        const SizedBox(height: 8),
                      ],
                      if (rule.triggerCondition.isNotEmpty) ...[
                        Text('TRIGGER / KONDISI', style: AppTypography.mono(ctx, size: 9.5, color: subColor)),
                        const SizedBox(height: 2),
                        Text(rule.triggerCondition, style: AppTypography.body(ctx, size: 13, color: fgColor)),
                        const SizedBox(height: 10),
                      ],
                      if (rule.requiredAction.isNotEmpty) ...[
                        Text('WAJIB DILAKUKAN', style: AppTypography.mono(ctx, size: 9.5, color: AppColors.emerald)),
                        const SizedBox(height: 2),
                        Text(rule.requiredAction, style: AppTypography.body(ctx, size: 13, color: fgColor)),
                        const SizedBox(height: 10),
                      ],
                      if (rule.forbiddenAction.isNotEmpty) ...[
                        Text('HINDARI / DILARANG', style: AppTypography.mono(ctx, size: 9.5, color: AppColors.rose)),
                        const SizedBox(height: 2),
                        Text(rule.forbiddenAction, style: AppTypography.body(ctx, size: 13, color: fgColor)),
                        const SizedBox(height: 10),
                      ],
                      if (rule.examplePhrase.isNotEmpty) ...[
                        Text('CONTOH KALIMAT / SIKAP', style: AppTypography.mono(ctx, size: 9.5, color: strokeColor)),
                        const SizedBox(height: 2),
                        Text('"${rule.examplePhrase}"', style: AppTypography.body(ctx, size: 13, color: fgColor)),
                        const SizedBox(height: 10),
                      ],
                      if (rule.evidence.isNotEmpty) ...[
                        Text('BUKTI CHAT WA', style: AppTypography.mono(ctx, size: 9.5, color: subColor)),
                        const SizedBox(height: 4),
                        for (final e in rule.evidence)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• (${e.eventDate} ${e.eventTime}) "${e.quoteText}"',
                              style: AppTypography.body(ctx, size: 12, color: subColor),
                            ),
                          ),
                      ],
                      if (linkedSynapses.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text('TERHUBUNG LINTAS KATEGORI', style: AppTypography.mono(ctx, size: 9.5, color: strokeColor)),
                        const SizedBox(height: 4),
                        for (final syn in linkedSynapses) ...[
                          Builder(builder: (context) {
                            final otherId = syn.fromRuleId == rule.id ? syn.toRuleId : syn.fromRuleId;
                            final otherRule = widget.viewModel.tree.rules
                                .cast<RelationRule?>()
                                .firstWhere((r) => r?.id == otherId, orElse: () => null);
                            if (otherRule == null) return const SizedBox.shrink();
                            return GestureDetector(
                              onTap: () {
                                Navigator.of(ctx).pop();
                                _showRuleDetail(otherRule);
                              },
                              child: Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: strokeColor.withValues(alpha: 0.12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      otherRule.title,
                                      style: AppTypography.body(ctx, size: 12, weight: FontWeight.w700, color: fgColor),
                                    ),
                                    if (syn.sharedTerms.isNotEmpty)
                                      Text(
                                        'Benang merah: ${syn.sharedTerms.join(', ')}',
                                        style: AppTypography.body(ctx, size: 10.5, color: subColor),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final muted = _haikaruDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return Theme(
      data: _localTheme,
      child: Builder(
        builder: (themedCtx) => Scaffold(
          backgroundColor: _haikaruDark ? const Color(0xFF050814) : AppColors.lightBg,
          body: AuroraMeshBackground(
            animate: false,
            child: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, Fib.f8),
                    child: Row(
                      children: [
                        NeumorphicButton(
                          minHeight: 42,
                          borderRadius: 14,
                          padding: const EdgeInsets.all(8),
                          onTap: () => Navigator.of(themedCtx).pop(),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 20,
                            color: AppColors.textOf(themedCtx),
                          ),
                        ),
                        const SizedBox(width: Fib.f8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Haikaru',
                                style: AppTypography.heading(themedCtx, size: 19, weight: FontWeight.w800),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              ListenableBuilder(
                                listenable: vm,
                                builder: (listCtx, _) => Text(
                                  '${vm.tree.rules.length} neuron${_synapseCount > 0 ? ' · $_synapseCount sinapsis' : ''}',
                                  style: AppTypography.body(listCtx, size: 11, color: muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: const EdgeInsets.all(5),
                          tooltip: _haikaruDark ? 'Mode Terang Haikaru' : 'Mode Gelap Haikaru',
                          onPressed: _toggleHaikaruTheme,
                          icon: Icon(
                            _haikaruDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                            size: 18,
                            color: _haikaruDark ? const Color(0xFFFBBF24) : AppColors.primary,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: const EdgeInsets.all(5),
                          tooltip: 'Riwayat Reorganisasi',
                          onPressed: _openReorgHistorySheet,
                          icon: Icon(Icons.history_rounded, size: 19, color: AppColors.textOf(themedCtx)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: const EdgeInsets.all(5),
                          tooltip: 'Cari Aturan',
                          onPressed: _openSearchSheet,
                          icon: Icon(Icons.search_rounded, size: 19, color: AppColors.textOf(themedCtx)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: const EdgeInsets.all(5),
                          tooltip: 'Profil Hubungan',
                          onPressed: _openProfileSheet,
                          icon: Icon(Icons.favorite_outline_rounded, size: 19, color: AppColors.textOf(themedCtx)),
                        ),
                      ],
                    ),
                  ),

                  // 3D Floating Brain Neuron Network Canvas
                  Expanded(
                    child: ListenableBuilder(
                      listenable: vm,
                      builder: (listCtx, _) {
                        final snap = vm.tree;
                        if (vm.loading && snap.rules.isEmpty) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        return Stack(
                          children: [
                            if (snap.rules.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(Fib.f21),
                                  child: ClayCard(
                                    padding: const EdgeInsets.all(Fib.f21),
                                    borderRadius: 21,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.hub_rounded, size: 42, color: AppColors.accentOf(listCtx)),
                                        const SizedBox(height: Fib.f13),
                                        Text(
                                          'Jaringan Neuron Masih Kosong',
                                          style: AppTypography.heading(listCtx, size: 16),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: Fib.f8),
                                        Text(
                                          'Tekan "+ Aturan" atau "Import WA" di bawah. Setiap aturan akan mengambang & terhubung lintas kategori secara otomatis.',
                                          style: AppTypography.body(listCtx, size: 12.5, color: muted),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              NeuronNetworkView(
                                snapshot: snap,
                                isDark: _haikaruDark,
                                onTapRoot: _openProfileSheet,
                                onTapCategory: _showCategoryPopup,
                                onTapRule: (rule, linked) => _showRuleDetail(rule, linkedSynapses: linked),
                                onSynapseCountChanged: (count) {
                                  if (mounted && count != _synapseCount) {
                                    setState(() => _synapseCount = count);
                                  }
                                },
                              ),
                            if (vm.error != null)
                              Positioned(
                                top: 8,
                                left: 16,
                                right: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.amber.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    vm.error!,
                                    style: AppTypography.mono(
                                      listCtx,
                                      size: 9.5,
                                      color: _haikaruDark ? const Color(0xFFFBBF24) : AppColors.amber,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Bottom Action Dock (+ Aturan | Tanyakan | Import WA)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, Fib.f13),
                    child: Row(
                      children: [
                        NeumorphicButton(
                          minHeight: ThumbRule.comfortable,
                          borderRadius: 16,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onTap: _openAddRuleSheet,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_rounded, size: 18, color: AppColors.textOf(themedCtx)),
                              const SizedBox(width: 4),
                              Text(
                                'Aturan',
                                style: AppTypography.body(
                                  themedCtx,
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: AppColors.textOf(themedCtx),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Fib.f8),
                        Expanded(
                          child: NeumorphicButton(
                            isPrimary: true,
                            minHeight: ThumbRule.comfortable,
                            borderRadius: 16,
                            onTap: () => Navigator.of(themedCtx).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Theme(
                                  data: _localTheme,
                                  child: RelationChatPage(
                                    viewModel: vm,
                                    deviceService: widget.deviceService,
                                  ),
                                ),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                                  const SizedBox(width: Fib.f8),
                                  Text(
                                    'Tanyakan',
                                    style: AppTypography.heading(themedCtx, size: 14, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Fib.f8),
                        NeumorphicButton(
                          minHeight: ThumbRule.comfortable,
                          borderRadius: 16,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onTap: _importWaScreenshots,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_library_outlined, size: 18, color: AppColors.textOf(themedCtx)),
                              const SizedBox(width: 4),
                              Text(
                                'WA',
                                style: AppTypography.body(
                                  themedCtx,
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: AppColors.textOf(themedCtx),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _parseHex(String hex) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return AppColors.primary;
}
