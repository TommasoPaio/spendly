/*
  FAMILY OPTION SECTION - UI MIGLIORATA

  Miglioramenti:
  - Design moderno con card eleganti
  - Animazioni fluide e transizioni
  - Toggle style migliorato
  - Layout più pulito e organizzato
  - Icone più espressive
*/

import 'package:flutter/material.dart';
import 'package:spendly/features/auth/presentation/components/create_family_section.dart';
import 'package:spendly/features/auth/presentation/components/join_family_section.dart';

class FamilyOptionSection extends StatefulWidget {
  final ValueChanged<String> getFamilyName;
  final ValueChanged<String> getRole;
  final ValueChanged<int> getMember;
  final ValueChanged<String> getInveteeEmail;
  final ValueChanged<List<String>> getMemberList;
  final ValueChanged<bool> getJoinRequest;
  final ValueChanged<String> getNameJoin;

  const FamilyOptionSection({
    super.key,
    required this.getFamilyName,
    required this.getRole,
    required this.getMember,
    required this.getMemberList,
    required this.getInveteeEmail,
    required this.getJoinRequest,
    required this.getNameJoin,
  });

  @override
  State<FamilyOptionSection> createState() => _FamilyOptionSectionState();
}

class _FamilyOptionSectionState extends State<FamilyOptionSection> {
  bool isJoinRequest = false;
  String familyOption = "none";
  String role = "";
  String familyName = "";
  int _member = 0;
  List<String> _getMemberList = [];
  String inveteeEmail = "";
  String nameJoin = "";

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Titolo della sezione
        Text(
          "Choose Your Option",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.inversePrimary,
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 8),
        
        Text(
          "You can join an existing family or create a new one",
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 24),

        // Grid di opzioni
        Row(
          children: [
            Expanded(
              child: _buildOptionCard(
                context: context,
                icon: Icons.group_add_rounded,
                title: "Join",
                subtitle: "Existing family",
                isSelected: familyOption == "join",
                onTap: () {
                  if (!mounted) return;
                  setState(() {
                    familyOption = "join";
                    role = "user";
                  });
                },
              ),
            ),
            
            const SizedBox(width: 12),
            
            Expanded(
              child: _buildOptionCard(
                context: context,
                icon: Icons.family_restroom_rounded,
                title: "Create",
                subtitle: "New family",
                isSelected: familyOption == "create",
                onTap: () {
                  if (!mounted) return;
                  setState(() {
                    familyOption = "create";
                    role = "admin";
                  });
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Contenuto dinamico con animazione
        AnimatedSize(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.1),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: _buildContent(),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.inversePrimary
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.inversePrimary
                : Theme.of(context).colorScheme.primary.withOpacity(0.2),
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            // Icona
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.2)
                    : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 32,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.primary,
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Titolo
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.inversePrimary,
              ),
            ),
            
            const SizedBox(height: 4),
            
            // Sottotitolo
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? Colors.white.withOpacity(0.8)
                    : Theme.of(context).colorScheme.primary.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (familyOption == "join") {
      return _buildContentCard(
        child: JoinFamilySection(
          onFamilyJoined: (isJoinRequest) {
            if (!mounted) return;
            setState(() {
              this.isJoinRequest = isJoinRequest;
              if (isJoinRequest) {
                familyName = "";
                debugPrint("null");
              }
            });

            widget.getJoinRequest(isJoinRequest);
            widget.getFamilyName(familyName);
            widget.getRole(role);
          },
          onEmailJoined: (emailNameJoined) {
            if (!mounted) return;
            setState(() {
              inveteeEmail = emailNameJoined;
            });
            widget.getInveteeEmail(inveteeEmail);
          },
          onNameJoined: (nameJoined) {
            if (!mounted) return;
            setState(() {
              nameJoin = nameJoined;
            });
            widget.getNameJoin(nameJoin);
          },
        ),
      );
    } else if (familyOption == "create") {
      return _buildContentCard(
        child: CreateFamilySection(
          onFamilyCreated: (familyNameCreated) {
            if (!mounted) return;
            setState(() {
              familyName = familyNameCreated;
            });
            widget.getFamilyName(familyNameCreated);
            widget.getRole(role);
          },
          getMember: (int value) {
            if (!mounted) return;
            setState(() {
              _member = value;
            });
            widget.getMember(_member);
          },
          getMemberList: (List<String> value) {
            if (!mounted) return;
            setState(() {
              _getMemberList = value;
            });
            widget.getMemberList(_getMemberList);
          },
        ),
      );
    }
    
    return const SizedBox.shrink();
  }

  Widget _buildContentCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        ),
      ),
      child: child,
    );
  }
}