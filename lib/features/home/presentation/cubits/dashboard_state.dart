// lib/features/home/presentation/cubits/dashboard_state.dart
import 'package:spendly/features/home/domain/entities/dashboard_data.dart';

abstract class DashboardState {}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final DashboardData data;
  final DateTime selectedMonth;
  final String userRole;

  DashboardLoaded({
    required this.data,
    required this.selectedMonth,
    required this.userRole,
  });

  // Helper per verificare se l'utente è admin
  bool get isAdmin => userRole == 'admin';
  
  // Helper per verificare se l'utente è in una famiglia
  bool get hasFamily => data.familyExpenses > 0 || data.memberBreakdown.isNotEmpty;
}

class DashboardError extends DashboardState {
  final String message;

  DashboardError(this.message);
}