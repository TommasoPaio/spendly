import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/home/domain/entities/dashboard_data.dart';
import 'package:spendly/features/home/presentation/components/my_drawer.dart';
import 'package:spendly/features/home/presentation/cubits/dashboard_cubit.dart';
import 'package:spendly/features/home/presentation/cubits/dashboard_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime _selectedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    final authCubit = context.read<AuthCubit>();
    final user = authCubit.currentUser;

    if (user != null) {
      context.read<DashboardCubit>().loadDashboard(
            userId: user.uid,
            familyName: user.familyName,
            month: _selectedMonth,
            userRole: user.role,
            userEmail: user.email,
          );
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
    _loadDashboard();
  }

  // Calcola il totale delle spese famiglia dalla somma di tutti i membri
  double _getFamilyTotalFromMembers(DashboardData data) {
    return data.memberBreakdown.values.fold(0.0, (sum, amount) => sum + amount);
  }

  // Calcola le mie spese personali (non family)
  double _getMyPersonalExpenses(DashboardData data) {
    final authCubit = context.read<AuthCubit>();
    final userEmail = authCubit.currentUser?.email ?? '';
    final myFamilyExpenses = data.memberBreakdown[userEmail] ?? 0.0;
    final result = data.myExpenses - myFamilyExpenses;
    return result < 0 ? 0.0 : result;
  }

  // Calcola le mie spese family
  double _getMyFamilyExpenses(DashboardData data) {
    final authCubit = context.read<AuthCubit>();
    final userEmail = authCubit.currentUser?.email ?? '';
    return data.memberBreakdown[userEmail] ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authCubit = context.read<AuthCubit>();
    final currentUserEmail = authCubit.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        elevation: 0,
      ),
      drawer: const MyDrawer(),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          if (state is DashboardLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is DashboardError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Errore nel caricamento',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _loadDashboard,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Riprova'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is! DashboardLoaded) {
            return const SizedBox();
          }

          final data = state.data;
          final hasData = data.totalMonth > 0;
          final isAdmin = state.userRole == 'admin';
          final hasFamily = state.hasFamily;
          
          final myPersonalExpenses = _getMyPersonalExpenses(data);
          final myFamilyExpenses = _getMyFamilyExpenses(data);
          final familyTotalExpenses = _getFamilyTotalFromMembers(data);

          return Column(
            children: [
              // Month Selector
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.05),
                  border: Border(
                    bottom: BorderSide(
                      color: theme.dividerColor.withOpacity(0.1),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left, size: 28),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.cardColor,
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          DateFormat('MMMM', 'it_IT').format(_selectedMonth).toUpperCase(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: theme.primaryColor,
                          ),
                        ),
                        Text(
                          DateFormat('yyyy').format(_selectedMonth),
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: DateTime(_selectedMonth.year, _selectedMonth.month)
                              .isBefore(DateTime(DateTime.now().year, DateTime.now().month))
                          ? () => _changeMonth(1)
                          : null,
                      icon: const Icon(Icons.chevron_right, size: 28),
                      style: IconButton.styleFrom(
                        backgroundColor: theme.cardColor,
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: !hasData
                    ? _buildEmptyState(theme)
                    : RefreshIndicator(
                        onRefresh: () async => _loadDashboard(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1️⃣ TOTALE FAMIGLIA (se in famiglia)
                              if (hasFamily) ...[
                                _buildSectionHeader(
                                  'Totale Famiglia',
                                  Icons.groups,
                                  theme,
                                  isAdmin: isAdmin,
                                ),
                                const SizedBox(height: 12),
                                _buildFamilyTotalCard(familyTotalExpenses, data.memberBreakdown.length, theme),
                                const SizedBox(height: 24),
                              ],

                              // 2️⃣ LE MIE SPESE TOTALI
                              _buildSectionHeader(
                                'Le Mie Spese Totali',
                                Icons.account_balance_wallet,
                                theme,
                              ),
                              const SizedBox(height: 12),
                              _buildMyTotalCard(data, theme),
                              const SizedBox(height: 24),

                              // 3️⃣ BREAKDOWN MIE SPESE
                              if (myPersonalExpenses > 0 || myFamilyExpenses > 0) ...[
                                _buildSectionHeader(
                                  'Dettaglio Mie Spese',
                                  Icons.pie_chart,
                                  theme,
                                ),
                                const SizedBox(height: 12),
                                _buildMyExpensesBreakdown(
                                  myPersonalExpenses,
                                  myFamilyExpenses,
                                  theme,
                                ),
                                const SizedBox(height: 24),
                              ],

                              // 4️⃣ DELTA MESE PRECEDENTE
                              if (data.hasPreviousMonthData) ...[
                                _buildSectionHeader(
                                  'Confronto Mese Precedente',
                                  Icons.trending_up,
                                  theme,
                                ),
                                const SizedBox(height: 12),
                                _buildDeltaCard(data, theme),
                                const SizedBox(height: 24),
                              ],

                              // 5️⃣ CATEGORIE
                              if (data.categoryBreakdown.isNotEmpty) ...[
                                _buildSectionHeader(
                                  'Spese per Categoria',
                                  Icons.donut_small,
                                  theme,
                                ),
                                const SizedBox(height: 12),
                                _buildCategoryChart(data, theme),
                                const SizedBox(height: 24),
                              ],

                              // 6️⃣ MEMBRI FAMIGLIA
                              if (hasFamily && data.memberBreakdown.length > 1) ...[
                                _buildSectionHeader(
                                  'Contributo Membri',
                                  Icons.people,
                                  theme,
                                  isAdmin: isAdmin,
                                ),
                                const SizedBox(height: 12),
                                _buildMemberChart(data, theme, currentUserEmail),
                                const SizedBox(height: 24),
                              ],
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    ThemeData theme, {
    bool isAdmin = false,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.primaryColor.withOpacity(0.2),
                theme.primaryColor.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: theme.primaryColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.primaryColor,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (isAdmin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: 14,
                  color: Colors.amber.shade800,
                ),
                const SizedBox(width: 4),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade800,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFamilyTotalCard(double totalAmount, int memberCount, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple.shade600,
            Colors.purple.shade400,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.family_restroom,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Spese Famiglia Totali',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '€${totalAmount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$memberCount ${memberCount == 1 ? "membro" : "membri"}',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyTotalCard(DashboardData data, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primaryColor,
            theme.primaryColor.withOpacity(0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.primaryColor.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Tutte le Mie Spese',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '€${data.myExpenses.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Personali + Famiglia',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyExpensesBreakdown(
    double personal,
    double family,
    ThemeData theme,
  ) {
    final total = personal + family;
    final double personalPerc = total > 0 ? (personal / total) * 100 : 0;
    final double familyPerc = total > 0 ? (family / total) * 100 : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Spese Personali
          _buildBreakdownRow(
            icon: Icons.lock_person,
            title: 'Solo Mie (Non Famiglia)',
            amount: personal,
            percentage: personalPerc,
            color: Colors.blue.shade600,
            theme: theme,
          ),
          
          const SizedBox(height: 20),
          
          // Spese Famiglia
          _buildBreakdownRow(
            icon: Icons.family_restroom,
            title: 'Condivise (Famiglia)',
            amount: family,
            percentage: familyPerc,
            color: Colors.green.shade600,
            theme: theme,
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow({
    required IconData icon,
    required String title,
    required double amount,
    required double percentage,
    required Color color,
    required ThemeData theme,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${percentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '€${amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: percentage / 100,
            minHeight: 10,
            backgroundColor: color.withOpacity(0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 80,
                color: theme.primaryColor.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Nessuna spesa questo mese',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Inizia ad aggiungere le tue spese\nper visualizzare statistiche e grafici',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeltaCard(DashboardData data, ThemeData theme) {
    final delta = data.deltaVsPreviousMonth;
    final percentage = data.deltaPercentage;
    final isIncrease = delta > 0;
    final color = isIncrease ? Colors.red.shade600 : Colors.green.shade600;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIncrease ? Icons.trending_up : Icons.trending_down,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'vs Mese Precedente',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncrease ? '+' : ''}€${delta.abs().toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '${isIncrease ? '+' : ''}${percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChart(DashboardData data, ThemeData theme) {
    final categories = data.categoryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = data.categoryBreakdown.values.fold(0.0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: categories.asMap().entries.map((entry) {
          final index = entry.key;
          final categoryEntry = entry.value;
          final percentage = total > 0 ? (categoryEntry.value / total) * 100 : 0.0;
          final color = _getCategoryColor(categoryEntry.key);
          final isLast = index == categories.length - 1;

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
            child: _buildBreakdownRow(
              icon: _getCategoryIcon(categoryEntry.key),
              title: categoryEntry.key,
              amount: categoryEntry.value,
              percentage: percentage,
              color: color,
              theme: theme,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMemberChart(DashboardData data, ThemeData theme, String currentUserEmail) {
    final members = data.memberBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = data.memberBreakdown.values.fold(0.0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: members.asMap().entries.map((entry) {
          final index = entry.key;
          final memberEntry = entry.value;
          final percentage = total > 0 ? (memberEntry.value / total) * 100 : 0.0;
          final color = _getMemberColor(index);
          final isLast = index == members.length - 1;
          final isCurrentUser = memberEntry.key == currentUserEmail;
          final displayName = isCurrentUser
              ? 'Tu (${memberEntry.key.split('@')[0]})'
              : memberEntry.key.split('@')[0];

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: color.withOpacity(0.2),
                          child: Icon(Icons.person, size: 22, color: color),
                        ),
                        if (isCurrentUser)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: theme.primaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: theme.cardColor, width: 2),
                              ),
                              child: const Icon(
                                Icons.star,
                                size: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: TextStyle(
                              fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w600,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '€${memberEntry.value.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: percentage / 100,
                    minHeight: 10,
                    backgroundColor: color.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Rent':
        return Icons.home;
      case 'Utilities':
        return Icons.lightbulb;
      case 'Transport':
        return Icons.directions_car;
      case 'Shopping':
        return Icons.shopping_bag;
      default:
        return Icons.more_horiz;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Food':
        return Colors.orange.shade600;
      case 'Rent':
        return Colors.blue.shade600;
      case 'Utilities':
        return Colors.amber.shade700;
      case 'Transport':
        return Colors.green.shade600;
      case 'Shopping':
        return Colors.purple.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  Color _getMemberColor(int index) {
    final colors = [
      Colors.blue.shade600,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade600,
      Colors.teal.shade600,
      Colors.pink.shade600,
    ];
    return colors[index % colors.length];
  }
}