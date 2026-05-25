/*
Auth states
 */

import 'package:spendly/features/auth/domain/entities/app_user.dart';

abstract class AuthStates {}

//initial
class AuthInitial extends AuthStates {}

//loading

class AuthLoading extends AuthStates {}

// registration setup
class RegistrationProgress extends AuthStates {
  final AppUser user;
  RegistrationProgress(this.user);
}

//authenticated
class Authenticated extends AuthStates {
  final AppUser user;
  Authenticated(this.user);
}


/*
//RegistrationCompleted
class RegistrationCompleted extends AuthStates {
  final AppUser user;
  RegistrationCompleted(this.user);
}*/

//unauthenticated

class Unauthenticated extends AuthStates {}


// Aggiungi questo nuovo stato
class WelcomePageState extends AuthStates {}

// Aggiungi questo nuovo stato
class LoginPageState extends AuthStates {}

// Aggiungi questo nuovo stato
class RegisterPageState extends AuthStates {}

//errors

class AuthError extends AuthStates {
  final String message;
  AuthError(this.message);
}
