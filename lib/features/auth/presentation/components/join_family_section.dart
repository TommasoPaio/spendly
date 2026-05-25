/*
  JOIN FAMILY SECTION - UI MIGLIORATA

  Miglioramenti:
  - Design moderno e coerente
  - TextField premium con animazioni
  - Loading states e feedback visivi
  - Animazione shake per errori
  - Info box con statistiche famiglia
  - SnackBar migliorata
*/

import 'package:flutter/material.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class JoinFamilySection extends StatefulWidget {
  final ValueChanged<bool> onFamilyJoined;
  final ValueChanged<String> onNameJoined;
  final ValueChanged<String> onEmailJoined;

  const JoinFamilySection({
    super.key,
    required this.onFamilyJoined,
    required this.onEmailJoined,
    required this.onNameJoined,
  });

  @override
  State<JoinFamilySection> createState() => _JoinFamilySectionState();
}

class _JoinFamilySectionState extends State<JoinFamilySection> with SingleTickerProviderStateMixin {
  final TextEditingController familyController = TextEditingController();
  final SupabaseClient supabase = Supabase.instance.client;
  final FocusNode _focusNode = FocusNode();
  
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;
  
  bool _isJoining = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    
    _shakeAnimation = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(
        parent: _shakeController,
        curve: Curves.elasticIn,
      ),
    );
    
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _focusNode.dispose();
    familyController.dispose();
    super.dispose();
  }

  /* =======================
     INVIO NOTIFICHE PUSH
  ======================= */

  Future<void> _sendInvites(
    List<String> emails,
    String familyName,
    bool isJoinRequest,
  ) async {
    try {
      for (final email in emails) {
        final response = await supabase
            .from('users1')
            .select('fcmToken')
            .eq('email', email)
            .maybeSingle();

        final String? playerId = response?['fcmToken'];

        if (playerId == null) {
          debugPrint("⚠️ Nessun token OneSignal per $email");
          continue;
        }

        await _sendPushNotification(playerId, familyName, isJoinRequest);
      }
    } catch (e) {
      debugPrint("❌ Errore invio notifiche: $e");
    }
  }

  Future<void> _sendPushNotification(
    String playerId,
    String familyName,
    bool isJoinRequest,
  ) async {
    const String oneSignalAppId = "ef99f681-74d4-40c1-af6d-553cb031b105";
    const String oneSignalRestApiKey =
        "os_v2_app_56m7nalu2ramdl3nku6lamnravoiswciq6ueglule26g7clpjbmd7gfagi5pmutkltlouox7zb2nv2oftel4m62ypnbsag2jnjyubty";

    final Uri url = Uri.parse("https://onesignal.com/api/v1/notifications");

    final Map<String, dynamic> body = {
      "app_id": oneSignalAppId,
      "include_player_ids": [playerId],
      "headings": {
        "en": isJoinRequest ? "New join request" : "Family invitation"
      },
      "contents": {
        "en": isJoinRequest
            ? "Someone wants to join the family $familyName"
            : "You have been invited to join the family $familyName"
      },
      "data": {"family_name": familyName, "is_join_request": isJoinRequest}
    };

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Basic $oneSignalRestApiKey',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      debugPrint("❌ OneSignal error: ${response.body}");
    }
  }

  /* =======================
        JOIN FAMILY
  ======================= */

  Future<void> _joinFamily() async {
    final String familyName = familyController.text.trim();
    final user = supabase.auth.currentUser;

    if (user == null) {
      _shakeAndShowError("User not authenticated");
      return;
    }

    if (familyName.isEmpty) {
      _shakeAndShowError("Please enter a family name");
      return;
    }

    setState(() {
      _isJoining = true;
    });

    try {
      // 🔎 Recupera famiglia + admin
      final familyData = await supabase
          .from('users1')
          .select('familyName, member, email')
          .eq('familyName', familyName)
          .limit(1);

      if (familyData.isEmpty) {
        _shakeAndShowError("Family '$familyName' does not exist");
        return;
      }

      final familyEntry = familyData.first;
      final int maxMembers = familyEntry['member'] ?? 0;
      final String adminEmail = familyEntry['email'];

      // 👥 Numero membri accettati
      final acceptedRequests = await supabase
          .from('family_request')
          .select('id')
          .eq('family_name', familyName)
          .eq('status', 'accepted');

      if (acceptedRequests.length >= maxMembers) {
        _shakeAndShowError("This family is already full ($maxMembers/$maxMembers)");
        return;
      }

      // ⛔ Richiesta già pendente
      final existingRequest = await supabase
          .from('family_request')
          .select('id')
          .eq('family_name', familyName)
          .eq('invitee_email', user.email!)
          .eq('status', 'pending')
          .maybeSingle();

      if (existingRequest != null) {
        _shakeAndShowError("You already have a pending request for this family");
        return;
      }

      // ✅ Inserimento richiesta
      await supabase.from('family_request').insert({
        'family_name': familyName,
        'inviter_email': adminEmail,
        'invitee_email': user.email,
        'status': 'pending',
        'join_request': true,
        'is_read': false,
      });

      // Notifica admin
      await _sendInvites([adminEmail], familyName, true);

      widget.onFamilyJoined(true);
      widget.onNameJoined(familyName);
      widget.onEmailJoined(adminEmail);

      _showBar("Request sent successfully! Waiting for admin approval", isError: false);
    } catch (e) {
      _shakeAndShowError("Error: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() {
          _isJoining = false;
        });
      }
    }
  }

  void _shakeAndShowError(String message) {
    _shakeController.forward().then((_) => _shakeController.reverse());
    _showBar(message, isError: true);
    if (mounted) {
      setState(() {
        _isJoining = false;
      });
    }
  }

  void _showBar(String message, {required bool isError}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: Duration(seconds: isError ? 3 : 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: Column(
        key: const ValueKey("join"),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.inversePrimary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Send a request to join an existing family",
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Label
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "Family Name",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
            ),
          ),
          
          // TextField con design migliorato
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: TextField(
              controller: familyController,
              focusNode: _focusNode,
              enabled: !_isJoining,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
              decoration: InputDecoration(
                hintText: "Enter the exact family name",
                hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                ),
                prefixIcon: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.search_rounded,
                    color: Theme.of(context).colorScheme.inversePrimary,
                    size: 20,
                  ),
                ),
                filled: true,
                fillColor: _isJoining 
                    ? Theme.of(context).colorScheme.surface.withOpacity(0.5)
                    : Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.inversePrimary,
                    width: 2,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _isJoining ? null : _joinFamily(),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Helper text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Ask the family admin for the exact name",
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Bottone con loading indicator
          _isJoining
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Sending request...",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.surface,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              : MyButton(
                  onTap: _joinFamily,
                  text: "Send Join Request",
                ),
        ],
      ),
    );
  }
}