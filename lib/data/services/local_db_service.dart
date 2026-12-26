import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:e_haikals/data/models/debt_model.dart';
import 'package:e_haikals/data/models/reminder_model.dart';
import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';

class LocalDbService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'e_haikals.db');
    _db = await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE savings_goals (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            target_amount INTEGER NOT NULL,
            current_amount INTEGER NOT NULL,
            icon TEXT NOT NULL,
            color_hex TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0,
            completed_at TEXT,
            completion_note TEXT NOT NULL DEFAULT '',
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE savings_transactions (
            id TEXT PRIMARY KEY,
            goal_id TEXT NOT NULL,
            amount INTEGER NOT NULL,
            type TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE debts (
            id TEXT PRIMARY KEY,
            person_name TEXT NOT NULL,
            direction TEXT NOT NULL,
            amount INTEGER NOT NULL,
            paid_amount INTEGER NOT NULL,
            note TEXT NOT NULL,
            due_date TEXT,
            settled INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE whiteboard_notes (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            canvas_json TEXT NOT NULL,
            background_style TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await _createRemindersTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (final ddl in const [
            'ALTER TABLE savings_goals ADD COLUMN completed INTEGER NOT NULL DEFAULT 0',
            'ALTER TABLE savings_goals ADD COLUMN completed_at TEXT',
            "ALTER TABLE savings_goals ADD COLUMN completion_note TEXT NOT NULL DEFAULT ''",
          ]) {
            try {
              await db.execute(ddl);
            } catch (_) {}
          }
          await _createRemindersTable(db);
        }
      },
    );
    return _db!;
  }

  Future<void> _createRemindersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reminders (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        kind TEXT NOT NULL DEFAULT 'todo',
        due_at TEXT,
        repeat_rule TEXT NOT NULL DEFAULT 'none',
        priority TEXT NOT NULL DEFAULT 'normal',
        completed INTEGER NOT NULL DEFAULT 0,
        sound_enabled INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<List<SavingsGoal>> getAllGoals({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'savings_goals',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'completed ASC, updated_at DESC',
    );
    return rows
        .map(
          (r) => SavingsGoal(
            id: r['id'] as String,
            title: r['title'] as String,
            category: r['category'] as String,
            targetAmount: r['target_amount'] as int,
            currentAmount: r['current_amount'] as int,
            icon: r['icon'] as String,
            colorHex: r['color_hex'] as String,
            completed: (r['completed'] as int? ?? 0) == 1,
            completedAt: r['completed_at'] as String?,
            completionNote: (r['completion_note'] as String?) ?? '',
            updatedAt: r['updated_at'] as String,
            deleted: (r['deleted'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> upsertGoal(SavingsGoal goal) async {
    final db = await database;
    await db.insert(
      'savings_goals',
      {
        'id': goal.id,
        'title': goal.title,
        'category': goal.category,
        'target_amount': goal.targetAmount,
        'current_amount': goal.currentAmount,
        'icon': goal.icon,
        'color_hex': goal.colorHex,
        'completed': goal.completed ? 1 : 0,
        'completed_at': goal.completedAt,
        'completion_note': goal.completionNote,
        'updated_at': goal.updatedAt,
        'deleted': goal.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SavingsTransaction>> getAllTransactions({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'savings_transactions',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (r) => SavingsTransaction(
            id: r['id'] as String,
            goalId: r['goal_id'] as String,
            amount: r['amount'] as int,
            type: r['type'] as String,
            note: r['note'] as String,
            createdAt: r['created_at'] as String,
            updatedAt: r['updated_at'] as String,
            deleted: (r['deleted'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> upsertTransaction(SavingsTransaction tx) async {
    final db = await database;
    await db.insert(
      'savings_transactions',
      {
        'id': tx.id,
        'goal_id': tx.goalId,
        'amount': tx.amount,
        'type': tx.type,
        'note': tx.note,
        'created_at': tx.createdAt,
        'updated_at': tx.updatedAt,
        'deleted': tx.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DebtEntry>> getAllDebts({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'debts',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'settled ASC, updated_at DESC',
    );
    return rows
        .map(
          (r) => DebtEntry(
            id: r['id'] as String,
            personName: r['person_name'] as String,
            direction: r['direction'] as String,
            amount: r['amount'] as int,
            paidAmount: r['paid_amount'] as int,
            note: r['note'] as String,
            dueDate: r['due_date'] as String?,
            settled: (r['settled'] as int) == 1,
            createdAt: r['created_at'] as String,
            updatedAt: r['updated_at'] as String,
            deleted: (r['deleted'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> upsertDebt(DebtEntry debt) async {
    final db = await database;
    await db.insert(
      'debts',
      {
        'id': debt.id,
        'person_name': debt.personName,
        'direction': debt.direction,
        'amount': debt.amount,
        'paid_amount': debt.paidAmount,
        'note': debt.note,
        'due_date': debt.dueDate,
        'settled': debt.settled ? 1 : 0,
        'created_at': debt.createdAt,
        'updated_at': debt.updatedAt,
        'deleted': debt.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<WhiteboardNote>> getAllNotes({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'whiteboard_notes',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'updated_at DESC',
    );
    return rows
        .map(
          (r) => WhiteboardNote.fromJson({
            'id': r['id'],
            'title': r['title'],
            'canvasJson': r['canvas_json'],
            'backgroundStyle': r['background_style'],
            'updatedAt': r['updated_at'],
            'deleted': r['deleted'],
          }),
        )
        .toList();
  }

  Future<void> upsertNote(WhiteboardNote note) async {
    final db = await database;
    await db.insert(
      'whiteboard_notes',
      {
        'id': note.id,
        'title': note.title,
        'canvas_json': note.encodeCanvasJson(),
        'background_style': note.backgroundStyle,
        'updated_at': note.updatedAt,
        'deleted': note.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<EssentialReminder>> getAllReminders({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'completed ASC, due_at ASC, updated_at DESC',
    );
    return rows
        .map(
          (r) => EssentialReminder(
            id: r['id'] as String,
            title: r['title'] as String,
            note: (r['note'] as String?) ?? '',
            kind: (r['kind'] as String?) ?? 'todo',
            dueAt: r['due_at'] as String?,
            repeatRule: (r['repeat_rule'] as String?) ?? 'none',
            priority: (r['priority'] as String?) ?? 'normal',
            completed: (r['completed'] as int? ?? 0) == 1,
            soundEnabled: (r['sound_enabled'] as int? ?? 1) == 1,
            createdAt: r['created_at'] as String,
            updatedAt: r['updated_at'] as String,
            deleted: (r['deleted'] as int? ?? 0) == 1,
          ),
        )
        .toList();
  }

  Future<void> upsertReminder(EssentialReminder item) async {
    final db = await database;
    await db.insert(
      'reminders',
      {
        'id': item.id,
        'title': item.title,
        'note': item.note,
        'kind': item.kind,
        'due_at': item.dueAt,
        'repeat_rule': item.repeatRule,
        'priority': item.priority,
        'completed': item.completed ? 1 : 0,
        'sound_enabled': item.soundEnabled ? 1 : 0,
        'created_at': item.createdAt,
        'updated_at': item.updatedAt,
        'deleted': item.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
