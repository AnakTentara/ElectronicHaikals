import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:e_haikals/data/models/relation_models.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/markdown_text.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/relation/relation_view_model.dart';

class RelationChatPage extends StatefulWidget {
  const RelationChatPage({
    super.key,
    required this.viewModel,
    this.deviceService,
  });

  final RelationViewModel viewModel;
  final AndroidDeviceService? deviceService;

  @override
  State<RelationChatPage> createState() => _RelationChatPageState();
}

class _RelationChatPageState extends State<RelationChatPage> {
  static const int _maxAttachments = 4;
  static const int _maxMediaBytes = 16 * 1024 * 1024;

  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _hasDraft = false;
  bool _preparingMedia = false;
  String? _busyReorgKey;
  List<RelationMediaAttachment> _pendingMedia = const [];

  // Voice Note recording state
  bool _isRecordingVn = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  // Audio / VN playback state
  String? _playingAudioKey;
  bool _audioPlaying = false;
  int _audioPosMs = 0;
  int _audioDurMs = 0;
  Timer? _audioPollTimer;

  @override
  void initState() {
    super.initState();
    _inputCtrl.addListener(_onDraftChanged);
    // Default selalu buat session baru saat mengetuk "Tanyakan"
    widget.viewModel.startNewSessionDraft();
    widget.viewModel.loadSessions();
  }

  void _onDraftChanged() {
    final next = _inputCtrl.text.trim().isNotEmpty;
    if (next != _hasDraft && mounted) {
      setState(() => _hasDraft = next);
    }
  }

  @override
  void dispose() {
    _inputCtrl.removeListener(_onDraftChanged);
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _recordTimer?.cancel();
    _audioPollTimer?.cancel();
    if (_isRecordingVn) {
      widget.deviceService?.cancelAudioRecording();
    }
    if (_playingAudioKey != null) {
      widget.deviceService?.stopAudio();
    }
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _scrollToBottom() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 180,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    final attachments = List<RelationMediaAttachment>.from(_pendingMedia);
    if ((text.isEmpty && attachments.isEmpty) || widget.viewModel.sending) return;
    _inputCtrl.clear();
    setState(() {
      _pendingMedia = const [];
      _hasDraft = false;
    });
    final ok = await widget.viewModel.sendMessage(text, media: attachments);
    if (!ok && mounted) {
      setState(() {
        if (_inputCtrl.text.trim().isEmpty && text.isNotEmpty) {
          _inputCtrl.text = text;
        }
        if (_pendingMedia.isEmpty && attachments.isNotEmpty) {
          _pendingMedia = attachments;
        }
        _hasDraft = _inputCtrl.text.trim().isNotEmpty;
      });
    }
    _scrollToBottom();
  }

  Future<void> _capturePhoto() async {
    final svc = widget.deviceService;
    if (svc == null) {
      _showSnack('Kamera hanya tersedia di perangkat Android.');
      return;
    }
    if (_pendingMedia.length >= _maxAttachments) {
      _showSnack('Maksimal $_maxAttachments lampiran per pesan.');
      return;
    }
    setState(() => _preparingMedia = true);
    try {
      final picked = await svc.capturePhoto();
      if (picked == null) return;
      final localPath = (picked['localPath'] ?? '').toString();
      final fileName = (picked['fileName'] ?? 'kamera.jpg').toString();
      final att = await _encodeLocalMedia(
        kind: 'image',
        localPath: localPath,
        fileName: fileName,
        rawMime: 'image/jpeg',
      );
      if (att != null && mounted) {
        setState(() => _pendingMedia = [..._pendingMedia, att]);
      }
    } finally {
      if (mounted) setState(() => _preparingMedia = false);
    }
  }

  Future<void> _seekAudio(int targetMs) async {
    final ok = await widget.deviceService?.seekAudio(targetMs);
    if (ok == true && mounted) {
      setState(() => _audioPosMs = targetMs);
    }
  }

  String _mimeFromFileName(String kind, String fileName, String rawMime) {
    if (rawMime.isNotEmpty) return rawMime;
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    if (kind == 'image') {
      if (ext == 'png') return 'image/png';
      if (ext == 'webp') return 'image/webp';
      return 'image/jpeg';
    }
    if (kind == 'video') {
      if (ext == 'mov') return 'video/quicktime';
      if (ext == 'webm') return 'video/webm';
      return 'video/mp4';
    }
    if (kind == 'audio' || kind == 'vn') {
      if (ext == 'mp3') return 'audio/mp3';
      if (ext == 'wav') return 'audio/wav';
      if (ext == 'ogg') return 'audio/ogg';
      if (ext == 'aac') return 'audio/aac';
      return 'audio/mp4';
    }
    const map = {
      'pdf': 'application/pdf',
      'txt': 'text/plain',
      'md': 'text/markdown',
      'csv': 'text/csv',
      'json': 'application/json',
      'xml': 'application/xml',
      'log': 'text/plain',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'zip': 'application/zip',
      'rar': 'application/vnd.rar',
      '7z': 'application/x-7z-compressed',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  Future<RelationMediaAttachment?> _encodeLocalMedia({
    required String kind,
    required String localPath,
    required String fileName,
    String rawMime = '',
    int durationMs = 0,
    String thumbnailPath = '',
  }) async {
    final file = File(localPath);
    if (!file.existsSync()) {
      _showSnack('File tidak ditemukan di perangkat.');
      return null;
    }

    String b64;
    String mimeType = _mimeFromFileName(kind, fileName, rawMime);
    int sizeBytes;

    if (kind == 'image' && widget.deviceService != null) {
      final compressed = await widget.deviceService!.compressImageToBase64(
        localPath,
        maxDim: 1440,
        quality: 82,
      );
      if (compressed != null && (compressed['base64']?.toString().isNotEmpty ?? false)) {
        b64 = compressed['base64'].toString();
        mimeType = compressed['mimeType']?.toString() ?? 'image/jpeg';
        sizeBytes = (compressed['sizeBytes'] as num?)?.toInt() ?? ((b64.length * 3) ~/ 4);
      } else {
        final bytes = await file.readAsBytes();
        if (bytes.length > _maxMediaBytes) {
          _showSnack('Ukuran foto melebihi batas 16 MB.');
          return null;
        }
        sizeBytes = bytes.length;
        b64 = base64Encode(bytes);
      }
    } else {
      final len = await file.length();
      if (len <= 0) {
        _showSnack('File kosong.');
        return null;
      }
      if (len > _maxMediaBytes) {
        _showSnack('Ukuran "$fileName" melebihi batas 16 MB.');
        return null;
      }
      final bytes = await file.readAsBytes();
      sizeBytes = bytes.length;
      b64 = base64Encode(bytes);
    }

    return RelationMediaAttachment(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      durationMs: durationMs,
      localPath: localPath,
      thumbnailPath: thumbnailPath,
      base64Data: b64,
    );
  }

  Future<void> _pickAttachment(String kind) async {
    final svc = widget.deviceService;
    if (svc == null) {
      _showSnack('Pemilih media hanya tersedia di perangkat Android.');
      return;
    }
    if (_pendingMedia.length >= _maxAttachments) {
      _showSnack('Maksimal $_maxAttachments lampiran per pesan.');
      return;
    }
    setState(() => _preparingMedia = true);
    try {
      final picked = await svc.pickBoardMedia(kind);
      if (picked == null) return;
      final localPath = (picked['localPath'] ?? '').toString();
      final fileName = (picked['fileName'] ?? kind).toString();
      final rawMime = (picked['mimeType'] ?? '').toString();
      final durMs = (picked['durationMs'] as num?)?.toInt() ?? 0;
      final thumbPath = (picked['thumbnailPath'] ?? '').toString();
      final att = await _encodeLocalMedia(
        kind: kind,
        localPath: localPath,
        fileName: fileName,
        rawMime: rawMime,
        durationMs: durMs,
        thumbnailPath: thumbPath,
      );
      if (att != null && mounted) {
        setState(() => _pendingMedia = [..._pendingMedia, att]);
      }
    } finally {
      if (mounted) setState(() => _preparingMedia = false);
    }
  }

  Future<void> _startVnRecording() async {
    final svc = widget.deviceService;
    if (svc == null) {
      _showSnack('Perekam Voice Note hanya tersedia di perangkat Android.');
      return;
    }
    var granted = await svc.hasAudioPermission();
    if (!granted) {
      granted = await svc.requestAudioPermission();
    }
    if (!granted) {
      _showSnack('Izin mikrofon diperlukan untuk merekam Voice Note.');
      return;
    }
    if (_playingAudioKey != null) {
      await svc.stopAudio();
      _audioPollTimer?.cancel();
      if (mounted) {
        setState(() {
          _playingAudioKey = null;
          _audioPlaying = false;
        });
      }
    }
    final res = await svc.startAudioRecording();
    if (res['ok'] != true) {
      _showSnack(res['error']?.toString() ?? 'Gagal memulai rekaman.');
      return;
    }
    HapticFeedback.mediumImpact();
    _recordTimer?.cancel();
    if (mounted) {
      setState(() {
        _isRecordingVn = true;
        _recordSeconds = 0;
      });
    }
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isRecordingVn) {
        setState(() => _recordSeconds += 1);
      }
    });
  }

  Future<void> _cancelVnRecording() async {
    _recordTimer?.cancel();
    await widget.deviceService?.cancelAudioRecording();
    if (mounted) {
      setState(() {
        _isRecordingVn = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopAndSendVn({required bool sendImmediately}) async {
    _recordTimer?.cancel();
    final svc = widget.deviceService;
    if (mounted) setState(() => _isRecordingVn = false);
    final res = await svc?.stopAudioRecording();
    if (res == null) {
      _showSnack('Rekaman terlalu singkat.');
      return;
    }
    final localPath = (res['localPath'] ?? '').toString();
    final durMs = (res['durationMs'] as num?)?.toInt() ?? (_recordSeconds * 1000);
    setState(() => _preparingMedia = true);
    RelationMediaAttachment? att;
    try {
      att = await _encodeLocalMedia(
        kind: 'vn',
        localPath: localPath,
        fileName: 'Voice Note.m4a',
        rawMime: 'audio/mp4',
        durationMs: durMs,
      );
    } finally {
      if (mounted) setState(() => _preparingMedia = false);
    }
    if (att == null || !mounted) return;
    final readyAtt = att;
    if (sendImmediately) {
      final draft = _inputCtrl.text.trim();
      final combined = [..._pendingMedia, readyAtt];
      _inputCtrl.clear();
      setState(() {
        _pendingMedia = const [];
        _hasDraft = false;
      });
      await widget.viewModel.sendMessage(draft, media: combined);
      _scrollToBottom();
    } else {
      setState(() => _pendingMedia = [..._pendingMedia, readyAtt]);
    }
  }

  void _openAttachSheet() {
    final localTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Theme(
        data: localTheme,
        child: ClaySheetFrame(
          title: 'Tambah Lampiran',
          child: Wrap(
            spacing: Fib.f13,
            runSpacing: Fib.f13,
            children: [
              _AttachOptionTile(
                icon: Icons.camera_alt_rounded,
                label: 'Kamera',
                color: const Color(0xFF0EA5E9),
                onTap: () {
                  Navigator.pop(ctx);
                  _capturePhoto();
                },
              ),
              _AttachOptionTile(
                icon: Icons.photo_rounded,
                label: 'Foto',
                color: AppColors.primaryLight,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAttachment('image');
                },
              ),
              _AttachOptionTile(
                icon: Icons.videocam_rounded,
                label: 'Video',
                color: const Color(0xFF8B5CF6),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAttachment('video');
                },
              ),
              _AttachOptionTile(
                icon: Icons.audiotrack_rounded,
                label: 'Audio',
                color: AppColors.emerald,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAttachment('audio');
                },
              ),
              _AttachOptionTile(
                icon: Icons.mic_rounded,
                label: 'Voice Note',
                color: AppColors.rose,
                onTap: () {
                  Navigator.pop(ctx);
                  _startVnRecording();
                },
              ),
              _AttachOptionTile(
                icon: Icons.insert_drive_file_rounded,
                label: 'File Lain',
                color: AppColors.amber,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAttachment('file');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleAudioPlayback(RelationMediaAttachment item) async {
    final svc = widget.deviceService;
    if (svc == null) {
      _showSnack('Pemutar audio hanya tersedia di perangkat Android.');
      return;
    }
    final key = item.id.isNotEmpty ? item.id : item.url;
    if (_playingAudioKey == key && _audioPlaying) {
      await svc.pauseAudio();
      if (mounted) setState(() => _audioPlaying = false);
      return;
    }

    final localPath = await widget.viewModel.downloadMediaToCache(item);
    if (localPath == null) {
      _showSnack('File audio belum tersedia.');
      return;
    }
    final ok = await svc.playAudioFile(localPath);
    if (!ok) {
      _showSnack('Gagal memutar audio.');
      return;
    }
    _audioPollTimer?.cancel();
    if (mounted) {
      setState(() {
        _playingAudioKey = key;
        _audioPlaying = true;
        _audioDurMs = item.durationMs;
      });
    }
    _audioPollTimer = Timer.periodic(const Duration(milliseconds: 250), (_) async {
      final st = await svc.getAudioStatus();
      if (!mounted) return;
      final playing = st['playing'] == true;
      final paused = st['paused'] == true;
      final pos = (st['positionMs'] as num?)?.toInt() ?? 0;
      final dur = (st['durationMs'] as num?)?.toInt() ?? item.durationMs;
      setState(() {
        _audioPlaying = playing;
        _audioPosMs = pos;
        if (dur > 0) _audioDurMs = dur;
        if (!playing && !paused) {
          _playingAudioKey = null;
          _audioPosMs = 0;
          _audioPollTimer?.cancel();
        }
      });
    });
  }

  Future<void> _openVideo(RelationMediaAttachment item) async {
    final svc = widget.deviceService;
    if (svc == null) return;
    final path = await widget.viewModel.downloadMediaToCache(item);
    if (path == null) {
      _showSnack('Video belum tersedia.');
      return;
    }
    final ok = await svc.openVideoPlayer(path);
    if (!ok) _showSnack('Tidak ada pemutar video tersedia.');
  }

  Future<void> _openOtherFile(RelationMediaAttachment item) async {
    final svc = widget.deviceService;
    if (svc == null) return;
    final path = await widget.viewModel.downloadMediaToCache(item);
    if (path == null) {
      _showSnack('File belum tersedia.');
      return;
    }
    final ok = await svc.openLocalFile(path, mimeType: item.mimeType);
    if (!ok) _showSnack('Tidak ada aplikasi untuk membuka "${item.fileName}".');
  }

  void _openImagePreview(RelationMediaAttachment item) {
    final localTheme = Theme.of(context);
    final hasLocal = item.localPath.isNotEmpty && File(item.localPath).existsSync();
    final remoteUrl = widget.viewModel.resolveMediaUrl(item.url);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (ctx) => Theme(
        data: localTheme,
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  InteractiveViewer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: hasLocal
                          ? Image.file(File(item.localPath), fit: BoxFit.contain)
                          : Image.network(
                              remoteUrl,
                              headers: widget.viewModel.mediaAuthHeaders(),
                              fit: BoxFit.contain,
                            ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openSessionsSheet() {
    final vm = widget.viewModel;
    final localTheme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Theme(
        data: localTheme,
        child: ClaySheetFrame(
          title: 'Sesi Percakapan AI',
          child: ListenableBuilder(
            listenable: vm,
            builder: (sheetCtx, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NeumorphicButton(
                  isPrimary: true,
                  minHeight: 48,
                  borderRadius: 14,
                  onTap: () {
                    vm.startNewSessionDraft();
                    Navigator.pop(ctx);
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_comment_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: Fib.f8),
                      Text(
                        'Mulai Sesi Baru',
                        style: AppTypography.heading(sheetCtx, size: 13.5, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Fib.f13),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: vm.sessions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: Fib.f21),
                          child: Text(
                            'Belum ada riwayat sesi tersimpan.',
                            style: AppTypography.body(sheetCtx, size: 12.5, color: AppColors.mutedOf(sheetCtx)),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: vm.sessions.length,
                          separatorBuilder: (_, __) => const SizedBox(height: Fib.f8),
                          itemBuilder: (itemCtx, i) {
                            final s = vm.sessions[i];
                            final active = vm.activeSessionId == s.id;
                            return ClayCard(
                              accented: active,
                              padding: const EdgeInsets.all(Fib.f13),
                              borderRadius: 14,
                              onTap: () {
                                Navigator.pop(ctx);
                                vm.openSession(s.id);
                              },
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.forum_rounded,
                                    size: 18,
                                    color: active ? AppColors.accentInkOf(itemCtx) : AppColors.mutedOf(itemCtx),
                                  ),
                                  const SizedBox(width: Fib.f13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.title,
                                          style: AppTypography.heading(itemCtx, size: 13.5),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${s.totalMessages} pesan${s.moodTag.isNotEmpty ? ' • ${s.moodTag}' : ''}',
                                          style: AppTypography.mono(
                                            itemCtx,
                                            size: 10,
                                            color: AppColors.mutedOf(itemCtx),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Hapus sesi',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppColors.rose.withValues(alpha: 0.85),
                                    ),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: itemCtx,
                                        builder: (dCtx) => Theme(
                                          data: localTheme,
                                          child: AlertDialog(
                                            title: const Text('Hapus Sesi?'),
                                            content: Text('Sesi "${s.title}" beserta lampiran yang tidak dipakai sesi lain akan dihapus.'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(dCtx, false),
                                                child: const Text('Batal'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(dCtx, true),
                                                child: const Text('Hapus', style: TextStyle(color: AppColors.rose)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                      if (confirm == true) {
                                        final ok = await vm.deleteSession(s.id);
                                        if (!ok && mounted) _showSnack('Gagal menghapus sesi.');
                                      }
                                    },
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
      ),
    );
  }

  String _formatClock(int totalSec) {
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final muted = AppColors.mutedOf(context);
    final showSendIcon = _hasDraft || _pendingMedia.isNotEmpty;

    return Scaffold(
      body: AuroraMeshBackground(
        animate: false,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, Fib.f8),
                child: Row(
                  children: [
                    NeumorphicButton(
                      minHeight: 42,
                      borderRadius: 14,
                      padding: const EdgeInsets.all(8),
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(Icons.arrow_back_rounded, size: 20),
                    ),
                    const SizedBox(width: Fib.f13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tanyakan AI',
                            style: AppTypography.heading(context, size: 18, weight: FontWeight.w800),
                          ),
                          ListenableBuilder(
                            listenable: vm,
                            builder: (context, _) => Text(
                              'gemini-helium • ${vm.lastContextSlots}/25 slot${vm.pool != null ? ' • ${vm.pool!.totalRpdRemaining} RPD' : ''}',
                              style: AppTypography.mono(context, size: 9.5, color: muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    NeumorphicButton(
                      minHeight: 42,
                      borderRadius: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      onTap: _openSessionsSheet,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.history_rounded, size: 18),
                          const SizedBox(width: 4),
                          Text('Sesi', style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Chat stream
              Expanded(
                child: ListenableBuilder(
                  listenable: vm,
                  builder: (context, _) {
                    return ListView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f8, Fib.f13, Fib.f13),
                      children: [
                        if (vm.activeSummaryText != null && vm.activeSummaryText!.isNotEmpty) ...[
                          ClayCard(
                            padding: const EdgeInsets.all(Fib.f13),
                            borderRadius: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MEMORI RINGKASAN (SLOT 1/25)',
                                  style: AppTypography.mono(context, size: 9.5, color: AppColors.accentInkOf(context)),
                                ),
                                const SizedBox(height: 4),
                                AppMarkdownText(
                                  vm.activeSummaryText!,
                                  style: AppTypography.body(context, size: 11.5, color: muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: Fib.f13),
                        ],
                        if (vm.messages.isEmpty)
                          ClayCard(
                            accented: true,
                            padding: const EdgeInsets.all(Fib.f21),
                            borderRadius: 21,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Anti-Halusinasi • Berbasis Aturanmu',
                                  style: AppTypography.heading(context, size: 15.5),
                                ),
                                const SizedBox(height: Fib.f8),
                                Text(
                                  'Ceritakan situasinya lewat teks, foto, video, audio, Voice Note, atau file (PDF/TXT/dll.). AI akan membaca profil & aturanmu sebelum menganalisa.',
                                  style: AppTypography.body(context, size: 12.5, color: muted),
                                ),
                                const SizedBox(height: Fib.f13),
                                Wrap(
                                  spacing: Fib.f8,
                                  runSpacing: Fib.f8,
                                  children: [
                                    for (final q in const [
                                      'Coba koreksi & rapikan tree aturan kita',
                                      'Dia ngambek nih karena aku marahin',
                                      'Lagi jalan, aku mau beliin dia sesuatu',
                                      'Dia diem aja tapi tadi bilang capek',
                                    ])
                                      ActionChip(
                                        label: Text(q, style: AppTypography.body(context, size: 11)),
                                        onPressed: () {
                                          _inputCtrl.text = q;
                                          _send();
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        for (final msg in vm.messages) ...[
                          const SizedBox(height: Fib.f8),
                          _MessageBubble(
                            msg: msg,
                            busyReorgKey: _busyReorgKey,
                            resolveMediaUrl: vm.resolveMediaUrl,
                            mediaHeaders: vm.mediaAuthHeaders(),
                            playingAudioKey: _playingAudioKey,
                            audioPlaying: _audioPlaying,
                            audioPosMs: _audioPosMs,
                            audioDurMs: _audioDurMs,
                            onTapImage: _openImagePreview,
                            onTapVideo: _openVideo,
                            onToggleAudio: _toggleAudioPlayback,
                            onSeekAudio: _seekAudio,
                            onTapFile: _openOtherFile,
                            onApproveRule: (proposal) async {
                              final messenger = ScaffoldMessenger.of(context);
                              final txt =
                                  '${proposal['title'] ?? ''}. ${proposal['requiredAction'] ?? ''} ${proposal['forbiddenAction'] ?? ''}';
                              if (txt.trim().isEmpty) return;
                              final r = await vm.ingestRule(txt);
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text('Aturan ditambahkan ke "${r.category}"')),
                                );
                              }
                            },
                            onRevertReorg: (reorgId) async {
                              final messenger = ScaffoldMessenger.of(context);
                              setState(() => _busyReorgKey = reorgId);
                              final err = await vm.revertReorg(reorgId);
                              if (!mounted) return;
                              setState(() => _busyReorgKey = null);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    err ?? 'Perubahan tree berhasil diurungkan & dikembalikan seperti semula.',
                                  ),
                                ),
                              );
                            },
                            onApplyReorg: (messageId, proposal) async {
                              final messenger = ScaffoldMessenger.of(context);
                              setState(() => _busyReorgKey = messageId);
                              final err = await vm.applyReorgProposal(messageId, proposal);
                              if (!mounted) return;
                              setState(() => _busyReorgKey = null);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    err ?? 'Reorganisasi tree berhasil diterapkan!',
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        if (vm.sending) ...[
                          const SizedBox(height: Fib.f13),
                          Row(
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: Fib.f8),
                              Expanded(
                                child: Text(
                                  vm.statusNote ?? 'Menganalisa situasi...',
                                  style: AppTypography.body(context, size: 12, color: muted),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (vm.error != null) ...[
                          const SizedBox(height: Fib.f8),
                          ClayCard(
                            padding: const EdgeInsets.all(Fib.f13),
                            borderRadius: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  vm.error!,
                                  style: AppTypography.body(context, size: 12, color: AppColors.rose),
                                ),
                                if (vm.hasFailedDraft && !vm.sending) ...[
                                  const SizedBox(height: Fib.f8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: NeumorphicButton(
                                      minHeight: 34,
                                      borderRadius: 10,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                      onTap: () async {
                                        final ok = await vm.retryLastFailed();
                                        if (ok && mounted) {
                                          _inputCtrl.clear();
                                          setState(() {
                                            _pendingMedia = const [];
                                            _hasDraft = false;
                                          });
                                          _scrollToBottom();
                                        }
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.refresh_rounded, size: 15, color: AppColors.accentInkOf(context)),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Coba Lagi',
                                            style: AppTypography.body(
                                              context,
                                              size: 11.5,
                                              weight: FontWeight.w700,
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
                        ],
                      ],
                    );
                  },
                ),
              ),

              // Pending attachment strip
              if (_pendingMedia.isNotEmpty)
                Container(
                  height: 76,
                  padding: const EdgeInsets.symmetric(horizontal: Fib.f13),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _pendingMedia.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final item = _pendingMedia[i];
                      return _PendingMediaChip(
                        item: item,
                        onRemove: () {
                          setState(() {
                            final next = List<RelationMediaAttachment>.from(_pendingMedia)..removeAt(i);
                            _pendingMedia = next;
                          });
                        },
                      );
                    },
                  ),
                ),

              // Input bar / Live VN Recording Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f13, Fib.f5, Fib.f13, Fib.f13),
                child: _isRecordingVn
                    ? _buildRecordingBar(context)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          NeumorphicButton(
                            minHeight: 50,
                            borderRadius: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            onTap: _preparingMedia ? null : _openAttachSheet,
                            child: _preparingMedia
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.add_rounded, size: 22),
                          ),
                          const SizedBox(width: Fib.f8),
                          Expanded(
                            child: ClayTextField(
                              controller: _inputCtrl,
                              hintText: _pendingMedia.isNotEmpty
                                  ? 'Tambah keterangan (opsional)...'
                                  : 'Ceritakan situasinya sekarang...',
                              maxLines: 3,
                            ),
                          ),
                          const SizedBox(width: Fib.f8),
                          ListenableBuilder(
                            listenable: vm,
                            builder: (context, _) => Tooltip(
                              message: showSendIcon ? 'Kirim' : 'Rekam Voice Note',
                              child: NeumorphicButton(
                                isPrimary: true,
                                minHeight: 50,
                                borderRadius: 16,
                                padding: const EdgeInsets.symmetric(horizontal: 15),
                                onTap: (vm.sending || _preparingMedia)
                                    ? null
                                    : (showSendIcon ? _send : _startVnRecording),
                                child: Icon(
                                  showSendIcon ? Icons.send_rounded : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordingBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.rose.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Batal VN',
            onPressed: _cancelVnRecording,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.rose),
          ),
          const Icon(Icons.fiber_manual_record_rounded, color: AppColors.rose, size: 14),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Merekam VN • ${_formatClock(_recordSeconds)}',
              style: AppTypography.mono(context, size: 12, color: AppColors.rose),
            ),
          ),
          NeumorphicButton(
            minHeight: 40,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onTap: () => _stopAndSendVn(sendImmediately: false),
            child: Text('Lampir', style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          NeumorphicButton(
            isPrimary: true,
            minHeight: 40,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            onTap: () => _stopAndSendVn(sendImmediately: true),
            child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }
}

class _AttachOptionTile extends StatelessWidget {
  const _AttachOptionTile({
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
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 88,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: color.withValues(alpha: 0.12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingMediaChip extends StatelessWidget {
  const _PendingMediaChip({required this.item, required this.onRemove});

  final RelationMediaAttachment item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final hasLocal = item.localPath.isNotEmpty && File(item.localPath).existsSync();
    final thumb = item.thumbnailPath.isNotEmpty && File(item.thumbnailPath).existsSync()
        ? item.thumbnailPath
        : (item.isImage && hasLocal ? item.localPath : '');
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: item.isImage || item.isVideo ? 68 : 148,
          height: 64,
          padding: thumb.isNotEmpty ? EdgeInsets.zero : const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: AppColors.surfaceOf(context),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
          ),
          clipBehavior: Clip.antiAlias,
          child: thumb.isNotEmpty
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(thumb), fit: BoxFit.cover),
                    if (item.isVideo)
                      const Center(
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                  ],
                )
              : Row(
                  children: [
                    Icon(
                      item.isVn
                          ? Icons.mic_rounded
                          : item.isAudioOrVn
                              ? Icons.audiotrack_rounded
                              : item.isVideo
                                  ? Icons.videocam_rounded
                                  : Icons.insert_drive_file_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body(context, size: 10.5, weight: FontWeight.w700),
                          ),
                          Text(
                            item.durationMs > 0
                                ? _formatMs(item.durationMs)
                                : _formatBytes(item.sizeBytes),
                            style: AppTypography.mono(context, size: 9, color: AppColors.mutedOf(context)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: GestureDetector(
            onTap: onRemove,
            child: const CircleAvatar(
              radius: 10,
              backgroundColor: AppColors.rose,
              child: Icon(Icons.close_rounded, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.msg,
    required this.onApproveRule,
    required this.onRevertReorg,
    required this.onApplyReorg,
    required this.resolveMediaUrl,
    this.mediaHeaders = const {},
    required this.onTapImage,
    required this.onTapVideo,
    required this.onToggleAudio,
    required this.onSeekAudio,
    required this.onTapFile,
    this.playingAudioKey,
    this.audioPlaying = false,
    this.audioPosMs = 0,
    this.audioDurMs = 0,
    this.busyReorgKey,
  });

  final RelationChatMessage msg;
  final String? busyReorgKey;
  final String? playingAudioKey;
  final bool audioPlaying;
  final int audioPosMs;
  final int audioDurMs;
  final String Function(String url) resolveMediaUrl;
  final Map<String, String> mediaHeaders;
  final void Function(RelationMediaAttachment item) onTapImage;
  final void Function(RelationMediaAttachment item) onTapVideo;
  final void Function(RelationMediaAttachment item) onToggleAudio;
  final void Function(int positionMs) onSeekAudio;
  final void Function(RelationMediaAttachment item) onTapFile;
  final void Function(Map<String, dynamic> proposal) onApproveRule;
  final void Function(String reorgId) onRevertReorg;
  final void Function(String messageId, Map<String, dynamic> proposal) onApplyReorg;

  List<String> _describeProposal(Map<String, dynamic> prop) {
    final lines = <String>[];
    final renames = prop['renameCategories'] as List<dynamic>? ?? const [];
    for (final r in renames.whereType<Map>()) {
      lines.add('Ganti nama "${r['categoryName'] ?? r['categoryId'] ?? ''}" → "${r['newName'] ?? ''}"');
    }
    final merges = prop['mergeCategories'] as List<dynamic>? ?? const [];
    for (final m in merges.whereType<Map>()) {
      lines.add('Gabung "${m['sourceCategoryName'] ?? m['sourceCategoryId'] ?? ''}" → "${m['targetCategoryName'] ?? m['targetCategoryId'] ?? ''}"');
    }
    final moves = prop['moveRules'] as List<dynamic>? ?? const [];
    for (final mv in moves.whereType<Map>()) {
      lines.add('Pindah aturan ${mv['ruleId'] ?? ''} → "${mv['targetCategoryName'] ?? mv['targetCategoryId'] ?? ''}"');
    }
    final mergeRules = prop['mergeRules'] as List<dynamic>? ?? const [];
    for (final mr in mergeRules.whereType<Map>()) {
      final rem = (mr['removeRuleIds'] as List<dynamic>? ?? const []).length;
      lines.add('Gabung $rem aturan duplikat ke "${mr['newTitle'] ?? mr['keepRuleId'] ?? ''}"');
    }
    return lines;
  }

  Widget _buildMediaWidget(BuildContext context, RelationMediaAttachment item, bool isUser) {
    final fg = isUser ? Colors.white : null;
    final sub = isUser ? Colors.white.withValues(alpha: 0.78) : AppColors.mutedOf(context);
    final hasLocal = item.localPath.isNotEmpty && File(item.localPath).existsSync();
    if (item.isImage) {
      return GestureDetector(
        onTap: () => onTapImage(item),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 260),
            child: hasLocal
                ? Image.file(File(item.localPath), fit: BoxFit.cover)
                : Image.network(
                    resolveMediaUrl(item.url),
                    headers: mediaHeaders,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(Icons.broken_image_rounded),
                    ),
                  ),
          ),
        ),
      );
    }
    if (item.isVideo) {
      final hasThumb = item.thumbnailPath.isNotEmpty && File(item.thumbnailPath).existsSync();
      return GestureDetector(
        onTap: () => onTapVideo(item),
        child: Container(
          width: 230,
          height: 120,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.black.withValues(alpha: 0.45),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasThumb) Image.file(File(item.thumbnailPath), fit: BoxFit.cover),
              Container(color: Colors.black.withValues(alpha: hasThumb ? 0.28 : 0.0)),
              const Center(
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 6,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(context, size: 10.5, color: Colors.white),
                      ),
                    ),
                    if (item.durationMs > 0)
                      Text(
                        _formatMs(item.durationMs),
                        style: AppTypography.mono(context, size: 9.5, color: Colors.white),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (item.isAudioOrVn) {
      final key = item.id.isNotEmpty ? item.id : item.url;
      final isThis = playingAudioKey == key;
      final playing = isThis && audioPlaying;
      final total = isThis && audioDurMs > 0 ? audioDurMs : (item.durationMs > 0 ? item.durationMs : 1);
      final pos = isThis ? audioPosMs.clamp(0, total) : 0;
      return Container(
        width: 235,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isUser ? Colors.white.withValues(alpha: 0.16) : AppColors.insetSurfaceOf(context),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => onToggleAudio(item),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: isUser ? Colors.white : AppColors.primary,
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: isUser ? AppColors.primary : Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.isVn ? 'Voice Note' : item.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(context, size: 11, weight: FontWeight.w700, color: fg),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 18,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.0,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                        activeTrackColor: isUser ? Colors.white : AppColors.primary,
                        inactiveTrackColor: (isUser ? Colors.white : AppColors.primary).withValues(alpha: 0.25),
                        thumbColor: isUser ? Colors.white : AppColors.primary,
                      ),
                      child: Slider(
                        min: 0,
                        max: total.toDouble(),
                        value: (isThis ? pos : 0).clamp(0, total).toDouble(),
                        onChanged: isThis ? (v) => onSeekAudio(v.round()) : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isThis ? '${_formatMs(pos)} / ${_formatMs(total)}' : _formatMs(item.durationMs),
                    style: AppTypography.mono(context, size: 9, color: sub),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    // Generic File card (PDF, TXT, DOC, ZIP, etc.)
    return GestureDetector(
      onTap: () => onTapFile(item),
      child: Container(
        width: 235,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isUser ? Colors.white.withValues(alpha: 0.16) : AppColors.insetSurfaceOf(context),
        ),
        child: Row(
          children: [
            Icon(Icons.insert_drive_file_rounded, color: fg ?? AppColors.amber, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700, color: fg),
                  ),
                  Text(
                    _formatBytes(item.sizeBytes),
                    style: AppTypography.mono(context, size: 9.5, color: sub),
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 16, color: sub),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = msg.role == 'user';
    final muted = AppColors.mutedOf(context);
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: AppColors.accentGradient,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg.media.isNotEmpty) ...[
                for (var i = 0; i < msg.media.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _buildMediaWidget(context, msg.media[i], true),
                ],
                if (msg.content.isNotEmpty) const SizedBox(height: 8),
              ],
              if (msg.content.isNotEmpty)
                Text(
                  msg.content,
                  style: AppTypography.body(context, size: 13, color: Colors.white),
                ),
            ],
          ),
        ),
      );
    }

    return ClayCard(
      padding: const EdgeInsets.all(Fib.f13),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (msg.moodLabel != null && msg.moodLabel!.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: AppColors.amber.withValues(alpha: 0.16),
                  ),
                  child: Text(
                    'Mood: ${msg.moodLabel}',
                    style: AppTypography.mono(context, size: 9.5, color: AppColors.amber),
                  ),
                ),
                if (msg.toolsCalled.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: AppColors.accentSoftOf(context),
                    ),
                    child: Text(
                      '${msg.toolsCalled.length} tool_call',
                      style: AppTypography.mono(context, size: 9.5, color: AppColors.accentInkOf(context)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Fib.f8),
          ],
          SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppMarkdownText(
                  msg.content,
                  style: AppTypography.body(context, size: 13),
                ),
                if (msg.triggerMatch != null && msg.triggerMatch!.isNotEmpty) ...[
                  const SizedBox(height: Fib.f8),
                  AppMarkdownText(
                    '**Kecocokan Trigger:** ${msg.triggerMatch}',
                    style: AppTypography.body(context, size: 11.5, color: muted),
                  ),
                ],
                if (msg.dos.isNotEmpty) ...[
                  const SizedBox(height: Fib.f8),
                  Text('LAKUKAN', style: AppTypography.mono(context, size: 9.5, color: AppColors.emerald)),
                  for (final d in msg.dos)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AppMarkdownText(
                        '- $d',
                        style: AppTypography.body(context, size: 12),
                        paragraphSpacing: 2,
                      ),
                    ),
                ],
                if (msg.donts.isNotEmpty) ...[
                  const SizedBox(height: Fib.f8),
                  Text('HINDARI', style: AppTypography.mono(context, size: 9.5, color: AppColors.rose)),
                  for (final d in msg.donts)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AppMarkdownText(
                        '- $d',
                        style: AppTypography.body(context, size: 12),
                        paragraphSpacing: 2,
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (msg.suggestedMessage != null && msg.suggestedMessage!.isNotEmpty) ...[
            const SizedBox(height: Fib.f8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppColors.insetSurfaceOf(context),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppMarkdownText(
                      '"${msg.suggestedMessage}"',
                      style: AppTypography.body(context, size: 12, weight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: msg.suggestedMessage!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Draf pesan disalin!')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          if (msg.citations.isNotEmpty) ...[
            const SizedBox(height: Fib.f8),
            Text(
              'Sumber: ${msg.citations.join(' • ')}',
              style: AppTypography.mono(context, size: 9.5, color: muted),
            ),
          ],
          if (msg.reorgApplied != null) ...[
            const SizedBox(height: Fib.f13),
            Builder(builder: (context) {
              final applied = msg.reorgApplied!;
              final reorgId = (applied['reorgId'] ?? '').toString();
              final reverted = applied['reverted'] == true;
              final summary = (applied['summary'] ?? 'Tree aturan diperbarui').toString();
              final changes = (applied['changes'] as List<dynamic>? ?? const [])
                  .map((e) => e.toString())
                  .toList();
              final isBusy = busyReorgKey != null && busyReorgKey == reorgId;
              final accent = reverted ? muted : AppColors.emerald;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: accent.withValues(alpha: reverted ? 0.08 : 0.11),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          reverted ? Icons.history_rounded : Icons.account_tree_rounded,
                          size: 16,
                          color: accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            reverted ? 'TREE DIURUNGKAN' : 'TREE DIPERBARUI',
                            style: AppTypography.mono(context, size: 9.5, color: accent),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      style: AppTypography.body(context, size: 12, weight: FontWeight.w700),
                    ),
                    if (changes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      for (final c in changes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text('• $c', style: AppTypography.body(context, size: 11.5, color: muted)),
                        ),
                    ],
                    if (reorgId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      NeumorphicButton(
                        minHeight: 36,
                        borderRadius: 10,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: (reverted || isBusy) ? null : () => onRevertReorg(reorgId),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isBusy)
                              const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              Icon(
                                reverted ? Icons.check_circle_outline_rounded : Icons.undo_rounded,
                                size: 15,
                                color: reverted ? muted : AppColors.rose,
                              ),
                            const SizedBox(width: 6),
                            Text(
                              reverted ? 'Sudah diurungkan' : 'Urungkan',
                              style: AppTypography.body(
                                context,
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: reverted ? muted : AppColors.rose,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ] else if (msg.reorgProposal != null) ...[
            const SizedBox(height: Fib.f13),
            Builder(builder: (context) {
              final prop = msg.reorgProposal!;
              final summary = (prop['summary'] ?? 'Usulan perapian tree aturan').toString();
              final preview = _describeProposal(prop);
              final isBusy = busyReorgKey != null && busyReorgKey == msg.id;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: AppColors.primary.withValues(alpha: 0.09),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'USULAN REORGANISASI TREE',
                      style: AppTypography.mono(context, size: 9.5, color: AppColors.accentInkOf(context)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      style: AppTypography.body(context, size: 12, weight: FontWeight.w700),
                    ),
                    for (final line in preview)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('• $line', style: AppTypography.body(context, size: 11.5, color: muted)),
                      ),
                    const SizedBox(height: 8),
                    NeumorphicButton(
                      isPrimary: true,
                      minHeight: 38,
                      borderRadius: 10,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      onTap: isBusy ? null : () => onApplyReorg(msg.id, prop),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isBusy)
                            const SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          else
                            const Icon(Icons.auto_fix_high_rounded, size: 15, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            'Terapkan ke Tree',
                            style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (msg.ruleProposal != null) ...[
            const SizedBox(height: Fib.f8),
            NeumorphicButton(
              minHeight: 38,
              borderRadius: 12,
              onTap: () => onApproveRule(msg.ruleProposal!),
              child: Text(
                'Simpan Usulan Aturan: ${msg.ruleProposal!['title'] ?? 'Baru'}',
                style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700, color: AppColors.accentInkOf(context)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatMs(int ms) {
  final totalSec = (ms / 1000).round().clamp(0, 86400);
  final m = totalSec ~/ 60;
  final s = totalSec % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return 'File';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
