import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/profile/domain/entities/profile_user.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_states.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfilePage extends StatefulWidget {
  final ProfileUser user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  PlatformFile? imagePickedFile;
  Uint8List? webImage;

  final TextEditingController bioTextController = TextEditingController();
  int charCount = 0;

  bool get hasFamily =>
      widget.user.familyName != null &&
      widget.user.familyName!.isNotEmpty;

  bool get isAdmin => widget.user.role == 'admin';

  @override
  void initState() {
    super.initState();
    bioTextController.text = widget.user.bio;
    bioTextController.addListener(_updateCharCount);
  }

  void _updateCharCount() {
    setState(() {
      charCount = bioTextController.text.length;
    });
  }

  /* ---------------- IMAGE PICK ---------------- */

  Future<void> pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: kIsWeb,
    );

    if (result != null) {
      setState(() {
        imagePickedFile = result.files.first;
        if (kIsWeb) {
          webImage = result.files.first.bytes;
        }
      });
    }
  }

  /* ---------------- UPDATE PROFILE ---------------- */

  void updateProfile() async {
    final profileCubit = context.read<ProfileCubit>();
    final user = widget.user;

    final String uid = user.uid;
    final String? familyName = user.familyName;

    final bool isBioChanged =
        isAdmin && bioTextController.text != user.bio;

    final String? newBio = isBioChanged ? bioTextController.text : null;

    final imageMobilePath = kIsWeb ? null : imagePickedFile?.path;
    final imageWebBytes = kIsWeb ? imagePickedFile?.bytes : null;

    final supabase = Supabase.instance.client;

    try {
      // 🔹 1. Aggiorna BIO FAMIGLIA (solo admin)
      if (newBio != null && familyName != null) {
        await supabase
            .from('users1')
            .update({'bio': newBio})
            .eq('familyName', familyName);
      }

      // 🔹 2. Aggiorna immagine profilo SOLO per l'utente corrente
      if (imagePickedFile != null) {
        profileCubit.updateProfile(
          uid: uid,
          newBio: null,
          imageMobilePath: imageMobilePath,
          imageWebBytes: imageWebBytes,
        );
      }

      if (!mounted) return;

      context.read<ProfileCubit>().fetchUserProfile(uid);
      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ Error updating family bio: $e");
    }
  }

  /* ---------------- LEAVE FAMILY ---------------- */

  Future<void> leaveFamily() async {
    if (!hasFamily) return;

    final email = widget.user.email;
    final family = widget.user.familyName!;
    final supabase = Supabase.instance.client;

    await supabase
        .from('users1')
        .update({'familyName': null})
        .eq('email', email);

    await supabase
        .from('family_request')
        .delete()
        .eq('invitee_email', email)
        .eq('family_name', family);

    final admin = await supabase
        .from('users1')
        .select('email, memberList')
        .eq('role', 'admin')
        .eq('familyName', family)
        .single();

    final members = List<String>.from(admin['memberList'] ?? []);
    members.remove(email);

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', admin['email']);
  
    if (!mounted) return;

    context.read<ProfileCubit>().fetchUserProfile(widget.user.uid);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text("Hai lasciato la famiglia"),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    Navigator.pop(context);
  }

  void _confirmLeaveFamily() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text("Lasciare la famiglia?"),
          ],
        ),
        content: const Text(
          "Questa azione ti rimuoverà dalla famiglia. "
          "Non potrai più vedere i membri finché non ti unirai di nuovo.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annulla"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              leaveFamily();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Lascia"),
          ),
        ],
      ),
    );
  }

  /* ---------------- FAMILY DELETE (ADMIN ONLY) ---------------- */

  Future<void> deleteFamily() async {
    if (!isAdmin || !hasFamily) return;

    final supabase = Supabase.instance.client;
    final familyName = widget.user.familyName!;
    final adminEmail = widget.user.email;

    try {
      await supabase
          .from('users1')
          .update({
            'familyName': null,
            'bio': '',
          })
          .eq('familyName', familyName)
          .neq('email', adminEmail);

      await supabase
          .from('users1')
          .update({
            'familyName': null,
            'role': 'user',
            'bio': '',
            'member': 0,
            'memberList': [],
          })
          .eq('email', adminEmail);

      await supabase
          .from('family_request')
          .delete()
          .eq('family_name', familyName);

      if (!mounted) return;

      context.read<ProfileCubit>().fetchUserProfile(widget.user.uid);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Text("Famiglia eliminata con successo"),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ Errore eliminazione famiglia: $e");
    }
  }

  void _confirmDeleteFamily() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text("Eliminare la famiglia?"),
          ],
        ),
        content: const Text(
          "Questa azione è irreversibile.\nTutti i membri verranno rimossi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annulla"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              deleteFamily();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Elimina"),
          ),
        ],
      ),
    );
  }

  /* ---------------- UI SECTIONS ---------------- */

  Widget _profileImageSection() {
    return Center(
      child: GestureDetector(
        onTap: pickImage,
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 75,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: ClipOval(child: _buildProfileImage()),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: Theme.of(context).colorScheme.secondary,
                child: const Icon(Icons.camera_alt, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bioSection() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.family_restroom,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                const Text(
                  "Bio famiglia",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            isAdmin
                ? TextField(
                    controller: bioTextController,
                    maxLength: 100,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Scrivi qualcosa per la famiglia...",
                      counterText: "$charCount/100",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
                    ),
                    child: Text(
                      widget.user.bio.isNotEmpty
                          ? widget.user.bio
                          : "Nessuna bio impostata",
                      style: TextStyle(
                        fontSize: 16,
                        color: widget.user.bio.isNotEmpty
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _familyAdminSection() {
    return Column(
      children: [
        const SizedBox(height: 40),
        Divider(
          thickness: 1,
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Icon(
              Icons.admin_panel_settings,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
            const SizedBox(width: 12),
            const Text(
              "Gestione Famiglia",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _confirmDeleteFamily,
            icon: const Icon(Icons.delete_forever),
            label: const Text("Elimina Famiglia"),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileImage() {
    if (!kIsWeb && imagePickedFile != null) {
      return Image.file(
        File(imagePickedFile!.path!),
        fit: BoxFit.cover,
        width: 150,
        height: 150,
      );
    }

    if (kIsWeb && webImage != null) {
      return Image.memory(
        webImage!,
        fit: BoxFit.cover,
        width: 150,
        height: 150,
      );
    }

    return CachedNetworkImage(
      imageUrl: widget.user.profileImage,
      fit: BoxFit.cover,
      width: 150,
      height: 150,
      placeholder: (_, __) => const CircularProgressIndicator(strokeWidth: 2),
      errorWidget: (_, __, ___) => const Icon(Icons.person, size: 60),
    );
  }

  /* ---------------- BUILD ---------------- */

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileStates>(
      listener: (context, state) {
        if (state is ProfileLoaded) {
          Navigator.pop(context);
        }
      },
      builder: (context, state) {
        if (state is ProfileLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 70,
            title: const Text(
              "Modifica Profilo",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.check),
                onPressed: updateProfile,
                tooltip: "Salva modifiche",
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              context.read<ProfileCubit>().fetchUserProfile(widget.user.uid);
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _profileImageSection(),
                  const SizedBox(height: 32),
                  _bioSection(),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: updateProfile,
                      icon: const Icon(Icons.save),
                      label: const Text("Salva modifiche"),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  if (hasFamily && isAdmin) _familyAdminSection(),

                  if (hasFamily && !isAdmin)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _confirmLeaveFamily,
                          icon: const Icon(Icons.exit_to_app),
                          label: const Text("Lascia Famiglia"),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.orange,
                            side: const BorderSide(color: Colors.orange, width: 2),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    bioTextController.dispose();
    super.dispose();
  }
}