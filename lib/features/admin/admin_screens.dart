import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// لوحة الإدارة.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<AdminStats> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminStats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة الإدارة')),
      body: FutureBuilder<AdminStats>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) {
            return ErrorView(
              message: AppError.from(snap.error!).message,
              onRetry: () => setState(() => _future = AppScope.read(context).api.adminStats()),
            );
          }
          final s = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  StatCard(
                    label: 'فواتير بانتظار التدقيق',
                    value: Fmt.number(s.pendingInvoices),
                    icon: Icons.pending_actions_rounded,
                    tint: AppColors.warning,
                    onTap: () => context.push('/admin/invoices'),
                  ),
                  StatCard(
                    label: 'فواتير اليوم',
                    value: Fmt.number(s.todayInvoices),
                    icon: Icons.today_rounded,
                    tint: AppColors.info,
                  ),
                  StatCard(
                    label: 'كاش باك اليوم',
                    value: Fmt.money(s.todayCashback),
                    icon: Icons.savings_rounded,
                    tint: AppColors.success,
                  ),
                  StatCard(
                    label: 'إجمالي الكاش باك',
                    value: Fmt.money(s.totalCashback),
                    icon: Icons.account_balance_wallet_rounded,
                    tint: AppColors.gold,
                  ),
                  StatCard(
                    label: 'المستخدمون',
                    value: Fmt.number(s.totalUsers),
                    icon: Icons.people_alt_rounded,
                    tint: AppColors.brand,
                    onTap: () => context.push('/admin/users'),
                  ),
                  StatCard(
                    label: 'المتاجر النشطة',
                    value: Fmt.number(s.activeStores),
                    icon: Icons.storefront_rounded,
                    tint: AppColors.brandLight,
                    onTap: () => context.push('/admin/stores'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionTitle('إدارة'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SettingsRow(
                      icon: Icons.receipt_long_rounded,
                      title: 'تدقيق الفواتير',
                      subtitle: '${s.pendingInvoices} بانتظار القرار',
                      onTap: () => context.push('/admin/invoices'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.account_balance_rounded,
                      title: 'طلبات السحب',
                      subtitle: '${s.pendingWithdrawals} طلب معلّق',
                      onTap: () => context.push('/admin/withdrawals'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.storefront_rounded,
                      title: 'المتاجر',
                      onTap: () => context.push('/admin/stores'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.people_alt_rounded,
                      title: 'المستخدمون والصلاحيات',
                      onTap: () => context.push('/admin/users'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.star_rounded,
                      title: 'التقييمات',
                      onTap: () => context.push('/admin/reviews'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.category_rounded,
                      title: 'الفئات والمحافظات',
                      onTap: () => context.push('/admin/catalog'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.local_offer_rounded,
                      title: 'العروض',
                      onTap: () => context.push('/admin/offers'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.settings_rounded,
                      title: 'إعدادات التطبيق',
                      onTap: () => context.push('/admin/settings'),
                    ),
                    const Divider(height: 1),
                    SettingsRow(
                      icon: Icons.history_rounded,
                      title: 'سجل العمليات',
                      onTap: () => context.push('/admin/audit'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تدقيق الفواتير.
class AdminInvoicesScreen extends StatefulWidget {
  const AdminInvoicesScreen({super.key});

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  late Future<List<Invoice>> _future;
  String? _status = 'pending_merchant';

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminInvoices(status: _status);
  }

  void _reload() => setState(() => _future = AppScope.read(context).api.adminInvoices(status: _status));

  Future<void> _decide(Invoice inv, String decision) async {
    String? reason;
    if (decision == 'rejected') {
      final c = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('سبب الرفض'),
          content: TextField(controller: c, maxLines: 3, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            TextButton(
              onPressed: () => c.text.trim().length < 3 ? null : Navigator.pop(context, c.text.trim()),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      );
      if (reason == null) return;
    }
    try {
      await AppScope.read(context).api.adminDecide(inv.id, decision, reason: reason);
      if (!mounted) return;
      toast(context, 'تم تحديث الفاتورة');
      _reload();
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تدقيق الفواتير')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final e in const [
                  ('pending_merchant', 'بانتظار'),
                  ('approved', 'مقبولة'),
                  ('rejected', 'مرفوضة'),
                  (null, 'الكل'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(e.$2),
                      selected: _status == e.$1,
                      onSelected: (_) {
                        _status = e.$1;
                        _reload();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Invoice>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
                if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message, onRetry: _reload);
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inbox_rounded,
                    title: 'لا توجد فواتير',
                    message: 'ما في فواتير بهذه الحالة.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final inv = list[i];
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              NetImage(url: inv.store?.logoUrl, width: 44, height: 44, radius: 11),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(inv.store?.name ?? 'متجر',
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                    Text(
                                      '${Fmt.money(inv.amount)} • ${Fmt.ago(inv.createdAt)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(inv.statusLabel, color: invoiceStatusColor(inv.status)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text('كاش باك: ${Fmt.money(inv.cashbackAmount)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              const Spacer(),
                              if (inv.aiConfidence != null)
                                Text('ثقة AI ${(inv.aiConfidence! * 100).round()}%',
                                    style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                          if (inv.status == 'pending_merchant') ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => _decide(inv, 'approved'),
                                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                                    child: const Text('اعتماد'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _decide(inv, 'rejected'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(42),
                                      foregroundColor: AppColors.danger,
                                      side: const BorderSide(color: AppColors.danger),
                                    ),
                                    child: const Text('رفض'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// المتاجر.
class AdminStoresScreen extends StatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  State<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends State<AdminStoresScreen> {
  late Future<List<Store>> _future;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminStores();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المتاجر')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              onSubmitted: (v) => setState(() => _future = AppScope.read(context).api.adminStores(search: v)),
              decoration: InputDecoration(
                hintText: 'ابحث باسم المتجر',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  onPressed: () {
                    _search.clear();
                    setState(() => _future = AppScope.read(context).api.adminStores());
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Store>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
                if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyState(icon: Icons.storefront_outlined, title: 'لا توجد متاجر');
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final s = list[i];
                    return AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          NetImage(url: s.logoUrl ?? s.coverUrl, width: 46, height: 46, radius: 11),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                Text(
                                  '${Fmt.percent(s.cashbackPercent)} • ${s.address ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusChip(s.isActive ? 'نشط' : 'موقوف',
                              color: s.isActive ? AppColors.success : AppColors.danger),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// المستخدمون.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<Profile>> _future;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminUsers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _actions(Profile p) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('تغيير الصلاحية'),
              onTap: () async {
                Navigator.pop(context);
                await _changeRole(p);
              },
            ),
            ListTile(
              leading: const Icon(Icons.phonelink_erase_rounded),
              title: const Text('فك ارتباط الجهاز'),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await AppScope.read(context).api.adminUnbindDevice(p.id);
                  if (mounted) toast(context, 'تم فك ارتباط الجهاز');
                } catch (e) {
                  if (mounted) toast(context, AppError.from(e).message, error: true);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset_rounded),
              title: const Text('إعادة تعيين كلمة المرور'),
              onTap: () async {
                Navigator.pop(context);
                await _resetPassword(p);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeRole(Profile p) async {
    final role = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('الصلاحية'),
        children: [
          for (final r in const [
            ('customer', 'عميل'),
            ('merchant', 'تاجر'),
            ('staff', 'موظف'),
            ('admin', 'مدير'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, r.$1),
              child: Row(
                children: [
                  Text(r.$2),
                  const Spacer(),
                  if (p.role == r.$1) const Icon(Icons.check_rounded, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (role == null) return;
    try {
      await AppScope.read(context).api.adminSetUserRole(p.id, role);
      if (!mounted) return;
      toast(context, 'تم تحديث الصلاحية');
      setState(() => _future = AppScope.read(context).api.adminUsers());
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  Future<void> _resetPassword(Profile p) async {
    final c = TextEditingController();
    final pw = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('كلمة مرور مؤقتة'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: '8 أحرف على الأقل'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => c.text.length < 8 ? null : Navigator.pop(context, c.text),
            child: const Text('تعيين'),
          ),
        ],
      ),
    );
    if (pw == null) return;
    try {
      await AppScope.read(context).api.adminResetPassword(p.id, pw);
      if (!mounted) return;
      toast(context, 'تم تعيين كلمة المرور المؤقتة');
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المستخدمون')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              onSubmitted: (v) => setState(() => _future = AppScope.read(context).api.adminUsers(search: v)),
              decoration: const InputDecoration(
                hintText: 'ابحث بالاسم أو رقم الهاتف',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Profile>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
                if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
                final list = snap.data!;
                if (list.isEmpty) return const EmptyState(icon: Icons.people_outline_rounded, title: 'لا يوجد مستخدمون');
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    return AppCard(
                      onTap: () => _actions(p),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          AppAvatar(name: p.fullName, url: p.avatarUrl, size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.fullName ?? 'مستخدم',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                Text(p.phone ?? '', style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          StatusChip(_roleLabel(p.role), color: p.isAdmin ? AppColors.gold : AppColors.brand),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String r) => switch (r) {
        'admin' => 'مدير',
        'staff' => 'موظف',
        'merchant' => 'تاجر',
        _ => 'عميل',
      };
}

/// التقييمات.
class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  late Future<List<Review>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminReviews();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقييمات')),
      body: FutureBuilder<List<Review>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) return const EmptyState(icon: Icons.star_border_rounded, title: 'لا توجد تقييمات');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final r = list[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Stars(rating: r.rating, size: 14),
                        const Spacer(),
                        if (r.isHidden) const StatusChip('مخفي', color: AppColors.danger),
                        const SizedBox(width: 6),
                        Text(Fmt.ago(r.createdAt), style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    if (r.comment != null) ...[
                      const SizedBox(height: 6),
                      Text(r.comment!),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () async {
                            try {
                              await AppScope.read(context).api.adminSetReviewHidden(r.id, !r.isHidden);
                              if (!mounted) return;
                              setState(() => _future = AppScope.read(context).api.adminReviews());
                            } catch (e) {
                              if (mounted) toast(context, AppError.from(e).message, error: true);
                            }
                          },
                          child: Text(r.isHidden ? 'إظهار' : 'إخفاء'),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await AppScope.read(context).api.adminDeleteReview(r.id);
                              if (!mounted) return;
                              setState(() => _future = AppScope.read(context).api.adminReviews());
                            } catch (e) {
                              if (mounted) toast(context, AppError.from(e).message, error: true);
                            }
                          },
                          child: const Text('حذف', style: TextStyle(color: AppColors.danger)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// طلبات السحب.
class AdminWithdrawalsScreen extends StatefulWidget {
  const AdminWithdrawalsScreen({super.key});

  @override
  State<AdminWithdrawalsScreen> createState() => _AdminWithdrawalsScreenState();
}

class _AdminWithdrawalsScreenState extends State<AdminWithdrawalsScreen> {
  late Future<List<Withdrawal>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.adminWithdrawals();
  }

  Future<void> _decide(Withdrawal w, String decision) async {
    final c = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(decision == 'approved' ? 'اعتماد السحب' : 'رفض السحب'),
        content: TextField(controller: c, maxLines: 2, decoration: const InputDecoration(hintText: 'ملاحظة (اختياري)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('تأكيد')),
        ],
      ),
    );
    if (note == null) return;
    try {
      await AppScope.read(context).api.adminDecideWithdrawal(w.id, decision, note: note.isEmpty ? null : note);
      if (!mounted) return;
      toast(context, 'تم تحديث الطلب');
      setState(() => _future = AppScope.read(context).api.adminWithdrawals());
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات السحب')),
      body: FutureBuilder<List<Withdrawal>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) return const EmptyState(icon: Icons.account_balance_outlined, title: 'لا توجد طلبات');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final w = list[i];
              final pending = ['new', 'under_review'].contains(w.status);
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(Fmt.money(w.amount), style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        StatusChip(w.statusLabel, color: pending ? AppColors.warning : AppColors.success),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${w.accountHolder ?? ''} • ${w.accountValue ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall),
                    Text(Fmt.dateTime(w.createdAt), style: Theme.of(context).textTheme.bodySmall),
                    if (pending) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _decide(w, 'approved'),
                              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                              child: const Text('اعتماد'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _decide(w, 'rejected'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(42),
                                foregroundColor: AppColors.danger,
                                side: const BorderSide(color: AppColors.danger),
                              ),
                              child: const Text('رفض'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// الفئات والمحافظات.
class AdminCatalogScreen extends StatefulWidget {
  const AdminCatalogScreen({super.key});

  @override
  State<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends State<AdminCatalogScreen> {
  late Future<(List<Category>, List<Governorate>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<Category>, List<Governorate>)> _load() async {
    final api = AppScope.read(context).api;
    final r = await Future.wait([api.categories(), api.governorates()]);
    return (r[0] as List<Category>, r[1] as List<Governorate>);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الفئات والمحافظات'),
          bottom: const TabBar(tabs: [Tab(text: 'الفئات'), Tab(text: 'المحافظات')]),
        ),
        body: FutureBuilder<(List<Category>, List<Governorate>)>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
            if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
            final (cats, govs) = snap.data!;
            return TabBarView(
              children: [
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: cats.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.category_rounded, size: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text(cats[i].nameAr, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text('${cats[i].sortOrder}', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: govs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.location_city_rounded, size: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text(govs[i].nameAr, style: const TextStyle(fontWeight: FontWeight.w700))),
                        StatusChip(govs[i].isActive ? 'نشطة' : 'موقوفة',
                            color: govs[i].isActive ? AppColors.success : AppColors.danger),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// العروض.
class AdminOffersScreen extends StatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> {
  late Future<List<Offer>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.offers(limit: 100);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('العروض')),
      body: FutureBuilder<List<Offer>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) return const EmptyState(icon: Icons.local_offer_outlined, title: 'لا توجد عروض');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final o = list[i];
              return AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    NetImage(url: o.imageUrl, width: 46, height: 46, radius: 11),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          Text(o.store?.name ?? '', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    StatusChip(Fmt.percent(o.cashbackPercent), color: AppColors.gold),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// إعدادات التطبيق.
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.settings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات التطبيق')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final map = snap.data!;
          if (map.isEmpty) return const EmptyState(icon: Icons.settings_outlined, title: 'لا توجد إعدادات');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: map.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final key = map.keys.elementAt(i);
              final value = map[key];
              return AppCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(key, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    const SizedBox(height: 4),
                    Text(
                      value is String ? value : value.toString(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// سجل العمليات.
class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.auditLog();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل العمليات')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) return const EmptyState(icon: Icons.history_rounded, title: 'السجل فارغ');
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (_, i) {
              final r = list[i];
              return AppCard(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (r['action'] ?? r['event'] ?? 'عملية').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Fmt.dateTime(DateTime.tryParse((r['created_at'] ?? '').toString())),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
