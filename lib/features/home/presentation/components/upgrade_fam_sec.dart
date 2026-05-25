import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/presentation/components/join_family_section.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/home/presentation/components/create_fam_sec.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_cubit.dart';

class UpgradeFamSec extends StatefulWidget {
  final ValueChanged<String> getFamilyName;
  final ValueChanged<String> getRole;
  final ValueChanged<String> getInveteeEmail;
  final ValueChanged<bool> getJoinRequest;
  final ValueChanged<String> getNameJoin;

  const UpgradeFamSec({
    super.key,
    required this.getFamilyName,
    required this.getRole,
    required this.getInveteeEmail,
    required this.getJoinRequest,
    required this.getNameJoin,
  });

  @override
  State<UpgradeFamSec> createState() => _UpgradeFamSecState();
}

class _UpgradeFamSecState extends State<UpgradeFamSec> {
  ProfileCubit? profileCubit;
  AuthCubit? authCubit;

  String familyOption = "none";
  String role = "";
  String familyName = "";
  String inveteeEmail = "";
  String nameJoin = "";
  bool isJoinRequest = false;

  @override
  void initState() {
    super.initState();
    authCubit = context.read<AuthCubit>();
    profileCubit = context.read<ProfileCubit>();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        profileCubit!.fetchUserProfile(authCubit!.currentUser!.uid);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              /// TITLE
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
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              /// OPTIONS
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

              /// CONTENT
              AnimatedSize(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) {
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
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (familyOption == "join") {
      return _contentCard(
        child: JoinFamilySection(
          onFamilyJoined: (join) {
            if (!mounted) return;
            setState(() {
              isJoinRequest = join;
              if (join) familyName = "";
            });

            widget.getJoinRequest(join);
            widget.getRole("user");
            widget.getFamilyName(familyName);
          },
          onEmailJoined: (email) {
            inveteeEmail = email;
            widget.getInveteeEmail(email);
          },
          onNameJoined: (name) {
            nameJoin = name;
            widget.getNameJoin(name);
          },
        ),
      );
    }

    if (familyOption == "create") {
      return _contentCard(
        child: CreateFamSec(
          onFamilyCreated: (name) {
            familyName = name;
            widget.getFamilyName(name);
            widget.getRole("admin");
          },
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _contentCard({required Widget child}) {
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
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.inversePrimary
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.inversePrimary
                : Theme.of(context)
                    .colorScheme
                    .primary
                    .withOpacity(0.2),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? Theme.of(context)
                      .colorScheme
                      .inversePrimary
                      .withOpacity(0.3)
                  : Colors.black.withOpacity(0.03),
              blurRadius: isSelected ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.2)
                    : Theme.of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.1),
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
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? Colors.white.withOpacity(0.8)
                    : Theme.of(context)
                        .colorScheme
                        .primary
                        .withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
