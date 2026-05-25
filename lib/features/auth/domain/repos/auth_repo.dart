/*

Auth repository - Outlines the possible auth operations for this app

 */

import 'package:spendly/features/auth/domain/entities/app_user.dart';

abstract class AuthRepo {
  Future<AppUser?> loginWithEmailPassword(String email, String passoword);
  Future<AppUser?> registerWithEmailPassword(
    String name,
    String surname,
    String email,
    String password,
  );

  Future<AppUser?> completeUserProfile(
    String userId,
    String role,
    bool family,
    String familyName,
    int member,
    List<String> memberList,
  );

  Future<void> logout();

  Future<AppUser?> getCurrentUser();


}
