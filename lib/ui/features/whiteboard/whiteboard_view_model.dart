import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';
import 'package:e_haikals/data/repositories/notes_repository.dart';

enum WhiteboardTool { panTransform, draw, erase, addText }

class WhiteboardViewModel extends ChangeNotifier {
  WhiteboardViewModel({required NotesRepository repository}) : _repo = repository;

  final NotesRepository _repo;
  final Uuid _uuid = const Uuid();

  List<WhiteboardNote> _boards = const [];
  List<WhiteboardNote> get boards => _boards;

  int _activeIndex = 0;
  int get activeIndex => _activeIndex;

  WhiteboardNote? get activeBoard =>
      (_boards.isNotEmpty && _activeIndex < _boards.length) ? _boards[_activeIndex] : null;

  WhiteboardTool _tool = WhiteboardTool.panTransform;
  WhiteboardTool get tool => _tool;

  int _activeColorValue = 0xFF3B82F6;
  int get activeColorValue => _activeColorValue;

  int _activeTextColorValue = 0xFFF8FAFC;
  int get activeTextColorValue => _activeTextColorValue;

  int _activeTextBgColorValue = 0xCC2563EB;
  int get activeTextBgColorValue => _activeTextBgColorValue;

  double _strokeWidth = 4.0;
  double get strokeWidth => _strokeWidth;

  String? _selectedTextId;
  String? get selectedTextId => _selectedTextId;

  String? _selectedMediaId;
  String? get selectedMediaId => _selectedMediaId;

  List<Offset> _inProgressPoints = const [];
  List<Offset> get inProgressPoints => _inProgressPoints;

  /// Extended palette for large color picker popup (draw, text, sticky bg, board logo).
  static const List<int> paletteColors = [
    0xFF0F172A,
    0xFF334155,
    0xFF64748B,
    0xFFF8FAFC,
    0xFF3B82F6,
    0xFF2563EB,
    0xFF1D4ED8,
    0xFF06B6D4,
    0xFF10B981,
    0xFF16A34A,
    0xFF84CC16,
    0xFFEAB308,
    0xFFF97316,
    0xFFEF4444,
    0xFFEC4899,
    0xFF8B5CF6,
    0xFF6366F1,
    0xFFA855F7,
  ];

  Future<void> load() async {
    _boards = await _repo.getNotes();
    final lastId = await _repo.getLastActiveBoardId();
    if (lastId != null && lastId.isNotEmpty) {
      final idx = _boards.indexWhere((b) => b.id == lastId);
      if (idx >= 0) _activeIndex = idx;
    }
    if (_activeIndex >= _boards.length) _activeIndex = 0;
    notifyListeners();
  }

  void setTool(WhiteboardTool tool) {
    _tool = tool;
    if (tool != WhiteboardTool.panTransform) {
      _selectedTextId = null;
      _selectedMediaId = null;
    }
    notifyListeners();
  }

  void setColor(int colorValue) {
    _activeColorValue = colorValue;
    notifyListeners();
  }

  void setTextColor(int colorValue) {
    _activeTextColorValue = colorValue;
    final board = activeBoard;
    final selId = _selectedTextId;
    if (board != null && selId != null) {
      final updated = board.texts
          .map((t) => t.id == selId ? t.copyWith(colorValue: colorValue) : t)
          .toList();
      _replaceAndSave(board.copyWith(texts: updated));
      return;
    }
    notifyListeners();
  }

  void setTextBgColor(int bgColorValue) {
    _activeTextBgColorValue = bgColorValue;
    final board = activeBoard;
    final selId = _selectedTextId;
    if (board != null && selId != null) {
      final updated = board.texts
          .map((t) => t.id == selId ? t.copyWith(bgColorValue: bgColorValue) : t)
          .toList();
      _replaceAndSave(board.copyWith(texts: updated));
      return;
    }
    notifyListeners();
  }

  void setStrokeWidth(double width) {
    _strokeWidth = width;
    notifyListeners();
  }

  void selectBoard(int index) {
    if (index < 0 || index >= _boards.length) return;
    _activeIndex = index;
    _selectedTextId = null;
    _selectedMediaId = null;
    _repo.saveLastActiveBoardId(_boards[index].id);
    notifyListeners();
  }

  void selectBoardById(String id) {
    final idx = _boards.indexWhere((b) => b.id == id);
    if (idx >= 0) selectBoard(idx);
  }

  Future<void> reorderBoards(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _boards.length ||
        newIndex < 0 ||
        newIndex > _boards.length) {
      return;
    }
    final activeId = activeBoard?.id;
    final list = List<WhiteboardNote>.from(_boards);
    var target = newIndex;
    if (oldIndex < target) target -= 1;
    final moved = list.removeAt(oldIndex);
    list.insert(target, moved);

    final stamped = [
      for (var i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i),
    ];
    _boards = stamped;
    if (activeId != null) {
      final nextIdx = _boards.indexWhere((b) => b.id == activeId);
      if (nextIdx >= 0) _activeIndex = nextIdx;
    }
    notifyListeners();
    await _repo.saveNotesOrder(stamped);
  }

  Future<void> createBoard(String title, {int? iconColorValue, String? logoImagePath}) async {
    final created = (await _repo.createBoard(title, sortOrder: 0)).copyWith(
      iconColorValue: iconColorValue ?? _activeColorValue,
      logoImagePath: logoImagePath ?? '',
    );
    final shifted = [
      created,
      for (var i = 0; i < _boards.length; i++) _boards[i].copyWith(sortOrder: i + 1),
    ];
    _boards = shifted;
    _activeIndex = 0;
    _selectedTextId = null;
    _selectedMediaId = null;
    await _repo.saveLastActiveBoardId(created.id);
    notifyListeners();
    await _repo.saveNotesOrder(shifted);
  }

  Future<void> renameBoard(String id, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    final target = _boards.cast<WhiteboardNote?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => null,
        );
    if (target == null) return;
    await _replaceAndSave(target.copyWith(title: clean));
  }

  Future<void> updateBoardBranding(
    String id, {
    int? iconColorValue,
    String? logoImagePath,
    bool clearLogo = false,
  }) async {
    final target = _boards.cast<WhiteboardNote?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => null,
        );
    if (target == null) return;
    await _replaceAndSave(
      target.copyWith(
        iconColorValue: iconColorValue ?? target.iconColorValue,
        logoImagePath: clearLogo ? '' : (logoImagePath ?? target.logoImagePath),
      ),
    );
  }

  Future<void> saveBoardViewport(
    String id, {
    required double x,
    required double y,
    required double scale,
  }) async {
    final target = _boards.cast<WhiteboardNote?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => null,
        );
    if (target == null) return;
    final clampedScale = scale.clamp(0.35, 3.0);
    if ((target.lastViewX - x).abs() < 0.5 &&
        (target.lastViewY - y).abs() < 0.5 &&
        (target.lastViewScale - clampedScale).abs() < 0.005) {
      return;
    }
    final updated = target.copyWith(
      lastViewX: x,
      lastViewY: y,
      lastViewScale: clampedScale,
    );
    _boards = _boards.map((b) => b.id == id ? updated : b).toList();
    // Save quietly without bumping updatedAt or triggering unnecessary full rebuilds
    await _repo.saveNote(updated);
  }

  Future<void> deleteBoardById(String id) async {
    if (_boards.length <= 1) return;
    final target = _boards.cast<WhiteboardNote?>().firstWhere(
          (b) => b?.id == id,
          orElse: () => null,
        );
    if (target == null) return;
    await _repo.deleteNote(target);
    _boards = _boards.where((b) => b.id != id).toList();
    if (_activeIndex >= _boards.length) _activeIndex = 0;
    _selectedTextId = null;
    _selectedMediaId = null;
    if (_boards.isNotEmpty) {
      await _repo.saveLastActiveBoardId(_boards[_activeIndex].id);
    }
    notifyListeners();
  }

  Future<void> deleteActiveBoard() async {
    final board = activeBoard;
    if (board == null) return;
    await deleteBoardById(board.id);
  }

  void beginStroke(Offset point) {
    _inProgressPoints = [point];
    notifyListeners();
  }

  void appendStrokePoint(Offset point) {
    if (_inProgressPoints.isEmpty) return;
    _inProgressPoints = [..._inProgressPoints, point];
    notifyListeners();
  }

  Future<void> endStroke() async {
    final board = activeBoard;
    if (board == null || _inProgressPoints.isEmpty) {
      _inProgressPoints = const [];
      notifyListeners();
      return;
    }

    final stroke = WhiteboardStroke(
      id: _uuid.v4(),
      points: _inProgressPoints,
      colorValue: _activeColorValue,
      strokeWidth: _tool == WhiteboardTool.erase ? _strokeWidth * 3.2 : _strokeWidth,
      isEraser: _tool == WhiteboardTool.erase,
    );
    _inProgressPoints = const [];

    final updated = board.copyWith(
      strokes: [...board.strokes, stroke],
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _replaceAndSave(updated);
  }

  Future<void> undoLastStroke() async {
    final board = activeBoard;
    if (board == null || board.strokes.isEmpty) return;
    final next = List<WhiteboardStroke>.from(board.strokes)..removeLast();
    await _replaceAndSave(board.copyWith(strokes: next));
  }

  Future<void> clearDrawing() async {
    final board = activeBoard;
    if (board == null) return;
    await _replaceAndSave(board.copyWith(strokes: const []));
  }

  void selectTextItem(String? id) {
    _selectedTextId = id;
    if (id != null) _selectedMediaId = null;
    notifyListeners();
  }

  void selectMediaItem(String? id) {
    _selectedMediaId = id;
    if (id != null) _selectedTextId = null;
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedTextId == null && _selectedMediaId == null) return;
    _selectedTextId = null;
    _selectedMediaId = null;
    notifyListeners();
  }

  Future<WhiteboardTextItem?> addTextItem({
    required String text,
    Offset position = const Offset(140, 180),
    bool isSticky = true,
    int? colorValue,
    int? bgColorValue,
  }) async {
    final board = activeBoard;
    if (board == null || text.trim().isEmpty) return null;

    final item = WhiteboardTextItem(
      id: _uuid.v4(),
      text: text.trim(),
      x: position.dx,
      y: position.dy,
      scale: 1.0,
      rotation: 0.0,
      colorValue: colorValue ?? _activeTextColorValue,
      bgColorValue: bgColorValue ?? _activeTextBgColorValue,
      isSticky: isSticky,
    );

    _selectedTextId = item.id;
    _selectedMediaId = null;
    _tool = WhiteboardTool.panTransform;
    await _replaceAndSave(board.copyWith(texts: [...board.texts, item]));
    return item;
  }

  void updateTextTransformInMemory(
    String id, {
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) {
    final board = activeBoard;
    if (board == null) return;
    final updatedTexts = board.texts.map((t) {
      if (t.id != id) return t;
      return t.copyWith(x: x, y: y, scale: scale, rotation: rotation);
    }).toList();
    _replaceInMemory(board.copyWith(texts: updatedTexts));
  }

  Future<void> addMediaItem(WhiteboardMediaItem item) async {
    final board = activeBoard;
    if (board == null) return;
    _selectedMediaId = item.id;
    _selectedTextId = null;
    _tool = WhiteboardTool.panTransform;
    await _replaceAndSave(board.copyWith(mediaItems: [...board.mediaItems, item]));
  }

  void updateMediaTransformInMemory(
    String id, {
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) {
    final board = activeBoard;
    if (board == null) return;
    final updated = board.mediaItems.map((m) {
      if (m.id != id) return m;
      return m.copyWith(x: x, y: y, scale: scale, rotation: rotation);
    }).toList();
    _replaceInMemory(board.copyWith(mediaItems: updated));
  }

  Future<void> deleteMediaItem(String id) async {
    final board = activeBoard;
    if (board == null) return;
    final updated = board.mediaItems.where((m) => m.id != id).toList();
    if (_selectedMediaId == id) _selectedMediaId = null;
    await _replaceAndSave(board.copyWith(mediaItems: updated));
  }

  Future<void> commitActiveBoard() async {
    final board = activeBoard;
    if (board == null) return;
    await _repo.saveNote(board);
  }

  Future<void> updateTextContent(
    String id, {
    required String text,
    bool? isSticky,
    int? colorValue,
    int? bgColorValue,
  }) async {
    final board = activeBoard;
    if (board == null) return;
    final updatedTexts = board.texts.map((t) {
      if (t.id != id) return t;
      return t.copyWith(
        text: text.trim(),
        isSticky: isSticky,
        colorValue: colorValue,
        bgColorValue: bgColorValue,
      );
    }).toList();
    await _replaceAndSave(board.copyWith(texts: updatedTexts));
  }

  Future<void> deleteTextItem(String id) async {
    final board = activeBoard;
    if (board == null) return;
    final updatedTexts = board.texts.where((t) => t.id != id).toList();
    if (_selectedTextId == id) _selectedTextId = null;
    await _replaceAndSave(board.copyWith(texts: updatedTexts));
  }

  void _replaceInMemory(WhiteboardNote updated) {
    _boards = _boards.map((b) => b.id == updated.id ? updated : b).toList();
    notifyListeners();
  }

  Future<void> _replaceAndSave(WhiteboardNote updated) async {
    final stamped = updated.copyWith(updatedAt: DateTime.now().toIso8601String());
    _replaceInMemory(stamped);
    await _repo.saveNote(stamped);
  }
}
