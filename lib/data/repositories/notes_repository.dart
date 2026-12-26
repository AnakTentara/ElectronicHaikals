import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/local_db_service.dart';

class NotesRepository {
  NotesRepository({
    required LocalDbService localDb,
    required BackendApiService api,
  })  : _localDb = localDb,
        _api = api;

  final LocalDbService _localDb;
  final BackendApiService _api;
  final Uuid _uuid = const Uuid();
  static const _kLastBoardId = 'whiteboard_last_active_board_id';

  Future<String?> getLastActiveBoardId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kLastBoardId);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastActiveBoardId(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastBoardId, id);
    } catch (_) {}
  }

  Future<List<WhiteboardNote>> getNotes() async {
    final notes = await _localDb.getAllNotes();
    if (notes.isEmpty) {
      final starter = WhiteboardNote(
        id: _uuid.v4(),
        title: 'Papan Ide Haikal',
        strokes: const [],
        texts: const [
          WhiteboardTextItem(
            id: 'welcome-sticky',
            text: 'Drag, cubit untuk scale/rotate, atau tap untuk edit catatan bebas!',
            x: 80,
            y: 130,
            scale: 1.0,
            rotation: -0.04,
            colorValue: 0xFFF8FAFC,
            bgColorValue: 0xAA3B82F6,
            isSticky: true,
          ),
        ],
        backgroundStyle: 'aurora',
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
        sortOrder: 0,
      );
      await _localDb.upsertNote(starter);
      return [starter];
    }
    notes.sort((a, b) {
      final cmp = a.sortOrder.compareTo(b.sortOrder);
      if (cmp != 0) return cmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return notes;
  }

  Future<WhiteboardNote> createBoard(String title, {int sortOrder = 0}) async {
    final now = DateTime.now().toIso8601String();
    final note = WhiteboardNote(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Whiteboard Baru' : title.trim(),
      strokes: const [],
      texts: const [],
      backgroundStyle: 'aurora',
      createdAt: now,
      updatedAt: now,
      sortOrder: sortOrder,
    );
    await _localDb.upsertNote(note);
    _syncQuietly(note);
    return note;
  }

  Future<void> saveNotesOrder(List<WhiteboardNote> ordered) async {
    for (final n in ordered) {
      await _localDb.upsertNote(n);
    }
    _api.syncAll({
      'whiteboardNotes': ordered.map((e) => e.toJson()).toList(),
    }).catchError((_) => <String, dynamic>{});
  }

  Future<void> saveNote(WhiteboardNote note) async {
    final updated = note.copyWith(updatedAt: DateTime.now().toIso8601String());
    await _localDb.upsertNote(updated);
    _syncQuietly(updated);
  }

  Future<void> deleteNote(WhiteboardNote note) async {
    final deleted = note.copyWith(
      deleted: true,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _localDb.upsertNote(deleted);
    _syncQuietly(deleted);
  }

  void _syncQuietly(WhiteboardNote note) {
    _api.syncAll({
      'whiteboardNotes': [note.toJson()],
    }).catchError((_) => <String, dynamic>{});
  }
}
