import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// المحفظة.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late Future<(Wallet, List<WalletTx>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(Wallet, List<WalletTx>)> _load() async {
    final api = AppScope.read(context).api;
    final results = await Future.wait([api.wallet(), api.walletTransactions()]);
    return (results[0] as Wallet, results[1] as List<WalletTx>);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('محفظتي'),
        actions: [
          IconButton(
            onPressed: () => context.push('/withdrawals'),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: FutureBuilder<(Wallet, List<WalletTx>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) {
            return ErrorView(
              message: AppError.from(snap.error!).message,
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final (wallet, txs) = snap.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = _load());
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.brand, AppColors.brandDark],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brand.withOpacity(0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 18),
                          const SizedBox(width: 6),
                          Text('الرصيد المتاح', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        Fmt.money(wallet.availableBalance),
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          _mini('قيد الانتظار', Fmt.money(wallet.pendingBalance)),
                          const SizedBox(width: 24),
                          _mini('إجمالي الأرباح', Fmt.money(wallet.totalEarned)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => context.push('/withdraw'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.brandDark,
                                minimumSize: const Size.fromHeight(46),
                              ),
                              child: const Text('سحب الرصيد'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => context.push('/withdrawals'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.white.withOpacity(0.4)),
                                minimumSize: const Size.fromHeight(46),
                              ),
                              child: const Text('طلبات السحب'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const SectionTitle('آخر الحركات'),
                if (txs.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'لا توجد حركات',
                    message: 'ستظهر هنا كل عمليات الكاش باك والسحب.',
                  )
                else
                  for (final tx in txs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: (tx.isCredit ? AppColors.success : AppColors.warning).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                tx.isCredit ? Icons.south_west_rounded : Icons.north_east_rounded,
                                size: 18,
                                color: tx.isCredit ? AppColors.success : AppColors.warning,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.description ?? _txLabel(tx.type),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(Fmt.dateTime(tx.createdAt), style: Theme.of(context).textTheme.bodySmall),
                                ],
                              ),
                            ),
                            Text(
                              '${tx.isCredit ? '+' : '-'}${Fmt.money(tx.amount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: tx.isCredit ? AppColors.success : AppColors.warning,
                              ),
                            ),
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

  Widget _mini(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
        ],
      );

  String _txLabel(String type) => switch (type) {
        'cashback_credit' => 'كاش باك',
        'withdrawal' => 'سحب',
        'withdrawal_refund' => 'إرجاع سحب',
        'adjustment' => 'تعديل',
        _ => type,
      };
}

/// طلب سحب.
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _holder = TextEditingController();
  final _value = TextEditingController();
  final _notes = TextEditingController();

  Wallet _wallet = const Wallet();
  List<PayoutMethod> _methods = [];
  PayoutMethod? _method;
  bool _busy = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final api = AppScope.read(context).api;
    try {
      final results = await Future.wait([api.wallet(), api.payoutMethods()]);
      if (!mounted) return;
      setState(() {
        _wallet = results[0] as Wallet;
        _methods = results[1] as List<PayoutMethod>;
        _method = _methods.firstOrNull;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _holder.dispose();
    _value.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_method == null) {
      toast(context, 'اختر طريقة السحب', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await AppScope.read(context).api.requestWithdrawal(
            amount: double.parse(_amount.text.replaceAll(',', '')),
            methodId: _method!.id,
            holder: _holder.text.trim(),
            value: _value.text.trim(),
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          );
      if (!mounted) return;
      toast(context, 'تم إرسال طلب السحب، بانتظار المراجعة');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      toast(context, AppError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سحب الرصيد')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: AppColors.brand),
                        const SizedBox(width: 10),
                        const Text('الرصيد المتاح', style: TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text(
                          Fmt.money(_wallet.availableBalance),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.brand),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('طريقة السحب'),
                  if (_methods.isEmpty)
                    const AppCard(child: Text('لا توجد طرق سحب متاحة حاليًا. تواصل مع الدعم.'))
                  else
                    Column(
                      children: [
                        for (final m in _methods)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () => setState(() => _method = m),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardTheme.color,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _method?.id == m.id
                                        ? AppColors.brand
                                        : (Theme.of(context).dividerTheme.color ?? Colors.transparent),
                                    width: _method?.id == m.id ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _method?.id == m.id
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: _method?.id == m.id ? AppColors.brand : null,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(m.nameAr, style: const TextStyle(fontWeight: FontWeight.w700)),
                                          if (m.instructions != null)
                                            Text(m.instructions!, style: Theme.of(context).textTheme.bodySmall),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'حد أدنى ${Fmt.money(m.minAmount)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  const SectionTitle('بيانات الاستلام'),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'المبلغ المطلوب (د.ع)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'أدخل مبلغًا صحيحًا';
                      if (n > _wallet.availableBalance) return 'المبلغ أكبر من الرصيد المتاح';
                      if (_method != null && n < _method!.minAmount) {
                        return 'الحد الأدنى ${Fmt.money(_method!.minAmount)}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _holder,
                    decoration: const InputDecoration(
                      labelText: 'اسم صاحب الحساب',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v ?? '').trim().length < 3 ? 'اكتب اسم صاحب الحساب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _value,
                    decoration: InputDecoration(
                      labelText: _method?.accountLabel ?? 'رقم الحساب / المحفظة',
                      prefixIcon: const Icon(Icons.numbers_rounded),
                    ),
                    validator: (v) => (v ?? '').trim().length < 4 ? 'أدخل بيانات الحساب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات (اختياري)',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                          )
                        : const Text('إرسال طلب السحب'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'تُراجع الطلبات خلال 1–3 أيام عمل. تأكد من صحة بيانات الحساب.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                        ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// طلبات السحب.
class WithdrawalsScreen extends StatefulWidget {
  const WithdrawalsScreen({super.key});

  @override
  State<WithdrawalsScreen> createState() => _WithdrawalsScreenState();
}

class _WithdrawalsScreenState extends State<WithdrawalsScreen> {
  late Future<List<Withdrawal>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.withdrawals();
  }

  Color _color(String s) => switch (s) {
        'completed' => AppColors.success,
        'rejected' => AppColors.danger,
        'approved' || 'transferring' => AppColors.info,
        _ => AppColors.warning,
      };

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
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'لا توجد طلبات سحب',
              message: 'عند إرسال طلب سحب سيظهر هنا مع حالته.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final w = list[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(Fmt.money(w.amount), style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        StatusChip(w.statusLabel, color: _color(w.status)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${w.accountHolder ?? ''} • ${w.accountValue ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(Fmt.dateTime(w.createdAt), style: Theme.of(context).textTheme.bodySmall),
                    if (w.adminNote != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(w.adminNote!, style: Theme.of(context).textTheme.bodySmall),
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
