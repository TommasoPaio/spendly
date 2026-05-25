import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/themes/theme_cubit.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
      });
    } catch (e) {
      setState(() {
        _appVersion = '1.0.0';
      });
    }
  }

  Future<void> _showLogoutDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: Colors.red),
            SizedBox(width: 12),
            Text('Esci dall\'app'),
          ],
        ),
        content: const Text('Sei sicuro di voler uscire dal tuo account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Esci'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<AuthCubit>().logout();
    }
  }

  Future<void> _showDeleteAccountDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 12),
            Text('Elimina Account'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Questa azione è irreversibile!',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
            SizedBox(height: 12),
            Text('Verranno eliminati permanentemente:'),
            SizedBox(height: 8),
            Text('• Il tuo profilo'),
            Text('• Tutte le tue spese'),
            Text('• I tuoi dati famiglia'),
            SizedBox(height: 12),
            Text('Sei assolutamente sicuro?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Elimina definitivamente'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // TODO: Implementa la funzione di eliminazione account
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Funzione in sviluppo'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Spendly',
      applicationVersion: _appVersion,
      applicationIcon: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.account_balance_wallet,
          size: 40,
          color: Theme.of(context).primaryColor,
        ),
      ),
      children: [
        const SizedBox(height: 16),
        const Text(
          'Gestisci le tue spese personali e familiari in modo semplice ed efficace.',
        ),
        const SizedBox(height: 12),
        const Text(
          '© 2025 Spendly. Tutti i diritti riservati.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeCubit = context.watch<ThemeCubit>();
    final authCubit = context.watch<AuthCubit>();
    final isDarkMode = themeCubit.isDarkMode;
    final currentUser = authCubit.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impostazioni'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header utente
            if (currentUser != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.primaryColor.withOpacity(0.1),
                      theme.primaryColor.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person,
                        size: 32,
                        color: theme.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentUser.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currentUser.email,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.textTheme.bodyMedium?.color
                                  ?.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 32),

            // Sezione Aspetto
            _buildSectionTitle('Aspetto', Icons.palette),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.dark_mode,
                  title: 'Tema Scuro',
                  subtitle: 'Attiva/disattiva il tema scuro',
                  trailing: CupertinoSwitch(
                    value: isDarkMode,
                    onChanged: (value) {
                      themeCubit.toggleTheme();
                    },
                    activeTrackColor: theme.primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Sezione Notifiche
            _buildSectionTitle('Notifiche', Icons.notifications),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.notifications_active,
                  title: 'Notifiche Push',
                  subtitle: 'Ricevi notifiche per inviti e aggiornamenti',
                  trailing: CupertinoSwitch(
                    value: true,
                    onChanged: (value) {
                      // TODO: Implementa logica notifiche
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Funzione in sviluppo'),
                        ),
                      );
                    },
                    activeTrackColor: theme.primaryColor,
                  ),
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.email,
                  title: 'Email',
                  subtitle: 'Notifiche via email',
                  trailing: CupertinoSwitch(
                    value: false,
                    onChanged: (value) {
                      // TODO: Implementa logica email
                    },
                    activeTrackColor: theme.primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Sezione Privacy & Sicurezza
            _buildSectionTitle('Privacy e Sicurezza', Icons.security),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.lock,
                  title: 'Cambia Password',
                  subtitle: 'Aggiorna la tua password',
                  onTap: () {
                    // TODO: Implementa cambio password
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Funzione in sviluppo')),
                    );
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.fingerprint,
                  title: 'Autenticazione Biometrica',
                  subtitle: 'Usa impronta digitale o Face ID',
                  trailing: CupertinoSwitch(
                    value: false,
                    onChanged: (value) {
                      // TODO: Implementa biometria
                    },
                    activeTrackColor: theme.primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Sezione Dati
            _buildSectionTitle('Dati', Icons.storage),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.download,
                  title: 'Esporta Dati',
                  subtitle: 'Scarica le tue spese in CSV',
                  onTap: () {
                    // TODO: Implementa esportazione
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Funzione in sviluppo')),
                    );
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.delete_sweep,
                  title: 'Cancella Cache',
                  subtitle: 'Libera spazio sul dispositivo',
                  onTap: () {
                    // TODO: Implementa pulizia cache
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Cache cancellata'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Sezione Info
            _buildSectionTitle('Informazioni', Icons.info),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.article,
                  title: 'Termini e Condizioni',
                  onTap: () {
                    // TODO: Mostra termini
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.privacy_tip,
                  title: 'Privacy Policy',
                  onTap: () {
                    // TODO: Mostra privacy policy
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.help,
                  title: 'Aiuto & Supporto',
                  onTap: () {
                    // TODO: Mostra help
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.info_outline,
                  title: 'Info App',
                  subtitle: 'Versione $_appVersion',
                  onTap: _showAboutDialog,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Sezione Account
            _buildSectionTitle('Account', Icons.person),
            const SizedBox(height: 12),
            _buildSettingsCard(
              children: [
                _buildSettingTile(
                  icon: Icons.logout,
                  iconColor: Colors.orange,
                  title: 'Esci',
                  titleColor: Colors.orange,
                  onTap: _showLogoutDialog,
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  icon: Icons.delete_forever,
                  iconColor: Colors.red,
                  title: 'Elimina Account',
                  titleColor: Colors.red,
                  subtitle: 'Azione irreversibile',
                  onTap: _showDeleteAccountDialog,
                ),
              ],
            ),

            const SizedBox(height: 40),

            // Footer
            Center(
              child: Column(
                children: [
                  Text(
                    'Spendly',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gestisci le tue finanze con semplicità',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).primaryColor,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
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
      child: Column(children: children),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? theme.primaryColor).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: iconColor ?? theme.primaryColor,
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: titleColor,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
            )
          : null,
      trailing: trailing ??
          (onTap != null
              ? Icon(
                  Icons.chevron_right,
                  color: theme.iconTheme.color?.withOpacity(0.4),
                )
              : null),
    );
  }
}