import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_cubit.dart';

class InvitesPage extends StatefulWidget {
  const InvitesPage({super.key});

  @override
  State<InvitesPage> createState() => _InvitesPageState();
}

class _InvitesPageState extends State<InvitesPage> {
  final supabase = Supabase.instance.client;

  late final AuthCubit authCubit = context.read<AuthCubit>();
  late final ProfileCubit profileCubit = context.read<ProfileCubit>();

  @override
  void initState() {
    super.initState();
    _markInvitesAsRead();
  }

  Future<void> _markInvitesAsRead() async {
    await supabase
        .from('family_request')
        .update({'is_read': true})
        .eq('invitee_email', authCubit.currentUser!.email)
        .eq('join_request', false)
        .eq('is_read', false);
  }

  Future<List<Map<String, dynamic>>> _getUserInvites() {
    return supabase
        .from('family_request')
        .select('family_name, inviter_email, status')
        .eq('invitee_email', authCubit.currentUser!.email)
        .eq('join_request', false)
        .order('created_at', ascending: false);
  }

  Future<void> _acceptInvite(String family, String inviterEmail) async {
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

    await supabase
        .from('users1')
        .update({'familyName': family, 'bio': admin['bio'] ?? ''})
        .eq('email', email);

    final inviter = await supabase
        .from('users1')
        .select('memberList')
        .eq('email', inviterEmail)
        .single();

    final members = List<String>.from(inviter['memberList'] ?? []);
    if (!members.contains(email)) members.add(email);

    await supabase
        .from('users1')
        .update({'memberList': members})
        .eq('email', inviterEmail);

    await profileCubit.fetchUserProfile(authCubit.currentUser!.uid);
    
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text("Invito accettato! Benvenuto in $family")),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _rejectInvite(String family) async {
    await supabase
        .from('family_request')
        .update({'status': 'rejected'})
        .eq('invitee_email', authCubit.currentUser!.email)
        .eq('family_name', family);

    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.info, color: Colors.white),
              SizedBox(width: 12),
              Text("Invito rifiutato"),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _confirmAcceptInvite(String family, String inviterEmail) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              Icons.family_restroom,
              color: Theme.of(context).colorScheme.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text("Accettare invito?")),
          ],
        ),
        content: Text(
          "Vuoi unirti alla famiglia \"$family\"?\n\nDiventerai membro e potrai condividere spese con gli altri.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annulla"),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _acceptInvite(family, inviterEmail);
            },
            icon: const Icon(Icons.check),
            label: const Text("Accetta"),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRejectInvite(String family) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text("Rifiutare invito?"),
          ],
        ),
        content: Text("Sei sicuro di voler rifiutare l'invito alla famiglia \"$family\"?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annulla"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _rejectInvite(family);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Rifiuta"),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final Map<String, dynamic> statusConfig = {
      'accepted': {
        'label': 'Accettato',
        'icon': Icons.check_circle,
        'color': Colors.green,
      },
      'rejected': {
        'label': 'Rifiutato',
        'icon': Icons.cancel,
        'color': Colors.red,
      },
      'pending': {
        'label': 'In attesa',
        'icon': Icons.schedule,
        'color': Colors.orange,
      },
    };

    final config = statusConfig[status] ?? statusConfig['pending']!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (config['color'] as Color).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (config['color'] as Color).withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            config['icon'] as IconData,
            size: 16,
            color: config['color'] as Color,
          ),
          const SizedBox(width: 6),
          Text(
            config['label'] as String,
            style: TextStyle(
              color: config['color'] as Color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteCard(Map<String, dynamic> invite) {
    final status = invite['status'];
    final isPending = status == 'pending';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.family_restroom,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invite['family_name'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.person,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              invite['inviter_email'],
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatusBadge(status),
                if (isPending)
                  Row(
                    children: [
                      IconButton.filled(
                        onPressed: () => _confirmAcceptInvite(
                          invite['family_name'],
                          invite['inviter_email'],
                        ),
                        icon: const Icon(Icons.check, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        tooltip: "Accetta",
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () => _confirmRejectInvite(invite['family_name']),
                        icon: const Icon(Icons.close, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        tooltip: "Rifiuta",
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mail_outline,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Nessun invito ricevuto",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Gli inviti alle famiglie appariranno qui",
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Inviti ricevuti",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getUserInvites(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  const Text("Errore nel caricamento degli inviti"),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: const Text("Riprova"),
                  ),
                ],
              ),
            );
          }

          final invites = snapshot.data ?? [];

          if (invites.isEmpty) {
            return _buildEmptyState();
          }

          // Separa inviti pending da quelli completati
          final pendingInvites = invites.where((i) => i['status'] == 'pending').toList();
          final completedInvites = invites.where((i) => i['status'] != 'pending').toList();

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (pendingInvites.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "In attesa (${pendingInvites.length})",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...pendingInvites.map((invite) => _buildInviteCard(invite)),
                ],
                if (completedInvites.isNotEmpty) ...[
                  if (pendingInvites.isNotEmpty) const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(
                        Icons.history,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Completati (${completedInvites.length})",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...completedInvites.map((invite) => _buildInviteCard(invite)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}