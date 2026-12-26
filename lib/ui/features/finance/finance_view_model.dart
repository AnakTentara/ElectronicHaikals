import 'package:flutter/foundation.dart';
import 'package:e_haikals/data/models/debt_model.dart';
import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/data/repositories/finance_repository.dart';

class FinanceViewModel extends ChangeNotifier {
  FinanceViewModel({required FinanceRepository repository}) : _repo = repository;

  final FinanceRepository _repo;

  List<SavingsGoal> _goals = const [];
  List<SavingsGoal> get goals => _goals;

  List<SavingsTransaction> _transactions = const [];
  List<SavingsTransaction> get transactions => _transactions;

  List<DebtEntry> _debts = const [];
  List<DebtEntry> get debts => _debts;

  String _debtFilter = 'all'; // 'all' | 'owed_to_me' | 'i_owe' | 'settled'
  String get debtFilter => _debtFilter;

  bool _loading = false;
  bool get loading => _loading;

  bool _syncing = false;
  bool get syncing => _syncing;

  String? _syncStatus;
  String? get syncStatus => _syncStatus;

  int get totalSavings =>
      activeGoals.fold(0, (sum, g) => sum + g.currentAmount);
  int get totalSavingsTarget =>
      activeGoals.fold(0, (sum, g) => sum + g.targetAmount);

  List<SavingsGoal> get activeGoals => _goals.where((g) => !g.completed).toList();
  List<SavingsGoal> get completedGoals => _goals.where((g) => g.completed).toList();

  int get totalOwedToMe => _debts
      .where((d) => !d.settled && d.direction == 'owed_to_me')
      .fold(0, (sum, d) => sum + d.remainingAmount);

  int get totalIOwe => _debts
      .where((d) => !d.settled && d.direction == 'i_owe')
      .fold(0, (sum, d) => sum + d.remainingAmount);

  int get netDebtBalance => totalOwedToMe - totalIOwe;

  List<DebtEntry> get filteredDebts {
    switch (_debtFilter) {
      case 'owed_to_me':
        return _debts.where((d) => !d.settled && d.direction == 'owed_to_me').toList();
      case 'i_owe':
        return _debts.where((d) => !d.settled && d.direction == 'i_owe').toList();
      case 'settled':
        return _debts.where((d) => d.settled).toList();
      default:
        return _debts;
    }
  }

  Future<void> loadLocal() async {
    _loading = true;
    notifyListeners();
    try {
      _goals = await _repo.getGoals();
      _transactions = await _repo.getTransactions();
      _debts = await _repo.getDebts();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> syncNow() async {
    _syncing = true;
    _syncStatus = null;
    notifyListeners();
    try {
      await _repo.syncAll();
      await loadLocal();
      _syncStatus = 'Tersinkronisasi dengan haikaldev.my.id';
    } catch (_) {
      _syncStatus = 'Mode offline (data tetap tersimpan di HP)';
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  void setDebtFilter(String filter) {
    _debtFilter = filter;
    notifyListeners();
  }

  Future<void> addOrUpdateGoal({
    String? id,
    required String title,
    required String category,
    required int targetAmount,
    required int currentAmount,
    String colorHex = '#3B82F6',
    bool completed = false,
    String? completedAt,
    String completionNote = '',
  }) async {
    await _repo.saveGoal(
      id: id,
      title: title,
      category: category,
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      colorHex: colorHex,
      completed: completed,
      completedAt: completedAt,
      completionNote: completionNote,
    );
    await loadLocal();
  }

  Future<void> completeGoal(
    SavingsGoal goal, {
    String note = '',
    bool spendBalance = true,
  }) async {
    await _repo.completeGoal(goal, note: note, spendBalance: spendBalance);
    await loadLocal();
  }

  Future<void> reopenGoal(SavingsGoal goal) async {
    await _repo.reopenGoal(goal);
    await loadLocal();
  }

  Future<void> deleteGoal(SavingsGoal goal) async {
    await _repo.deleteGoal(goal);
    await loadLocal();
  }

  Future<void> mutateSavings({
    required SavingsGoal goal,
    required int amount,
    required String type,
    String note = '',
  }) async {
    if (amount <= 0) return;
    await _repo.recordSavingsTransaction(
      goal: goal,
      amount: amount,
      type: type,
      note: note,
    );
    await loadLocal();
  }

  List<SavingsTransaction> transactionsForGoal(String goalId) =>
      _transactions.where((t) => t.goalId == goalId).toList();

  Future<void> addDebt({
    required String personName,
    required String direction,
    required int amount,
    String note = '',
    String? dueDate,
  }) async {
    await _repo.saveDebt(
      personName: personName,
      direction: direction,
      amount: amount,
      note: note,
      dueDate: dueDate,
    );
    await loadLocal();
  }

  Future<void> updateDebt(
    DebtEntry entry, {
    required String personName,
    required String direction,
    required int amount,
    String note = '',
    String? dueDate,
  }) async {
    await _repo.saveDebt(
      id: entry.id,
      personName: personName,
      direction: direction,
      amount: amount,
      paidAmount: entry.paidAmount,
      note: note,
      dueDate: dueDate,
      settled: entry.settled,
      createdAt: entry.createdAt,
    );
    await loadLocal();
  }

  Future<void> payInstallment(DebtEntry entry, int amount) async {
    if (amount <= 0) return;
    await _repo.payDebtInstallment(entry, amount);
    await loadLocal();
  }

  Future<void> toggleSettled(DebtEntry entry, {String? settleNote}) async {
    final cleanedNote = settleNote?.trim() ?? '';
    if (!entry.settled && cleanedNote.isNotEmpty) {
      final mergedNote = entry.note.trim().isEmpty
          ? 'Lunas: $cleanedNote'
          : '${entry.note.trim()} • Lunas: $cleanedNote';
      await _repo.saveDebt(
        id: entry.id,
        personName: entry.personName,
        direction: entry.direction,
        amount: entry.amount,
        paidAmount: entry.amount,
        note: mergedNote,
        dueDate: entry.dueDate,
        settled: true,
        createdAt: entry.createdAt,
      );
      await loadLocal();
      return;
    }
    await _repo.toggleDebtSettled(entry);
    await loadLocal();
  }

  Future<void> deleteDebt(DebtEntry entry) async {
    await _repo.deleteDebt(entry);
    await loadLocal();
  }
}
