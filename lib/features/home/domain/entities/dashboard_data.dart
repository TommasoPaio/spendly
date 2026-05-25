class DashboardData {
  final double totalMonth;
  final double myExpenses;
  final double familyExpenses;
  final Map<String, double> categoryBreakdown;
  final Map<String, double> memberBreakdown;
  final double? previousMonthTotal;

  DashboardData({
    required this.totalMonth,
    required this.myExpenses,
    required this.familyExpenses,
    required this.categoryBreakdown,
    required this.memberBreakdown,
    this.previousMonthTotal,
  });

  double get deltaVsPreviousMonth {
    if (previousMonthTotal == null || previousMonthTotal == 0) return 0;
    return totalMonth - previousMonthTotal!;
  }

  double get deltaPercentage {
    if (previousMonthTotal == null || previousMonthTotal == 0) return 0;
    return ((totalMonth - previousMonthTotal!) / previousMonthTotal!) * 100;
  }

  bool get hasPreviousMonthData =>
      previousMonthTotal != null && previousMonthTotal! > 0;
}
