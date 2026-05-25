import 'package:flutter/material.dart';
import 'package:spendly/features/expenses/domain/entities/expense_user.dart';
import 'package:spendly/features/expenses/domain/repos/expense_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseExpensesRepo implements ExpenseRepo {
  final SupabaseClient supabase = Supabase.instance.client;

  @override
  Future<void> addExpense(ExpenseUser expense) async {
    try {
      debugPrint('📤 Repository: Adding expense to database');
      
      final data = expense.toInsertJson();
      debugPrint('📤 Data to insert: $data');
      
      await supabase.from('expenses').insert(data);
      
      debugPrint('✅ Repository: Expense added successfully');
    } catch (e) {
      debugPrint('❌ Repository: Error adding expense: $e');
      throw Exception('Error adding expense: $e');
    }
  }

  /// 2️⃣ READ (my expenses per mese)
  @override
  Future<List<ExpenseUser>> getMyExpenses({
    required String userId,
    required DateTime month,
  }) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);

    try {
      debugPrint('📥 Repository: Fetching expenses for user $userId');
      debugPrint('📥 Date range: $start to $end');
      
      final res = await supabase
          .from('expenses')
          .select()
          .eq('user_id', userId)
          .gte('expense_date', start.toIso8601String())
          .lt('expense_date', end.toIso8601String())
          .order('expense_date', ascending: false);

      final expenses = res.map<ExpenseUser>((e) => ExpenseUser.fromJson(e)).toList();
      
      debugPrint('✅ Repository: Fetched ${expenses.length} expenses');
      
      return expenses;
    } catch (e) {
      debugPrint('❌ Repository: Error fetching expenses: $e');
      throw Exception('Error fetching expenses: $e');
    }
  }

  /// 3️⃣ DELETE
  @override
  Future<void> deleteExpense(String expenseId) async {
    try {
      debugPrint('🗑️ Repository: Deleting expense $expenseId');
      
      await supabase.from('expenses').delete().eq('id', expenseId);
      
      debugPrint('✅ Repository: Expense deleted successfully');
    } catch (e) {
      debugPrint('❌ Repository: Error deleting expense: $e');
      throw Exception('Error deleting expense: $e');
    }
  }

  /// 4️⃣ UPDATE
  @override
  Future<void> updateExpense(ExpenseUser expense) async {
    try {
      debugPrint('📝 Repository: Updating expense ${expense.id}');
      
      final data = expense.toUpdateJson();
      debugPrint('📝 Data to update: $data');
      debugPrint('📝 Expense ID: ${expense.id}');
      
      if (expense.id == null || expense.id!.isEmpty) {
        throw Exception('Cannot update expense: ID is null or empty');
      }
      
      final response = await supabase
          .from('expenses')
          .update(data)
          .eq('id', expense.id!)
          .select(); // Aggiungi .select() per verificare l'update
      
      debugPrint('✅ Repository: Update response: $response');
      debugPrint('✅ Repository: Expense updated successfully');
    } catch (e) {
      debugPrint('❌ Repository: Error updating expense: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
      throw Exception('Error updating expense: $e');
    }
  }
}