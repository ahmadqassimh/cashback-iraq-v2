import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// لوحة التاجر.
class MerchantDashboardScreen extends StatefulWidget {
  const MerchantDashboardScreen({super.key});

  @override
  State<MerchantDashboardScreen> createState() => _MerchantDashboardScreenState();
}

class _MerchantDashboardScreenState extends State<MerchantDashboardScreen> {
  late Future<(MerchantStats, List<Invoice>, Store?)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(MerchantStats, List<Invoice>, Store?)> _load() async {
    final state = AppScope.read(context);
    final stats = await state.api.merchantStats();
    final invoices = await state.api.merchantInvoices();
    final storeId = state.profile?.merchantStoreId;
    final store = storeId == null ? null : await state.api.store(storeId);
    return (stats, invoices, store);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة المتجر'),
        actions: [
          IconButton(
            onPressed: () => context.push('/merchant/reviews'),
            icon: const Icon(Icons.star_outline_rounded),
          ),
        ],
      ),
      body: FutureBuilder<(MerchantStats, List<Invoice>, Store?)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) {
            return ErrorView(
              message: AppError.from(snap.error!).message,
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final (stats, invoices, store) = snap.data!;
          final pending = invoices.where((i) => i.status == 'pending_merchant').toList();
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = _load());
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (store != null)
                  AppCard(
                    child: Row(
                      children: [
                        NetImage(url: store.logoUrl ?? store.coverUrl, width: 56, height: 56, radius: 14),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(store.name, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 3),
                              Text(
                                '${Fmt.percent(store.cashbackPercent)} كاش باك • ${store.address ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        StatusChip(store.isActive ? 'نشط' : 'موقوف',
                            color: store.isActive ? AppColors.success : AppColors.danger),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    StatCard(
                      label: 'بانتظار قرارك',
                      value: Fmt.number(stats.pendingInvoices),
                      icon: Icons.pending_actions_rounded,
                      tint: AppColors.warning,
                    ),
                    StatCard(
                      label: 'فواتير هذا الشهر',
                      value: Fmt.number(stats.monthInvoices),
                      icon: Icons.receipt_long_rounded,
                      tint: AppColors.info,
                    ),
                    StatCard(
                      label: 'إجمالي المبيعات',
                      value: Fmt.money(stats.totalSales),
                      icon: Icons.trending_up_rounded,
                      tint: AppColors.success,
                    ),
                    StatCard(
                      label: 'متوسط التقييم',
                      value: stats.ratingCount == 0 ? '—' : stats.avgRating.toStringAsFixed(1),
                      icon: Icons.star_rounded,
                      tint: AppColors.gold,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SectionTitle('فواتير بانتظار قرارك (${pending.length})'),
                if (pending.isEmpty)
                  const AppCard(
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                        SizedBox(width: 10),
                        Expanded(child: Text('ما في فواتير معلّقة. خلصت شغلك 👌')),
                      ],
                    ),
                  )
                else
                  for (final inv in pending)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PendingInvoiceCard(
                        invoice: inv,
                        onDecided: () => setState(() => _future = _load()),
                      ),
                    ),
                const SizedBox(height: 20),
                SectionTitle('آخر الفواتير'),
                for (final inv in invoices.take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${Fmt.money(inv.amount)} • ${Fmt.ago(inv.createdAt)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                Text(
                                  'كاش باك ${Fmt.money(inv.cashbackAmount)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusChip(inv.statusLabel, color: invoiceStatusColor(inv.status)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PendingInvoiceCard extends StatefulWidget {
  const _PendingInvoiceCard({required this.invoice, required this.onDecided});
  final Invoice invoice;
  final VoidCallback onDecided;

  @override
  State<_PendingInvoiceCard> createState() => _PendingInvoiceCardState();
}

class _PendingInvoiceCardState extends State<_PendingInvoiceCard> {
  bool _busy = false;

  Future<void> _decide(String decision) async {
    String? reason;
    if (decision == 'rejected') {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('سبب الرفض'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'اكتب سبب الرفض (مطلوب)'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            TextButton(
              onPressed: () {
                if (controller.text.trim().length < 3) return;
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('تأكيد الرفض'),
            ),
          ],
        ),
      );
      if (reason == null) return;
    }
    setState(() => _busy = true);
    try {
      await AppScope.read(context).api.merchantDecide(widget.invoice.id, decision, reason: reason);
      if (!mounted) return;
      toast(context, decision == 'approved' ? 'تم قبول الفاتورة' : 'تم رفض الفاتورة');
      widget.onDecided();
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.money(inv.amount), style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      'كاش باك ${Fmt.money(inv.cashbackAmount)} • ${Fmt.ago(inv.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (inv.invoiceNumber != null)
                StatusChip('#${inv.invoiceNumber}', color: AppColors.info),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _decide('approved'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  child: const Text('قبول'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _decide('rejected'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  child: const Text('رفض'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// تقييمات المتجر.
class MerchantReviewsScreen extends StatefulWidget {
  const MerchantReviewsScreen({super.key});

  @override
  State<MerchantReviewsScreen> createState() => _MerchantReviewsScreenState();
}

class _MerchantReviewsScreenState extends State<MerchantReviewsScreen> {
  late Future<List<Review>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Review>> _load() async {
    final state = AppScope.read(context);
    final storeId = state.profile?.merchantStoreId;
    if (storeId == null) return [];
    return state.api.storeReviews(storeId, limit: 100);
  }

  Future<void> _reply(Review r) async {
    final controller = TextEditingController(text: r.merchantReply ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('الرد على التقييم'),
        content: TextField(controller: controller, maxLines: 4, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
    if (text == null || text.isEmpty) return;
    try {
      await AppScope.read(context).api.merchantReplyReview(r.id, text);
      if (!mounted) return;
      toast(context, 'تم إرسال الرد');
      setState(() => _future = _load());
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تقييمات المتجر')),
      body: FutureBuilder<List<Review>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.star_border_rounded,
              title: 'لا توجد تقييمات',
              message: 'ستظهر تقييمات العملاء هنا.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final r = list[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Stars(rating: r.rating, size: 15),
                        const Spacer(),
                        Text(Fmt.ago(r.createdAt), style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    if (r.comment != null) ...[
                      const SizedBox(height: 8),
                      Text(r.comment!),
                    ],
                    if (r.merchantReply != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.brand.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('ردّك: ${r.merchantReply!}', style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () => _reply(r),
                        icon: const Icon(Icons.reply_rounded, size: 16),
                        label: Text(r.merchantReply == null ? 'رد' : 'تعديل الرد'),
                      ),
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
