/*
  CREATE PAGE - UI MIGLIORATA

  Miglioramenti:
  - Design moderno con card e gradiente
  - Dialog migliorato per selezione membri
  - Animazioni e transizioni fluide
  - Steps chiari e guidati
  - Feedback visivi migliorati
  - Layout più pulito e organizzato
*/

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreatePage extends StatefulWidget {
  final String familyName;
  final ValueChanged<int> getMember;
  final ValueChanged<List<String>> getMemberList;

  const CreatePage({
    super.key,
    required this.familyName,
    required this.getMember,
    required this.getMemberList,
  });

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;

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

  Future<void> fetchEmails() async {
    try {
      final currentUserEmail = supabase.auth.currentUser!.email;

      final response = await supabase
          .from('users1')
          .select('email, familyName')
          .neq('email', currentUserEmail!)
          .eq('family', true)
          .eq('role', 'user')
          .order('created_at', ascending: false);

      final List<String> fetchedEmails = response
          .where((item) => item['familyName'] == null || item['familyName'] == '')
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

  void _sendInvites() async {
    final currentUserEmail = supabase.auth.currentUser!.email;

    if (currentUserEmail == null || !mounted) return;

    List<String> selectedEmails = [];
    for (int i = 0; i < selected.length; i++) {
      if (selected[i]) {
        selectedEmails.add(registeredEmails[i]);
      }
    }

    try {
      for (String email in selectedEmails) {
        await supabase.from('family_request').insert({
          'family_name': widget.familyName,
          'inviter_email': currentUserEmail,
          'invitee_email': email,
          'status': 'pending',
        });
      }
    } catch (e) {
      debugPrint("Error sending invites: $e");
    }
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
                        prefixIcon: Icon(Icons.search_rounded),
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
                                ? () async {
                                    if (!mounted) return;

                                    _sendInvites();

                                    List<String> selectedEmails = registeredEmails
                                        .asMap()
                                        .entries
                                        .where((entry) => selected[entry.key])
                                        .map((entry) => entry.value)
                                        .toList();

                                    widget.getMemberList(selectedEmails);

                                    if (mounted) {
                                      setState(() {
                                        selected = List.generate(selected.length, (_) => false);
                                        hasSelectedMembers = true;
                                      });
                                      Navigator.pop(context);
                                      _showSnackBar("Invites sent successfully!");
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
              // Header
              _buildHeader(context),

              // Content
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
            onTap: () {
              if (memberController.text.isEmpty) {
                _showSnackBar("Please enter the number of members", isError: true);
              } else {
                member = int.parse(memberController.text);
                widget.getMember(member);
                _showSnackBar("Family created successfully!");
                if (mounted) Navigator.pop(context);
              }
            },
            text: "Complete Setup",
          ),
        ],
      ],
    );
  }
}