import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/expenses/presentation/pages/add_expense_page.dart';
import 'package:spendly/features/expenses/presentation/pages/my_expenses_page.dart';
import 'package:spendly/features/home/presentation/components/my_drawer_tile.dart';
import 'package:spendly/features/profile/presentation/pages/profile_page.dart';
import 'package:spendly/features/settings/pages/settings_page.dart';

class MyDrawer extends StatelessWidget {
  const MyDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;
    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Column(
            children: [
              //logo
              Padding(
                padding: const EdgeInsets.only(
                  left: 8.0,
                  right: 8,
                  top: 50,
                  bottom: 20,
                ),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfilePage(uid: user!.uid),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          child: Icon(
                            Icons.person,
                            color: Theme.of(context).colorScheme.onPrimary,
                            size: 30,
                          ),
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? "Il mio profilo",
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Visualizza e modifica profilo",
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),

                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),

              //divider line
              Divider(color: Theme.of(context).colorScheme.secondary),

              const SizedBox(height: 15),

              //dashboard tile
              MyDrawerTile(
                title: "D A S H B O A R D",
                icon: Icons.dashboard,
                onTap: () => Navigator.of(context).pop(),
              ),

              const SizedBox(height: 10),

              //my expenses tile
              MyDrawerTile(
                title: "M Y  E X P E N S E S",
                icon: Icons.shopping_cart_checkout_rounded,
                onTap: () {

                  Navigator.pop( context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MyExpensesPage(

                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              //family tile
              MyDrawerTile(
                title: "F A M I L Y",
                icon: Icons.family_restroom_rounded,
                onTap: () {
                  //pop menu drawer
                  Navigator.of(context).pop();

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfilePage(uid: user!.uid),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              //Alerts tile
              MyDrawerTile(
                title: "A L E R T S",
                icon: Icons.notifications_rounded,
                onTap: () {},
              ),

              const SizedBox(height: 10),

              //Add tile
              MyDrawerTile(
                title: "A D D  E X P E N S E",
                icon: Icons.add_outlined,
                onTap: () {

                  //pop menu drawer
                  Navigator.of(context).pop();

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => AddExpensePage()),
                  );
                },
              ),

              const SizedBox(height: 20),

              //divider line
              Divider(color: Theme.of(context).colorScheme.secondary),

              const SizedBox(height: 10),

              //setting tile
              MyDrawerTile(
                title: "S E T T I N G S",
                icon: Icons.settings,
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SettingsPage(),
                      ),
                    ),
              ),

              const SizedBox(height: 5),

              //faq/supporto tile
              MyDrawerTile(
                title: "F A Q / S U P P O R T",
                icon: Icons.contact_support_rounded,
                onTap: () {},
              ),

              const SizedBox(height: 5),

              //privacy e sicurezza tile
              MyDrawerTile(
                title: "P R I V A C Y",
                icon: Icons.privacy_tip_rounded,
                onTap: () {},
              ),

              const Spacer(),

              //logout tile
              Padding(
                padding: const EdgeInsets.only(bottom: 25),
                child: MyDrawerTile(
                  title: "L O G O U T",
                  icon: Icons.login,
                  onTap: () {
                    context.read<AuthCubit>().logout();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
