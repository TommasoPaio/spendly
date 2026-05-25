import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/expenses/domain/entities/expense_user.dart';
import 'package:spendly/features/expenses/domain/repos/expense_repo.dart';
import 'package:spendly/features/expenses/presentation/cubits/expenses_state.dart';

class ExpensesCubit extends Cubit<ExpensesState> {
  final ExpenseRepo expenseRepo;

  ExpensesCubit({required this.expenseRepo}) : super(ExpensesInitial());

  /// 🔹 LOAD MY EXPENSES (per mese)
  Future<void> loadMyExpenses({
    required String userId,
    required DateTime month,
  }) async {
    try {
      emit(ExpensesLoading());

      final expenses = await expenseRepo.getMyExpenses(
        userId: userId,
        month: month,
      );

      emit(ExpensesLoaded(expenses));
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  /// ➕ ADD EXPENSE
  Future<void> addExpense({
    required ExpenseUser expense,
    required String userId,
    required DateTime month,
  }) async {
    try {
      emit(ExpensesLoading());

      await expenseRepo.addExpense(expense);

      // reload list after insert
      final updatedExpenses = await expenseRepo.getMyExpenses(
        userId: userId,
        month: month,
      );

      emit(ExpensesLoaded(updatedExpenses));
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  /// ✏️ UPDATE EXPENSE
  Future<void> updateExpense({
    required ExpenseUser expense,
  }) async {
    try {
      print('🔵 Cubit: Updating expense ${expense.id}');
      print('🔵 Amount: ${expense.amount}, Category: ${expense.category}');
      
      // Update nel database
      await expenseRepo.updateExpense(expense);
      
      print('✅ Cubit: Database update completed');

      // Update locale nello state
      if (state is ExpensesLoaded) {
        final current = (state as ExpensesLoaded).expenses;

        // Se la lista è vuota, non fare nulla
        if (current.isEmpty) {
          emit(ExpensesLoaded([]));
          return;
        }

        // Rimuovi la spesa vecchia dalla lista
        final updated = current.where((e) => e.id != expense.id).toList();

        // Aggiungi la spesa aggiornata solo se appartiene allo stesso mese
        // della prima spesa nella lista corrente (che rappresenta il mese visualizzato)
        if (_isSameMonth(expense.date, current.first.date)) {
          updated.add(expense);
          // Riordina per data decrescente
          updated.sort((a, b) => b.date.compareTo(a.date));
        }

        print('🔵 Cubit: Emitting updated state with ${updated.length} expenses');
        emit(ExpensesLoaded(updated));
      }
    } catch (e) {
      print('❌ Cubit: Error updating expense: $e');
      emit(ExpensesError(e.toString()));
    }
  }

  /// 🗑 DELETE EXPENSE
  Future<void> deleteExpense({
    required String expenseId,
    required String userId,
    required DateTime month,
  }) async {
    try {
      emit(ExpensesLoading());

      await expenseRepo.deleteExpense(expenseId);

      final updatedExpenses = await expenseRepo.getMyExpenses(
        userId: userId,
        month: month,
      );

      emit(ExpensesLoaded(updatedExpenses));
    } catch (e) {
      emit(ExpensesError(e.toString()));
    }
  }

  /// 🔄 Helper: Controlla se due date appartengono allo stesso mese
  bool _isSameMonth(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month;
  }

  void reset() {
    emit(ExpensesInitial());
  }
}