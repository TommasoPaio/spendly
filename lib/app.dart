import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendly/features/auth/data/supabase_auth_repo.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:spendly/features/auth/presentation/cubits/auth_states.dart';
import 'package:spendly/features/auth/presentation/pages/auth_page.dart';
import 'package:spendly/features/auth/presentation/pages/login_page.dart';
import 'package:spendly/features/auth/presentation/pages/register2_page.dart';
import 'package:spendly/features/auth/presentation/pages/register_page.dart';
import 'package:spendly/features/home/data/supabase_dashboard_repo.dart';
import 'package:spendly/features/home/presentation/cubits/dashboard_cubit.dart';
import 'package:spendly/features/home/presentation/pages/home_page.dart';
import 'package:spendly/features/home/presentation/pages/welcome_page.dart';
import 'package:spendly/features/profile/data/supabase_profile_repo.dart';
import 'package:spendly/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:spendly/features/storage/data/supabase_storage_repo.dart';
import 'package:spendly/themes/theme_cubit.dart';
import 'package:spendly/features/expenses/data/supabase_expenses_repo.dart';
import 'package:spendly/features/expenses/presentation/cubits/expenses_cubit.dart';

/* 

  APP - Root level

  Repositories: for the database
    - supabase

  Bloc Providers: for state management
    - auth
    - profile
    - expenses
    - dashboard
    - theme

  Check Auth State
    - unauthenticated -> auth page (login/register)
    - authenticated -> home page

*/

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Initialize repositories
  final supabaseAuthRepo = SupabaseAuthRepo();
  final supabaseProfileRepo = SupabaseProfileRepo();
  final supabaseStorageRepo = SupabaseStorageRepo();
  final supabaseExpensesRepo = SupabaseExpensesRepo();
  final supabaseDashboardRepo = SupabaseDashboardRepo();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Auth Cubit
        BlocProvider<AuthCubit>(
          create: (context) => AuthCubit(authRepo: supabaseAuthRepo)..checkAuth(),
        ),

        // Profile Cubit
        BlocProvider<ProfileCubit>(
          create: (context) => ProfileCubit(
            profileRepo: supabaseProfileRepo,
            storageRepo: supabaseStorageRepo,
          ),
        ),

        // Expenses Cubit
        BlocProvider<ExpensesCubit>(
          create: (context) => ExpensesCubit(expenseRepo: supabaseExpensesRepo),
        ),

        // Dashboard Cubit ✨ NUOVO
        BlocProvider<DashboardCubit>(
          create: (context) => DashboardCubit(dashboardRepo: supabaseDashboardRepo),
        ),

        // Theme Cubit
        BlocProvider<ThemeCubit>(
          create: (context) => ThemeCubit(),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeData>(
        builder: (context, currentTheme) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: currentTheme,
          home: BlocConsumer<AuthCubit, AuthStates>(
            builder: (context, authState) {
              debugPrint('Auth State: ${authState.toString()}');

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: _getPage(authState),
              );
            },
            listener: (context, state) {
              if (state is AuthError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Center(child: Text(state.message)),
                    backgroundColor: Colors.red.shade400,
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _getPage(AuthStates authState) {
    if (authState is Authenticated) {
      return const HomePage();
    } else if (authState is RegistrationProgress) {
      return const Register2Page();
    } else if (authState is Unauthenticated) {
      return const AuthPage();
    } else if (authState is WelcomePageState) {
      return const WelcomePage();
    } else if (authState is LoginPageState) {
      return const LoginPage();
    } else if (authState is RegisterPageState) {
      return const RegisterPage();
    } else {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
  }
}