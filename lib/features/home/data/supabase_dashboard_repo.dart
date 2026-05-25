// lib/features/home/data/supabase_dashboard_repo.dart
import 'package:flutter/material.dart';
import 'package:spendly/features/home/domain/entities/dashboard_data.dart';
import 'package:spendly/features/home/domain/repos/dashboard_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseDashboardRepo implements DashboardRepo {
  final SupabaseClient supabase = Supabase.instance.client;

  @override
  Future<DashboardData> getDashboardData({
    required String userId,
    required String? familyName,
    required DateTime month,
    required String userRole,
    required String userEmail,
  }) async {
    try {
      debugPrint('📊 Dashboard: Loading data for $userEmail (role: $userRole)');
      debugPrint('📊 Family: $familyName, Month: ${month.year}-${month.month}');

      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

      // 1️⃣ Fetch MY expenses (personal + family created by me)
      final myExpensesData = await supabase
          .from('expenses')
          .select()
          .eq('user_id', userId)
          .gte('expense_date', start.toIso8601String())
          .lte('expense_date', end.toIso8601String());

      debugPrint('📊 My expenses count: ${myExpensesData.length}');

      final double myExpensesTotal = myExpensesData.fold(
        0.0,
        (sum, expense) => sum + (expense['amount'] as num).toDouble(),
      );

      // 2️⃣ Fetch ALL FAMILY expenses (if family exists)
      double familyExpensesTotal = 0.0;
      Map<String, double> categoryBreakdown = {};
      Map<String, double> memberBreakdown = {};

      if (familyName != null && familyName.isNotEmpty) {
        // Fetch ALL family expenses from ALL members
        final familyExpensesData = await supabase
            .from('expenses')
            .select()
            .eq('family_name', familyName)
            .eq('is_family', true)
            .gte('expense_date', start.toIso8601String())
            .lte('expense_date', end.toIso8601String());

        debugPrint('📊 Family expenses count: ${familyExpensesData.length}');

        familyExpensesTotal = familyExpensesData.fold(
          0.0,
          (sum, expense) => sum + (expense['amount'] as num).toDouble(),
        );

        // Build member breakdown (ALL family members)
        for (var expense in familyExpensesData) {
          final expenseUserEmail = expense['user_email'] as String;
          final amount = (expense['amount'] as num).toDouble();
          memberBreakdown[expenseUserEmail] =
              (memberBreakdown[expenseUserEmail] ?? 0) + amount;

          // Add to category breakdown
          final category = expense['category'] as String;
          categoryBreakdown[category] = (categoryBreakdown[category] ?? 0) + amount;
        }
      }

      // 3️⃣ Build category breakdown
      // Include MY personal expenses + family expenses
      for (var expense in myExpensesData) {
        // Solo spese personali (le family sono già nel breakdown sopra)
        if (expense['is_family'] == false) {
          final category = expense['category'] as String;
          final amount = (expense['amount'] as num).toDouble();
          categoryBreakdown[category] = (categoryBreakdown[category] ?? 0) + amount;
        }
      }

      // 4️⃣ Calculate total month
      // Total = my personal expenses + ALL family expenses (from all members)
      final personalOnly = myExpensesData.where((e) => e['is_family'] == false);
      final personalTotal = personalOnly.fold(
        0.0,
        (sum, expense) => sum + (expense['amount'] as num).toDouble(),
      );

      final totalMonth = personalTotal + familyExpensesTotal;

      debugPrint('📊 Personal total: €$personalTotal');
      debugPrint('📊 Family total: €$familyExpensesTotal');
      debugPrint('📊 Total month: €$totalMonth');

      // 5️⃣ Get previous month data
      double? previousMonthTotal;
      try {
        final prevMonth = DateTime(month.year, month.month - 1);
        final prevStart = DateTime(prevMonth.year, prevMonth.month, 1);
        final prevEnd = DateTime(prevMonth.year, prevMonth.month + 1, 0, 23, 59, 59);

        final prevMyExpenses = await supabase
            .from('expenses')
            .select()
            .eq('user_id', userId)
            .gte('expense_date', prevStart.toIso8601String())
            .lte('expense_date', prevEnd.toIso8601String());

        final prevPersonalTotal = prevMyExpenses
            .where((e) => e['is_family'] == false)
            .fold(0.0, (sum, e) => sum + (e['amount'] as num).toDouble());

        double prevFamilyTotal = 0.0;
        if (familyName != null && familyName.isNotEmpty) {
          final prevFamilyExpenses = await supabase
              .from('expenses')
              .select()
              .eq('family_name', familyName)
              .eq('is_family', true)
              .gte('expense_date', prevStart.toIso8601String())
              .lte('expense_date', prevEnd.toIso8601String());

          prevFamilyTotal = prevFamilyExpenses.fold(
            0.0,
            (sum, e) => sum + (e['amount'] as num).toDouble(),
          );
        }

        previousMonthTotal = prevPersonalTotal + prevFamilyTotal;
        debugPrint('📊 Previous month total: €$previousMonthTotal');
      } catch (e) {
        debugPrint('⚠️ Error fetching previous month: $e');
      }

      return DashboardData(
        totalMonth: totalMonth,
        myExpenses: myExpensesTotal,
        familyExpenses: familyExpensesTotal,
        categoryBreakdown: categoryBreakdown,
        memberBreakdown: memberBreakdown,
        previousMonthTotal: previousMonthTotal,
      );
    } catch (e) {
      debugPrint('❌ Error fetching dashboard data: $e');
      throw Exception('Error fetching dashboard data: $e');
    }
  }
}