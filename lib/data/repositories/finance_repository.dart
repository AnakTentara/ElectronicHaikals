import 'package:uuid/uuid.dart';
import 'package:e_haikals/data/models/debt_model.dart';
import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/local_db_service.dart';

class FinanceRepository {
  FinanceRepository({
    required LocalDbService localDb,
    required BackendApiService api,
  })  : _localDb = localDb,
        _api = api;

  final LocalDbService _localDb;
  final BackendApiService _api;
  final Uuid _uuid = const Uuid();

  Future<List<SavingsGoal>> getGoals() => _localDb.getAllGoals();
  Future<List<SavingsTransaction>> getTransactions() => _localDb.getAllTransactions();
  Future<List<DebtEntry>> getDebts() => _localDb.getAllDebts();

  Future<SavingsGoal> saveGoal({
    String? id,
    required String title,
    required String category,
    required int targetAmount,
    required int currentAmount,
    String icon = 'wallet',
    String colorHex = '#3B82F6',
    bool completed = false,
    String? completedAt,
    String completionNote = '',
  }) async {
    final now = DateTime.now().toIso8601String();
    final goal = SavingsGoal(
      id: id ?? _uuid.v4(),
      title: title,
      category: category,
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      icon: icon,
      colorHex: colorHex,
      completed: completed,
      completedAt: completedAt,
      completionNote: completionNote,
      updatedAt: now,
    );
    await _localDb.upsertGoal(goal);
    _syncQuietly();
    return goal;
  }

  Future<void> completeGoal(
    SavingsGoal goal, {
    String note = '',
    bool spendBalance = true,
  }) async {
    final now = DateTime.now().toIso8601String();
    final cleanedNote = note.trim();
    if (spendBalance && goal.currentAmount > 0) {
      final tx = SavingsTransaction(
        id: _uuid.v4(),
        goalId: goal.id,
        amount: goal.currentAmount,
        type: 'complete',
        note: cleanedNote.isEmpty ? 'Target tercapai & digunakan (${goal.title})' : cleanedNote,
        createdAt: now,
        updatedAt: now,
      );
      await _localDb.upsertTransaction(tx);
    }

    await _localDb.upsertGoal(
      goal.copyWith(
        completed: true,
        completedAt: now,
        completionNote: cleanedNote.isEmpty ? 'Keinginan tercapai & telah digunakan' : cleanedNote,
        currentAmount: spendBalance ? 0 : goal.currentAmount,
        updatedAt: now,
      ),
    );
    _syncQuietly();
  }

  Future<void> reopenGoal(SavingsGoal goal) async {
    final now = DateTime.now().toIso8601String();
    await _localDb.upsertGoal(
      SavingsGoal(
        id: goal.id,
        title: goal.title,
        category: goal.category,
        targetAmount: goal.targetAmount,
        currentAmount: goal.currentAmount,
        icon: goal.icon,
        colorHex: goal.colorHex,
        completed: false,
        completedAt: null,
        completionNote: '',
        updatedAt: now,
        deleted: goal.deleted,
      ),
    );
    _syncQuietly();
  }

  Future<void> deleteGoal(SavingsGoal goal) async {
    await _localDb.upsertGoal(
      goal.copyWith(deleted: true, updatedAt: DateTime.now().toIso8601String()),
    );
    _syncQuietly();
  }

  Future<void> recordSavingsTransaction({
    required SavingsGoal goal,
    required int amount,
    required String type,
    String note = '',
  }) async {
    final now = DateTime.now().toIso8601String();
    final tx = SavingsTransaction(
      id: _uuid.v4(),
      goalId: goal.id,
      amount: amount,
      type: type,
      note: note,
      createdAt: now,
      updatedAt: now,
    );
    final updatedAmount = type == 'deposit'
        ? goal.currentAmount + amount
        : (goal.currentAmount - amount).clamp(0, 1 << 60);

    await _localDb.upsertTransaction(tx);
    await _localDb.upsertGoal(goal.copyWith(currentAmount: updatedAmount, updatedAt: now));
    _syncQuietly();
  }

  Future<DebtEntry> saveDebt({
    String? id,
    required String personName,
    required String direction,
    required int amount,
    int paidAmount = 0,
    String note = '',
    String? dueDate,
    bool? settled,
    String? createdAt,
  }) async {
    final now = DateTime.now().toIso8601String();
    final isSettled = settled ?? (paidAmount >= amount && amount > 0);
    final entry = DebtEntry(
      id: id ?? _uuid.v4(),
      personName: personName,
      direction: direction,
      amount: amount,
      paidAmount: paidAmount.clamp(0, amount),
      note: note,
      dueDate: dueDate,
      settled: isSettled,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );
    await _localDb.upsertDebt(entry);
    _syncQuietly();
    return entry;
  }

  Future<void> payDebtInstallment(DebtEntry entry, int payAmount) async {
    final nextPaid = (entry.paidAmount + payAmount).clamp(0, entry.amount);
    final isSettled = nextPaid >= entry.amount;
    await _localDb.upsertDebt(
      entry.copyWith(
        paidAmount: nextPaid,
        settled: isSettled,
        updatedAt: DateTime.now().toIso8601String(),
      ),
    );
    _syncQuietly();
  }

  Future<void> toggleDebtSettled(DebtEntry entry) async {
    final nextSettled = !entry.settled;
    await _localDb.upsertDebt(
      entry.copyWith(
        settled: nextSettled,
        paidAmount: nextSettled ? entry.amount : 0,
        updatedAt: DateTime.now().toIso8601String(),
      ),
    );
    _syncQuietly();
  }

  Future<void> deleteDebt(DebtEntry entry) async {
    await _localDb.upsertDebt(
      entry.copyWith(deleted: true, updatedAt: DateTime.now().toIso8601String()),
    );
    _syncQuietly();
  }

  Future<bool> syncAll() async {
    final goals = await _localDb.getAllGoals(includeDeleted: true);
    final txs = await _localDb.getAllTransactions(includeDeleted: true);
    final debts = await _localDb.getAllDebts(includeDeleted: true);
    final notes = await _localDb.getAllNotes(includeDeleted: true);

    final merged = await _api.syncAll({
      'savingsGoals': goals.map((e) => e.toJson()).toList(),
      'savingsTransactions': txs.map((e) => e.toJson()).toList(),
      'debts': debts.map((e) => e.toJson()).toList(),
      'whiteboardNotes': notes.map((e) => e.toJson()).toList(),
    });

    for (final raw in (merged['savingsGoals'] as List<dynamic>? ?? const [])) {
      if (raw is Map<String, dynamic>) {
        await _localDb.upsertGoal(SavingsGoal.fromJson(raw));
      }
    }
    for (final raw in (merged['savingsTransactions'] as List<dynamic>? ?? const [])) {
      if (raw is Map<String, dynamic>) {
        await _localDb.upsertTransaction(SavingsTransaction.fromJson(raw));
      }
    }
    for (final raw in (merged['debts'] as List<dynamic>? ?? const [])) {
      if (raw is Map<String, dynamic>) {
        await _localDb.upsertDebt(DebtEntry.fromJson(raw));
      }
    }
    for (final raw in (merged['whiteboardNotes'] as List<dynamic>? ?? const [])) {
      if (raw is Map<String, dynamic>) {
        await _localDb.upsertNote(WhiteboardNote.fromJson(raw));
      }
    }
    return true;
  }

  void _syncQuietly() {
    syncAll().catchError((_) => false);
  }
}
