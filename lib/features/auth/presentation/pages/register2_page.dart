/*
  REGISTER 2 PAGE - UI MIGLIORATA

  Miglioramenti:
  - Design moderno e coerente con le altre pagine
  - Card elegante per le opzioni famiglia
  - Animazioni fluide e transizioni
  - Toggle buttons migliorati
  - Progress indicator animato
*/

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:spendly/features/auth/presentation/components/family_option_section.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

class Register2Page extends StatefulWidget {
  const Register2Page({super.key});

  @override
  State<Register2Page> createState() => _Register2PageState();
}

class _Register2PageState extends State<Register2Page> with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;

  bool _family = false;
  String _familyName = "";
  String _role = "";
  int _member = 0;
  List<String> _getMemberList = [];
  String inveteeEmail = "";
  bool isJoinRequest = false;
  String _nameJoin = "";

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    
    _animationController.forward();
  }

  Future<void> completeRegistration() async {
    final String familyName = _familyName;
    final bool family = _family;
    final String role = _role;
    final int member = _member;
    final List<String> memberList = _getMemberList;
    final String nameJoin = _nameJoin;

    final authCubit = context.read<AuthCubit>();

    if (authCubit.currentUser?.uid == null) {
      if (!mounted) return;
      _showSnackBar("User ID is null. Please retry.", isError: true);
      return;
    }

    if (family && (familyName.isEmpty && _nameJoin.isEmpty)) {
      if (!mounted) return;
      _showSnackBar("Please insert a name for family.", isError: true);
      return;
    }

    debugPrint(familyName);

    authCubit.completeRegistration(
      authCubit.currentUser!.uid,
      role,
      family,
      familyName,
      member,
      memberList,
    );

    memberList.add(inveteeEmail);
    debugPrint(memberList.toString());

    if (isJoinRequest) {
      await _sendInvites(memberList, nameJoin, isJoinRequest);
    } else {
      await _sendInvites(memberList, familyName, isJoinRequest);
    }

    if (!mounted) return;
    _showSnackBar("Registration completed!", isError: false);
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError 
            ? Theme.of(context).colorScheme.error 
            : Theme.of(context).colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  Future<void> _sendInvites(
    List<String> memberList,
    String familyName,
    bool isJoinRequest,
  ) async {
    try {
      for (String email in memberList) {
        final response = await supabase
            .from('users1')
            .select('fcmToken')
            .eq('email', email)
            .single();

        String? deviceToken = response['fcmToken'];

        if (deviceToken != null) {
          await sendPushNotification(deviceToken, familyName, isJoinRequest);
        }
      }
    } catch (e) {
      debugPrint("Error sending invites: $e");
    }
  }

  Future<void> sendPushNotification(
    String deviceToken,
    String familyName,
    bool isJoinRequest,
  ) async {
    const String oneSignalAppId = "ef99f681-74d4-40c1-af6d-553cb031b105";
    const String oneSignalRestApiKey =
        "os_v2_app_56m7nalu2ramdl3nku6lamnrau6l7agbfsmettvgbgsbs5vednbwcnbmyqc5ymp4osbxiv6fqqq7q6ze4nx4jx4nmkjotjvv7eseeba";

    final Uri url = Uri.parse("https://onesignal.com/api/v1/notifications");

    final Map<String, dynamic> body = {
      "app_id": oneSignalAppId,
      "include_player_ids": [deviceToken],
      "headings": {"en": "New Family Invitation"},
      "contents": {
        "en": "You have been invited to join the family: $familyName",
      },
      "buttons": [
        {"id": "accept", "text": "Accept"},
        {"id": "reject", "text": "Reject"},
      ],
      "data": {"family_name": familyName, "is_join_request": isJoinRequest},
    };

    final response = await http
        .post(
          url,
          headers: {
            'Content-Type': "application/json",
            'Authorization': "Basic $oneSignalRestApiKey",
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      debugPrint("Notifica inviata con successo!");
    } else {
      debugPrint("Errore nell'invio della notifica: ${response.body}");
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.surface,
              Theme.of(context).colorScheme.surface.withOpacity(0.8),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header fisso
              _buildHeader(context),
              
              // Contenuto scrollabile
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            
                            // Card principale
                            _buildMainCard(context),
                            
                            const SizedBox(height: 32),
                            
                            // Bottone completamento
                            _buildCompleteButton(),
                            
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Titolo
          Text(
            "Spendly",
            style: GoogleFonts.montserratAlternates(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Progress indicator moderno
          _buildProgressIndicator(context),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStepIndicator(0, 'Personal', Icons.person_outline_rounded, true),
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary,
                  ),
                ),
              ),
              _buildStepIndicator(1, 'Setup', Icons.family_restroom_rounded, true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int step, String label, IconData icon, bool isActive) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.inversePrimary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.3),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.inversePrimary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMainCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Icona e titolo
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.family_restroom_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              
              const SizedBox(height: 20),
              
              Text(
                'Family Setup',
                style: GoogleFonts.montserrat(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.inversePrimary,
                ),
              ),
              
              const SizedBox(height: 8),
              
              Text(
                'Manage your expenses together or individually',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Domanda
          Text(
            "Do you want to create or join a family?",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 24),
          
          // Toggle buttons migliorati
          _buildFamilyToggle(context),
          
          const SizedBox(height: 32),
          
          // Sezione famiglia (con animazione)
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            child: _family
                ? Column(
                    children: [
                      Divider(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                        height: 1,
                      ),
                      const SizedBox(height: 24),
                      FamilyOptionSection(
                        getFamilyName: (String value) {
                          if (!mounted) return;
                          setState(() => _familyName = value);
                        },
                        getRole: (String value) {
                          if (!mounted) return;
                          setState(() => _role = value);
                        },
                        getMember: (int value) {
                          if (!mounted) return;
                          setState(() => _member = value);
                        },
                        getMemberList: (List<String> value) {
                          if (!mounted) return;
                          setState(() => _getMemberList = value);
                        },
                        getInveteeEmail: (String value) {
                          if (!mounted) return;
                          setState(() => inveteeEmail = value);
                        },
                        getJoinRequest: (bool value) {
                          setState(() => isJoinRequest = value);
                        },
                        getNameJoin: (String value) {
                          setState(() => _nameJoin = value);
                        },
                      ),
                    ],
                  )
                : Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "You can always create or join a family later from settings",
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyToggle(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (mounted) {
                  setState(() => _family = true);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: _family
                      ? Theme.of(context).colorScheme.inversePrimary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _family
                      ? [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: _family
                          ? Colors.white
                          : Theme.of(context).colorScheme.primary.withOpacity(0.5),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Yes",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _family
                            ? Colors.white
                            : Theme.of(context).colorScheme.primary.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (mounted) {
                  setState(() => _family = false);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: !_family
                      ? Theme.of(context).colorScheme.inversePrimary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: !_family
                      ? [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cancel_rounded,
                      color: !_family
                          ? Colors.white
                          : Theme.of(context).colorScheme.primary.withOpacity(0.5),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "No",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: !_family
                            ? Colors.white
                            : Theme.of(context).colorScheme.primary.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompleteButton() {
    return MyButton(
      onTap: completeRegistration,
      text: "Complete Registration",
    );
  }
}