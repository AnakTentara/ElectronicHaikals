class HaikaruMessage {
  const HaikaruMessage({
    required this.id,
    required this.seqNum,
    required this.role,
    required this.content,
    this.source = 'text',
    this.action,
    this.toolsCalled = const [],
    this.createdAt,
    this.optimistic = false,
  });

  final String id;
  final int seqNum;
  final String role;
  final String content;
  final String source;
  final Map<String, dynamic>? action;
  final List<Map<String, dynamic>> toolsCalled;
  final DateTime? createdAt;
  final bool optimistic;

  bool get isUser => role == 'user';

  HaikaruMessage copyWith({
    String? id,
    int? seqNum,
    String? role,
    String? content,
    String? source,
    Map<String, dynamic>? action,
    List<Map<String, dynamic>>? toolsCalled,
    DateTime? createdAt,
    bool? optimistic,
  }) {
    return HaikaruMessage(
      id: id ?? this.id,
      seqNum: seqNum ?? this.seqNum,
      role: role ?? this.role,
      content: content ?? this.content,
      source: source ?? this.source,
      action: action ?? this.action,
      toolsCalled: toolsCalled ?? this.toolsCalled,
      createdAt: createdAt ?? this.createdAt,
      optimistic: optimistic ?? this.optimistic,
    );
  }

  factory HaikaruMessage.fromServer(Map<String, dynamic> json) {
    final rawMeta = json['metadata'];
    final meta = rawMeta is Map
        ? rawMeta.map((key, value) => MapEntry(key.toString(), value))
        : const <String, dynamic>{};
    final rawTools = meta['toolsCalled'];
    return HaikaruMessage(
      id: json['id']?.toString() ?? '',
      seqNum: (json['seq_num'] as num?)?.toInt() ?? 0,
      role: json['role']?.toString() ?? 'assistant',
      content: json['content']?.toString() ?? '',
      source: json['source']?.toString() ?? 'text',
      action: meta['action'] is Map
          ? (meta['action'] as Map)
              .map((key, value) => MapEntry(key.toString(), value))
          : null,
      toolsCalled: rawTools is List
          ? rawTools
              .whereType<Map>()
              .map((item) =>
                  item.map((key, value) => MapEntry(key.toString(), value)))
              .toList()
          : const [],
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class HaikaruSession {
  const HaikaruSession({
    required this.id,
    required this.title,
    this.channel = 'mobile',
    this.totalMessages = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String channel;
  final int totalMessages;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory HaikaruSession.fromJson(Map<String, dynamic> json) {
    return HaikaruSession(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Sesi Haikaru',
      channel: json['channel']?.toString() ?? 'mobile',
      totalMessages: (json['total_messages'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }
}
