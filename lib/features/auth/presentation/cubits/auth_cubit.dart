import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/domain/entities/app_user.dart';
import 'package:spendly/features/auth/domain/repos/auth_repo.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_states.dart';


class AuthCubit extends Cubit<AuthStates> {
  final AuthRepo authRepo;


  AppUser? _currentUser;


  AuthCubit({required this.authRepo}) : super(AuthInitial());


  // ===================== GETTER =====================
  AppUser? get currentUser => _currentUser;


  // ===================== CHECK AUTH =====================
  Future<void> checkAuth() async {
    try {
      emit(AuthLoading());


      final user = await authRepo.getCurrentUser();


      if (user != null) {
        _currentUser = user;
        emit(Authenticated(user));
      } else {
        _resetUser();
        emit(WelcomePageState());
      }
    } catch (e) {
      _resetUser();
      emit(AuthError("Errore nel controllo autenticazione: $e"));
      emit(Unauthenticated());
    }
  }


  // ===================== LOGIN =====================
  Future<void> login(String email, String password) async {
    try {
      emit(AuthLoading());


      final user = await authRepo.loginWithEmailPassword(email, password);


      if (user == null) {
        _resetUser();
        emit(Unauthenticated());
        return;
      }


      _currentUser = user;
      emit(Authenticated(user));
    } catch (e) {
      _resetUser();
      emit(AuthError("Errore nel login: $e"));
      emit(Unauthenticated());
    }
  }


  // ===================== REGISTER =====================
  Future<void> register(
    String name,
    String surname,
    String email,
    String password,
  ) async {
    try {
      emit(AuthLoading());


      final user =
          await authRepo.registerWithEmailPassword(name, surname, email, password);


      if (user == null) {
        emit(Unauthenticated());
        return;
      }


      _currentUser = user;
      emit(RegistrationProgress(user));
    } catch (e) {
      _resetUser();
      emit(AuthError("Errore nella registrazione: $e"));
      emit(Unauthenticated());
    }
  }


  // ===================== COMPLETE PROFILE =====================
  Future<void> completeRegistration(
    String userId,
    String role,
    bool family,
    String familyName,
    int member,
    List<String> memberList,
  ) async {
    try {
      emit(AuthLoading());


      final updatedUser = await authRepo.completeUserProfile(
        userId,
        role,
        family,
        familyName,
        member,
        memberList,
      );


      if (updatedUser == null) {
        emit(AuthError("Errore completamento profilo"));
        emit(Unauthenticated());
        return;
      }


      _currentUser = updatedUser;
      emit(Authenticated(updatedUser));
    } catch (e) {
      emit(AuthError("Errore completamento profilo: $e"));
      emit(Unauthenticated());
    }
  }


  // ===================== LOGOUT =====================
  Future<void> logout() async {
    try {
      emit(AuthLoading());


      await authRepo.logout();
      _resetUser();


      emit(WelcomePageState());
    } catch (e) {
      emit(AuthError("Errore durante il logout: $e"));
    }
  }


  // ===================== UTILS =====================
  void _resetUser() {
    _currentUser = null;
  }


  void emitUnauthenticated() => emit(Unauthenticated());
  void emitLogin() => emit(LoginPageState());
  void emitRegister() => emit(RegisterPageState());
}
