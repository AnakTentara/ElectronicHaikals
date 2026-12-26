import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_haikals/data/models/relation_models.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';

class RelationViewModel extends ChangeNotifier {
  RelationViewModel({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _base = '${BackendApiService.baseUrl}/relation';
  static const _kTreeCache = 'rel_tree_cache_v1';

  RelationTreeSnapshot _tree = RelationTreeSnapshot.empty;
  RelationTreeSnapshot get tree => _tree;

  AiPoolStatus? _pool;
  AiPoolStatus? get pool => _pool;

  List<RelationSession> _sessions = const [];
  List<RelationSession> get sessions => _sessions;

  String? _activeSessionId;
  String? get activeSessionId => _activeSessionId;

  List<RelationChatMessage> _messages = const [];
  List<RelationChatMessage> get messages => _messages;

  String? _activeSummaryText;
  String? get activeSummaryText => _activeSummaryText;

  int _lastContextSlots = 0;
  int get lastContextSlots => _lastContextSlots;

  bool _loading = false;
  bool get loading => _loading;

  bool _sending = false;
  bool get sending => _sending;

  bool _importingWa = false;
  bool get importingWa => _importingWa;

  String? _error;
  String? get error => _error;

  String? _statusNote;
  String? get statusNote => _statusNote;

  String? _failedDraftText;
  List<RelationMediaAttachment> _failedDraftMedia = const [];
  bool get hasFailedDraft =>
      (_failedDraftText?.isNotEmpty ?? false) || _failedDraftMedia.isNotEmpty;

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (BackendApiService.appSyncKey.isNotEmpty) 'X-App-Key': BackendApiService.appSyncKey,
      };

  Future<void> init() async {
    await _loadCachedTree();
    await refreshAll();
  }

  Future<void> _loadCachedTree() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kTreeCache);
      if (raw == null || raw.isEmpty) return;
      _applyTreePayload(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {}
  }

  void _applyTreePayload(Map<String, dynamic> decoded) {
    final data = decoded['data'] as Map<String, dynamic>? ?? const {};
    final layout = data['layout'] as Map<String, dynamic>? ?? const {};
    _tree = RelationTreeSnapshot(
      profile: RelationProfile.fromJson(data['profile'] as Map<String, dynamic>? ?? const {}),
      categories: (data['categories'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RelationCategory.fromJson)
          .toList(),
      rules: (data['rules'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RelationRule.fromJson)
          .toList(),
      layoutNodes: (layout['nodes'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LayoutNodeDto.fromJson)
          .toList(),
      layoutEdges: (layout['edges'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LayoutEdgeDto.fromJson)
          .toList(),
      totalWidth: (layout['total_width'] as num?)?.toDouble() ?? 640,
      totalHeight: (layout['total_height'] as num?)?.toDouble() ?? 320,
      layoutEngine: decoded['layoutEngine']?.toString() ?? 'rust-eh_core',
    );
  }

  Future<void> refreshAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    await Future.wait([loadTree(), loadPoolStatus(), loadSessions()]);
    _loading = false;
    notifyListeners();
  }

  Future<void> loadTree() async {
    try {
      final res = await _client
          .get(Uri.parse('$_base/tree'), headers: _headers())
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw Exception('Gagal memuat tree (${res.statusCode})');
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      _applyTreePayload(decoded);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTreeCache, res.body);
      notifyListeners();
    } catch (e) {
      _error = 'Mode offline: menampilkan tree tersimpan.';
      notifyListeners();
    }
  }

  Future<void> loadPoolStatus() async {
    try {
      final res = await _client
          .get(Uri.parse('$_base/pool-status'), headers: _headers())
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        _pool = AiPoolStatus.fromJson(decoded['data'] as Map<String, dynamic>? ?? const {});
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> saveProfile(RelationProfile profile) async {
    final res = await _client
        .post(
          Uri.parse('$_base/profile'),
          headers: _headers(),
          body: jsonEncode(profile.toJson()),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception('Gagal menyimpan profil');
    await loadTree();
  }

  Future<({bool ok, String category, bool usedAi})> ingestRule(String text) async {
    final res = await _client
        .post(
          Uri.parse('$_base/rules/ingest'),
          headers: _headers(),
          body: jsonEncode({'text': text}),
        )
        .timeout(const Duration(seconds: 65));
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(decoded['message']?.toString() ?? 'Gagal menambah aturan');
    }
    await Future.wait([loadTree(), loadPoolStatus()]);
    return (
      ok: true,
      category: (decoded['category'] ?? 'Umum').toString(),
      usedAi: decoded['usedAi'] == true,
    );
  }

  Future<void> updateRule(
    String ruleId, {
    String? title,
    String? categoryName,
    String? triggerCondition,
    String? moodType,
    String? polarity,
    String? requiredAction,
    String? forbiddenAction,
    String? examplePhrase,
    String? bgColorHex,
    String? strokeColorHex,
    int? severity,
  }) async {
    final body = <String, dynamic>{
      if (title != null) 'title': title,
      if (categoryName != null) 'categoryName': categoryName,
      if (triggerCondition != null) 'triggerCondition': triggerCondition,
      if (moodType != null) 'moodType': moodType,
      if (polarity != null) 'polarity': polarity,
      if (requiredAction != null) 'requiredAction': requiredAction,
      if (forbiddenAction != null) 'forbiddenAction': forbiddenAction,
      if (examplePhrase != null) 'examplePhrase': examplePhrase,
      if (bgColorHex != null) 'bgColorHex': bgColorHex,
      if (strokeColorHex != null) 'strokeColorHex': strokeColorHex,
      if (severity != null) 'severity': severity,
    };
    final res = await _client
        .patch(
          Uri.parse('$_base/rules/$ruleId'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw Exception('Gagal menyimpan perubahan aturan');
    await loadTree();
  }

  Future<void> updateCategory(
    String categoryId, {
    String? name,
    String? bgColorHex,
    String? strokeColorHex,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (bgColorHex != null) 'bgColorHex': bgColorHex,
      if (strokeColorHex != null) 'strokeColorHex': strokeColorHex,
    };
    final res = await _client
        .patch(
          Uri.parse('$_base/categories/$categoryId'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw Exception('Gagal menyimpan perubahan kategori');
    await loadTree();
  }

  Future<void> deleteRule(String ruleId) async {
    await _client
        .delete(Uri.parse('$_base/rules/$ruleId'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    await loadTree();
  }

  Future<({List<Map<String, dynamic>> hits, String? synthesis})> searchAi(
    String query, {
    bool useAi = false,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_base/search'),
          headers: _headers(),
          body: jsonEncode({'query': query, 'mode': useAi ? 'ai' : 'local'}),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      // Offline fallback search against local cached rules
      final q = query.toLowerCase();
      final local = _tree.rules
          .where((r) =>
              r.title.toLowerCase().contains(q) ||
              r.triggerCondition.toLowerCase().contains(q) ||
              r.requiredAction.toLowerCase().contains(q))
          .map((r) => {'id': r.id, 'doc_type': 'rule', 'title': r.title, 'score': 1.0})
          .toList();
      return (hits: local, synthesis: 'Mode offline (pencarian lokal HP)');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final hits = (decoded['hits'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return (hits: hits, synthesis: decoded['synthesis']?.toString());
  }

  Future<void> loadSessions() async {
    try {
      final res = await _client
          .get(Uri.parse('$_base/sessions'), headers: _headers())
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        _sessions = (decoded['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RelationSession.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  void startNewSessionDraft() {
    _activeSessionId = null;
    _messages = const [];
    _activeSummaryText = null;
    _lastContextSlots = 0;
    _statusNote = null;
    _error = null;
    _failedDraftText = null;
    _failedDraftMedia = const [];
    notifyListeners();
  }

  Future<bool> deleteSession(String sessionId) async {
    try {
      final res = await _client
          .delete(Uri.parse('$_base/sessions/$sessionId'), headers: _headers())
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return false;
      _sessions = _sessions.where((s) => s.id != sessionId).toList();
      if (_activeSessionId == sessionId) {
        _activeSessionId = null;
        _messages = const [];
        _activeSummaryText = null;
        _lastContextSlots = 0;
        _error = null;
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchReorgHistory() async {
    final res = await _client
        .get(Uri.parse('$_base/reorg-history'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat riwayat reorganisasi (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return (decoded['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Future<void> openSession(String sessionId) async {
    _loading = true;
    notifyListeners();
    try {
      final res = await _client
          .get(Uri.parse('$_base/sessions/$sessionId/messages'), headers: _headers())
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        _activeSessionId = sessionId;
        _messages = (decoded['messages'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RelationChatMessage.fromServer)
            .toList();
        final sum = decoded['latestSummary'] as Map<String, dynamic>?;
        _activeSummaryText = sum?['summary_text']?.toString();
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String resolveMediaUrl(String relativeOrAbs) {
    if (relativeOrAbs.isEmpty) return '';
    if (relativeOrAbs.startsWith('http://') || relativeOrAbs.startsWith('https://')) {
      return relativeOrAbs;
    }
    final origin = BackendApiService.baseUrl.replaceAll(RegExp(r'/api/?$'), '');
    return '$origin$relativeOrAbs';
  }

  Map<String, String> mediaAuthHeaders() => {
        if (BackendApiService.appSyncKey.isNotEmpty) 'X-App-Key': BackendApiService.appSyncKey,
      };

  Future<String?> downloadMediaToCache(RelationMediaAttachment item) async {
    if (item.localPath.isNotEmpty && File(item.localPath).existsSync()) {
      return item.localPath;
    }
    if (item.url.isEmpty) return null;
    try {
      final dir = await getTemporaryDirectory();
      final cacheDir = Directory(p.join(dir.path, 'rel_media_cache'));
      if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
      final safeName = p.basename(item.url);
      final dest = File(p.join(cacheDir.path, safeName));
      if (dest.existsSync() && dest.lengthSync() > 0) return dest.path;
      final res = await _client
          .get(Uri.parse(resolveMediaUrl(item.url)), headers: mediaAuthHeaders())
          .timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        await dest.writeAsBytes(res.bodyBytes);
        return dest.path;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> retryLastFailed() async {
    final text = _failedDraftText ?? '';
    final media = List<RelationMediaAttachment>.from(_failedDraftMedia);
    if (text.isEmpty && media.isEmpty) return false;
    return sendMessage(text, media: media);
  }

  Future<bool> sendMessage(
    String text, {
    List<RelationMediaAttachment> media = const [],
  }) async {
    final trimmed = text.trim();
    if ((trimmed.isEmpty && media.isEmpty) || _sending) return false;
    _sending = true;
    _error = null;
    _failedDraftText = null;
    _failedDraftMedia = const [];
    _statusNote = media.isNotEmpty
        ? 'Mengirim media & menganalisa bersama aturan...'
        : 'AI sedang membaca aturan & profil (parallel tool_call)...';
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final tempUser = RelationChatMessage(
      id: tempId,
      seqNum: _messages.length + 1,
      role: 'user',
      content: trimmed,
      media: media,
    );
    _messages = [..._messages, tempUser];
    notifyListeners();

    try {
      final res = await _client
          .post(
            Uri.parse('$_base/chat'),
            headers: _headers(),
            body: jsonEncode({
              'sessionId': _activeSessionId,
              'message': trimmed,
              if (media.isNotEmpty) 'media': media.map((m) => m.toUploadJson()).toList(),
            }),
          )
          .timeout(Duration(seconds: media.isNotEmpty ? 120 : 105));
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        throw Exception(decoded['message']?.toString() ?? 'Gagal memproses chat AI');
      }
      _activeSessionId = decoded['sessionId']?.toString();
      _lastContextSlots = (decoded['contextSlotsUsed'] as num?)?.toInt() ?? 0;

      // Sync server-assigned media URLs back onto optimistic user bubble
      final srvMediaRaw = decoded['userMedia'] as List<dynamic>?;
      final srvUserMsgId = decoded['userMessageId']?.toString();
      if (srvMediaRaw != null && srvMediaRaw.isNotEmpty) {
        final mergedMedia = <RelationMediaAttachment>[];
        for (var i = 0; i < srvMediaRaw.length; i++) {
          final rm = srvMediaRaw[i];
          if (rm is! Map<String, dynamic>) continue;
          final parsed = RelationMediaAttachment.fromJson(rm);
          final localFallback = i < media.length ? media[i] : null;
          mergedMedia.add(RelationMediaAttachment(
            id: parsed.id,
            kind: parsed.kind,
            fileName: parsed.fileName,
            mimeType: parsed.mimeType,
            sizeBytes: parsed.sizeBytes,
            durationMs: parsed.durationMs,
            localPath: parsed.localPath.isNotEmpty ? parsed.localPath : (localFallback?.localPath ?? ''),
            thumbnailPath: localFallback?.thumbnailPath ?? '',
            url: parsed.url,
          ));
        }
        _messages = _messages.map((m) {
          if (m.id == tempId) {
            return m.copyWith(id: srvUserMsgId ?? tempId, media: mergedMedia);
          }
          return m;
        }).toList();
      } else if (srvUserMsgId != null) {
        _messages = _messages.map((m) => m.id == tempId ? m.copyWith(id: srvUserMsgId) : m).toList();
      }

      final d = decoded['data'] as Map<String, dynamic>? ?? const {};
      final diag = d['moodDiagnosis'] as Map<String, dynamic>? ?? const {};
      final tools = (decoded['toolsCalled'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((t) => '${t['name']} (${t['summary']})')
          .toList();
      final rawReorgApplied = decoded['reorgApplied'];
      final rawReorgProposal = decoded['reorgProposal'];
      final reorgApplied = (rawReorgApplied is Map<String, dynamic> && rawReorgApplied.isNotEmpty)
          ? Map<String, dynamic>.from(rawReorgApplied)
          : null;
      final reorgProposal = (rawReorgProposal is Map<String, dynamic> && rawReorgProposal.isNotEmpty)
          ? Map<String, dynamic>.from(rawReorgProposal)
          : null;
      final asst = RelationChatMessage(
        id: decoded['messageId']?.toString() ?? 'asst_${DateTime.now().millisecondsSinceEpoch}',
        seqNum: (decoded['seqNum'] as num?)?.toInt() ?? _messages.length + 1,
        role: 'assistant',
        content: (d['replyText'] ?? '').toString(),
        moodType: diag['moodType']?.toString(),
        moodLabel: diag['moodLabel']?.toString(),
        triggerMatch: diag['triggerMatch']?.toString(),
        dos: (d['dos'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        donts: (d['donts'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        suggestedMessage: d['suggestedMessage']?.toString(),
        citations: (d['citations'] as List<dynamic>? ?? const [])
            .map((c) => c is Map ? (c['label'] ?? c['id'] ?? '').toString() : c.toString())
            .where((s) => s.isNotEmpty)
            .toList(),
        toolsCalled: tools,
        clarifyingQuestions: (d['clarifyingQuestions'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        ruleProposal: d['ruleProposal'] is Map<String, dynamic>
            ? d['ruleProposal'] as Map<String, dynamic>
            : null,
        reorgApplied: reorgApplied,
        reorgProposal: reorgProposal,
      );
      _messages = [..._messages, asst];
      _statusNote = decoded['summaryCreated'] == true
          ? 'Ringkasan kumulatif 25 pesan berhasil diperbarui!'
          : (reorgApplied != null ? 'Tree aturan otomatis dirapikan oleh AI!' : null);
      await Future.wait([
        loadSessions(),
        loadPoolStatus(),
        if (reorgApplied != null) loadTree(),
      ]);
      return true;
    } on TimeoutException {
      _messages = _messages.where((m) => m.id != tempId).toList();
      _failedDraftText = trimmed;
      _failedDraftMedia = List<RelationMediaAttachment>.from(media);
      _error = 'Koneksi ke Gemini Helium sedang lambat / timeout. Draft tetap aman — ketuk Coba Lagi.';
      _statusNote = null;
      return false;
    } catch (e) {
      _messages = _messages.where((m) => m.id != tempId).toList();
      _failedDraftText = trimmed;
      _failedDraftMedia = List<RelationMediaAttachment>.from(media);
      _error = e.toString().replaceFirst('Exception: ', '');
      _statusNote = null;
      return false;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<String?> revertReorg(String reorgId) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$_base/reorg/$reorgId/revert'),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        throw Exception(decoded['message']?.toString() ?? 'Gagal mengurungkan perubahan tree');
      }
      _messages = _messages.map((m) {
        final applied = m.reorgApplied;
        if (applied != null && applied['reorgId']?.toString() == reorgId) {
          return m.copyWith(reorgApplied: {...applied, 'reverted': true});
        }
        return m;
      }).toList();
      await loadTree();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> applyReorgProposal(String messageId, Map<String, dynamic> proposal) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$_base/reorg/apply'),
            headers: _headers(),
            body: jsonEncode({
              'sessionId': _activeSessionId,
              'messageId': messageId,
              'reorgActions': proposal,
            }),
          )
          .timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        throw Exception(decoded['message']?.toString() ?? 'Gagal menerapkan reorganisasi tree');
      }
      final applied = decoded['reorgApplied'] as Map<String, dynamic>?;
      if (applied != null) {
        _messages = _messages.map((m) {
          if (m.id == messageId) {
            return m.copyWith(
              reorgApplied: Map<String, dynamic>.from(applied),
              clearReorgProposal: true,
            );
          }
          return m;
        }).toList();
      }
      await loadTree();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<Map<String, dynamic>> uploadWaScreenshots(
    List<Map<String, dynamic>> images,
  ) async {
    _importingWa = true;
    notifyListeners();
    try {
      final res = await _client
          .post(
            Uri.parse('$_base/wa-import'),
            headers: _headers(),
            body: jsonEncode({
              'batchLabel': 'Import WA ${DateTime.now().day}/${DateTime.now().month}',
              'images': images,
            }),
          )
          .timeout(const Duration(seconds: 120));
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        throw Exception(decoded['message']?.toString() ?? 'Gagal memproses screenshot WA');
      }
      await loadPoolStatus();
      return decoded;
    } finally {
      _importingWa = false;
      notifyListeners();
    }
  }

  Future<int> commitWaImport(String importId, List<Map<String, dynamic>> rules) async {
    final res = await _client
        .post(
          Uri.parse('$_base/wa-import/$importId/commit'),
          headers: _headers(),
          body: jsonEncode({'rules': rules}),
        )
        .timeout(const Duration(seconds: 20));
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(decoded['message']?.toString() ?? 'Gagal menyimpan aturan WA');
    }
    await loadTree();
    return (decoded['committedCount'] as num?)?.toInt() ?? 0;
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
