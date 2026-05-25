import 'package:spendly/features/expenses/domain/entities/expense_user.dart';

abstract class ExpenseRepo {
  Future<void> addExpense(ExpenseUser expense);

  Future<List<ExpenseUser>> getMyExpenses({
    required String userId,
    required DateTime month,
  });

  Future<void> deleteExpense(String expenseId);

  Future<void> updateExpense(ExpenseUser expense);
}
