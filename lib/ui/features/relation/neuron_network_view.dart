import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_haikals/data/models/relation_models.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// Represents a cross-category neural synapse connecting two related rules
/// belonging to different categories.
class NeuronSynapse {
  const NeuronSynapse({
    required this.fromRuleId,
    required this.toRuleId,
    required this.strength,
    required this.sharedTerms,
    required this.fromColorHex,
    required this.toColorHex,
  });

  final String fromRuleId;
  final String toRuleId;
  final double strength; // 0.35 .. 1.0
  final List<String> sharedTerms;
  final String fromColorHex;
  final String toColorHex;
}

class NeuronNodePlacement {
  NeuronNodePlacement({
    required this.id,
    required this.kind, // 'root' | 'category' | 'rule'
    required this.label,
    required this.colorHex,
    required this.x,
    required this.y,
    required this.zBase,
    required this.width,
    required this.height,
    required this.phase,
    required this.driftAmp,
    this.parentId,
    this.bgColorHex = '',
    this.strokeColorHex = '',
  });

  final String id;
  final String? parentId;
  final String kind;
  final String label;
  final String colorHex;
  final String bgColorHex;
  final String strokeColorHex;
  double x;
  double y;
  final double zBase;
  final double width;
  final double height;
  final double phase;
  final double driftAmp;
}

class NeuronEdgeLink {
  const NeuronEdgeLink({
    required this.fromId,
    required this.toId,
    required this.colorHex,
    required this.isPrimaryAxon,
    required this.phase,
  });

  final String fromId;
  final String toId;
  final String colorHex;
  final bool isPrimaryAxon;
  final double phase;
}

class NeuronGraphLayout {
  const NeuronGraphLayout({
    required this.canvasSize,
    required this.center,
    required this.nodes,
    required this.axons,
    required this.synapses,
  });

  final double canvasSize;
  final Offset center;
  final List<NeuronNodePlacement> nodes;
  final List<NeuronEdgeLink> axons;
  final List<NeuronSynapse> synapses;
}

/// Pure deterministic radial-3D neuron layout & cross-category synapse engine.
class NeuronGraphBuilder {
  static const Set<String> _stopwords = {
    'yang', 'dengan', 'untuk', 'tidak', 'jangan', 'pernah', 'karena', 'kalau',
    'kalo', 'bisa', 'akan', 'harus', 'saat', 'ketika', 'pada', 'dari', 'atau',
    'juga', 'tapi', 'agar', 'biar', 'sama', 'lagi', 'sudah', 'belum',
    'lebih', 'kurang', 'sangat', 'banget', 'selalu', 'tanpa', 'tentang', 'dalam',
    'seperti', 'adalah', 'menjadi', 'oleh', 'maka', 'buat', 'kita', 'kamu',
    'dia', 'aku', 'saya', 'nya', 'ini', 'itu', 'dan', 'ada', 'aja', 'pun',
    'semua', 'lain', 'jadi', 'hanya', 'jika', 'bila', 'tetap', 'walaupun',
  };

  static const Map<String, String> _synonymRoots = {
    'marahin': 'marah',
    'dimarahi': 'marah',
    'marahnya': 'marah',
    'kesal': 'marah',
    'emosi': 'marah',
    'ngambek': 'marah',
    'ngambeknya': 'marah',
    'beliin': 'hadiah',
    'beli': 'hadiah',
    'kado': 'hadiah',
    'surprise': 'hadiah',
    'kejutan': 'hadiah',
    'nawarin': 'tawar',
    'menawarkan': 'tawar',
    'ditawari': 'tawar',
    'publik': 'umum',
    'jalan': 'keluar',
    'dengerin': 'dengar',
    'dengarkan': 'dengar',
    'mendengarkan': 'dengar',
    'cerita': 'dengar',
    'tenangkan': 'tenang',
    'menenangkan': 'tenang',
    'peluk': 'sentuh',
    'menyentuh': 'sentuh',
  };

  static double _hashUnit(String seed) {
    var h = 2166136261;
    for (var i = 0; i < seed.length; i++) {
      h ^= seed.codeUnitAt(i);
      h = (h * 16777619) & 0x7fffffff;
    }
    return h / 0x7fffffff;
  }

  static Set<String> _extractTokens(RelationRule rule) {
    final text =
        '${rule.title} ${rule.triggerCondition} ${rule.requiredAction} ${rule.forbiddenAction} ${rule.examplePhrase}'
            .toLowerCase();
    final matches = RegExp(r'[a-z]{4,}').allMatches(text);
    final tokens = <String>{};
    for (final m in matches) {
      final raw = m.group(0)!;
      if (_stopwords.contains(raw)) continue;
      tokens.add(_synonymRoots[raw] ?? raw);
    }
    return tokens;
  }

  /// Detects semantic links between rules belonging to DIFFERENT categories.
  static List<NeuronSynapse> computeCrossCategorySynapses(
    List<RelationCategory> categories,
    List<RelationRule> rules,
  ) {
    final catColor = {for (final c in categories) c.id: c.colorHex};
    final tokenMap = {for (final r in rules) r.id: _extractTokens(r)};
    final synapses = <NeuronSynapse>[];

    for (var i = 0; i < rules.length; i++) {
      final a = rules[i];
      for (var j = i + 1; j < rules.length; j++) {
        final b = rules[j];
        if (a.categoryId == b.categoryId) continue;

        final shared = tokenMap[a.id]!.intersection(tokenMap[b.id]!).toList();
        final sameMood =
            a.moodType.isNotEmpty && a.moodType != 'umum' && a.moodType == b.moodType;
        if (shared.isEmpty && !sameMood) continue;

        final terms = <String>[
          ...shared.take(3),
          if (sameMood) a.moodType.replaceAll('_', ' '),
        ];
        final strength =
            (0.32 + shared.length * 0.22 + (sameMood ? 0.34 : 0.0)).clamp(0.35, 1.0);
        synapses.add(
          NeuronSynapse(
            fromRuleId: a.id,
            toRuleId: b.id,
            strength: strength,
            sharedTerms: terms,
            fromColorHex: catColor[a.categoryId] ?? '#3B82F6',
            toColorHex: catColor[b.categoryId] ?? '#8B5CF6',
          ),
        );
      }
    }

    synapses.sort((a, b) => b.strength.compareTo(a.strength));
    return synapses.take(24).toList();
  }

  /// Measures exact wrapped card size using [TextPainter] so text is never cropped.
  static Size _measureCardSize(
    String text, {
    required bool isCategory,
    bool hasBadge = false,
  }) {
    final minW = isCategory ? 132.0 : 148.0;
    final maxW = isCategory ? 228.0 : 244.0;
    final horizontalChrome = (isCategory ? 28.0 : 24.0) + // horizontal padding
        (isCategory ? 12.0 : 8.0) + // nucleus dot
        8.0 + // gap
        (hasBadge ? 22.0 : 0.0) +
        6.0; // safety margin
    final verticalChrome = (isCategory ? 22.0 : 18.0) + 6.0;

    final tpSingle = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: isCategory ? 12.5 : 11.5,
          fontWeight: isCategory ? FontWeight.w800 : FontWeight.w600,
          height: 1.35,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
    )..layout(maxWidth: maxW - horizontalChrome);

    final desiredWidth = (tpSingle.width + horizontalChrome).clamp(minW, maxW);
    final tpWrapped = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: isCategory ? 12.5 : 11.5,
          fontWeight: isCategory ? FontWeight.w800 : FontWeight.w600,
          height: 1.35,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
    )..layout(maxWidth: (desiredWidth - horizontalChrome).clamp(60.0, maxW));

    final desiredHeight = math.max(isCategory ? 48.0 : 44.0, tpWrapped.height + verticalChrome);
    return Size(desiredWidth, desiredHeight);
  }

  static NeuronGraphLayout build(RelationTreeSnapshot snap) {
    final cats = snap.categories;
    final rules = snap.rules;
    final rulesByCat = <String, List<RelationRule>>{
      for (final c in cats) c.id: [],
    };
    for (final r in rules) {
      rulesByCat.putIfAbsent(r.categoryId, () => []).add(r);
    }

    final synapses = computeCrossCategorySynapses(cats, rules);
    final linkedRuleIds = <String>{
      for (final s in synapses) ...[s.fromRuleId, s.toRuleId],
    };

    final maxCluster = rulesByCat.values.fold<int>(0, (m, l) => math.max(m, l.length));
    final canvasSize = (1320.0 + cats.length * 110.0 + maxCluster * 80.0).clamp(1320.0, 2400.0);
    final center = Offset(canvasSize / 2, canvasSize / 2);

    final nodes = <NeuronNodePlacement>[];
    final axons = <NeuronEdgeLink>[];

    // Central Soma Nucleus (ultra-gentle 1.0px breathing float)
    nodes.add(
      NeuronNodePlacement(
        id: 'root',
        kind: 'root',
        label: 'Haikaru',
        colorHex: '#3B82F6',
        x: center.dx,
        y: center.dy,
        zBase: 0.4,
        width: 112,
        height: 112,
        phase: 0.0,
        driftAmp: 1.0,
      ),
    );

    final catCount = math.max(1, cats.length);
    final baseCatRadius = (225.0 + math.max(0, catCount - 4) * 32.0).clamp(225.0, 355.0);

    for (var i = 0; i < cats.length; i++) {
      final cat = cats[i];
      final h = _hashUnit(cat.id);
      final baseAngle = -math.pi / 2 + (2 * math.pi * i) / catCount + (h - 0.5) * 0.20;
      final r1 = baseCatRadius + (h - 0.5) * 30.0;
      final cx = center.dx + math.cos(baseAngle) * r1;
      final cy = center.dy + math.sin(baseAngle) * r1;
      final catSize = _measureCardSize(cat.name, isCategory: true);

      nodes.add(
        NeuronNodePlacement(
          id: cat.id,
          parentId: 'root',
          kind: 'category',
          label: cat.name,
          colorHex: cat.colorHex,
          bgColorHex: cat.bgColorHex,
          strokeColorHex: cat.strokeColorHex,
          x: cx,
          y: cy,
          zBase: (h - 0.45) * 0.65,
          width: catSize.width,
          height: catSize.height,
          phase: h * math.pi * 2,
          // Very calm 1.2 - 2.3 px drift so text stays crisp & easy to read
          driftAmp: 1.2 + h * 1.1,
        ),
      );

      axons.add(
        NeuronEdgeLink(
          fromId: 'root',
          toId: cat.id,
          colorHex: cat.strokeColorHex.isNotEmpty ? cat.strokeColorHex : cat.colorHex,
          isPrimaryAxon: true,
          phase: h,
        ),
      );

      final catRules = rulesByCat[cat.id] ?? const [];
      final fanSpan = math.min(math.pi * 1.2, 0.62 * math.max(1, catRules.length));
      for (var j = 0; j < catRules.length; j++) {
        final rule = catRules[j];
        final rh = _hashUnit(rule.id);
        final offsetRatio =
            catRules.length == 1 ? 0.0 : (j / (catRules.length - 1)) - 0.5;
        final ruleAngle = baseAngle + offsetRatio * fanSpan + (rh - 0.5) * 0.14;
        final layerBoost = (j.isOdd && catRules.length >= 3) ? 68.0 : 0.0;
        final r2 = 185.0 + layerBoost + (rh - 0.5) * 26.0;
        final rx = cx + math.cos(ruleAngle) * r2;
        final ry = cy + math.sin(ruleAngle) * r2;
        final rSize = _measureCardSize(
          rule.title,
          isCategory: false,
          hasBadge: linkedRuleIds.contains(rule.id),
        );

        nodes.add(
          NeuronNodePlacement(
            id: rule.id,
            parentId: cat.id,
            kind: 'rule',
            label: rule.title,
            colorHex: cat.colorHex,
            bgColorHex: rule.bgColorHex,
            strokeColorHex: rule.strokeColorHex,
            x: rx,
            y: ry,
            zBase: (rh - 0.5) * 0.85,
            width: rSize.width,
            height: rSize.height,
            phase: rh * math.pi * 2,
            // Calm 1.4 - 2.8 px micro-float
            driftAmp: 1.4 + rh * 1.4,
          ),
        );

        axons.add(
          NeuronEdgeLink(
            fromId: cat.id,
            toId: rule.id,
            colorHex: rule.strokeColorHex.isNotEmpty ? rule.strokeColorHex : cat.colorHex,
            isPrimaryAxon: false,
            phase: (h + rh) % 1.0,
          ),
        );
      }
    }

    // Repulsion pass ensuring zero card overlaps even for long unwrapped titles
    for (var iter = 0; iter < 30; iter++) {
      for (var i = 0; i < nodes.length; i++) {
        for (var j = i + 1; j < nodes.length; j++) {
          final a = nodes[i];
          final b = nodes[j];
          final dx = b.x - a.x;
          final dy = b.y - a.y;
          final minDx = (a.width + b.width) * 0.5 + 32.0;
          final minDy = (a.height + b.height) * 0.5 + 26.0;
          final overlapX = minDx - dx.abs();
          final overlapY = minDy - dy.abs();
          if (overlapX > 0 && overlapY > 0) {
            final pushX = (dx == 0 ? 1.0 : dx.sign) * overlapX * 0.30;
            final pushY = (dy == 0 ? 1.0 : dy.sign) * overlapY * 0.30;
            if (a.kind != 'root') {
              a.x -= pushX;
              a.y -= pushY;
            }
            if (b.kind != 'root') {
              b.x += pushX;
              b.y += pushY;
            }
          }
        }
      }
    }

    return NeuronGraphLayout(
      canvasSize: canvasSize,
      center: center,
      nodes: nodes,
      axons: axons,
      synapses: synapses,
    );
  }
}

class NeuronNetworkView extends StatefulWidget {
  const NeuronNetworkView({
    super.key,
    required this.snapshot,
    required this.isDark,
    required this.onTapRoot,
    required this.onTapCategory,
    required this.onTapRule,
    this.onSynapseCountChanged,
  });

  final RelationTreeSnapshot snapshot;
  final bool isDark;
  final VoidCallback onTapRoot;
  final void Function(RelationCategory cat, List<RelationRule> catRules) onTapCategory;
  final void Function(RelationRule rule, List<NeuronSynapse> linkedSynapses) onTapRule;
  final ValueChanged<int>? onSynapseCountChanged;

  @override
  State<NeuronNetworkView> createState() => _NeuronNetworkViewState();
}

class _NeuronNetworkViewState extends State<NeuronNetworkView>
    with SingleTickerProviderStateMixin {
  static const String _kOffsetsPref = 'haikaru_node_offsets_v1';

  final TransformationController _transformCtrl = TransformationController();
  final ValueNotifier<int> _posRevision = ValueNotifier<int>(0);
  final ValueNotifier<String?> _focusNotifier = ValueNotifier<String?>(null);

  late final AnimationController _pulseCtrl;
  late NeuronGraphLayout _layout;
  bool _centeredOnce = false;
  Size _lastViewport = Size.zero;

  // Interactive gesture & depth states
  String? _selectedNodeId; // 1x tap -> scales 1.16x & full brightness
  String? _dragArmedNodeId; // 2x quick tap -> armed for dragging
  String? _lastTapNodeId;
  int _tapCount = 0;
  DateTime _lastTapAt = DateTime.fromMillisecondsSinceEpoch(0);

  // User-dragged custom position offsets keyed by node id
  final Map<String, Offset> _customOffsets = {};

  // Cached lookup maps, depth buckets & inner card widgets to eliminate 60fps rebuild lag
  Map<String, RelationCategory> _catById = const {};
  Map<String, RelationRule> _ruleById = const {};
  Map<String, List<NeuronSynapse>> _synapsesByRuleId = const {};
  Map<String, double> _depthMap = const {};
  List<NeuronNodePlacement> _sortedNodes = const [];
  final Map<String, Widget> _nodeCardCache = {};
  Offset? _lastDepthCenter;
  double _lastDepthScale = 0.0;

  @override
  void initState() {
    super.initState();
    _rebuildGraphData();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _transformCtrl.addListener(_onTransformChanged);
    _loadCustomOffsets();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onSynapseCountChanged?.call(_layout.synapses.length);
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        _pulseCtrl.repeat();
      }
    });
  }

  void _rebuildGraphData() {
    _layout = NeuronGraphBuilder.build(widget.snapshot);
    _catById = {for (final c in widget.snapshot.categories) c.id: c};
    _ruleById = {for (final r in widget.snapshot.rules) r.id: r};
    final synMap = <String, List<NeuronSynapse>>{};
    for (final s in _layout.synapses) {
      synMap.putIfAbsent(s.fromRuleId, () => []).add(s);
      synMap.putIfAbsent(s.toRuleId, () => []).add(s);
    }
    _synapsesByRuleId = synMap;
    _nodeCardCache.clear();
    _lastDepthCenter = null;
    _recomputeDepths(forceSort: true);
  }

  void _invalidateCardCache([String? singleNodeId]) {
    if (singleNodeId != null) {
      _nodeCardCache.remove(singleNodeId);
    } else {
      _nodeCardCache.clear();
    }
  }

  void _syncFocusNotifier() {
    _focusNotifier.value = _selectedNodeId ?? _dragArmedNodeId;
  }

  void _onTransformChanged() {
    if (_lastViewport.isEmpty) return;
    final center = _viewportCenterInCanvas(_lastViewport);
    final scale = _currentCanvasScale();
    if (_lastDepthCenter != null &&
        (center - _lastDepthCenter!).distance < 16.0 &&
        (scale - _lastDepthScale).abs() < 0.03) {
      return;
    }
    final changed = _recomputeDepths();
    if (changed && mounted) {
      setState(() {});
    }
  }

  bool _recomputeDepths({bool forceSort = false}) {
    final viewport = _lastViewport;
    final nextDepth = <String, double>{};
    if (viewport.isEmpty) {
      for (final n in _layout.nodes) {
        nextDepth[n.id] = 0.0;
      }
      _depthMap = nextDepth;
      _sortNodes();
      return forceSort;
    }

    final viewCenter = _viewportCenterInCanvas(viewport);
    final scaleNow = _currentCanvasScale();
    final focusRadius =
        math.max(viewport.width, viewport.height) * 0.56 / scaleNow;
    _lastDepthCenter = viewCenter;
    _lastDepthScale = scaleNow;

    var changed = forceSort;
    for (final n in _layout.nodes) {
      final userOff = _customOffsets[n.id] ?? Offset.zero;
      final pos = Offset(n.x + userOff.dx, n.y + userOff.dy);
      final rawDist = focusRadius > 1
          ? ((pos - viewCenter).distance / focusRadius).clamp(0.0, 1.0)
          : 0.0;
      // Quantize depth to 0.06 steps so pan/zoom doesn't thrash AnimatedOpacity/setState
      final quantized = (rawDist * 16.0).round() / 16.0;
      nextDepth[n.id] = quantized;
      final prev = _depthMap[n.id];
      if (prev == null || (prev - quantized).abs() >= 0.06) {
        changed = true;
      }
    }
    _depthMap = nextDepth;
    if (changed) {
      _sortNodes();
    }
    return changed;
  }

  void _sortNodes() {
    _sortedNodes = List<NeuronNodePlacement>.from(_layout.nodes)
      ..sort((a, b) {
        if (a.id == _selectedNodeId) return 1;
        if (b.id == _selectedNodeId) return -1;
        if (a.id == _dragArmedNodeId) return 1;
        if (b.id == _dragArmedNodeId) return -1;
        return (_depthMap[b.id] ?? 0).compareTo(_depthMap[a.id] ?? 0);
      });
  }

  @override
  void didUpdateWidget(covariant NeuronNetworkView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot.categories != widget.snapshot.categories ||
        oldWidget.snapshot.rules != widget.snapshot.rules) {
      _rebuildGraphData();
      _posRevision.value += 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSynapseCountChanged?.call(_layout.synapses.length);
      });
    } else if (oldWidget.isDark != widget.isDark) {
      _invalidateCardCache();
    }
  }

  @override
  void dispose() {
    _transformCtrl.removeListener(_onTransformChanged);
    _pulseCtrl.dispose();
    _transformCtrl.dispose();
    _posRevision.dispose();
    _focusNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadCustomOffsets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kOffsetsPref);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final next = <String, Offset>{};
      decoded.forEach((k, v) {
        if (v is Map) {
          final dx = (v['dx'] as num?)?.toDouble() ?? 0.0;
          final dy = (v['dy'] as num?)?.toDouble() ?? 0.0;
          next[k] = Offset(dx, dy);
        }
      });
      if (mounted && next.isNotEmpty) {
        _customOffsets
          ..clear()
          ..addAll(next);
        _recomputeDepths(forceSort: true);
        _posRevision.value += 1;
        setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _saveCustomOffsets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _customOffsets.map(
        (k, v) => MapEntry(k, {'dx': v.dx, 'dy': v.dy}),
      );
      await prefs.setString(_kOffsetsPref, jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _resetCustomOffsets() async {
    _customOffsets.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kOffsetsPref);
    if (mounted) {
      _recomputeDepths(forceSort: true);
      _posRevision.value += 1;
      setState(() {});
    }
  }

  void _centerOnSoma(Size viewport) {
    const initialScale = 0.80;
    final tx = viewport.width / 2 - _layout.center.dx * initialScale;
    final ty = viewport.height / 2 - _layout.center.dy * initialScale;
    _transformCtrl.value = Matrix4.identity()
      ..setEntry(0, 0, initialScale)
      ..setEntry(1, 1, initialScale)
      ..setEntry(2, 2, 1.0)
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty);
  }

  double _currentCanvasScale() {
    final s = _transformCtrl.value.storage[0];
    return s <= 0.1 ? 1.0 : s;
  }

  Offset _viewportCenterInCanvas(Size viewport) {
    final m = _transformCtrl.value;
    final scale = _currentCanvasScale();
    final tx = m.storage[12];
    final ty = m.storage[13];
    return Offset(
      (viewport.width / 2 - tx) / scale,
      (viewport.height / 2 - ty) / scale,
    );
  }

  void _openPreviewForNode(NeuronNodePlacement node) {
    HapticFeedback.heavyImpact();
    final prevSel = _selectedNodeId;
    final prevDrag = _dragArmedNodeId;
    _selectedNodeId = node.id;
    _dragArmedNodeId = null;
    if (prevSel != null) _invalidateCardCache(prevSel);
    if (prevDrag != null) _invalidateCardCache(prevDrag);
    _invalidateCardCache(node.id);
    _syncFocusNotifier();
    _sortNodes();
    setState(() {});

    if (node.kind == 'root') {
      widget.onTapRoot();
    } else if (node.kind == 'category') {
      final catObj = _catById[node.id];
      if (catObj != null) {
        final catRules = widget.snapshot.rules
            .where((r) => r.categoryId == catObj.id)
            .toList();
        widget.onTapCategory(catObj, catRules);
      }
    } else {
      final ruleObj = _ruleById[node.id];
      if (ruleObj != null) {
        widget.onTapRule(ruleObj, _synapsesByRuleId[node.id] ?? const []);
      }
    }
  }

  void _handleNodeTap(NeuronNodePlacement node) {
    final now = DateTime.now();
    final isQuickRepeat = _lastTapNodeId == node.id &&
        now.difference(_lastTapAt).inMilliseconds <= 420;
    _lastTapNodeId = node.id;
    _lastTapAt = now;
    _tapCount = isQuickRepeat ? _tapCount + 1 : 1;

    if (_tapCount == 1) {
      // 1x Tap: ONLY toggle gentle 1.16x focus scale (no popup!)
      HapticFeedback.selectionClick();
      final prevSel = _selectedNodeId;
      final prevDrag = _dragArmedNodeId;
      if (_dragArmedNodeId != null && _dragArmedNodeId != node.id) {
        _dragArmedNodeId = null;
      }
      _selectedNodeId = _selectedNodeId == node.id ? null : node.id;
      if (prevSel != null) _invalidateCardCache(prevSel);
      if (prevDrag != null) _invalidateCardCache(prevDrag);
      _invalidateCardCache(node.id);
      _syncFocusNotifier();
      _sortNodes();
      setState(() {});
    } else if (_tapCount == 2) {
      // 2x Quick Tap: arm drag mode so the node can be dragged freely
      HapticFeedback.mediumImpact();
      final prevSel = _selectedNodeId;
      final prevDrag = _dragArmedNodeId;
      _selectedNodeId = node.id;
      _dragArmedNodeId = node.id;
      if (prevSel != null) _invalidateCardCache(prevSel);
      if (prevDrag != null) _invalidateCardCache(prevDrag);
      _invalidateCardCache(node.id);
      _syncFocusNotifier();
      _sortNodes();
      setState(() {});
    } else {
      // 3x Quick Tap: open blurred preview popup immediately
      _tapCount = 0;
      _openPreviewForNode(node);
    }
  }

  Widget _buildPillContainer({
    required bool isDark,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    Color? bgColor,
    Color? borderColor,
    BoxShape shape = BoxShape.rectangle,
    double? width,
    double? height,
  }) {
    final radius = shape == BoxShape.circle ? null : BorderRadius.circular(99);
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: radius,
        color: bgColor ??
            (isDark ? const Color(0xE80D142B) : const Color(0xF0FFFFFF)),
        border: Border.all(
          color: borderColor ??
              (isDark ? Colors.white : AppColors.primary).withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final viewportChanged = _lastViewport != viewport;
        _lastViewport = viewport;
        if (viewportChanged && viewport.width > 0 && viewport.height > 0) {
          _recomputeDepths(forceSort: true);
        }
        if (!_centeredOnce && viewport.width > 0 && viewport.height > 0) {
          _centeredOnce = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _centerOnSoma(viewport);
          });
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.12,
              colors: isDark
                  ? const [Color(0xFF0A122C), Color(0xFF050814), Color(0xFF02040A)]
                  : const [Color(0xFFFDFDFF), Color(0xFFEFF3FB), Color(0xFFE6ECF7)],
            ),
          ),
          child: Stack(
            children: [
              // Interactive Neural Space (pan/zoom disabled only while dragging an armed node)
              InteractiveViewer(
                transformationController: _transformCtrl,
                constrained: false,
                panEnabled: _dragArmedNodeId == null,
                scaleEnabled: _dragArmedNodeId == null,
                boundaryMargin: const EdgeInsets.all(320),
                minScale: 0.35,
                maxScale: 2.2,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_selectedNodeId != null || _dragArmedNodeId != null) {
                      final prevSel = _selectedNodeId;
                      final prevDrag = _dragArmedNodeId;
                      _selectedNodeId = null;
                      _dragArmedNodeId = null;
                      if (prevSel != null) _invalidateCardCache(prevSel);
                      if (prevDrag != null) _invalidateCardCache(prevDrag);
                      _syncFocusNotifier();
                      _sortNodes();
                      setState(() {});
                    }
                  },
                  child: SizedBox(
                    width: _layout.canvasSize,
                    height: _layout.canvasSize,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Lively axons, cross-category synapses & comet pulses (zero MaskFilter.blur, zero widget rebuilds)
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _NeuronFilamentPainter(
                                layout: _layout,
                                customOffsets: _customOffsets,
                                pulseCtrl: _pulseCtrl,
                                posRevision: _posRevision,
                                focusNotifier: _focusNotifier,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ),

                        // Depth-faded flexible neuron nodes (cards cached, only GPU Transform translates on tick)
                        for (final node in _sortedNodes)
                          _buildNeuronNodeSlot(
                            context: context,
                            node: node,
                            distNorm: _depthMap[node.id] ?? 0.0,
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Active drag mode indicator banner at top
              if (_dragArmedNodeId != null)
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _buildPillContainer(
                      isDark: isDark,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      bgColor: const Color(0xE81E3A8A),
                      borderColor: AppColors.primaryLight.withValues(alpha: 0.72),
                      child: Text(
                        'Mode Geser Aktif · Seret node atau ketuk kosong',
                        style: AppTypography.body(
                          context,
                          size: 11,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

              // Compact gesture hint at bottom-left
              Positioned(
                left: 14,
                bottom: 12,
                child: IgnorePointer(
                  child: _buildPillContainer(
                    isDark: isDark,
                    child: Text(
                      '1× fokus · 2× geser · 3×/tahan detail',
                      style: AppTypography.body(
                        context,
                        size: 10,
                        color: muted,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom-right re-center button (long-press resets custom dragged positions)
              Positioned(
                right: 14,
                bottom: 12,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _centerOnSoma(viewport);
                  },
                  onLongPress: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    HapticFeedback.heavyImpact();
                    await _resetCustomOffsets();
                    if (mounted) {
                      _centerOnSoma(viewport);
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Posisi semua neuron dikembalikan ke awal.')),
                      );
                    }
                  },
                  child: _buildPillContainer(
                    isDark: isDark,
                    shape: BoxShape.circle,
                    padding: EdgeInsets.zero,
                    width: 38,
                    height: 38,
                    child: Icon(
                      Icons.center_focus_strong_rounded,
                      size: 18,
                      color: isDark ? const Color(0xFF93C5FD) : AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _getOrBuildInnerCard(BuildContext context, NeuronNodePlacement node, bool isDark) {
    final cached = _nodeCardCache[node.id];
    if (cached != null) return cached;

    final isSelected = _selectedNodeId == node.id;
    final isDragArmed = _dragArmedNodeId == node.id;
    final linkedCount = node.kind == 'rule' ? (_synapsesByRuleId[node.id]?.length ?? 0) : 0;

    final Widget built;
    if (node.kind == 'root') {
      final sphere = Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.32, -0.35),
            radius: 0.95,
            colors: [
              Color(0xFF93C5FD),
              Color(0xFF2563EB),
              Color(0xFF4F46E5),
              Color(0xFF1E1B4B),
            ],
            stops: [0.0, 0.36, 0.72, 1.0],
          ),
          border: Border.all(
            color: isDragArmed
                ? const Color(0xFF38BDF8)
                : Colors.white.withValues(alpha: 0.56),
            width: isDragArmed ? 2.4 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B82F6).withValues(alpha: isDark ? 0.55 : 0.32),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 12,
              left: 18,
              child: Container(
                width: 24,
                height: 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: Colors.white.withValues(alpha: 0.40),
                ),
              ),
            ),
            Text(
              node.label,
              style: AppTypography.heading(
                context,
                size: 13.5,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );

      built = Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF60A5FA).withValues(alpha: isDark ? 0.34 : 0.22),
                  const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.14 : 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _pulseCtrl,
            child: sphere,
            builder: (_, child) {
              final breath = 1.0 + math.sin(_pulseCtrl.value * math.pi * 2) * 0.025;
              return Transform.scale(scale: breath, child: child);
            },
          ),
        ],
      );
    } else {
      final isCat = node.kind == 'category';
      final accentColor = _parseHex(
        node.strokeColorHex.isNotEmpty ? node.strokeColorHex : node.colorHex,
      );
      final hasCustomBg = node.bgColorHex.isNotEmpty;
      final baseBg = hasCustomBg
          ? _parseHex(node.bgColorHex)
          : (isDark
              ? (isCat ? const Color(0xF5111C3F) : const Color(0xF00C152E))
              : (isCat ? const Color(0xFAFFFFFF) : const Color(0xF5F8FAFC)));
      final bottomBg = hasCustomBg
          ? baseBg.withValues(alpha: 0.96)
          : (isDark
              ? (isCat ? const Color(0xF20B132B) : const Color(0xEC080E20))
              : const Color(0xF2F1F5F9));
      final textColor = hasCustomBg
          ? (baseBg.computeLuminance() < 0.45
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF0F172A))
          : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A));
      final badgeTextColor = isDark
          ? (Color.lerp(accentColor, Colors.white, 0.42) ?? accentColor)
          : accentColor;

      built = Container(
        width: node.width,
        padding: EdgeInsets.symmetric(
          horizontal: isCat ? 14 : 12,
          vertical: isCat ? 11 : 9,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [baseBg, bottomBg],
          ),
          borderRadius: BorderRadius.circular(isCat ? 22 : 18),
          border: Border.all(
            color: isDragArmed
                ? const Color(0xFF38BDF8)
                : accentColor.withValues(
                    alpha: isSelected ? 0.98 : (isCat ? 0.82 : 0.58),
                  ),
            width: isDragArmed ? 2.4 : (isSelected ? 2.0 : (isCat ? 1.6 : 1.2)),
          ),
          boxShadow: [
            BoxShadow(
              color: (isDragArmed ? const Color(0xFF38BDF8) : accentColor).withValues(
                alpha: isDark
                    ? (isSelected || isDragArmed ? 0.42 : (isCat ? 0.24 : 0.14))
                    : (isSelected ? 0.24 : 0.10),
              ),
              blurRadius: isSelected || isDragArmed ? 18 : (isCat ? 14 : 10),
              spreadRadius: isSelected || isDragArmed ? 1 : 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: isCat ? 10 : 7,
              height: isCat ? 10 : 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                node.label,
                softWrap: true,
                style: TextStyle(
                  fontSize: isCat ? 12.5 : 11.5,
                  fontWeight: isCat ? FontWeight.w800 : FontWeight.w600,
                  height: 1.35,
                  color: textColor,
                ),
              ),
            ),
            if (linkedCount > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: accentColor.withValues(alpha: isDark ? 0.28 : 0.16),
                ),
                child: Text(
                  '$linkedCount',
                  style: AppTypography.mono(
                    context,
                    size: 9,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    _nodeCardCache[node.id] = built;
    return built;
  }

  Widget _buildNeuronNodeSlot({
    required BuildContext context,
    required NeuronNodePlacement node,
    required double distNorm,
    required bool isDark,
  }) {
    final isSelected = _selectedNodeId == node.id;
    final isDragArmed = _dragArmedNodeId == node.id;

    // Focus depth: nodes away from screen center become smaller & softly faded
    final focusScale = (isSelected || isDragArmed)
        ? 1.16
        : (1.03 - distNorm * 0.24).clamp(0.79, 1.03);
    final focusOpacity = (isSelected || isDragArmed)
        ? 1.0
        : (1.0 - distNorm * 0.56).clamp(0.42, 1.0);

    final innerCard = _getOrBuildInnerCard(context, node, isDark);

    final floatingInteractive = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleNodeTap(node),
      onLongPress: () => _openPreviewForNode(node),
      onPanUpdate: isDragArmed
          ? (details) {
              final s = _currentCanvasScale();
              final cur = _customOffsets[node.id] ?? Offset.zero;
              _customOffsets[node.id] = Offset(
                cur.dx + details.delta.dx / s,
                cur.dy + details.delta.dy / s,
              );
              _posRevision.value += 1;
            }
          : null,
      onPanEnd: isDragArmed
          ? (_) async {
              await _saveCustomOffsets();
              if (mounted) {
                final prev = _dragArmedNodeId;
                _dragArmedNodeId = null;
                if (prev != null) _invalidateCardCache(prev);
                _syncFocusNotifier();
                _recomputeDepths(forceSort: true);
                setState(() {});
              }
            }
          : null,
      child: innerCard,
    );

    final depthWrapped = AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: focusOpacity,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        scale: focusScale,
        child: floatingInteractive,
      ),
    );

    return Positioned(
      key: ValueKey('node_${node.id}'),
      left: node.x - node.width / 2,
      top: node.y - node.height / 2,
      width: node.width,
      child: ListenableBuilder(
        listenable: Listenable.merge([_pulseCtrl, _posRevision]),
        child: depthWrapped,
        builder: (_, child) {
          final userOff = _customOffsets[node.id] ?? Offset.zero;
          final tRad = _pulseCtrl.value * math.pi * 2;
          final dx = math.sin(tRad + node.phase) * node.driftAmp;
          final dy = math.cos(tRad + node.phase * 1.3) * node.driftAmp;
          return Transform.translate(
            offset: Offset(userOff.dx + dx, userOff.dy + dy),
            child: child,
          );
        },
      ),
    );
  }
}

class _NeuronFilamentPainter extends CustomPainter {
  _NeuronFilamentPainter({
    required this.layout,
    required this.customOffsets,
    required this.pulseCtrl,
    required this.posRevision,
    required this.focusNotifier,
    required this.isDark,
  }) : super(repaint: Listenable.merge([pulseCtrl, posRevision, focusNotifier]));

  final NeuronGraphLayout layout;
  final Map<String, Offset> customOffsets;
  final AnimationController pulseCtrl;
  final ValueNotifier<int> posRevision;
  final ValueNotifier<String?> focusNotifier;
  final bool isDark;

  // Reusable Paint & Path instances to avoid GC churn inside 60fps paint()
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.0;
  final Paint _dustPaint = Paint()..style = PaintingStyle.fill;
  final Paint _glowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _sparkPaint = Paint()..style = PaintingStyle.fill;
  final Paint _dashPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Path _path = Path();
  final Map<String, Offset> _livePos = {};

  Offset _evalCubic(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    final u = 1.0 - t;
    final tt = t * t;
    final uu = u * u;
    return Offset(
      uu * u * p0.dx + 3 * uu * t * p1.dx + 3 * u * tt * p2.dx + tt * t * p3.dx,
      uu * u * p0.dy + 3 * uu * t * p1.dy + 3 * u * tt * p2.dy + tt * t * p3.dy,
    );
  }

  Offset _evalQuad(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  void _drawSpark(Canvas canvas, Offset pos, Color color, double coreRadius, double haloRadius) {
    _sparkPaint.color = color.withValues(alpha: isDark ? 0.18 : 0.10);
    canvas.drawCircle(pos, haloRadius * 1.45, _sparkPaint);
    _sparkPaint.color = color.withValues(alpha: isDark ? 0.42 : 0.24);
    canvas.drawCircle(pos, haloRadius, _sparkPaint);
    _sparkPaint.color = isDark ? Colors.white : color;
    canvas.drawCircle(pos, coreRadius, _sparkPaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final progress = pulseCtrl.value;
    final tRad = progress * math.pi * 2;
    final focusedId = focusNotifier.value;

    // Compute live floating positions in sync with Transform.translate on cards
    _livePos.clear();
    for (final n in layout.nodes) {
      final userOff = customOffsets[n.id] ?? Offset.zero;
      final dx = math.sin(tRad + n.phase) * n.driftAmp;
      final dy = math.cos(tRad + n.phase * 1.3) * n.driftAmp;
      _livePos[n.id] = Offset(n.x + userOff.dx + dx, n.y + userOff.dy + dy);
    }
    final center = _livePos['root'] ?? layout.center;

    // 1. Subtle deep neural halo rings & calm neuro-dust
    _ringPaint.color = (isDark ? const Color(0xFF60A5FA) : AppColors.primary)
        .withValues(alpha: isDark ? 0.08 : 0.05);
    for (final r in const [225.0, 410.0, 580.0]) {
      canvas.drawCircle(center, r, _ringPaint);
    }

    for (var i = 0; i < 30; i++) {
      final angle = i * 2.39996;
      final dist = 100.0 + (i * 21.7) % 580.0;
      final dx = center.dx + math.cos(angle) * dist;
      final dy = center.dy + math.sin(angle) * dist;
      final twinkle = 0.25 + 0.65 * (0.5 + 0.5 * math.sin(progress * math.pi * 4 + i));
      _dustPaint.color = (i.isEven
              ? (isDark ? const Color(0xFF60A5FA) : AppColors.primary)
              : (isDark ? const Color(0xFFC084FC) : AppColors.violet))
          .withValues(alpha: (isDark ? 0.28 : 0.14) * twinkle);
      canvas.drawCircle(Offset(dx, dy), (i % 3 == 0 ? 2.0 : 1.3), _dustPaint);
    }

    // 2. Primary axons with smooth layered translucent glow (NO MaskFilter.blur!) & dual comet pulses
    for (final axon in layout.axons) {
      final p0 = _livePos[axon.fromId];
      final p3 = _livePos[axon.toId];
      if (p0 == null || p3 == null) continue;

      final vec = p3 - p0;
      final dist = vec.distance;
      if (dist < 1) continue;
      final perp = Offset(-vec.dy / dist, vec.dx / dist);
      final bend = (axon.phase - 0.5) * (axon.isPrimaryAxon ? 58.0 : 40.0);
      final p1 = p0 + vec * 0.32 + perp * bend;
      final p2 = p0 + vec * 0.68 - perp * (bend * 0.45);

      final col = _parseHex(axon.colorHex);
      final isHighlighted =
          focusedId != null && (focusedId == axon.fromId || focusedId == axon.toId);
      _path
        ..reset()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);

      // Cheap soft outer myelin aura (layered stroke replaces Gaussian blur!)
      _glowPaint
        ..strokeWidth = axon.isPrimaryAxon
            ? (isHighlighted ? 11.0 : 7.0)
            : (isHighlighted ? 7.0 : 4.4)
        ..color = col.withValues(alpha: isDark ? (isHighlighted ? 0.22 : 0.10) : 0.07);
      canvas.drawPath(_path, _glowPaint);

      // Crisp inner filament strand
      _strokePaint
        ..strokeWidth = axon.isPrimaryAxon
            ? (isHighlighted ? 2.6 : 1.9)
            : (isHighlighted ? 2.0 : 1.35)
        ..color = col.withValues(alpha: isDark ? (isHighlighted ? 0.96 : 0.56) : 0.42);
      canvas.drawPath(_path, _strokePaint);

      // Flowing dual signal comet tails along cable
      final pulseCount = axon.isPrimaryAxon ? 2 : 1;
      for (var k = 0; k < pulseCount; k++) {
        final headT = (progress * (axon.isPrimaryAxon ? 2.0 : 1.0) + axon.phase + k * 0.5) % 1.0;
        for (var s = 4; s >= 1; s--) {
          final trailT = (headT - s * 0.028).clamp(0.0, 1.0);
          if (trailT >= headT) continue;
          final tp = _evalCubic(p0, p1, p2, p3, trailT);
          _sparkPaint.color = col.withValues(alpha: (isDark ? 0.44 : 0.24) * (1.0 - s * 0.20));
          canvas.drawCircle(tp, (axon.isPrimaryAxon ? 3.2 : 2.3) * (1.0 - s * 0.16), _sparkPaint);
        }
        final head = _evalCubic(p0, p1, p2, p3, headT);
        _drawSpark(
          canvas,
          head,
          col,
          axon.isPrimaryAxon ? 2.5 : 1.9,
          axon.isPrimaryAxon ? 5.6 : 4.2,
        );
      }
    }

    // 3. Cross-category synaptic arcs (dashed glowing filaments + flowing sparks, zero MaskFilter.blur)
    for (var i = 0; i < layout.synapses.length; i++) {
      final syn = layout.synapses[i];
      final p0 = _livePos[syn.fromRuleId];
      final p3 = _livePos[syn.toRuleId];
      if (p0 == null || p3 == null) continue;

      final mid = (p0 + p3) * 0.5;
      final fromCenter = mid - center;
      final fcDist = fromCenter.distance;
      final outwardDir = fcDist > 1 ? fromCenter / fcDist : const Offset(0, -1);
      final bow = 46.0 + syn.strength * 36.0;
      final ctrl = mid + outwardDir * bow;

      final c1 = _parseHex(syn.fromColorHex);
      final c2 = _parseHex(syn.toColorHex);
      final isHighlighted =
          focusedId != null && (focusedId == syn.fromRuleId || focusedId == syn.toRuleId);
      final alpha = isHighlighted
          ? 0.94
          : (isDark ? 0.38 + syn.strength * 0.24 : 0.24 + syn.strength * 0.18);

      final rect = Rect.fromPoints(p0, p3);
      final shader = LinearGradient(
        colors: [c1.withValues(alpha: alpha), c2.withValues(alpha: alpha)],
      ).createShader(rect);

      _path
        ..reset()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, p3.dx, p3.dy);

      // Cheap soft outer synaptic glow
      _glowPaint
        ..strokeWidth = isHighlighted ? 5.2 : 3.0
        ..color = c1.withValues(alpha: isDark ? (isHighlighted ? 0.20 : 0.08) : 0.05);
      canvas.drawPath(_path, _glowPaint);

      const segs = 18;
      final dashOffset = (progress * segs) % 2.0;
      _dashPaint
        ..strokeWidth = isHighlighted ? 2.0 : 1.2
        ..shader = shader;
      for (var s = 0; s < segs; s += 2) {
        final t1 = ((s + dashOffset) / segs).clamp(0.0, 1.0);
        final t2 = ((s + dashOffset + 1.05) / segs).clamp(0.0, 1.0);
        if (t2 > t1) {
          canvas.drawLine(
            _evalQuad(p0, ctrl, p3, t1),
            _evalQuad(p0, ctrl, p3, t2),
            _dashPaint,
          );
        }
      }
      _dashPaint.shader = null;

      // Bidirectional synaptic impulse sparks
      final spT = (progress * 1.5 + i * 0.17) % 1.0;
      final sp = _evalQuad(p0, ctrl, p3, spT);
      final spColor = Color.lerp(c1, c2, spT) ?? const Color(0xFF38BDF8);
      _drawSpark(canvas, sp, spColor, 2.0, isHighlighted ? 5.2 : 3.8);
    }
  }

  @override
  bool shouldRepaint(covariant _NeuronFilamentPainter oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.isDark != isDark;
}

Color _parseHex(String hex) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return AppColors.primary;
}
