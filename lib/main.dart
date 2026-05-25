import 'package:flutter/material.dart';
import 'package:spendly/app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart';


Future<void> _respondInvite(
  String familyName,
  bool accepted, {
  bool isJoinRequest = false,
}) async {
  final supabase = Supabase.instance.client;
  final email = supabase.auth.currentUser!.email!;

  final newStatus = accepted ? 'accepted' : 'rejected';

  try {
    // aggiorna richiesta
    await supabase
        .from('family_request')
        .update({'status': newStatus})
        .eq('invitee_email', email)
        .eq('family_name', familyName);

    if (!accepted) {
      debugPrint("Invito rifiutato");
      return;
    }

    // recupera inviter (admin)
    final request =
        await supabase
            .from('family_request')
            .select('inviter_email')
            .eq('invitee_email', email)
            .eq('family_name', familyName)
            .single();

    final inviterEmail = request['inviter_email'];

    // aggiorna utente
    await supabase
        .from('users1')
        .update({'familyName': familyName})
        .eq('email', email);

    // aggiorna memberList admin
    final admin =
        await supabase
            .from('users1')
            .select('memberList')
            .eq('email', inviterEmail)
            .single();

    final members = List<String>.from(admin['memberList'] ?? []);
    if (!members.contains(email)) members.add(email);

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', inviterEmail);

    debugPrint("Invito accettato correttamente");
  } catch (e) {
    debugPrint("Errore gestione invito: $e");
  }
}

Future<void> onInitApp() async {

  await initializeDateFormatting('it_IT', null);

  await OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

  OneSignal.initialize("ef99f681-74d4-40c1-af6d-553cb031b105");

  await OneSignal.Notifications.requestPermission(true);

  OneSignal.Notifications.addClickListener((event) async {
    final actionId = event.result.actionId;
    final data = event.notification.additionalData ?? {};

    final familyName = data['family_name'] ?? "";
    final isJoinRequest = data['is_join_request'] ?? false;

    if (actionId == "accept") {
      await _respondInvite(
        familyName,
        true,
        isJoinRequest: isJoinRequest,
      );
    } else if (actionId == "reject") {
      await _respondInvite(familyName, false);
    }

    // 🔥 chiude la notifica
    await OneSignal.Notifications.clearAll();
  });
}


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await Supabase.initialize(
    url: "https://afpwwuxcojhjchmxljxb.supabase.co",
    anonKey:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFmcHd3dXhjb2poamNobXhsanhiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njg4NDI0NDEsImV4cCI6MjA4NDQxODQ0MX0.1Z60bFbiHP0fasgxovBbLVDqlyBfpNlC_TA871rGTT4",
  );

  await onInitApp();

  runApp(MyApp());
}
