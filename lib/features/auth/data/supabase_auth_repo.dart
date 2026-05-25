import 'package:spendly/features/auth/domain/entities/app_user.dart';
import 'package:spendly/features/auth/domain/repos/auth_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

class SupabaseAuthRepo implements AuthRepo {
  final SupabaseClient supabase = Supabase.instance.client;

  @override
  Future<AppUser?> loginWithEmailPassword(
    String email,
    String password,
  ) async {
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) throw Exception("Credenziali non valide.");

      // Recupera i dati utente dalla tabella 'users1'
      final userData =
          await supabase
              .from('users1')
              .select()
              .eq('id', response.user!.id)
              .maybeSingle();


      String? playerId = OneSignal.User.pushSubscription.id;
      if (playerId != null) 
      {
        await supabase
            .from('users1')
            .update({'fcmToken': playerId})
            .eq('id', response.user!.id);
      }

      if (userData == null) throw Exception("Dati utente non trovati.");

      return AppUser(
        uid: response.user!.id,
        email: email,
        name: userData['name'] ?? '',
        surname: userData['surname'] ?? '',
        role: userData['role'] ?? '',
        family: userData['family'] ?? false,
        familyName: (userData['familyName'] != null && userData['familyName'].toString().isNotEmpty) 
        ? userData['familyName'] 
        : null,
        member: userData['member'] ?? 0,
        fcmToken: userData['fcmToken'] ?? '',
        memberList: userData['memberList'] != null
        ? List<String>.from(userData['memberList'])
        : [],

      );
    } catch (e) {
      throw Exception("Login fallito: $e");
    }
  }

  @override
  Future<AppUser?> registerWithEmailPassword(
    String name,
    String surname,
    String email,
    String password,
  ) async {
    try {
      final response = await supabase.auth.signUp(
        email: email,
        password: password,
      );

      

      if (response.user == null) throw Exception("Errore nella registrazione.");

      String? fcmToken = OneSignal.User.pushSubscription.id;

      String userId = response.user!.id;

      final userData = {
        'id': userId,
        'name': name,
        'surname': surname,
        'email': email,
        'role': '',
        'family': false,
        'familyName': null,
        'member': 0,
        'fcmToken': fcmToken,
        'memberList': <String>[],
      };

      await supabase.from('users1').insert(userData);

      return AppUser(
        uid: userId,
        email: email,
        name: name,
        surname: surname,
        role: '',
        family: false,
        familyName: null,
        member: 0,
        fcmToken: fcmToken!,
        memberList: [],
      );
    } catch (e) {
      throw Exception("Registrazione fallita: $e");
    }
  }

  @override
  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return null;

      // Recupera i dati utente dalla tabella 'users1'
      final userData =
          await supabase
              .from('users1')
              .select()
              .eq('id', currentUser.id)
              .maybeSingle();

      if (userData == null) throw Exception("Dati utente non trovati.");

      return AppUser(
        uid: currentUser.id,
        email: currentUser.email!,
        name: userData['name'] ?? '',
        surname: userData['surname'] ?? '',
        role: userData['role'] ?? '',
        family: userData['family'] ?? false,
        familyName: userData['familyName'],
        member: userData['member'] ?? 0,
        fcmToken: userData['fcmToken'] ?? '',
        memberList: userData['memberList'] != null
            ? List<String>.from(userData['memberList'])
            : [],

      );
    } catch (e) {
      throw Exception("Errore nel recupero dell'utente: $e");
    }
  }

  @override
  Future<AppUser?> completeUserProfile(
    String userId,
    String role,
    bool family,
    String familyName,
    int member,
    List<String> memberList,
  ) async {
    try {


      final userData = {
        'role': role,
        'family': family,
        'familyName': (familyName.isNotEmpty) ? familyName : null ,
        'member': member,
        'memberList': List<String>.from(memberList),
      };

      final response =
          await supabase
              .from('users1')
              .update(userData)
              .eq('id', userId)
              .select()
              .maybeSingle();

      if (response == null) {
        throw Exception("Nessun record trovato per l'ID $userId.");
      }

      return AppUser(
        uid: userId,
        email: response['email'] as String,
        name: response['name'] as String,
        surname: response['surname'] as String,
        role: response['role'] as String,
        family: response['family'] as bool,
        familyName: response['familyName'] != null ? response['familyName'] as String : null,
        member: response['member'] as int,
        fcmToken: response['fcmToken'] as String,
        memberList:response['memberList'] != null
        ? List<String>.from(response['memberList'])
        : [],
      );
    } catch (e) {
      throw Exception("Errore nell'aggiornamento del profilo: $e");
    }
  }

}


