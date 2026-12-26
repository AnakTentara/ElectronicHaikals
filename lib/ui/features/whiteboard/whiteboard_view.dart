import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view_model.dart';

class WhiteboardView extends StatefulWidget {
  const WhiteboardView({
    super.key,
    required this.viewModel,
    this.deviceService,
    this.onImmersiveChanged,
  });

  final WhiteboardViewModel viewModel;
  final AndroidDeviceService? deviceService;
  final ValueChanged<bool>? onImmersiveChanged;

  @override
  State<WhiteboardView> createState() => _WhiteboardViewState();
}

class _WhiteboardViewState extends State<WhiteboardView> with SingleTickerProviderStateMixin {
  final TransformationController _transformCtrl = TransformationController();
  final Uuid _uuid = const Uuid();

  String? _loadedBoardId;
  bool _idleButtonsVisible = true;
  Timer? _idleTimer;

  bool _isFullscreen = false;
  bool _isLandscapeLocked = false;
  bool _isClearView = false;
  bool _showClearHint = false;
  Timer? _clearHintTimer;

  // 5-second hold controller to release Clear View back to Edit Mode
  late final AnimationController _holdReleaseCtrl;
  bool _isHoldingRelease = false;

  // Voice Note recording state
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  // Audio playback state
  String? _playingAudioPath;
  bool _audioPlaying = false;
  int _audioPosMs = 0;
  int _audioDurMs = 0;
  Timer? _audioPollTimer;

  @override
  void initState() {
    super.initState();
    _holdReleaseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _isClearView) {
          HapticFeedback.heavyImpact();
          _exitClearView();
        }
      });
  }

  @override
  void dispose() {
    _persistCurrentViewport();
    _idleTimer?.cancel();
    _clearHintTimer?.cancel();
    _recordTimer?.cancel();
    _audioPollTimer?.cancel();
    _holdReleaseCtrl.dispose();
    _transformCtrl.dispose();
    if (_isFullscreen || _isClearView) {
      _restoreSystemUi();
    }
    super.dispose();
  }

  void _restoreSystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  }

  Matrix4 _matrixFromViewport(double x, double y, double scale) {
    final s = scale.clamp(0.35, 3.0);
    final m = Matrix4.identity();
    m.storage[0] = s;
    m.storage[5] = s;
    m.storage[12] = x;
    m.storage[13] = y;
    return m;
  }

  void _syncBoardViewportIfChanged(WhiteboardNote? board) {
    if (board == null || board.id == _loadedBoardId) return;
    _loadedBoardId = board.id;
    _transformCtrl.value = _matrixFromViewport(
      board.lastViewX,
      board.lastViewY,
      board.lastViewScale,
    );
  }

  void _persistCurrentViewport() {
    final id = _loadedBoardId;
    if (id == null) return;
    final m = _transformCtrl.value;
    widget.viewModel.saveBoardViewport(
      id,
      x: m.storage[12],
      y: m.storage[13],
      scale: m.storage[0],
    );
  }

  Offset _currentViewportCenter(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final m = _transformCtrl.value;
    final s = m.storage[0].clamp(0.35, 3.0);
    final tx = m.storage[12];
    final ty = m.storage[13];
    final cx = ((size.width * 0.45) - tx) / s;
    final cy = ((size.height * 0.35) - ty) / s;
    return Offset(cx.clamp(40.0, 2100.0), cy.clamp(40.0, 2100.0));
  }

  void _onUserActionStart() {
    _idleTimer?.cancel();
    if (_idleButtonsVisible) {
      setState(() => _idleButtonsVisible = false);
    }
  }

  void _onUserActionEnd() {
    _persistCurrentViewport();
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && !_isClearView) {
        setState(() => _idleButtonsVisible = true);
      }
    });
  }

  void _enterClearView() {
    HapticFeedback.mediumImpact();
    _idleTimer?.cancel();
    _clearHintTimer?.cancel();
    setState(() {
      _isClearView = true;
      _showClearHint = true;
      _idleButtonsVisible = false;
    });
    widget.viewModel.clearSelection();
    widget.onImmersiveChanged?.call(true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _clearHintTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showClearHint = false);
    });
  }

  void _exitClearView() {
    _holdReleaseCtrl.reset();
    _isHoldingRelease = false;
    _clearHintTimer?.cancel();
    setState(() {
      _isClearView = false;
      _showClearHint = false;
      _idleButtonsVisible = true;
    });
    if (!_isFullscreen) {
      widget.onImmersiveChanged?.call(false);
      _restoreSystemUi();
    }
  }

  void _toggleFullscreen() {
    HapticFeedback.selectionClick();
    final next = !_isFullscreen;
    setState(() {
      _isFullscreen = next;
      if (!next) _isLandscapeLocked = false;
    });
    widget.onImmersiveChanged?.call(next);
    if (next) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      _restoreSystemUi();
    }
  }

  void _toggleLandscapeOrientation() {
    HapticFeedback.selectionClick();
    final next = !_isLandscapeLocked;
    setState(() => _isLandscapeLocked = next);
    if (next) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  Future<void> _toggleAudioPlay(String path) async {
    final svc = widget.deviceService;
    if (svc == null || path.isEmpty) return;
    if (_playingAudioPath == path && _audioPlaying) {
      await svc.pauseAudio();
      _audioPollTimer?.cancel();
      if (mounted) setState(() => _audioPlaying = false);
      return;
    }
    final ok = await svc.playAudioFile(path);
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File audio tidak ditemukan di HP ini.')),
        );
      }
      return;
    }
    if (mounted) {
      setState(() {
        _playingAudioPath = path;
        _audioPlaying = true;
      });
    }
    _audioPollTimer?.cancel();
    _audioPollTimer = Timer.periodic(const Duration(milliseconds: 300), (_) async {
      final st = await svc.getAudioStatus();
      if (!mounted) return;
      final playing = st['playing'] == true;
      final pos = (st['positionMs'] as num?)?.toInt() ?? 0;
      final dur = (st['durationMs'] as num?)?.toInt() ?? 0;
      setState(() {
        _audioPlaying = playing;
        _audioPosMs = pos;
        _audioDurMs = dur;
        if (!playing && st['paused'] != true) {
          _playingAudioPath = null;
          _audioPosMs = 0;
          _audioPollTimer?.cancel();
        }
      });
    });
  }

  Future<void> _startVoiceRecording() async {
    final svc = widget.deviceService;
    if (svc == null) return;
    final hasPerm = await svc.hasAudioPermission();
    if (!hasPerm) {
      final granted = await svc.requestAudioPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Izin mikrofon diperlukan untuk Voice Note.')),
          );
        }
        return;
      }
    }
    final res = await svc.startAudioRecording();
    if (res['ok'] != true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error']?.toString() ?? 'Gagal merekam suara.')),
        );
      }
      return;
    }
    _recordTimer?.cancel();
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds += 1);
    });
  }

  Future<void> _stopVoiceRecording({required bool save}) async {
    _recordTimer?.cancel();
    final svc = widget.deviceService;
    if (svc == null) return;
    if (!save) {
      await svc.cancelAudioRecording();
      if (mounted) setState(() => _isRecording = false);
      return;
    }
    final result = await svc.stopAudioRecording();
    if (!mounted) return;
    setState(() => _isRecording = false);
    if (result == null || result['localPath'] == null) return;
    final pos = _currentViewportCenter(context);
    final item = WhiteboardMediaItem(
      id: _uuid.v4(),
      kind: 'audio',
      localPath: result['localPath'].toString(),
      label: 'Voice Note',
      durationMs: (result['durationMs'] as num?)?.toInt() ?? (_recordSeconds * 1000),
      x: pos.dx - 110,
      y: pos.dy - 36,
      width: 230,
      height: 76,
    );
    await widget.viewModel.addMediaItem(item);
  }

  Future<void> _pickAndInsertMedia(String kind) async {
    final svc = widget.deviceService;
    if (svc == null) return;
    final picked = await svc.pickBoardMedia(kind);
    if (picked == null || picked['localPath'] == null || !mounted) return;
    final rawW = (picked['width'] as num?)?.toDouble() ?? 0;
    final rawH = (picked['height'] as num?)?.toDouble() ?? 0;
    double w = 220;
    double h = kind == 'audio' ? 76 : 165;
    if ((kind == 'image' || kind == 'video') && rawW > 0 && rawH > 0) {
      final ratio = (rawW / rawH).clamp(0.45, 2.2);
      w = 220;
      h = (w / ratio).clamp(110, 320);
    }
    final pos = _currentViewportCenter(context);
    final item = WhiteboardMediaItem(
      id: _uuid.v4(),
      kind: kind,
      localPath: picked['localPath'].toString(),
      thumbnailPath: picked['thumbnailPath']?.toString() ?? '',
      label: picked['fileName']?.toString() ?? kind.toUpperCase(),
      durationMs: (picked['durationMs'] as num?)?.toInt() ?? 0,
      x: pos.dx - (w / 2),
      y: pos.dy - (h / 2),
      width: w,
      height: h,
    );
    await widget.viewModel.addMediaItem(item);
  }

  Widget _buildBoardLogo(WhiteboardNote board, {double size = 22, bool active = false}) {
    if (board.logoImagePath.isNotEmpty && File(board.logoImagePath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.34),
        child: Image.file(
          File(board.logoImagePath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _defaultBoardIcon(board, size: size, active: active),
        ),
      );
    }
    return _defaultBoardIcon(board, size: size, active: active);
  }

  Widget _defaultBoardIcon(WhiteboardNote board, {required double size, required bool active}) {
    final color = Color(board.iconColorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        color: active ? Colors.white.withValues(alpha: 0.22) : color.withValues(alpha: 0.20),
      ),
      child: Icon(
        Icons.dashboard_rounded,
        size: size * 0.60,
        color: active ? Colors.white : color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final board = vm.activeBoard;
        if (board != null && board.id != _loadedBoardId) {
          _syncBoardViewportIfChanged(board);
        }

        final selectedText = board?.texts.cast<WhiteboardTextItem?>().firstWhere(
              (t) => t?.id == vm.selectedTextId,
              orElse: () => null,
            );
        final selectedMedia = board?.mediaItems.cast<WhiteboardMediaItem?>().firstWhere(
              (m) => m?.id == vm.selectedMediaId,
              orElse: () => null,
            );

        final canvasWidget = _buildInteractiveCanvas(context, vm, board, isDark);

        // Fullscreen / Clear View: edge-to-edge immersive canvas with floating edge UI bars
        if (_isClearView || _isFullscreen) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (_isClearView) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mode Clear View: Tahan layar 5 detik untuk kembali edit.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else if (_isFullscreen) {
                _toggleFullscreen();
              }
            },
            child: Stack(
              children: [
                Positioned.fill(child: canvasWidget),

                // Clear View: 5-second hold overlay interceptor
                if (_isClearView) ...[
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) {
                        setState(() => _isHoldingRelease = true);
                        _holdReleaseCtrl.forward(from: 0);
                      },
                      onPointerUp: (_) {
                        _holdReleaseCtrl.reset();
                        setState(() => _isHoldingRelease = false);
                      },
                      onPointerCancel: (_) {
                        _holdReleaseCtrl.reset();
                        setState(() => _isHoldingRelease = false);
                      },
                      child: AnimatedBuilder(
                        animation: _holdReleaseCtrl,
                        builder: (context, _) {
                          if (!_isHoldingRelease && !_showClearHint) {
                            return const SizedBox.shrink();
                          }
                          final remain = (5 - (_holdReleaseCtrl.value * 5)).ceil().clamp(1, 5);
                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 36),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: AppColors.primaryLight.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        value: _isHoldingRelease ? _holdReleaseCtrl.value : 0,
                                        strokeWidth: 2.8,
                                        color: AppColors.primaryLight,
                                        backgroundColor: Colors.white24,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _isHoldingRelease
                                          ? 'Tahan ${remain}d untuk keluar Clear View'
                                          : 'Tahan 5 detik di layar untuk kembali edit',
                                      style: AppTypography.body(
                                        context,
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],

                // Fullscreen Floating Edge Bars
                if (_isFullscreen && !_isClearView) ...[
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          _FloatingEdgePill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (board != null) ...[
                                  _buildBoardLogo(board, size: 22),
                                  const SizedBox(width: 8),
                                ],
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 160),
                                  child: Text(
                                    board?.title ?? 'Papan Catatan',
                                    style: AppTypography.heading(context, size: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          _FloatingEdgePill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Putar Landscape/Portrait',
                                  onPressed: _toggleLandscapeOrientation,
                                  icon: Icon(
                                    _isLandscapeLocked
                                        ? Icons.stay_current_portrait_rounded
                                        : Icons.screen_rotation_rounded,
                                    size: 18,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Keluar Fullscreen',
                                  onPressed: _toggleFullscreen,
                                  icon: const Icon(Icons.fullscreen_exit_rounded, size: 20),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_idleButtonsVisible) _buildIdleOverlayButtons(context, vm, isFullscreen: true),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isRecording) _buildRecordingBanner(context),
                            if (selectedText != null) _buildSelectedTextBar(context, vm, selectedText),
                            if (selectedMedia != null) _buildSelectedMediaBar(context, vm, selectedMedia),
                            _buildBottomToolbar(context, vm, compact: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        // Standard Portrait View inside MainShell
        return Column(
          children: [
            // Header: Reorderable board chips with logo/color + Settings + All Boards popup
            Padding(
              padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f13, Fib.f13, Fib.f8),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: ReorderableListView.builder(
                        scrollDirection: Axis.horizontal,
                        buildDefaultDragHandles: false,
                        physics: const BouncingScrollPhysics(),
                        proxyDecorator: (child, index, animation) => Material(
                          color: Colors.transparent,
                          elevation: 4,
                          borderRadius: BorderRadius.circular(18),
                          child: child,
                        ),
                        onReorder: (oldIndex, newIndex) {
                          HapticFeedback.selectionClick();
                          vm.reorderBoards(oldIndex, newIndex);
                        },
                        itemCount: vm.boards.length,
                        itemBuilder: (context, i) {
                          final b = vm.boards[i];
                          final active = i == vm.activeIndex;
                          return ReorderableDelayedDragStartListener(
                            key: ValueKey(b.id),
                            index: i,
                            child: Padding(
                              padding: EdgeInsets.only(right: i == vm.boards.length - 1 ? 0 : Fib.f8),
                              child: GestureDetector(
                                onTap: () {
                                  _persistCurrentViewport();
                                  vm.selectBoard(i);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: active ? AppColors.accentGradient : null,
                                    color: active ? null : AppColors.surfaceOf(context),
                                    border: active
                                        ? null
                                        : Border.all(color: AppColors.hairlineOf(context)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: active
                                            ? AppColors.primary.withValues(alpha: 0.24)
                                            : Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildBoardLogo(b, size: 22, active: active),
                                      const SizedBox(width: 7),
                                      Text(
                                        b.title,
                                        style: AppTypography.body(
                                          context,
                                          size: 12,
                                          weight: active ? FontWeight.w700 : FontWeight.w600,
                                          color: active
                                              ? Colors.white
                                              : AppColors.secondaryTextOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (board != null)
                    NeumorphicButton(
                      borderRadius: 13,
                      minHeight: 40,
                      padding: const EdgeInsets.all(8),
                      onTap: () => _showBoardOptionsSheet(context, vm, board),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 19,
                        color: AppColors.accentOf(context),
                      ),
                    ),
                  const SizedBox(width: 6),
                  NeumorphicButton(
                    borderRadius: 13,
                    minHeight: 40,
                    padding: const EdgeInsets.all(8),
                    onTap: () => _showAllBoardsPopup(context, vm),
                    child: Icon(
                      Icons.grid_view_rounded,
                      size: 19,
                      color: AppColors.accentOf(context),
                    ),
                  ),
                ],
              ),
            ),

            // Dominant Canvas Area
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Fib.f13),
                child: ClayCard(
                  padding: EdgeInsets.zero,
                  borderRadius: Fib.f21,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Fib.f21),
                    child: Stack(
                      children: [
                        Positioned.fill(child: canvasWidget),
                        _buildIdleOverlayButtons(context, vm, isFullscreen: false),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            if (_isRecording)
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, 0),
                child: _buildRecordingBanner(context),
              ),

            if (selectedText != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, 0),
                child: _buildSelectedTextBar(context, vm, selectedText),
              ),

            if (selectedMedia != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, 0),
                child: _buildSelectedMediaBar(context, vm, selectedMedia),
              ),

            // Improved Bottom Toolbar
            Padding(
              padding: EdgeInsets.fromLTRB(
                Fib.f13,
                Fib.f8,
                Fib.f13,
                MediaQuery.paddingOf(context).bottom + ThumbRule.dockTopClearance,
              ),
              child: _buildBottomToolbar(context, vm, compact: false),
            ),
          ],
        );
      },
    );
  }

  Widget _buildIdleOverlayButtons(
    BuildContext context,
    WhiteboardViewModel vm, {
    required bool isFullscreen,
  }) {
    return Positioned(
      top: isFullscreen ? 62 : Fib.f8,
      right: isFullscreen ? 12 : Fib.f8,
      child: IgnorePointer(
        ignoring: !_idleButtonsVisible,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: _idleButtonsVisible ? 1.0 : 0.0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            scale: _idleButtonsVisible ? 1.0 : 0.90,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _IdleActionChip(
                  icon: Icons.center_focus_strong_rounded,
                  label: 'Reset View',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _transformCtrl.value = Matrix4.identity();
                    if (_loadedBoardId != null) {
                      vm.saveBoardViewport(_loadedBoardId!, x: 0, y: 0, scale: 1.0);
                    }
                  },
                ),
                const SizedBox(height: 6),
                _IdleActionChip(
                  icon: Icons.visibility_off_rounded,
                  label: 'Clear View',
                  onTap: _enterClearView,
                ),
                const SizedBox(height: 6),
                _IdleActionChip(
                  icon: isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                  label: isFullscreen ? 'Keluar Full' : 'Fullscreen',
                  onTap: _toggleFullscreen,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveCanvas(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardNote? board,
    bool isDark,
  ) {
    return InteractiveViewer(
      transformationController: _transformCtrl,
      constrained: false,
      boundaryMargin: const EdgeInsets.all(800),
      minScale: 0.35,
      maxScale: 3.0,
      panEnabled: !_isClearView && vm.tool == WhiteboardTool.panTransform,
      scaleEnabled: !_isClearView &&
          vm.tool == WhiteboardTool.panTransform &&
          vm.selectedTextId == null &&
          vm.selectedMediaId == null,
      onInteractionStart: (_) => _onUserActionStart(),
      onInteractionEnd: (_) => _onUserActionEnd(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: _isClearView
            ? null
            : (details) {
                if (vm.tool == WhiteboardTool.addText) {
                  _showAddTextSheet(context, vm, position: details.localPosition);
                } else {
                  vm.clearSelection();
                }
              },
        onPanStart: (!_isClearView &&
                (vm.tool == WhiteboardTool.draw || vm.tool == WhiteboardTool.erase))
            ? (d) {
                _onUserActionStart();
                vm.beginStroke(d.localPosition);
              }
            : null,
        onPanUpdate: (!_isClearView &&
                (vm.tool == WhiteboardTool.draw || vm.tool == WhiteboardTool.erase))
            ? (d) => vm.appendStrokePoint(d.localPosition)
            : null,
        onPanEnd: (!_isClearView &&
                (vm.tool == WhiteboardTool.draw || vm.tool == WhiteboardTool.erase))
            ? (_) async {
                await vm.endStroke();
                _onUserActionEnd();
              }
            : null,
        child: SizedBox(
          width: 2400,
          height: 2400,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _WhiteboardCanvasPainter(
                    strokes: board?.strokes ?? const [],
                    activePoints: vm.inProgressPoints,
                    activeColor: Color(vm.activeColorValue),
                    activeWidth: vm.tool == WhiteboardTool.erase
                        ? vm.strokeWidth * 3.2
                        : vm.strokeWidth,
                    isErasing: vm.tool == WhiteboardTool.erase,
                    isDark: isDark,
                  ),
                ),
              ),
              if (board != null)
                ...board.mediaItems.map(
                  (item) => _FreeTransformMediaNode(
                    key: ValueKey(item.id),
                    item: item,
                    selected: !_isClearView && item.id == vm.selectedMediaId,
                    interactive: !_isClearView && vm.tool == WhiteboardTool.panTransform,
                    isPlayingAudio: _playingAudioPath == item.localPath && _audioPlaying,
                    audioProgress: (_playingAudioPath == item.localPath && _audioDurMs > 0)
                        ? (_audioPosMs / _audioDurMs).clamp(0.0, 1.0)
                        : 0.0,
                    canvasScaleGetter: () => _transformCtrl.value.storage[0],
                    onSelect: () => vm.selectMediaItem(item.id),
                    onTapMedia: () {
                      if (item.kind == 'audio') {
                        _toggleAudioPlay(item.localPath);
                      } else if (item.kind == 'video') {
                        widget.deviceService?.openVideoPlayer(item.localPath);
                      }
                    },
                    onTransformStart: _onUserActionStart,
                    onTransform: ({x, y, scale, rotation}) {
                      vm.updateMediaTransformInMemory(
                        item.id,
                        x: x,
                        y: y,
                        scale: scale,
                        rotation: rotation,
                      );
                    },
                    onTransformEnd: () {
                      vm.commitActiveBoard();
                      _onUserActionEnd();
                    },
                  ),
                ),
              if (board != null)
                ...board.texts.map(
                  (item) => _FreeTransformTextNode(
                    key: ValueKey(item.id),
                    item: item,
                    selected: !_isClearView && item.id == vm.selectedTextId,
                    interactive: !_isClearView && vm.tool == WhiteboardTool.panTransform,
                    canvasScaleGetter: () => _transformCtrl.value.storage[0],
                    onSelect: () => vm.selectTextItem(item.id),
                    onEdit: () => _showEditTextSheet(context, vm, item),
                    onTransformStart: _onUserActionStart,
                    onTransform: ({x, y, scale, rotation}) {
                      vm.updateTextTransformInMemory(
                        item.id,
                        x: x,
                        y: y,
                        scale: scale,
                        rotation: rotation,
                      );
                    },
                    onTransformEnd: () {
                      vm.commitActiveBoard();
                      _onUserActionEnd();
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordingBanner(BuildContext context) {
    final mm = (_recordSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_recordSeconds % 60).toString().padLeft(2, '0');
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.rose.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.rose.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.mic_rounded, color: AppColors.rose, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Merekam Voice Note • $mm:$ss',
              style: AppTypography.mono(context, size: 11.5, color: AppColors.rose),
            ),
          ),
          TextButton(
            onPressed: () => _stopVoiceRecording(save: false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.rose,
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => _stopVoiceRecording(save: true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTextBar(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardTextItem item,
  ) {
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      borderRadius: 16,
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.zoom_out_map_rounded, size: 15),
          Expanded(
            child: Slider(
              value: item.scale.clamp(0.5, 3.0),
              min: 0.5,
              max: 3.0,
              onChanged: (v) => vm.updateTextTransformInMemory(item.id, scale: v),
              onChangeEnd: (_) => vm.commitActiveBoard(),
            ),
          ),
          const Icon(Icons.rotate_right_rounded, size: 15),
          Expanded(
            child: Slider(
              value: item.rotation.clamp(-math.pi, math.pi),
              min: -math.pi,
              max: math.pi,
              onChanged: (v) => vm.updateTextTransformInMemory(item.id, rotation: v),
              onChangeEnd: (_) => vm.commitActiveBoard(),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.palette_outlined, size: 18),
            onPressed: () => _showColorPopup(context, vm, focusTab: 1),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_rounded, size: 18),
            onPressed: () => _showEditTextSheet(context, vm, item),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.rose),
            onPressed: () => vm.deleteTextItem(item.id),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedMediaBar(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardMediaItem item,
  ) {
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      borderRadius: 16,
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.zoom_out_map_rounded, size: 15),
          Expanded(
            child: Slider(
              value: item.scale.clamp(0.5, 3.0),
              min: 0.5,
              max: 3.0,
              onChanged: (v) => vm.updateMediaTransformInMemory(item.id, scale: v),
              onChangeEnd: (_) => vm.commitActiveBoard(),
            ),
          ),
          const Icon(Icons.rotate_right_rounded, size: 15),
          Expanded(
            child: Slider(
              value: item.rotation.clamp(-math.pi, math.pi),
              min: -math.pi,
              max: math.pi,
              onChanged: (v) => vm.updateMediaTransformInMemory(item.id, rotation: v),
              onChangeEnd: (_) => vm.commitActiveBoard(),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.rose),
            onPressed: () => vm.deleteMediaItem(item.id),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomToolbar(
    BuildContext context,
    WhiteboardViewModel vm, {
    required bool compact,
  }) {
    return ClayCard(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: compact ? 5 : 6),
      borderRadius: 22,
      child: Row(
        children: [
          Expanded(
            child: _ToolButton(
              icon: Icons.open_with_rounded,
              label: 'Geser',
              active: vm.tool == WhiteboardTool.panTransform,
              onTap: () => vm.setTool(WhiteboardTool.panTransform),
            ),
          ),
          Expanded(
            child: _ToolButton(
              icon: Icons.brush_rounded,
              label: 'Gambar',
              active: vm.tool == WhiteboardTool.draw,
              onTap: () => vm.setTool(WhiteboardTool.draw),
            ),
          ),
          Expanded(
            child: _ToolButton(
              icon: Icons.auto_fix_normal_rounded,
              label: 'Hapus',
              active: vm.tool == WhiteboardTool.erase,
              onTap: () => vm.setTool(WhiteboardTool.erase),
            ),
          ),
          Expanded(
            child: _ToolButton(
              icon: Icons.text_fields_rounded,
              label: 'Teks',
              active: vm.tool == WhiteboardTool.addText,
              onTap: () => _showAddTextSheet(context, vm, position: _currentViewportCenter(context)),
            ),
          ),
          Expanded(
            child: _ToolButton(
              icon: Icons.perm_media_rounded,
              label: 'Media',
              active: false,
              onTap: () => _showMediaSheet(context),
            ),
          ),
          Expanded(
            child: _ColorSwatchToolButton(
              color: Color(vm.selectedTextId != null ? vm.activeTextBgColorValue : vm.activeColorValue),
              onTap: () => _showColorPopup(context, vm, focusTab: vm.selectedTextId != null ? 1 : 0),
            ),
          ),
          Expanded(
            child: _ToolButton(
              icon: Icons.undo_rounded,
              label: 'Undo',
              active: false,
              onTap: vm.undoLastStroke,
            ),
          ),
        ],
      ),
    );
  }

  void _showMediaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Tambah ke Papan',
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: Fib.f13,
          crossAxisSpacing: Fib.f13,
          childAspectRatio: 1.85,
          children: [
            _MediaChoiceCard(
              icon: Icons.image_rounded,
              label: 'Gambar',
              color: AppColors.primary,
              onTap: () {
                Navigator.pop(ctx);
                _pickAndInsertMedia('image');
              },
            ),
            _MediaChoiceCard(
              icon: Icons.videocam_rounded,
              label: 'Video',
              color: AppColors.violet,
              onTap: () {
                Navigator.pop(ctx);
                _pickAndInsertMedia('video');
              },
            ),
            _MediaChoiceCard(
              icon: Icons.mic_rounded,
              label: 'Voice Note',
              color: AppColors.rose,
              onTap: () {
                Navigator.pop(ctx);
                _startVoiceRecording();
              },
            ),
            _MediaChoiceCard(
              icon: Icons.audiotrack_rounded,
              label: 'File Audio',
              color: AppColors.emerald,
              onTap: () {
                Navigator.pop(ctx);
                _pickAndInsertMedia('audio');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showColorPopup(
    BuildContext context,
    WhiteboardViewModel vm, {
    int focusTab = 0, // 0 = Goresan | 1 = Teks
  }) {
    var tab = focusTab;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ListenableBuilder(
          listenable: vm,
          builder: (ctx, _) => ClaySheetFrame(
            title: 'Warna & Kuas',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (final entry in const [(0, 'Goresan Gambar'), (1, 'Teks & Sticky')])
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: entry.$1 == 0 ? 8 : 0),
                          child: GestureDetector(
                            onTap: () => setSheetState(() => tab = entry.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: tab == entry.$1 ? AppColors.accentGradient : null,
                                color: tab == entry.$1 ? null : AppColors.insetSurfaceOf(ctx),
                              ),
                              child: Center(
                                child: Text(
                                  entry.$2,
                                  style: AppTypography.body(
                                    ctx,
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                    color: tab == entry.$1 ? Colors.white : AppColors.secondaryTextOf(ctx),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Fib.f13),
                if (tab == 0) ...[
                  Text('Pilih Warna Kuas', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
                  const SizedBox(height: Fib.f8),
                  _BigPaletteGrid(
                    selectedValue: vm.activeColorValue,
                    onPick: (c) => vm.setColor(c),
                  ),
                  const SizedBox(height: Fib.f13),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Ketebalan Kuas', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
                      Text('${vm.strokeWidth.toStringAsFixed(1)} px', style: AppTypography.mono(ctx, size: 11)),
                    ],
                  ),
                  Slider(
                    value: vm.strokeWidth.clamp(2.0, 16.0),
                    min: 2.0,
                    max: 16.0,
                    onChanged: vm.setStrokeWidth,
                  ),
                  const SizedBox(height: Fib.f8),
                  NeumorphicButton(
                    minHeight: 44,
                    borderRadius: 14,
                    onTap: () {
                      vm.clearDrawing();
                      Navigator.pop(ctx);
                    },
                    child: Text(
                      'Bersihkan Semua Goresan',
                      style: AppTypography.body(ctx, size: 12.5, weight: FontWeight.w700, color: AppColors.rose),
                    ),
                  ),
                ] else ...[
                  Text('Warna Teks', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
                  const SizedBox(height: Fib.f8),
                  _BigPaletteGrid(
                    selectedValue: vm.activeTextColorValue,
                    onPick: (c) => vm.setTextColor(c),
                  ),
                  const SizedBox(height: Fib.f13),
                  Text('Warna Latar Sticky', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
                  const SizedBox(height: Fib.f8),
                  _BigPaletteGrid(
                    selectedValue: vm.activeTextBgColorValue & 0x00FFFFFF | 0xFF000000,
                    onPick: (c) => vm.setTextBgColor((c & 0x00FFFFFF) | 0xCC000000),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBoardOptionsSheet(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardNote board,
  ) {
    final nameCtrl = TextEditingController(text: board.title);
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Atur Papan',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClayTextField(
              controller: nameCtrl,
              labelText: 'Nama Papan',
            ),
            const SizedBox(height: Fib.f13),
            Text('Warna Logo Papan', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
            const SizedBox(height: Fib.f8),
            _BigPaletteGrid(
              selectedValue: board.iconColorValue,
              onPick: (c) async {
                await vm.updateBoardBranding(board.id, iconColorValue: c);
              },
            ),
            const SizedBox(height: Fib.f13),
            Row(
              children: [
                Expanded(
                  child: NeumorphicButton(
                    minHeight: 44,
                    borderRadius: 14,
                    onTap: () async {
                      final picked = await widget.deviceService?.pickBoardMedia('image');
                      if (picked != null && picked['localPath'] != null) {
                        await vm.updateBoardBranding(
                          board.id,
                          logoImagePath: picked['localPath'].toString(),
                        );
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Logo gambar papan diperbarui!')),
                        );
                      }
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_rounded, size: 17),
                        SizedBox(width: 6),
                        Text('Gambar Logo'),
                      ],
                    ),
                  ),
                ),
                if (board.logoImagePath.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  NeumorphicButton(
                    minHeight: 44,
                    borderRadius: 14,
                    onTap: () async {
                      await vm.updateBoardBranding(board.id, clearLogo: true);
                    },
                    child: const Icon(Icons.hide_image_outlined, size: 18),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Fib.f13),
            Row(
              children: [
                Expanded(
                  child: NeumorphicButton(
                    isPrimary: true,
                    minHeight: 48,
                    borderRadius: 14,
                    onTap: () async {
                      await vm.renameBoard(board.id, nameCtrl.text);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(
                      'Simpan Nama',
                      style: AppTypography.heading(ctx, size: 13.5, color: Colors.white),
                    ),
                  ),
                ),
                if (vm.boards.length > 1) ...[
                  const SizedBox(width: 8),
                  NeumorphicButton(
                    minHeight: 48,
                    borderRadius: 14,
                    color: AppColors.rose.withValues(alpha: 0.14),
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeleteBoard(context, vm, board);
                    },
                    child: const Icon(Icons.delete_rounded, color: AppColors.rose),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteBoard(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardNote board,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: 'Hapus Whiteboard?',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Papan "${board.title}" akan dihapus permanen.',
              style: AppTypography.body(ctx, size: 14, color: AppColors.secondaryTextOf(ctx)),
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
                      'Hapus',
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
      await vm.deleteBoardById(board.id);
      _loadedBoardId = null;
    }
  }

  void _showNewBoardDialog(BuildContext context, WhiteboardViewModel vm) {
    final ctrl = TextEditingController();
    var colorVal = vm.activeColorValue;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => ClaySheetFrame(
          title: 'Papan Whiteboard Baru',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayTextField(
                controller: ctrl,
                labelText: 'Judul Catatan',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f13),
              Text('Warna Logo', style: AppTypography.mono(ctx, size: 10.5, color: AppColors.mutedOf(ctx))),
              const SizedBox(height: Fib.f8),
              _BigPaletteGrid(
                selectedValue: colorVal,
                onPick: (c) => setSheetState(() => colorVal = c),
              ),
              const SizedBox(height: Fib.f13),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  await vm.createBoard(ctrl.text, iconColorValue: colorVal);
                  _loadedBoardId = null;
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  'Buat Whiteboard',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddTextSheet(
    BuildContext context,
    WhiteboardViewModel vm, {
    Offset position = const Offset(140, 220),
  }) {
    final ctrl = TextEditingController();
    var isSticky = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: 'Tambah Teks / Sticky Note',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayTextField(
                controller: ctrl,
                maxLines: 3,
                hintText: 'Tulis ide, jadwal, atau catatan bebas…',
                autofocus: true,
              ),
              const SizedBox(height: Fib.f8),
              SwitchListTile(
                value: isSticky,
                onChanged: (v) => setModalState(() => isSticky = v),
                title: Text('Gaya Sticky Card', style: AppTypography.body(ctx, size: 14)),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: Fib.f8),
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  await vm.addTextItem(
                    text: ctrl.text,
                    position: position,
                    isSticky: isSticky,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  'Tempel ke Whiteboard',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditTextSheet(
    BuildContext context,
    WhiteboardViewModel vm,
    WhiteboardTextItem item,
  ) {
    final ctrl = TextEditingController(text: item.text);
    var isSticky = item.isSticky;
    var textCol = item.colorValue;
    var bgCol = item.bgColorValue;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ClaySheetFrame(
          title: 'Edit Catatan',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayTextField(
                controller: ctrl,
                maxLines: 4,
                autofocus: true,
              ),
              SwitchListTile(
                value: isSticky,
                onChanged: (v) => setModalState(() => isSticky = v),
                title: Text('Gaya Sticky Card', style: AppTypography.body(ctx, size: 14)),
                contentPadding: EdgeInsets.zero,
              ),
              Text('Warna Teks', style: AppTypography.mono(ctx, size: 10, color: AppColors.mutedOf(ctx))),
              const SizedBox(height: 6),
              _BigPaletteGrid(
                selectedValue: textCol,
                onPick: (c) => setModalState(() => textCol = c),
              ),
              const SizedBox(height: 10),
              if (isSticky) ...[
                Text('Latar Sticky', style: AppTypography.mono(ctx, size: 10, color: AppColors.mutedOf(ctx))),
                const SizedBox(height: 6),
                _BigPaletteGrid(
                  selectedValue: bgCol | 0xFF000000,
                  onPick: (c) => setModalState(() => bgCol = (c & 0x00FFFFFF) | 0xCC000000),
                ),
                const SizedBox(height: 10),
              ],
              NeumorphicButton(
                isPrimary: true,
                minHeight: ThumbRule.comfortable,
                borderRadius: 16,
                onTap: () async {
                  await vm.updateTextContent(
                    item.id,
                    text: ctrl.text,
                    isSticky: isSticky,
                    colorValue: textCol,
                    bgColorValue: bgCol,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  'Simpan Perubahan',
                  style: AppTypography.heading(ctx, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllBoardsPopup(BuildContext context, WhiteboardViewModel vm) {
    final searchCtrl = TextEditingController();
    var query = '';
    var sortMode = 'updated';

    String fmtIso(String iso) {
      final dt = DateTime.tryParse(iso)?.toLocal();
      if (dt == null) return '';
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '${AppFormatters.indonesianDate(dt)} $hh:$mm';
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = query.trim().toLowerCase();
          final filtered = vm.boards.where((b) {
            if (q.isEmpty) return true;
            return b.title.toLowerCase().contains(q) ||
                b.texts.any((t) => t.text.toLowerCase().contains(q));
          }).toList();

          filtered.sort((a, b) {
            switch (sortMode) {
              case 'az':
                return a.title.toLowerCase().compareTo(b.title.toLowerCase());
              case 'za':
                return b.title.toLowerCase().compareTo(a.title.toLowerCase());
              case 'created':
                return b.createdAt.compareTo(a.createdAt);
              case 'updated':
              default:
                return b.updatedAt.compareTo(a.updatedAt);
            }
          });

          return ClaySheetFrame(
            title: 'Semua Papan Ide (${vm.boards.length})',
            trailing: TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _showNewBoardDialog(context, vm);
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Papan Baru'),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClayTextField(
                  controller: searchCtrl,
                  labelText: 'Cari judul atau isi papan ide...',
                  onChanged: (v) => setModalState(() => query = v),
                ),
                const SizedBox(height: Fib.f13),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final opt in const [
                        ('updated', 'Terakhir Diupdate'),
                        ('created', 'Waktu Dibuat'),
                        ('az', 'A - Z'),
                        ('za', 'Z - A'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: Fib.f8),
                          child: GestureDetector(
                            onTap: () => setModalState(() => sortMode = opt.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: sortMode == opt.$1 ? AppColors.accentGradient : null,
                                color: sortMode == opt.$1 ? null : AppColors.insetSurfaceOf(ctx),
                              ),
                              child: Center(
                                child: Text(
                                  opt.$2,
                                  style: AppTypography.body(
                                    ctx,
                                    size: 11.5,
                                    weight: sortMode == opt.$1 ? FontWeight.w700 : FontWeight.w600,
                                    color: sortMode == opt.$1 ? Colors.white : AppColors.secondaryTextOf(ctx),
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
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.44),
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: Fib.f21),
                          child: Center(
                            child: Text(
                              'Tidak ada papan ide yang cocok.',
                              style: AppTypography.body(ctx, size: 13, color: AppColors.mutedOf(ctx)),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final item = filtered[i];
                            final isCurrent = item.id == vm.activeBoard?.id;
                            return ClayCard(
                              margin: const EdgeInsets.only(bottom: Fib.f8),
                              padding: const EdgeInsets.all(Fib.f13),
                              borderRadius: 16,
                              accented: isCurrent,
                              onTap: () {
                                _persistCurrentViewport();
                                vm.selectBoardById(item.id);
                                Navigator.pop(ctx);
                              },
                              child: Row(
                                children: [
                                  _buildBoardLogo(item, size: 36, active: isCurrent),
                                  const SizedBox(width: Fib.f13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: AppTypography.heading(ctx, size: 14),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${item.strokes.length} goresan • ${item.texts.length} teks • ${item.mediaItems.length} media • ${fmtIso(sortMode == "created" ? item.createdAt : item.updatedAt)}',
                                          style: AppTypography.mono(
                                            ctx,
                                            size: 9.5,
                                            color: AppColors.mutedOf(ctx),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: Icon(Icons.more_vert_rounded, size: 18, color: AppColors.mutedOf(ctx)),
                                    onSelected: (action) {
                                      Navigator.pop(ctx);
                                      if (action == 'edit') {
                                        _showBoardOptionsSheet(context, vm, item);
                                      } else if (action == 'delete') {
                                        _confirmDeleteBoard(context, vm, item);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(value: 'edit', child: Text('Ganti Nama / Logo')),
                                      if (vm.boards.length > 1)
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Hapus Papan', style: TextStyle(color: AppColors.rose)),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FloatingEdgePill extends StatelessWidget {
  const _FloatingEdgePill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context).withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairlineOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _IdleActionChip extends StatelessWidget {
  const _IdleActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairlineOf(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.accentInkOf(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.mono(
                context,
                size: 10,
                color: AppColors.accentInkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorSwatchToolButton extends StatelessWidget {
  const _ColorSwatchToolButton({required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 6),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Warna',
                style: AppTypography.body(context, size: 9.5, weight: FontWeight.w600),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigPaletteGrid extends StatelessWidget {
  const _BigPaletteGrid({required this.selectedValue, required this.onPick});
  final int selectedValue;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in WhiteboardViewModel.paletteColors)
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onPick(c);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: Border.all(
                  color: c == selectedValue ? AppColors.primaryLight : Colors.white24,
                  width: c == selectedValue ? 3.2 : 1.2,
                ),
                boxShadow: c == selectedValue
                    ? [
                        BoxShadow(
                          color: Color(c).withValues(alpha: 0.50),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: c == selectedValue
                  ? Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Color(c).computeLuminance() > 0.65 ? Colors.black : Colors.white,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}

class _MediaChoiceCard extends StatelessWidget {
  const _MediaChoiceCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: color.withValues(alpha: 0.16),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              style: AppTypography.heading(context, size: 13.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FreeTransformMediaNode extends StatefulWidget {
  const _FreeTransformMediaNode({
    super.key,
    required this.item,
    required this.selected,
    required this.interactive,
    required this.isPlayingAudio,
    required this.audioProgress,
    required this.canvasScaleGetter,
    required this.onSelect,
    required this.onTapMedia,
    required this.onTransformStart,
    required this.onTransform,
    required this.onTransformEnd,
  });

  final WhiteboardMediaItem item;
  final bool selected;
  final bool interactive;
  final bool isPlayingAudio;
  final double audioProgress;
  final double Function() canvasScaleGetter;
  final VoidCallback onSelect;
  final VoidCallback onTapMedia;
  final VoidCallback onTransformStart;
  final void Function({double? x, double? y, double? scale, double? rotation}) onTransform;
  final VoidCallback onTransformEnd;

  @override
  State<_FreeTransformMediaNode> createState() => _FreeTransformMediaNodeState();
}

class _FreeTransformMediaNodeState extends State<_FreeTransformMediaNode> {
  double _baseScale = 1.0;
  double _baseRotation = 0.0;
  Offset _lastFocal = Offset.zero;

  String _fmtDur(int ms) {
    final s = (ms / 1000).round();
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Positioned(
      left: item.x,
      top: item.y,
      child: GestureDetector(
        onTap: () {
          widget.onSelect();
          if (item.kind == 'audio') widget.onTapMedia();
        },
        onDoubleTap: widget.onTapMedia,
        onScaleStart: widget.interactive
            ? (details) {
                widget.onTransformStart();
                widget.onSelect();
                _baseScale = item.scale;
                _baseRotation = item.rotation;
                _lastFocal = details.focalPoint;
              }
            : null,
        onScaleUpdate: widget.interactive
            ? (details) {
                final zoom = widget.canvasScaleGetter().clamp(0.25, 4.0);
                final delta = (details.focalPoint - _lastFocal) / zoom;
                _lastFocal = details.focalPoint;
                widget.onTransform(
                  x: (item.x + delta.dx).clamp(0.0, 2250.0),
                  y: (item.y + delta.dy).clamp(0.0, 2250.0),
                  scale: details.pointerCount > 1 ? _baseScale * details.scale : null,
                  rotation: details.pointerCount > 1 ? _baseRotation + details.rotation : null,
                );
              }
            : null,
        onScaleEnd: widget.interactive ? (_) => widget.onTransformEnd() : null,
        child: Transform.rotate(
          angle: item.rotation,
          child: Transform.scale(
            scale: item.scale,
            child: Container(
              width: item.width,
              height: item.height,
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: widget.selected ? AppColors.primary : Colors.white.withValues(alpha: 0.25),
                  width: widget.selected ? 2.4 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: item.kind == 'image'
                  ? (File(item.localPath).existsSync()
                      ? Image.file(File(item.localPath), fit: BoxFit.cover)
                      : const Center(child: Icon(Icons.broken_image_rounded, size: 36)))
                  : item.kind == 'video'
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            if (item.thumbnailPath.isNotEmpty && File(item.thumbnailPath).existsSync())
                              Image.file(File(item.thumbnailPath), fit: BoxFit.cover)
                            else
                              Container(color: AppColors.darkSurface2),
                            Container(color: Colors.black.withValues(alpha: 0.28)),
                            Center(
                              child: GestureDetector(
                                onTap: widget.onTapMedia,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.65),
                                    border: Border.all(color: Colors.white70, width: 1.5),
                                  ),
                                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                                ),
                              ),
                            ),
                            if (item.durationMs > 0)
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _fmtDur(item.durationMs),
                                    style: AppTypography.mono(context, size: 9.5, color: Colors.white),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppColors.accentGradient,
                                ),
                                child: Icon(
                                  widget.isPlayingAudio ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label.isEmpty ? 'Voice Note' : item.label,
                                      style: AppTypography.heading(context, size: 12.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 5),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(
                                        value: widget.isPlayingAudio ? widget.audioProgress : 0,
                                        minHeight: 4,
                                        backgroundColor: AppColors.hairlineOf(context),
                                        valueColor: const AlwaysStoppedAnimation(AppColors.primaryLight),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _fmtDur(item.durationMs),
                                      style: AppTypography.mono(context, size: 9.5, color: AppColors.mutedOf(context)),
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
      ),
    );
  }
}

class _FreeTransformTextNode extends StatefulWidget {
  const _FreeTransformTextNode({
    super.key,
    required this.item,
    required this.selected,
    required this.interactive,
    required this.canvasScaleGetter,
    required this.onSelect,
    required this.onEdit,
    required this.onTransformStart,
    required this.onTransform,
    required this.onTransformEnd,
  });

  final WhiteboardTextItem item;
  final bool selected;
  final bool interactive;
  final double Function() canvasScaleGetter;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onTransformStart;
  final void Function({double? x, double? y, double? scale, double? rotation}) onTransform;
  final VoidCallback onTransformEnd;

  @override
  State<_FreeTransformTextNode> createState() => _FreeTransformTextNodeState();
}

class _FreeTransformTextNodeState extends State<_FreeTransformTextNode> {
  double _baseScale = 1.0;
  double _baseRotation = 0.0;
  Offset _lastFocal = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Positioned(
      left: item.x,
      top: item.y,
      child: GestureDetector(
        onTap: widget.onSelect,
        onDoubleTap: widget.onEdit,
        onScaleStart: widget.interactive
            ? (details) {
                widget.onTransformStart();
                widget.onSelect();
                _baseScale = item.scale;
                _baseRotation = item.rotation;
                _lastFocal = details.focalPoint;
              }
            : null,
        onScaleUpdate: widget.interactive
            ? (details) {
                final zoom = widget.canvasScaleGetter().clamp(0.25, 4.0);
                final delta = (details.focalPoint - _lastFocal) / zoom;
                _lastFocal = details.focalPoint;
                widget.onTransform(
                  x: (item.x + delta.dx).clamp(0.0, 2250.0),
                  y: (item.y + delta.dy).clamp(0.0, 2250.0),
                  scale: details.pointerCount > 1 ? _baseScale * details.scale : null,
                  rotation: details.pointerCount > 1 ? _baseRotation + details.rotation : null,
                );
              }
            : null,
        onScaleEnd: widget.interactive ? (_) => widget.onTransformEnd() : null,
        child: Transform.rotate(
          angle: item.rotation,
          child: Transform.scale(
            scale: item.scale,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 230, minWidth: 90),
              padding: const EdgeInsets.all(Fib.f13),
              decoration: BoxDecoration(
                color: item.isSticky ? Color(item.bgColorValue) : Colors.transparent,
                borderRadius: BorderRadius.circular(Fib.f21),
                border: Border.all(
                  color: widget.selected
                      ? AppColors.primary
                      : (item.isSticky ? Colors.white.withValues(alpha: 0.35) : Colors.transparent),
                  width: widget.selected ? 2.2 : 1.0,
                ),
                boxShadow: item.isSticky
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 14,
                          offset: const Offset(4, 6),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                item.text,
                style: AppTypography.body(
                  context,
                  size: item.fontSize,
                  weight: FontWeight.w600,
                  color: Color(item.colorValue),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhiteboardCanvasPainter extends CustomPainter {
  const _WhiteboardCanvasPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeColor,
    required this.activeWidth,
    required this.isErasing,
    required this.isDark,
  });

  final List<WhiteboardStroke> strokes;
  final List<Offset> activePoints;
  final Color activeColor;
  final double activeWidth;
  final bool isErasing;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : AppColors.lightShadowTint.withValues(alpha: 0.22)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const step = 42.0;
    final pts = <Offset>[];
    for (double x = step; x < size.width; x += step) {
      for (double y = step; y < size.height; y += step) {
        pts.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, pts, dotPaint);

    canvas.saveLayer(Offset.zero & size, Paint());
    for (final s in strokes) {
      _drawStroke(
        canvas,
        s.points,
        s.isEraser ? Colors.transparent : Color(s.colorValue),
        s.strokeWidth,
        s.isEraser,
      );
    }
    if (activePoints.isNotEmpty) {
      _drawStroke(
        canvas,
        activePoints,
        isErasing ? Colors.transparent : activeColor,
        activeWidth,
        isErasing,
      );
    }
    canvas.restore();
  }

  void _drawStroke(
    Canvas canvas,
    List<Offset> pts,
    Color color,
    double width,
    bool erase,
  ) {
    if (pts.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..blendMode = erase ? BlendMode.clear : BlendMode.srcOver;

    if (pts.length == 1) {
      canvas.drawCircle(pts.first, width / 2, paint..style = PaintingStyle.fill);
      return;
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WhiteboardCanvasPainter oldDelegate) =>
      !listEquals(oldDelegate.strokes, strokes) ||
      !listEquals(oldDelegate.activePoints, activePoints) ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.activeWidth != activeWidth ||
      oldDelegate.isErasing != isErasing ||
      oldDelegate.isDark != isDark;
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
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
    final color = active ? Colors.white : AppColors.textOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Fib.f13),
          gradient: active ? AppColors.accentGradient : null,
          color: active ? null : Colors.transparent,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.body(
                  context,
                  size: 9.5,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
