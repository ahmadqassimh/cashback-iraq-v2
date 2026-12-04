import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/account/account_screens.dart';
import '../features/admin/admin_screens.dart';
import '../features/auth/auth_screens.dart';
import '../features/discovery/discovery_screens.dart';
import '../features/invoices/invoice_screens.dart';
import '../features/merchant/merchant_screens.dart';
import '../features/wallet/wallet_screens.dart';
import 'shell.dart';
import 'state.dart';

/// بناء المسارات مع حماية حسب حالة الدخول والدور.
GoRouter buildRouter(AppState state) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: state,
    redirect: (context, routerState) {
      final loc = routerState.matchedLocation;
      final signedIn = state.signedIn;
      final isAuthRoute = loc == '/login' || loc == '/signup' || loc == '/onboarding' || loc == '/splash';

      if (state.booting) return loc == '/splash' ? null : '/splash';
      // بعد انتهاء الإقلاع لا نبقى على شاشة البداية أبداً.
      if (loc == '/splash') return signedIn ? '/home' : '/login';
      if (!signedIn) {
        if (isAuthRoute) return null;
        return '/login';
      }
      if (isAuthRoute) return '/home';
      if (state.profile?.mustChangePassword == true && loc != '/change-password') {
        return '/change-password';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/change-password', builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: '/complete-profile', builder: (_, __) => const CompleteProfileScreen()),

      ShellRoute(
        builder: (context, routerState, child) =>
            AppShell(child: child, location: routerState.matchedLocation),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeTab()),
          GoRoute(path: '/stores', builder: (_, __) => const StoresTab()),
          GoRoute(path: '/invoices', builder: (_, __) => const InvoicesTab()),
          GoRoute(path: '/wallet', builder: (_, __) => const WalletTab()),
          GoRoute(path: '/settings', builder: (_, __) => const AccountTab()),
        ],
      ),

      GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
      GoRoute(path: '/offers', builder: (_, __) => const OffersScreen()),
      GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen()),
      GoRoute(
        path: '/store/:id',
        builder: (_, s) => StoreDetailsScreen(storeId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/invoice/new',
        builder: (_, s) => NewInvoiceScreen(storeId: s.uri.queryParameters['store']),
      ),
      GoRoute(
        path: '/invoice/:id',
        builder: (_, s) => InvoiceDetailsScreen(invoiceId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/withdraw', builder: (_, __) => const WithdrawScreen()),
      GoRoute(path: '/withdrawals', builder: (_, __) => const WithdrawalsScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/support', builder: (_, __) => const SupportScreen()),
      GoRoute(path: '/support/new', builder: (_, __) => const NewTicketScreen()),
      GoRoute(
        path: '/support/:id',
        builder: (_, s) => TicketChatScreen(ticketId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/policies', builder: (_, __) => const PoliciesScreen()),

      // التاجر
      GoRoute(path: '/merchant', builder: (_, __) => const MerchantDashboardScreen()),
      GoRoute(path: '/merchant/reviews', builder: (_, __) => const MerchantReviewsScreen()),

      // الإدارة
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/invoices', builder: (_, __) => const AdminInvoicesScreen()),
      GoRoute(path: '/admin/stores', builder: (_, __) => const AdminStoresScreen()),
      GoRoute(path: '/admin/users', builder: (_, __) => const AdminUsersScreen()),
      GoRoute(path: '/admin/reviews', builder: (_, __) => const AdminReviewsScreen()),
      GoRoute(path: '/admin/withdrawals', builder: (_, __) => const AdminWithdrawalsScreen()),
      GoRoute(path: '/admin/catalog', builder: (_, __) => const AdminCatalogScreen()),
      GoRoute(path: '/admin/offers', builder: (_, __) => const AdminOffersScreen()),
      GoRoute(path: '/admin/settings', builder: (_, __) => const AdminSettingsScreen()),
      GoRoute(path: '/admin/audit', builder: (_, __) => const AdminAuditScreen()),
    ],
    errorBuilder: (context, s) => Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off_rounded, size: 44),
            const SizedBox(height: 12),
            const Text('الصفحة غير موجودة'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/home'),
              child: const Text('العودة للرئيسية'),
            ),
          ],
        ),
      ),
    ),
  );
}
