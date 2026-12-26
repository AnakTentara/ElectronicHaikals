import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/haikaru_models.dart';
import 'package:e_haikals/data/services/haikaru_api_service.dart';

class HaikaruViewModel extends ChangeNotifier {
  HaikaruViewModel({HaikaruApiService? api})
      : _api = api ?? HaikaruApiService();

  final HaikaruApiService _api;
  final List<HaikaruMessage> _messages = [];
  List<HaikaruMessage> get messages => List.unmodifiable(_messages);

  List<HaikaruSession> _sessions = const [];
  List<HaikaruSession> get sessions => _sessions;

  String? _sessionId;
  String? get sessionId => _sessionId;

  bool _loading = false;
  bool get loading => _loading;
  bool _sending = false;
  bool get sending => _sending;
  String? _error;
  String? get error => _error;
  String? _statusNote;
  String? get statusNote => _statusNote;
  Map<String, dynamic>? _lastAction;
  Map<String, dynamic>? get lastAction => _lastAction;

  Future<void> init() async {
    await loadSessions();
  }

  Future<void> loadSessions() async {
    try {
      _sessions = await _api.loadSessions();
      notifyListeners();
    } catch (_) {}
  }

  void startNewSession() {
    _sessionId = null;
    _messages.clear();
    _lastAction = null;
    _error = null;
    _statusNote = null;
    notifyListeners();
  }

  Future<void> openSession(String id) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _messages
        ..clear()
        ..addAll(await _api.loadMessages(id));
      _sessionId = id;
      _lastAction = null;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> send(String raw, {String source = 'text'}) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return false;
    _sending = true;
    _error = null;
    _statusNote = source == 'voice'
        ? 'Haikaru sedang mendengarkan & berpikir...'
        : 'Haikaru sedang berpikir...';
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    _messages.add(HaikaruMessage(
      id: tempId,
      seqNum: _messages.length + 1,
      role: 'user',
      content: text,
      source: source,
      optimistic: true,
      createdAt: DateTime.now(),
    ));
    notifyListeners();

    try {
      final decoded = await _api.sendMessage(
        sessionId: _sessionId,
        message: text,
        source: source,
        deviceContext: const {},
      );
      _sessionId = decoded['sessionId']?.toString() ?? _sessionId;
      final data = decoded['data'] as Map<String, dynamic>? ?? const {};
      final action = data['action'] is Map
          ? (data['action'] as Map)
              .map((key, value) => MapEntry(key.toString(), value))
          : null;
      _lastAction = action;
      _messages.removeWhere((m) => m.id == tempId);
      _messages.add(HaikaruMessage(
        id: decoded['userMessageId']?.toString() ?? tempId,
        seqNum:
            ((decoded['seqNum'] as num?)?.toInt() ?? _messages.length + 1) - 1,
        role: 'user',
        content: text,
        source: source,
        createdAt: DateTime.now(),
      ));
      _messages.add(HaikaruMessage(
        id: decoded['messageId']?.toString() ??
            'assistant_${DateTime.now().millisecondsSinceEpoch}',
        seqNum: (decoded['seqNum'] as num?)?.toInt() ?? _messages.length + 1,
        role: 'assistant',
        content: data['replyText']?.toString() ?? 'Selesai.',
        action: action,
        toolsCalled: (decoded['toolsCalled'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList(),
        createdAt: DateTime.now(),
      ));
      final slots = (decoded['contextSlotsUsed'] as num?)?.toInt();
      _statusNote = slots == null ? null : 'Memori aktif: $slots slot';
      await loadSessions();
      return true;
    } catch (e) {
      _messages.removeWhere((m) => m.id == tempId);
      _error = e.toString().replaceFirst('Exception: ', '');
      _statusNote = null;
      return false;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }
}
