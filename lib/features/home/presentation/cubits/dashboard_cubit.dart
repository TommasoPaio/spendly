// lib/features/home/presentation/cubits/dashboard_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/home/domain/repos/dashboard_repo.dart';
import 'package:spendly/features/home/presentation/cubits/dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepo dashboardRepo;

  DashboardCubit({required this.dashboardRepo}) : super(DashboardInitial());

  Future<void> loadDashboard({
    required String userId,
    required String? familyName,
    required DateTime month,
    required String userRole,
    required String userEmail,
  }) async {
    try {
      emit(DashboardLoading());

      final data = await dashboardRepo.getDashboardData(
        userId: userId,
        familyName: familyName,
        month: month,
        userRole: userRole,
        userEmail: userEmail,
      );

      emit(DashboardLoaded(
        data: data,
        selectedMonth: month,
        userRole: userRole,
      ));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  Future<void> changeMonth({
    required String userId,
    required String? familyName,
    required DateTime newMonth,
    required String userRole,
    required String userEmail,
  }) async {
    await loadDashboard(
      userId: userId,
      familyName: familyName,
      month: newMonth,
      userRole: userRole,
      userEmail: userEmail,
    );
  }

  void reset() {
    emit(DashboardInitial());
  }
}