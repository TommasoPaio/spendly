// lib/features/home/domain/repos/dashboard_repo.dart
import 'package:spendly/features/home/domain/entities/dashboard_data.dart';

abstract class DashboardRepo {
  Future<DashboardData> getDashboardData({
    required String userId,
    required String? familyName,
    required DateTime month,
    required String userRole,
    required String userEmail,
  });
}