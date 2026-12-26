class RelationProfile {
  const RelationProfile({
    required this.haikalName,
    required this.haikalStyle,
    required this.partnerName,
    required this.partnerNotes,
    required this.loveLanguages,
    required this.redLines,
    required this.comfortActions,
  });

  final String haikalName;
  final String haikalStyle;
  final String partnerName;
  final String partnerNotes;
  final String loveLanguages;
  final String redLines;
  final String comfortActions;

  factory RelationProfile.fromJson(Map<String, dynamic> j) => RelationProfile(
        haikalName: (j['haikalName'] ?? j['haikal_name'] ?? 'Haikal').toString(),
        haikalStyle: (j['haikalStyle'] ?? j['haikal_style'] ?? '').toString(),
        partnerName: (j['partnerName'] ?? j['partner_name'] ?? 'Sayang').toString(),
        partnerNotes: (j['partnerNotes'] ?? j['partner_notes'] ?? '').toString(),
        loveLanguages: (j['loveLanguages'] ?? j['love_languages'] ?? '').toString(),
        redLines: (j['redLines'] ?? j['red_lines'] ?? '').toString(),
        comfortActions: (j['comfortActions'] ?? j['comfort_actions'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'haikalName': haikalName,
        'haikalStyle': haikalStyle,
        'partnerName': partnerName,
        'partnerNotes': partnerNotes,
        'loveLanguages': loveLanguages,
        'redLines': redLines,
        'comfortActions': comfortActions,
      };
}

class RelationEvidence {
  const RelationEvidence({
    required this.id,
    required this.sender,
    required this.quoteText,
    required this.eventDate,
    required this.eventTime,
  });

  final String id;
  final String sender;
  final String quoteText;
  final String eventDate;
  final String eventTime;

  factory RelationEvidence.fromJson(Map<String, dynamic> j) => RelationEvidence(
        id: (j['id'] ?? '').toString(),
        sender: (j['sender'] ?? '').toString(),
        quoteText: (j['quoteText'] ?? j['quote_text'] ?? '').toString(),
        eventDate: (j['eventDate'] ?? j['event_date'] ?? '').toString(),
        eventTime: (j['eventTime'] ?? j['event_time'] ?? '').toString(),
      );
}

class RelationCategory {
  const RelationCategory({
    required this.id,
    this.parentId,
    required this.name,
    required this.colorHex,
    this.bgColorHex = '',
    this.strokeColorHex = '',
  });

  final String id;
  final String? parentId;
  final String name;
  final String colorHex;
  final String bgColorHex;
  final String strokeColorHex;

  factory RelationCategory.fromJson(Map<String, dynamic> j) => RelationCategory(
        id: (j['id'] ?? '').toString(),
        parentId: j['parentId']?.toString(),
        name: (j['name'] ?? 'Umum').toString(),
        colorHex: (j['colorHex'] ?? '#2563EB').toString(),
        bgColorHex: (j['bgColorHex'] ?? j['bg_color_hex'] ?? '').toString(),
        strokeColorHex: (j['strokeColorHex'] ?? j['stroke_color_hex'] ?? '').toString(),
      );
}

class RelationRule {
  const RelationRule({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.triggerCondition,
    required this.moodType,
    required this.polarity,
    required this.requiredAction,
    required this.forbiddenAction,
    required this.examplePhrase,
    this.bgColorHex = '',
    this.strokeColorHex = '',
    required this.severity,
    required this.sourceKind,
    this.evidence = const [],
  });

  final String id;
  final String categoryId;
  final String title;
  final String triggerCondition;
  final String moodType;
  final String polarity; // MUST | AVOID | CONTEXT
  final String requiredAction;
  final String forbiddenAction;
  final String examplePhrase;
  final String bgColorHex;
  final String strokeColorHex;
  final int severity;
  final String sourceKind;
  final List<RelationEvidence> evidence;

  factory RelationRule.fromJson(Map<String, dynamic> j) => RelationRule(
        id: (j['id'] ?? '').toString(),
        categoryId: (j['categoryId'] ?? j['category_id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        triggerCondition: (j['triggerCondition'] ?? j['trigger_condition'] ?? '').toString(),
        moodType: (j['moodType'] ?? j['mood_type'] ?? 'umum').toString(),
        polarity: (j['polarity'] ?? 'MUST').toString(),
        requiredAction: (j['requiredAction'] ?? j['required_action'] ?? '').toString(),
        forbiddenAction: (j['forbiddenAction'] ?? j['forbidden_action'] ?? '').toString(),
        examplePhrase: (j['examplePhrase'] ?? j['example_phrase'] ?? '').toString(),
        bgColorHex: (j['bgColorHex'] ?? j['bg_color_hex'] ?? '').toString(),
        strokeColorHex: (j['strokeColorHex'] ?? j['stroke_color_hex'] ?? '').toString(),
        severity: (j['severity'] as num?)?.toInt() ?? 3,
        sourceKind: (j['sourceKind'] ?? j['source_kind'] ?? 'manual').toString(),
        evidence: (j['evidence'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RelationEvidence.fromJson)
            .toList(),
      );
}

class LayoutNodeDto {
  const LayoutNodeDto({
    required this.id,
    this.parentId,
    required this.kind,
    required this.label,
    required this.colorHex,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.depth,
  });

  final String id;
  final String? parentId;
  final String kind;
  final String label;
  final String colorHex;
  final double x;
  final double y;
  final double width;
  final double height;
  final int depth;

  factory LayoutNodeDto.fromJson(Map<String, dynamic> j) => LayoutNodeDto(
        id: (j['id'] ?? '').toString(),
        parentId: j['parent_id']?.toString(),
        kind: (j['kind'] ?? 'rule').toString(),
        label: (j['label'] ?? '').toString(),
        colorHex: (j['color_hex'] ?? '#2563EB').toString(),
        x: (j['x'] as num?)?.toDouble() ?? 0,
        y: (j['y'] as num?)?.toDouble() ?? 0,
        width: (j['width'] as num?)?.toDouble() ?? 180,
        height: (j['height'] as num?)?.toDouble() ?? 52,
        depth: (j['depth'] as num?)?.toInt() ?? 0,
      );
}

class LayoutEdgeDto {
  const LayoutEdgeDto({
    required this.fromId,
    required this.toId,
    required this.x1,
    required this.y1,
    required this.cx1,
    required this.cy1,
    required this.cx2,
    required this.cy2,
    required this.x2,
    required this.y2,
    required this.colorHex,
  });

  final String fromId;
  final String toId;
  final double x1;
  final double y1;
  final double cx1;
  final double cy1;
  final double cx2;
  final double cy2;
  final double x2;
  final double y2;
  final String colorHex;

  factory LayoutEdgeDto.fromJson(Map<String, dynamic> j) => LayoutEdgeDto(
        fromId: (j['from_id'] ?? '').toString(),
        toId: (j['to_id'] ?? '').toString(),
        x1: (j['x1'] as num?)?.toDouble() ?? 0,
        y1: (j['y1'] as num?)?.toDouble() ?? 0,
        cx1: (j['cx1'] as num?)?.toDouble() ?? 0,
        cy1: (j['cy1'] as num?)?.toDouble() ?? 0,
        cx2: (j['cx2'] as num?)?.toDouble() ?? 0,
        cy2: (j['cy2'] as num?)?.toDouble() ?? 0,
        x2: (j['x2'] as num?)?.toDouble() ?? 0,
        y2: (j['y2'] as num?)?.toDouble() ?? 0,
        colorHex: (j['color_hex'] ?? '#2563EB').toString(),
      );
}

class RelationTreeSnapshot {
  const RelationTreeSnapshot({
    required this.profile,
    required this.categories,
    required this.rules,
    required this.layoutNodes,
    required this.layoutEdges,
    required this.totalWidth,
    required this.totalHeight,
    required this.layoutEngine,
  });

  final RelationProfile profile;
  final List<RelationCategory> categories;
  final List<RelationRule> rules;
  final List<LayoutNodeDto> layoutNodes;
  final List<LayoutEdgeDto> layoutEdges;
  final double totalWidth;
  final double totalHeight;
  final String layoutEngine;

  static const empty = RelationTreeSnapshot(
    profile: RelationProfile(
      haikalName: 'Haikal',
      haikalStyle: '',
      partnerName: 'Dia',
      partnerNotes: '',
      loveLanguages: '',
      redLines: '',
      comfortActions: '',
    ),
    categories: [],
    rules: [],
    layoutNodes: [],
    layoutEdges: [],
    totalWidth: 640,
    totalHeight: 320,
    layoutEngine: 'offline',
  );
}

class RelationSession {
  const RelationSession({
    required this.id,
    required this.title,
    required this.totalMessages,
    required this.moodTag,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int totalMessages;
  final String moodTag;
  final String updatedAt;

  factory RelationSession.fromJson(Map<String, dynamic> j) => RelationSession(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Sesi Baru').toString(),
        totalMessages: (j['total_messages'] as num?)?.toInt() ?? 0,
        moodTag: (j['mood_tag'] ?? '').toString(),
        updatedAt: (j['updated_at'] ?? '').toString(),
      );
}

class RelationMediaAttachment {
  const RelationMediaAttachment({
    required this.id,
    required this.kind,
    required this.fileName,
    this.mimeType = '',
    this.sizeBytes = 0,
    this.durationMs = 0,
    this.localPath = '',
    this.thumbnailPath = '',
    this.url = '',
    this.base64Data = '',
  });

  final String id;
  final String kind; // image | video | audio | vn | file
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final int durationMs;
  final String localPath;
  final String thumbnailPath;
  final String url;
  final String base64Data;

  bool get isImage => kind == 'image';
  bool get isVideo => kind == 'video';
  bool get isAudioOrVn => kind == 'audio' || kind == 'vn';
  bool get isVn => kind == 'vn';
  bool get isFile => kind == 'file';

  Map<String, dynamic> toUploadJson() => {
        'kind': kind,
        'fileName': fileName,
        'mimeType': mimeType,
        'durationMs': durationMs,
        'localPath': localPath,
        'base64': base64Data,
      };

  factory RelationMediaAttachment.fromJson(Map<String, dynamic> j) =>
      RelationMediaAttachment(
        id: (j['id'] ?? '').toString(),
        kind: (j['kind'] ?? 'file').toString(),
        fileName: (j['fileName'] ?? j['name'] ?? 'Lampiran').toString(),
        mimeType: (j['mimeType'] ?? '').toString(),
        sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
        localPath: (j['localPath'] ?? '').toString(),
        thumbnailPath: (j['thumbnailPath'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
      );
}

class RelationChatMessage {
  const RelationChatMessage({
    required this.id,
    required this.seqNum,
    required this.role,
    required this.content,
    this.moodType,
    this.moodLabel,
    this.triggerMatch,
    this.dos = const [],
    this.donts = const [],
    this.suggestedMessage,
    this.citations = const [],
    this.toolsCalled = const [],
    this.clarifyingQuestions = const [],
    this.ruleProposal,
    this.reorgApplied,
    this.reorgProposal,
    this.media = const [],
  });

  final String id;
  final int seqNum;
  final String role; // user | assistant
  final String content;
  final String? moodType;
  final String? moodLabel;
  final String? triggerMatch;
  final List<String> dos;
  final List<String> donts;
  final String? suggestedMessage;
  final List<String> citations;
  final List<String> toolsCalled;
  final List<String> clarifyingQuestions;
  final Map<String, dynamic>? ruleProposal;
  final Map<String, dynamic>? reorgApplied;
  final Map<String, dynamic>? reorgProposal;
  final List<RelationMediaAttachment> media;

  RelationChatMessage copyWith({
    String? id,
    Map<String, dynamic>? reorgApplied,
    Map<String, dynamic>? reorgProposal,
    bool clearReorgProposal = false,
    List<RelationMediaAttachment>? media,
  }) =>
      RelationChatMessage(
        id: id ?? this.id,
        seqNum: seqNum,
        role: role,
        content: content,
        moodType: moodType,
        moodLabel: moodLabel,
        triggerMatch: triggerMatch,
        dos: dos,
        donts: donts,
        suggestedMessage: suggestedMessage,
        citations: citations,
        toolsCalled: toolsCalled,
        clarifyingQuestions: clarifyingQuestions,
        ruleProposal: ruleProposal,
        reorgApplied: reorgApplied ?? this.reorgApplied,
        reorgProposal: clearReorgProposal ? null : (reorgProposal ?? this.reorgProposal),
        media: media ?? this.media,
      );

  factory RelationChatMessage.fromServer(Map<String, dynamic> j) {
    final diag = j['moodDiagnosis'] as Map<String, dynamic>?;
    final rawCit = j['citations'] as List<dynamic>? ?? const [];
    final prop = j['proposal'] as Map<String, dynamic>?;
    final rawReorgApplied = j['reorgApplied'];
    final rawReorgProposal = j['reorgProposal'];
    final rawMedia = j['media'] as List<dynamic>? ?? const [];
    return RelationChatMessage(
      id: (j['id'] ?? '').toString(),
      seqNum: (j['seqNum'] as num?)?.toInt() ?? 0,
      role: (j['role'] ?? 'user').toString(),
      content: (j['content'] ?? '').toString(),
      moodType: diag?['moodType']?.toString(),
      moodLabel: diag?['moodLabel']?.toString(),
      triggerMatch: diag?['triggerMatch']?.toString(),
      citations: rawCit
          .map((c) => c is Map ? (c['label'] ?? c['id'] ?? '').toString() : c.toString())
          .where((s) => s.isNotEmpty)
          .toList(),
      ruleProposal: (prop != null && prop.isNotEmpty) ? prop : null,
      reorgApplied: (rawReorgApplied is Map<String, dynamic> && rawReorgApplied.isNotEmpty)
          ? Map<String, dynamic>.from(rawReorgApplied)
          : null,
      reorgProposal: (rawReorgProposal is Map<String, dynamic> && rawReorgProposal.isNotEmpty)
          ? Map<String, dynamic>.from(rawReorgProposal)
          : null,
      media: rawMedia
          .whereType<Map<String, dynamic>>()
          .map(RelationMediaAttachment.fromJson)
          .toList(),
    );
  }
}

class AiPoolStatus {
  const AiPoolStatus({
    required this.activeKeys,
    required this.totalKeys,
    required this.totalRpdUsed,
    required this.totalRpdLimit,
    required this.totalRpdRemaining,
    required this.nextResetIso,
  });

  final int activeKeys;
  final int totalKeys;
  final int totalRpdUsed;
  final int totalRpdLimit;
  final int totalRpdRemaining;
  final String nextResetIso;

  factory AiPoolStatus.fromJson(Map<String, dynamic> j) => AiPoolStatus(
        activeKeys: (j['activeKeys'] as num?)?.toInt() ?? 0,
        totalKeys: (j['totalKeys'] as num?)?.toInt() ?? 0,
        totalRpdUsed: (j['totalRpdUsed'] as num?)?.toInt() ?? 0,
        totalRpdLimit: (j['totalRpdLimit'] as num?)?.toInt() ?? 0,
        totalRpdRemaining: (j['totalRpdRemaining'] as num?)?.toInt() ?? 0,
        nextResetIso: (j['nextResetIso'] ?? '').toString(),
      );
}

class WaExtractedMessage {
  WaExtractedMessage({
    required this.id,
    required this.sender,
    required this.senderConfidence,
    required this.dateIso,
    required this.timeText,
    required this.mediaType,
    required this.bodyText,
  });

  final String id;
  String sender;
  final double senderConfidence;
  final String dateIso;
  final String timeText;
  final String mediaType;
  final String bodyText;

  factory WaExtractedMessage.fromJson(Map<String, dynamic> j) => WaExtractedMessage(
        id: (j['id'] ?? '').toString(),
        sender: (j['sender'] ?? 'UNKNOWN').toString(),
        senderConfidence: (j['sender_confidence'] as num?)?.toDouble() ?? 0.8,
        dateIso: (j['date_iso'] ?? '').toString(),
        timeText: (j['time_text'] ?? '').toString(),
        mediaType: (j['media_type'] ?? 'text').toString(),
        bodyText: (j['body_text'] ?? '').toString(),
      );
}
