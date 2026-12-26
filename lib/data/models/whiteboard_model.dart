import 'dart:convert';
import 'dart:ui';

class WhiteboardStroke {
  const WhiteboardStroke({
    required this.id,
    required this.points,
    required this.colorValue,
    this.strokeWidth = 4.0,
    this.isEraser = false,
  });

  final String id;
  final List<Offset> points;
  final int colorValue;
  final double strokeWidth;
  final bool isEraser;

  factory WhiteboardStroke.fromJson(Map<String, dynamic> json) {
    final rawPts = (json['points'] as List<dynamic>? ?? []);
    return WhiteboardStroke(
      id: json['id']?.toString() ?? '',
      points: rawPts
          .whereType<List<dynamic>>()
          .where((p) => p.length >= 2)
          .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
          .toList(),
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFF8FAFC,
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 4.0,
      isEraser: json['isEraser'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'points': points.map((p) => [p.dx, p.dy]).toList(),
        'colorValue': colorValue,
        'strokeWidth': strokeWidth,
        'isEraser': isEraser,
      };
}

class WhiteboardTextItem {
  const WhiteboardTextItem({
    required this.id,
    required this.text,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.colorValue = 0xFFF8FAFC,
    this.bgColorValue = 0x553B82F6,
    this.fontSize = 16.0,
    this.isSticky = true,
  });

  final String id;
  final String text;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final int colorValue;
  final int bgColorValue;
  final double fontSize;
  final bool isSticky;

  WhiteboardTextItem copyWith({
    String? text,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? colorValue,
    int? bgColorValue,
    double? fontSize,
    bool? isSticky,
  }) {
    return WhiteboardTextItem(
      id: id,
      text: text ?? this.text,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: (scale ?? this.scale).clamp(0.5, 3.2),
      rotation: rotation ?? this.rotation,
      colorValue: colorValue ?? this.colorValue,
      bgColorValue: bgColorValue ?? this.bgColorValue,
      fontSize: fontSize ?? this.fontSize,
      isSticky: isSticky ?? this.isSticky,
    );
  }

  factory WhiteboardTextItem.fromJson(Map<String, dynamic> json) {
    return WhiteboardTextItem(
      id: json['id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      x: (json['x'] as num?)?.toDouble() ?? 100.0,
      y: (json['y'] as num?)?.toDouble() ?? 100.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFF8FAFC,
      bgColorValue: (json['bgColorValue'] as num?)?.toInt() ?? 0x553B82F6,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16.0,
      isSticky: json['isSticky'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'colorValue': colorValue,
        'bgColorValue': bgColorValue,
        'fontSize': fontSize,
        'isSticky': isSticky,
      };
}

class WhiteboardMediaItem {
  const WhiteboardMediaItem({
    required this.id,
    required this.kind, // image | video | audio
    required this.localPath,
    this.thumbnailPath = '',
    this.label = '',
    this.durationMs = 0,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.width = 210.0,
    this.height = 160.0,
  });

  final String id;
  final String kind;
  final String localPath;
  final String thumbnailPath;
  final String label;
  final int durationMs;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final double width;
  final double height;

  WhiteboardMediaItem copyWith({
    String? label,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    double? width,
    double? height,
  }) =>
      WhiteboardMediaItem(
        id: id,
        kind: kind,
        localPath: localPath,
        thumbnailPath: thumbnailPath,
        label: label ?? this.label,
        durationMs: durationMs,
        x: x ?? this.x,
        y: y ?? this.y,
        scale: (scale ?? this.scale).clamp(0.45, 3.2),
        rotation: rotation ?? this.rotation,
        width: width ?? this.width,
        height: height ?? this.height,
      );

  factory WhiteboardMediaItem.fromJson(Map<String, dynamic> json) => WhiteboardMediaItem(
        id: json['id']?.toString() ?? '',
        kind: json['kind']?.toString() ?? 'image',
        localPath: json['localPath']?.toString() ?? '',
        thumbnailPath: json['thumbnailPath']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
        x: (json['x'] as num?)?.toDouble() ?? 100.0,
        y: (json['y'] as num?)?.toDouble() ?? 140.0,
        scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
        rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
        width: (json['width'] as num?)?.toDouble() ?? 210.0,
        height: (json['height'] as num?)?.toDouble() ?? 160.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'localPath': localPath,
        'thumbnailPath': thumbnailPath,
        'label': label,
        'durationMs': durationMs,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'width': width,
        'height': height,
      };
}

class WhiteboardNote {
  const WhiteboardNote({
    required this.id,
    required this.title,
    required this.strokes,
    required this.texts,
    this.mediaItems = const [],
    this.backgroundStyle = 'aurora',
    this.iconColorValue = 0xFF2563EB,
    this.logoImagePath = '',
    this.lastViewX = 0.0,
    this.lastViewY = 0.0,
    this.lastViewScale = 1.0,
    String? createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
    this.deleted = false,
  }) : createdAt = createdAt ?? updatedAt;

  final String id;
  final String title;
  final List<WhiteboardStroke> strokes;
  final List<WhiteboardTextItem> texts;
  final List<WhiteboardMediaItem> mediaItems;
  final String backgroundStyle;
  final int iconColorValue;
  final String logoImagePath;
  final double lastViewX;
  final double lastViewY;
  final double lastViewScale;
  final String createdAt;
  final String updatedAt;
  final int sortOrder;
  final bool deleted;

  String encodeCanvasJson() => jsonEncode({
        'strokes': strokes.map((s) => s.toJson()).toList(),
        'texts': texts.map((t) => t.toJson()).toList(),
        'mediaItems': mediaItems.map((m) => m.toJson()).toList(),
        'iconColorValue': iconColorValue,
        'logoImagePath': logoImagePath,
        'lastViewX': lastViewX,
        'lastViewY': lastViewY,
        'lastViewScale': lastViewScale,
        'createdAt': createdAt,
        'sortOrder': sortOrder,
      });

  WhiteboardNote copyWith({
    String? title,
    List<WhiteboardStroke>? strokes,
    List<WhiteboardTextItem>? texts,
    List<WhiteboardMediaItem>? mediaItems,
    String? backgroundStyle,
    int? iconColorValue,
    String? logoImagePath,
    double? lastViewX,
    double? lastViewY,
    double? lastViewScale,
    String? createdAt,
    String? updatedAt,
    int? sortOrder,
    bool? deleted,
  }) {
    return WhiteboardNote(
      id: id,
      title: title ?? this.title,
      strokes: strokes ?? this.strokes,
      texts: texts ?? this.texts,
      mediaItems: mediaItems ?? this.mediaItems,
      backgroundStyle: backgroundStyle ?? this.backgroundStyle,
      iconColorValue: iconColorValue ?? this.iconColorValue,
      logoImagePath: logoImagePath ?? this.logoImagePath,
      lastViewX: lastViewX ?? this.lastViewX,
      lastViewY: lastViewY ?? this.lastViewY,
      lastViewScale: lastViewScale ?? this.lastViewScale,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sortOrder: sortOrder ?? this.sortOrder,
      deleted: deleted ?? this.deleted,
    );
  }

  factory WhiteboardNote.fromJson(Map<String, dynamic> json) {
    final rawCanvas = json['canvasJson']?.toString() ?? '{"strokes":[],"texts":[]}';
    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(rawCanvas) as Map<String, dynamic>;
    } catch (_) {
      decoded = const {'strokes': [], 'texts': []};
    }

    final strokes = (decoded['strokes'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WhiteboardStroke.fromJson)
        .toList();

    final texts = (decoded['texts'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WhiteboardTextItem.fromJson)
        .toList();

    final mediaItems = (decoded['mediaItems'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WhiteboardMediaItem.fromJson)
        .toList();

    final updatedAt = json['updatedAt']?.toString() ?? DateTime.now().toIso8601String();
    final createdAt = json['createdAt']?.toString() ??
        decoded['createdAt']?.toString() ??
        updatedAt;
    final sortOrder = (json['sortOrder'] as num?)?.toInt() ??
        (decoded['sortOrder'] as num?)?.toInt() ??
        0;

    return WhiteboardNote(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Catatan Whiteboard',
      strokes: strokes,
      texts: texts,
      mediaItems: mediaItems,
      backgroundStyle: json['backgroundStyle']?.toString() ?? 'aurora',
      iconColorValue: (decoded['iconColorValue'] as num?)?.toInt() ?? 0xFF2563EB,
      logoImagePath: decoded['logoImagePath']?.toString() ?? '',
      lastViewX: (decoded['lastViewX'] as num?)?.toDouble() ?? 0.0,
      lastViewY: (decoded['lastViewY'] as num?)?.toDouble() ?? 0.0,
      lastViewScale: ((decoded['lastViewScale'] as num?)?.toDouble() ?? 1.0).clamp(0.35, 3.0),
      createdAt: createdAt,
      updatedAt: updatedAt,
      sortOrder: sortOrder,
      deleted: json['deleted'] == true || json['deleted'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'canvasJson': encodeCanvasJson(),
        'backgroundStyle': backgroundStyle,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'sortOrder': sortOrder,
        'deleted': deleted,
      };
}
