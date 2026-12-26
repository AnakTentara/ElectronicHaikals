import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/ui/core/markdown_text.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/haikaru/haikaru_view_model.dart';

class HaikaruAssistantPage extends StatefulWidget {
  const HaikaruAssistantPage({
    super.key,
    required this.viewModel,
    required this.deviceService,
  });

  final HaikaruViewModel viewModel;
  final AndroidDeviceService deviceService;

  @override
  State<HaikaruAssistantPage> createState() => _HaikaruAssistantPageState();
}

class _HaikaruAssistantPageState extends State<HaikaruAssistantPage> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  StreamSubscription<void>? _triggerSub;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.init();
    _triggerSub =
        widget.deviceService.onHaikaruTrigger.listen((_) => _listenAndSend());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.deviceService.consumePendingHaikaruTrigger()) {
        _listenAndSend();
      }
    });
  }

  @override
  void dispose() {
    _triggerSub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _withTrigger(String text) {
    final trimmed = text.trim();
    if (RegExp(r'^(hei\s+haikaru|halo\s+haikaru|haikaru)\b',
            caseSensitive: false)
        .hasMatch(trimmed)) {
      return trimmed;
    }
    return 'Haikaru, $trimmed';
  }

  Future<void> _send(String raw, {String source = 'text'}) async {
    final text = raw.trim();
    if (text.isEmpty || widget.viewModel.sending) return;
    _input.clear();
    await widget.viewModel.send(_withTrigger(text), source: source);
    _scrollToEnd();
    final action = widget.viewModel.lastAction;
    final url = action?['url']?.toString() ?? '';
    if (url.isNotEmpty && action?['type'] == 'open_url') {
      final ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Haikaru menyiapkan aksi, tapi URL tidak bisa dibuka.')),
        );
      }
    }
  }

  Future<void> _listenAndSend() async {
    if (_listening || widget.viewModel.sending) return;
    setState(() => _listening = true);
    final text = await widget.deviceService.startVoiceRecognition();
    if (mounted) setState(() => _listening = false);
    if (text != null && text.trim().isNotEmpty) {
      await _send(text, source: 'voice');
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 220,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _showErrorIfAny() {
    final error = widget.viewModel.error;
    if (error == null || error.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTypography.buildTheme(Brightness.dark),
      child: Scaffold(
        backgroundColor: const Color(0xFF060814),
        body: SafeArea(
          child: Stack(
            children: [
              const _HaikaruNebula(),
              Column(
                children: [
                  _Header(
                    onNewSession: () {
                      widget.viewModel.startNewSession();
                      setState(() {});
                    },
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (context, _) {
                        if (widget.viewModel.error != null) {
                          WidgetsBinding.instance
                              .addPostFrameCallback((_) => _showErrorIfAny());
                        }
                        return Column(
                          children: [
                            Expanded(
                              child: widget.viewModel.messages.isEmpty
                                  ? _EmptyState(
                                      onSuggestion: (value) => _send(value))
                                  : ListView.builder(
                                      controller: _scroll,
                                      padding: const EdgeInsets.fromLTRB(
                                          18, 12, 18, 18),
                                      itemCount:
                                          widget.viewModel.messages.length,
                                      itemBuilder: (context, index) {
                                        final message =
                                            widget.viewModel.messages[index];
                                        return _MessageBubble(message: message);
                                      },
                                    ),
                            ),
                            if (widget.viewModel.statusNote != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  widget.viewModel.statusNote!,
                                  style: AppTypography.mono(context,
                                      size: 9.5, color: Colors.white54),
                                ),
                              ),
                            _Composer(
                              controller: _input,
                              listening: _listening,
                              sending: widget.viewModel.sending,
                              onMic: _listenAndSend,
                              onSend: () => _send(_input.text),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onNewSession});
  final VoidCallback onNewSession;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [
                Color(0xFF67E8F9),
                Color(0xFF6366F1),
                Color(0xFFE879F9)
              ]),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF818CF8).withValues(alpha: .35),
                    blurRadius: 20)
              ],
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 21),
          ),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('HAIKARU',
                  style: AppTypography.heading(context,
                      size: 16, weight: FontWeight.w800, color: Colors.white)),
              Text('Personal command center',
                  style: AppTypography.mono(context,
                      size: 9.5, color: Colors.white54)),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF34D399).withValues(alpha: .10),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: const Color(0xFF34D399).withValues(alpha: .28)),
            ),
            child: Row(
              children: [
                Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFF34D399))),
                const SizedBox(width: 5),
                Text('ONLINE',
                    style: AppTypography.mono(context,
                        size: 9, color: const Color(0xFF6EE7B7))),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sesi baru',
            onPressed: onNewSession,
            icon: const Icon(Icons.add_comment_rounded,
                color: Colors.white70, size: 20),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onSuggestion});
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final suggestions = [
      'Arahkan aku ke sekolahku',
      'Cuaca hari ini bagaimana?',
      'Buat pengingat belajar jam 7 malam',
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 18, 28, 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 22),
            const _PulseOrb(),
            const SizedBox(height: 24),
            Text('Hei, Haikal.',
                style: AppTypography.heading(context,
                    size: 25, weight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 7),
            Text(
              'Panggil aku dengan “Haikaru,” lalu katakan apa yang perlu kamu lakukan.',
              textAlign: TextAlign.center,
              style:
                  AppTypography.body(context, size: 13, color: Colors.white70),
            ),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in suggestions)
                  ActionChip(
                    label: Text(item),
                    onPressed: () => onSuggestion(item),
                    backgroundColor: Colors.white.withValues(alpha: .07),
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: .12)),
                    labelStyle: AppTypography.body(context,
                        size: 11, color: Colors.white70),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final dynamic message;

  @override
  Widget build(BuildContext context) {
    final user = message.isUser as bool;
    final action = message.action as Map<String, dynamic>?;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: EdgeInsets.only(
            bottom: 10, left: user ? 36 : 0, right: user ? 0 : 36),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: user
              ? const Color(0xFF4F46E5).withValues(alpha: .80)
              : Colors.white.withValues(alpha: .075),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(user ? 18 : 5),
            bottomRight: Radius.circular(user ? 5 : 18),
          ),
          border: Border.all(
              color: Colors.white.withValues(alpha: user ? .16 : .10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user)
              Text(message.content as String,
                  style: AppTypography.body(context,
                      size: 13, color: Colors.white))
            else
              AppMarkdownText(message.content as String,
                  style: AppTypography.body(context,
                      size: 13, color: Colors.white)),
            if (action?['type'] == 'open_url') ...[
              const SizedBox(height: 8),
              Text(
                action?['label']?.toString() ?? 'Aksi siap dibuka',
                style: AppTypography.mono(context,
                    size: 9.5, color: const Color(0xFF67E8F9)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.listening,
    required this.sending,
    required this.onMic,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool listening;
  final bool sending;
  final VoidCallback onMic;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: .13)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .22),
                blurRadius: 20,
                offset: const Offset(0, 8))
          ],
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: listening ? 'Mendengarkan...' : 'Voice command',
              onPressed: sending ? null : onMic,
              icon: Icon(
                listening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
                color: listening ? const Color(0xFF67E8F9) : Colors.white70,
              ),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Haikaru, ...',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Kirim',
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white70))
                  : const Icon(Icons.arrow_upward_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseOrb extends StatelessWidget {
  const _PulseOrb();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 122,
      height: 122,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
            colors: [Color(0xFFBAE6FD), Color(0xFF6366F1), Color(0xFF312E81)]),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF818CF8).withValues(alpha: .30),
              blurRadius: 42,
              spreadRadius: 10),
          BoxShadow(
              color: const Color(0xFF22D3EE).withValues(alpha: .20),
              blurRadius: 80,
              spreadRadius: 12),
        ],
      ),
      child:
          const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 44),
    );
  }
}

class _HaikaruNebula extends StatelessWidget {
  const _HaikaruNebula();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.75, -.8),
            radius: 1.25,
            colors: [
              const Color(0xFF312E81).withValues(alpha: .35),
              Colors.transparent,
            ],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
