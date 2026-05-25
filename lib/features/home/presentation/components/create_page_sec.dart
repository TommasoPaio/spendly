/*
  CREATE PAGE SEC - UI MIGLIORATA

  Miglioramenti:
  - Design moderno e coerente
  - Dialog migliorato per selezione membri
  - Workflow più chiaro e guidato
  - Animazioni e feedback visivi
  - Layout professionale con card
*/

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CreatePageSec extends StatefulWidget {
  final String familyName;
  const CreatePageSec({super.key, required this.familyName});

  @override
  State<CreatePageSec> createState() => _CreatePageSecState();
}

class _CreatePageSecState extends State<CreatePageSec> with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  AuthCubit? authCubit;

  int member = 0;
  bool isButtonEnabled = false;

  final TextEditingController memberController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  List<String> registeredEmails = [];
  late List<bool> selected;
  bool isLoading = true;
  bool hasSelectedMembers = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    authCubit = context.read<AuthCubit>();
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();

    fetchEmails();
    selected = List.generate(registeredEmails.length, (index) => false);

    memberController.addListener(() {
      if (!mounted) return;
      setState(() {
        int? parsedValue = int.tryParse(memberController.text);
        isButtonEnabled = parsedValue != null &&
            parsedValue > 0 &&
            parsedValue <= registeredEmails.length;
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    memberController.dispose();
    searchController.dispose();
    super.dispose();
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

  Future<void> fetchEmails() async {
    try {
      final currentUserEmail = authCubit!.currentUser!.email;

      final response = await supabase
          .from('users1')
          .select('email, familyName')
          .neq('email', currentUserEmail)
          .eq('family', true)
          .eq('role', 'user')
          .order('created_at', ascending: false);

      final List<String> fetchedEmails = response
          .where(
            (item) => item['familyName'] == null || item['familyName'] == '',
          )
          .map<String>((item) => item['email'] as String)
          .toList();

      if (!mounted) return;

      setState(() {
        registeredEmails = fetchedEmails;
        selected = List.generate(registeredEmails.length, (_) => false);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      debugPrint('Error fetching emails: $e');
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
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
              child: Text(message, style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _onRequestButtonPressed() {
    int? parsedMember = int.tryParse(memberController.text);

    if (parsedMember == null || parsedMember <= 0) {
      _showSnackBar("Please enter a valid number of members", isError: true);
      return;
    }

    if (parsedMember > registeredEmails.length) {
      _showSnackBar(
        "You cannot select more than ${registeredEmails.length} members",
        isError: true,
      );
      return;
    }

    setState(() {
      member = parsedMember;
    });

    _showMemberSelectionDialog();
  }

  void _showMemberSelectionDialog() {
    if (!mounted) return;

    List<String> filteredEmails = List.from(registeredEmails);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            void filterEmails(String query) {
              if (!mounted) return;
              setStateDialog(() {
                filteredEmails = registeredEmails
                    .where((email) => email.toLowerCase().contains(query.toLowerCase()))
                    .toList();
              });
            }

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(24),
                constraints: const BoxConstraints(maxHeight: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.group_add_rounded,
                            color: Theme.of(context).colorScheme.inversePrimary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Select Members",
                                style: GoogleFonts.montserrat(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.inversePrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Choose $member member${member > 1 ? 's' : ''} to invite",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Progress indicator
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: member > 0 ? selected.where((e) => e).length / member : 0,
                              backgroundColor: Colors.grey.shade300,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).colorScheme.inversePrimary,
                              ),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "${selected.where((e) => e).length}/$member",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.inversePrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Search bar
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: "Search email...",
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                          ),
                        ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: filterEmails,
                    ),

                    const SizedBox(height: 16),

                    // Lista membri
                    Flexible(
                      child: filteredEmails.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.people_outline_rounded,
                                    size: 64,
                                    color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    "No members available",
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredEmails.length,
                              itemBuilder: (context, index) {
                                int originalIndex = registeredEmails.indexOf(filteredEmails[index]);
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: selected[originalIndex]
                                        ? Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1)
                                        : Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected[originalIndex]
                                          ? Theme.of(context).colorScheme.inversePrimary
                                          : Theme.of(context).colorScheme.primary.withOpacity(0.2),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: CheckboxListTile(
                                    title: Text(
                                      filteredEmails[index],
                                      style: TextStyle(
                                        fontWeight: selected[originalIndex]
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                    value: selected[originalIndex],
                                    activeColor: Theme.of(context).colorScheme.inversePrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    onChanged: (bool? value) {
                                      if (!mounted) return;
                                      setStateDialog(() {
                                        if (value == true &&
                                            selected.where((e) => e).length >= member) {
                                          _showSnackBar(
                                            "You can only select $member member${member > 1 ? 's' : ''}",
                                            isError: true,
                                          );
                                        } else {
                                          selected[originalIndex] = value ?? false;
                                        }
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                    ),

                    const SizedBox(height: 20),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              if (mounted) Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              "Cancel",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: selected.where((e) => e).length == member
                                ? () {
                                    if (mounted) {
                                      setState(() {
                                        hasSelectedMembers = true;
                                      });
                                      Navigator.pop(context);
                                      _showSnackBar("Members selected successfully!");
                                    }
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: Theme.of(context).colorScheme.inversePrimary,
                              disabledBackgroundColor:
                                  Theme.of(context).colorScheme.primary.withOpacity(0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "Confirm",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _finalizeFamilyCreation() async {
    final user = authCubit!.currentUser;
    if (user == null) return;

    final selectedEmails = registeredEmails
        .asMap()
        .entries
        .where((e) => selected[e.key])
        .map((e) => e.value)
        .toList();

    if (selectedEmails.length != member) {
      _showSnackBar("Select exactly $member members", isError: true);
      return;
    }

    try {
      await supabase.from('users1').update({
        'familyName': widget.familyName,
        'role': 'admin',
        'member': member,
      }).eq('id', user.uid);

      final currentUserEmail = user.email;
      for (final email in selectedEmails) {
        await supabase.from('family_request').insert({
          'family_name': widget.familyName,
          'inviter_email': currentUserEmail,
          'invitee_email': email,
          'status': 'pending',
        });
      }

      await _sendInvites(selectedEmails, widget.familyName, false);

      if (!mounted) return;
      _showSnackBar("Family created successfully!");
      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ Error creating family: $e");
      _showSnackBar("Error creating family", isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              _buildHeader(context),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          _buildFamilyNameCard(),
                          const SizedBox(height: 24),
                          _buildMembersCard(),
                          const SizedBox(height: 32),
                          _buildActionButtons(),
                          const SizedBox(height: 24),
                        ],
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
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Theme.of(context).colorScheme.inversePrimary,
                size: 20,
              ),
            ),
            onPressed: () {
              if (mounted) Navigator.pop(context);
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Create Family',
              style: GoogleFonts.montserratAlternates(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyNameCard() {
    return Container(
      padding: const EdgeInsets.all(24),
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
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.family_restroom_rounded,
            size: 48,
            color: Theme.of(context).colorScheme.inversePrimary,
          ),
          const SizedBox(height: 16),
          Text(
            "Family Name",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.familyName,
            style: GoogleFonts.montserratAlternates(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMembersCard() {
    return Container(
      padding: const EdgeInsets.all(24),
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
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.people_outline_rounded,
                color: Theme.of(context).colorScheme.inversePrimary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                "Family Members",
                style: GoogleFonts.montserrat(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.inversePrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: memberController,
            keyboardType: TextInputType.number,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: "How many members?",
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
              ),
              prefixIcon: Icon(
                Icons.pin_rounded,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.primary.withOpacity(0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.inversePrimary,
                  width: 2,
                ),
              ),
            ),
          ),
          if (registeredEmails.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              "Available members: ${registeredEmails.length}",
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: isButtonEnabled ? 1.0 : 0.5,
          child: MyButton(
            onTap: isButtonEnabled ? _onRequestButtonPressed : null,
            text: "Select Members",
            enabled: isButtonEnabled,
          ),
        ),
        if (hasSelectedMembers) ...[
          const SizedBox(height: 16),
          MyButton(
            onTap: _finalizeFamilyCreation,
            text: "Create Family",
          ),
        ],
      ],
    );
  }
}