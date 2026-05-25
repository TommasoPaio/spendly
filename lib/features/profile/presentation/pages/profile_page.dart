import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/home/presentation/components/create_family.dart';
import 'package:spendly/features/profile/domain/entities/profile_user.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_states.dart';
import 'package:spendly/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:spendly/features/profile/presentation/pages/invites_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ProfilePage extends StatefulWidget {
  final String uid;
  const ProfilePage({super.key, required this.uid});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final AuthCubit authCubit = context.read<AuthCubit>();
  late final ProfileCubit profileCubit = context.read<ProfileCubit>();
  final supabase = Supabase.instance.client;
  bool _loadedOnce = false;

  @override
  void initState() {
    super.initState();
    profileCubit.fetchUserProfile(widget.uid);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_loadedOnce) {
      _loadedOnce = true;
      return;
    }

    profileCubit.fetchUserProfile(widget.uid);
  }

  /* ---------------- SUPABASE ---------------- */

  Future<List<Map<String, dynamic>>> _getUserInvites(String email) {
    return supabase
        .from('family_request')
        .select('family_name, inviter_email')
        .eq('invitee_email', email)
        .eq('status', 'pending')
        .eq('join_request', false);
  }

  Future<List<Map<String, dynamic>>> _getFamilyMembers(String family) {
    return supabase
        .from('users1')
        .select('name, role, profile_image, email')
        .eq('familyName', family);
  }

  Future<int> _acceptedCount(String family) async {
    final res = await supabase
        .from('family_request')
        .select('id')
        .eq('family_name', family)
        .eq('status', 'accepted')
        .count();

    return res.count;
  }

  Future<void> _acceptRequest(
    String email,
    String family,
    String inviterEmail,
  ) async {
    final supabase = Supabase.instance.client;

    await supabase
        .from('family_request')
        .update({'status': 'accepted'})
        .eq('invitee_email', email)
        .eq('family_name', family);

    await supabase
        .from('users1')
        .update({'familyName': family})
        .eq('email', email);

    final inviter = await supabase
        .from('users1')
        .select('memberList')
        .eq('email', inviterEmail)
        .single();

    final admin = await supabase
        .from('users1')
        .select('bio')
        .eq('email', inviterEmail)
        .single();
    final adminBio = admin['bio'] ?? "";

    await supabase
        .from('users1')
        .update({'familyName': family, 'bio': adminBio})
        .eq('email', email);

    final List<String> members = List<String>.from(inviter['memberList'] ?? []);

    if (!members.contains(email)) {
      members.add(email);
    }

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', inviterEmail);

    final count = await _acceptedCount(family);
    if (count >= authCubit.currentUser!.member + 1) {
      await _rejectAllPendingInvites(family);
    }

    await _sendInvites([email], family, true);
    profileCubit.fetchUserProfile(widget.uid);
  }

  Future<void> _rejectRequest(String email, String family) async {
    final supabase = Supabase.instance.client;

    await supabase
        .from('family_request')
        .update({'status': 'rejected'})
        .eq('invitee_email', email)
        .eq('family_name', family);

    await supabase.from('users1').update({'bio': ''}).eq('email', email);
    profileCubit.fetchUserProfile(widget.uid);
  }

  Future<List<Map<String, dynamic>>> _getJoinRequests(String family) {
    return Supabase.instance.client
        .from('family_request')
        .select('invitee_email')
        .eq('family_name', family)
        .eq('join_request', true)
        .eq('status', 'pending');
  }

  Widget _joinFamilyRequests(String family, int maxMembers) {
    return FutureBuilder<int>(
      future: _acceptedCount(family),
      builder: (_, countSnap) {
        if (!countSnap.hasData) return const SizedBox();

        final currentMembers = countSnap.data!;
        final maxTotalMembers = maxMembers + 1;
        final isFull = currentMembers >= maxTotalMembers;

        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _getJoinRequests(family),
          builder: (_, snap) {
            if (!snap.hasData || snap.data!.isEmpty) {
              return const SizedBox();
            }

            return Container(
              margin: const EdgeInsets.only(top: 24),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.person_add, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 12),
                      const Text(
                        "Richieste di accesso",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (isFull)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Famiglia piena: rimuovi un membro per accettare",
                              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  ...snap.data!.map((r) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).dividerColor.withOpacity(0.2),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        title: Text(
                          r['invitee_email'],
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle, color: Colors.green),
                              onPressed: isFull
                                  ? null
                                  : () => _acceptRequest(
                                        r['invitee_email'],
                                        family,
                                        authCubit.currentUser!.email,
                                      ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              onPressed: () =>
                                  _rejectRequest(r['invitee_email'], family),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<List<String>> _getInvitableUsers(String family) async {
    final currentEmail = authCubit.currentUser!.email;

    final users = await supabase
        .from('users1')
        .select('email, familyName')
        .neq('email', currentEmail)
        .eq('role', 'user');

    final pendingInvites = await supabase
        .from('family_request')
        .select('invitee_email')
        .eq('family_name', family)
        .eq('status', 'pending');

    final pendingEmails =
        pendingInvites.map((e) => e['invitee_email'] as String).toSet();

    return users
        .where((u) => u['familyName'] == null || u['familyName'] == '')
        .map<String>((u) => u['email'] as String)
        .where((email) => !pendingEmails.contains(email))
        .toList();
  }

  Future<void> _sendInvite(String email, String family) async {
    await supabase.from('family_request').insert({
      'family_name': family,
      'inviter_email': authCubit.currentUser!.email,
      'invitee_email': email,
      'status': 'pending',
      'join_request': false,
      'is_read': false,
    });

    await _sendInvites([email], family, false);
  }

  Future<void> _rejectAllPendingInvites(String family) async {
    await supabase
        .from('family_request')
        .update({'status': 'rejected'})
        .eq('family_name', family)
        .eq('status', 'pending');
  }

  Future<int> _familyCount(String family) async {
    final res =
        await supabase.from('users1').select('id').eq('familyName', family);
    return res.length;
  }

  Future<String> _adminBio(String family) async {
    final res = await supabase
        .from('users1')
        .select('bio')
        .eq('familyName', family)
        .eq('role', 'admin')
        .maybeSingle();

    return res?['bio'] ?? "Nessuna bio disponibile";
  }

  /* ---------------- USER ACTIONS ---------------- */

  Future<void> _acceptFamilyInvite(String family, String inviterEmail) async {
    final email = authCubit.currentUser!.email;

    await supabase
        .from('family_request')
        .update({'status': 'accepted'})
        .eq('invitee_email', email)
        .eq('family_name', family);

    final admin = await supabase
        .from('users1')
        .select('bio')
        .eq('email', inviterEmail)
        .single();
    final adminBio = admin['bio'] ?? "";

    await supabase
        .from('users1')
        .update({'familyName': family, 'bio': adminBio})
        .eq('email', email);

    final inviterData = await supabase
        .from('users1')
        .select('memberList')
        .eq('email', inviterEmail)
        .single();
    final members = List<String>.from(inviterData['memberList'] ?? []);
    if (!members.contains(email)) members.add(email);

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', inviterEmail);

    final profile = await supabase
        .from('users1')
        .select('member')
        .eq('email', inviterEmail)
        .single();
    final maxMembers = profile['member'] ?? 0;
    final count = await _acceptedCount(family);
    if (count >= maxMembers + 1) {
      await _rejectAllPendingInvites(family);
    }

    await _sendInvites([inviterEmail], family, false);
    await profileCubit.fetchUserProfile(widget.uid);

    if (mounted) setState(() {});
  }

  Future<void> _rejectFamilyInvite(String family) async {
    final email = authCubit.currentUser!.email;

    await supabase
        .from('family_request')
        .update({'status': 'rejected'})
        .eq('invitee_email', email)
        .eq('family_name', family);

    await profileCubit.fetchUserProfile(widget.uid);

    if (mounted) setState(() {});
  }

  /* ---------------- ADMIN ACTIONS ---------------- */
  Future<void> _removeUser(String email, String family) async {
    await supabase
        .from('users1')
        .update({'familyName': null})
        .eq('email', email);

    await supabase.from('users1').update({'bio': ''}).eq('email', email);

    await supabase
        .from('family_request')
        .delete()
        .eq('invitee_email', email)
        .eq('family_name', family);

    final admin = await supabase
        .from('users1')
        .select('memberList')
        .eq('email', authCubit.currentUser!.email)
        .single();

    final members = List<String>.from(admin['memberList'] ?? []);
    members.remove(email);

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', authCubit.currentUser!.email);

    await profileCubit.fetchUserProfile(widget.uid);
    if (mounted) setState(() {});
  }

  /* ---------------- INVITE DIALOG ---------------- */
  void _showInviteDialog(String family, int maxMembers) async {
    final currentCount = await _familyCount(family);
    final maxTotal = maxMembers + 1;

    if (currentCount >= maxTotal) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Famiglia piena")));
      return;
    }

    final invitableUsers = await _getInvitableUsers(family);
    if (!mounted) return;

    if (invitableUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Nessun utente disponibile da invitare")),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person_add, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 12),
                    const Text(
                      "Invita membri",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Container(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: invitableUsers.length,
                  itemBuilder: (_, i) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    title: Text(
                      invitableUsers[i],
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                    trailing: ElevatedButton(
                      onPressed: () async {
                        await _sendInvite(invitableUsers[i], family);
                        if (mounted) Navigator.pop(context);
                        setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text("Invia"),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: const Text("Chiudi"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /* ---------------- UI ---------------- */
  Widget _profileHeader(ProfileUser user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).primaryColor.withOpacity(0.1),
            Theme.of(context).primaryColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).primaryColor.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 60,
              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
              backgroundImage: user.profileImage.isNotEmpty
                  ? CachedNetworkImageProvider(user.profileImage)
                  : null,
              child: user.profileImage.isEmpty
                  ? Icon(Icons.person, size: 60, color: Theme.of(context).primaryColor)
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            user.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _userInvites(ProfileUser user) {
    return FutureBuilder(
      key: ValueKey(user.familyName),
      future: _getUserInvites(user.email),
      builder: (_, snap) {
        if (!snap.hasData || snap.data!.isEmpty) return const SizedBox();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Inviti ricevuti",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...snap.data!.map(
              (i) => Card(
                child: ListTile(
                  title: Text(i['family_name']),
                  subtitle: Text("Invitato da ${i['inviter_email']}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () async {
                          await _acceptFamilyInvite(
                            i['family_name'],
                            i['inviter_email'],
                          );
                          setState(() {});
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () async {
                          await _rejectFamilyInvite(i['family_name']);
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _familyMembers(String family, String role, int maxMembers) {
    return FutureBuilder(
      future: _getFamilyMembers(family),
      builder: (_, snap) {
        if (!snap.hasData) return const CircularProgressIndicator();

        final members = snap.data!;
        final maxTotal = maxMembers + 1;
        final currentUserEmail = authCubit.currentUser!.email;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.people, color: Theme.of(context).primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      role == 'admin'
                          ? "Membri della famiglia"
                          : "Membri della famiglia",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (role == 'admin')
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${members.length} / $maxTotal",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ...members.map((m) {
                final isAdmin = m['role'] == 'admin';
                final displayName =
                    m['email'] == currentUserEmail ? "Tu" : m['name'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).dividerColor.withOpacity(0.2),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: CircleAvatar(
                      backgroundImage: m['profile_image'] != null
                          ? NetworkImage(m['profile_image'])
                          : null,
                      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                      child: m['profile_image'] == null
                          ? Icon(Icons.person, color: Theme.of(context).primaryColor)
                          : null,
                    ),
                    title: Text(
                      displayName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isAdmin ? "Amministratore" : "Membro",
                      style: TextStyle(
                        fontSize: 12,
                        color: isAdmin
                            ? Colors.amber.shade700
                            : Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                    trailing: role == 'admin' && !isAdmin
                        ? IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => _removeUser(m['email'], family),
                          )
                        : isAdmin
                            ? Icon(Icons.star, color: Colors.amber.shade700)
                            : null,
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _noFamilySection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.group_off,
              size: 64,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "Non fai parte di nessuna famiglia",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "Crea una nuova famiglia o accetta un invito per iniziare",
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateFamily()),
                );
                profileCubit.fetchUserProfile(widget.uid);
              },
              icon: const Icon(Icons.add),
              label: const Text(
                "Crea / Gestisci Famiglia",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /*NOTIFICHE PUSH*/

  Future<void> _sendInvites(
    List<String> memberList,
    String familyName,
    bool isJoinRequest,
  ) async {
    try {
      for (String email in memberList) {
        final response = await Supabase.instance.client
            .from('users1')
            .select('fcmToken')
            .eq('email', email)
            .single();

        final String? deviceToken = response['fcmToken'];

        if (deviceToken != null) {
          await sendPushNotification(deviceToken, familyName, isJoinRequest);
        }
      }
    } catch (e) {
      debugPrint("Errore invio notifiche: $e");
    }
  }

  Future<void> sendPushNotification(
    String deviceToken,
    String familyName,
    bool isJoinRequest,
  ) async {
    const String oneSignalAppId = "ef99f681-74d4-40c1-af6d-553cb031b105";
    const String oneSignalRestApiKey =
        "os_v2_app_56m7nalu2ramdl3nku6lamnravoiswciq6ueglule26g7clpjbmd7gfagi5pmutkltlouox7zb2nv2oftel4m62ypnbsag2jnjyubty";

    final Uri url = Uri.parse("https://onesignal.com/api/v1/notifications");

    final Map<String, dynamic> body = {
      "app_id": oneSignalAppId,
      "include_player_ids": [deviceToken],
      "headings": {
        "en": isJoinRequest ? "Join request accepted" : "Family invitation",
      },
      "contents": {
        "en": isJoinRequest
            ? "Your request to join $familyName was accepted"
            : "You have been invited to join the family $familyName",
      },
      "data": {"family_name": familyName, "is_join_request": isJoinRequest},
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
      debugPrint("Errore OneSignal: ${response.body}");
    }
  }

  Future<bool> _hasUnreadInvites() async {
    final email = authCubit.currentUser!.email;

    final res = await supabase
        .from('family_request')
        .select('id')
        .eq('invitee_email', email)
        .eq('join_request', false)
        .eq('is_read', false);

    return res.isNotEmpty;
  }

  /* ---------------- BUILD ---------------- */
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileStates>(
      builder: (_, state) {
        if (state is! ProfileLoaded) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = state.profileUser;
        final role = user.role;
        final family = user.familyName;

        return Scaffold(
          appBar: AppBar(
            title: const Text("Profilo"),
            centerTitle: true,
            elevation: 0,
            actions: [
              if (role == 'user' && family == null)
                FutureBuilder<bool>(
                  future: _hasUnreadInvites(),
                  builder: (_, snap) {
                    final hasUnread = snap.data ?? false;

                    return IconButton(
                      icon: Stack(
                        children: [
                          Icon(
                            hasUnread ? Icons.notifications_active : Icons.notifications,
                          ),
                          if (hasUnread)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const InvitesPage()),
                        );
                        setState(() {});
                      },
                    );
                  },
                ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfilePage(user: user),
                  ),
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async => profileCubit.fetchUserProfile(widget.uid),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _profileHeader(user),
                  const SizedBox(height: 24),

                  if (family == null)
                    _noFamilySection(context)
                  else ...[
                    FutureBuilder(
                      future: _adminBio(family),
                      builder: (_, snap) {
                        final bio = snap.data ?? "";
                        if (bio.isEmpty) return const SizedBox();
                        
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Theme.of(context).primaryColor.withOpacity(0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 20,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Informazioni famiglia",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                bio,
                                textAlign: TextAlign.left,
                                style: const TextStyle(height: 1.4),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    if (role == 'admin')
                      FutureBuilder<int>(
                        key: ValueKey(
                          '${user.uid}-${user.familyName}-${user.member}',
                        ),
                        future: _familyCount(family),
                        builder: (_, snapshot) {
                          if (!snapshot.hasData) return const SizedBox();

                          final currentCount = snapshot.data!;
                          final maxTotal = user.member + 1;
                          final isFull = currentCount >= maxTotal;

                          return SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.person_add),
                              label: const Text(
                                "Invita membri",
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              onPressed: isFull
                                  ? null
                                  : () => _showInviteDialog(family, user.member),
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                    const SizedBox(height: 16),

                    _familyMembers(family, role, user.member),

                    if (role == 'admin') _joinFamilyRequests(family, user.member),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}