import 'package:spendly/features/expenses/domain/entities/expense_user.dart';

abstract class ExpensesState {}

/// initial
class ExpensesInitial extends ExpensesState {}

/// loading
class ExpensesLoading extends ExpensesState {}

/// loaded list
class ExpensesLoaded extends ExpensesState {
  final List<ExpenseUser> expenses;
  ExpensesLoaded(this.expenses);
}

/// action success (add / update / delete)
class ExpensesActionSuccess extends ExpensesState {}

/// error
class ExpensesError extends ExpensesState {
  final String message;
  ExpensesError(this.message);
}
