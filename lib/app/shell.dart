import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/account/account_screens.dart';
import '../features/discovery/discovery_screens.dart';
import '../features/invoices/invoice_screens.dart';
import '../features/wallet/wallet_screens.dart';
import 'state.dart';

/// الهيكل الرئيسي بشريط تنقل سفلي.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  static const _tabs = [
    ('/home', Icons.home_rounded, Icons.home_outlined, 'الرئيسية'),
    ('/stores', Icons.storefront_rounded, Icons.storefront_outlined, 'المتاجر'),
    ('/invoices', Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'فواتيري'),
    ('/wallet', Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'محفظتي'),
    ('/settings', Icons.person_rounded, Icons.person_outline_rounded, 'حسابي'),
  ];

  int get _index {
    for (var i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].$1)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => context.go(_tabs[i].$1),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.$2),
              selectedIcon: Icon(t.$3),
              label: t.$4,
            ),
        ],
      ),
      floatingActionButton: state.unread > 0 && _index == 0
          ? FloatingActionButton.small(
              onPressed: () => context.push('/notifications'),
              child: Badge(
                label: Text('${state.unread}'),
                child: const Icon(Icons.notifications_rounded, size: 20),
              ),
            )
          : null,
    );
  }
}

/// صفحة الحساب (تبويب).
class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context) => const SettingsScreen();
}

/// صفحة الفواتير (تبويب).
class InvoicesTab extends StatelessWidget {
  const InvoicesTab({super.key});

  @override
  Widget build(BuildContext context) => const InvoicesScreen();
}

/// صفحة المحفظة (تبويب).
class WalletTab extends StatelessWidget {
  const WalletTab({super.key});

  @override
  Widget build(BuildContext context) => const WalletScreen();
}

/// صفحة المتاجر (تبويب).
class StoresTab extends StatelessWidget {
  const StoresTab({super.key});

  @override
  Widget build(BuildContext context) => const StoresScreen();
}

/// صفحة الرئيسية (تبويب).
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) => const HomeScreen();
}
