import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_notifier.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/debt/presentation/add_debt_screen.dart';
import '../../features/debt/presentation/add_payment_screen.dart';
import '../../features/debt/presentation/debt_detail_screen.dart';
import '../../features/debt/presentation/debt_screen.dart';
import '../../features/split_bill/presentation/split_bill_screen.dart';
import '../../features/transaction/presentation/transaction_screen.dart';
import 'module_placeholder_screen.dart';

/// Named route identifiers for Luma 2.
abstract final class AppRoutes {
  static const String splash = 'splash';
  static const String login = 'login';
  static const String register = 'register';
  static const String dashboard = 'dashboard';
  static const String transactions = 'transactions';
  static const String debts = 'debts';
  static const String profile = 'profile';
  static const String addDebt = 'addDebt';
  static const String debtDetail = 'debtDetail';
  static const String addPayment = 'addPayment';
  static const String splitBill = 'splitBill';
  static const String statistics = 'statistics';
  static const String notifications = 'notifications';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Global [GoRouter] provider with auth redirect guard and 4-tab shell.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AuthState>(authStateProvider, (_, _) {
    refreshNotifier.refresh();
  });

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authStatus = ref.read(authStateProvider).status;
      final location = state.matchedLocation;
      final isSplash = location == '/splash';
      final isAuthRoute = location == '/login' || location == '/register';

      if (authStatus == AuthStatus.initial) {
        return isSplash ? null : '/splash';
      }

      if (authStatus == AuthStatus.unauthenticated) {
        return isAuthRoute ? null : '/login';
      }

      // AuthStatus.authenticated
      if (isSplash || isAuthRoute) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        name: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                name: AppRoutes.dashboard,
                builder: (context, state) => const ModulePlaceholderScreen(
                  title: 'Beranda',
                  ownerLabel: 'Phase 5 — Member 4 (Melysa)',
                  description:
                      'Ringkasan saldo, pemasukan/pengeluaran, dan wawasan transaksi akan hadir di sini.',
                  icon: Icons.home_outlined,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                name: AppRoutes.transactions,
                builder: (context, state) => const TransactionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/debts',
                name: AppRoutes.debts,
                builder: (context, state) => const DebtScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/add-debt',
        name: AppRoutes.addDebt,
        builder: (context, state) => const AddDebtScreen(),
      ),
      GoRoute(
        path: '/debt/:id',
        name: AppRoutes.debtDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return DebtDetailScreen(debtId: id);
        },
      ),
      GoRoute(
        path: '/debt/:id/pay',
        name: AppRoutes.addPayment,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return AddPaymentScreen(debtId: id);
        },
      ),
      GoRoute(
        path: '/split-bill',
        name: AppRoutes.splitBill,
        builder: (context, state) => const SplitBillScreen(),
      ),
      GoRoute(
        path: '/statistics',
        name: AppRoutes.statistics,
        builder: (context, state) => const ModulePlaceholderScreen(
          title: 'Statistik Keuangan',
          ownerLabel: 'Phase 5 — Member 4 (Melysa)',
          description: 'Grafik dan rincian pengeluaran bulanan per kategori.',
          icon: Icons.bar_chart_outlined,
        ),
      ),
      GoRoute(
        path: '/notifications',
        name: AppRoutes.notifications,
        builder: (context, state) => const ModulePlaceholderScreen(
          title: 'Notifikasi',
          ownerLabel: 'Phase 6 — Member 4 (Melysa)',
          description: 'Aktivitas pengingat utang & piutang.',
          icon: Icons.notifications_outlined,
        ),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});

/// 4-tab Bottom Navigation shell (`Beranda`, `Transaksi`, `Utang`, `Profil`).
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance),
            label: 'Utang',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
