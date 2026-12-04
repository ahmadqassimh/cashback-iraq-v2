import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// قائمة فواتيري.
class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  late Future<List<Invoice>> _future;
  String? _filter;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.myInvoices();
  }

  void _reload() {
    setState(() => _future = AppScope.read(context).api.myInvoices(status: _filter));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('فواتيري'),
        actions: [
          IconButton(
            onPressed: () => context.push('/invoice/new'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final e in const [
                  (null, 'الكل'),
                  ('pending_merchant', 'بانتظار المتجر'),
                  ('approved', 'مقبولة'),
                  ('rejected', 'مرفوضة'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(e.$2),
                      selected: _filter == e.$1,
                      onSelected: (_) {
                        _filter = e.$1;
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
                if (snap.hasError) {
                  return ErrorView(message: AppError.from(snap.error!).message, onRetry: _reload);
                }
                final list = snap.data!;
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'لا توجد فواتير',
                    message: 'ارفع أول فاتورة لك وابدأ بجمع الكاش باك.',
                    action: 'رفع فاتورة',
                    onAction: () => context.push('/invoice/new'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _InvoiceTile(invoice: list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice});
  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/invoice/${invoice.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          NetImage(url: invoice.store?.logoUrl, width: 48, height: 48, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.store?.name ?? 'متجر',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 3),
                Text(
                  '${Fmt.money(invoice.amount)} • ${Fmt.ago(invoice.createdAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.65),
                      ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusChip(invoice.statusLabel, color: invoiceStatusColor(invoice.status)),
              const SizedBox(height: 5),
              Text(
                '+${Fmt.money(invoice.cashbackAmount)}',
                style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// تفاصيل فاتورة.
class InvoiceDetailsScreen extends StatefulWidget {
  const InvoiceDetailsScreen({super.key, required this.invoiceId});
  final String invoiceId;

  @override
  State<InvoiceDetailsScreen> createState() => _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  late Future<Invoice?> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.invoice(widget.invoiceId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الفاتورة')),
      body: FutureBuilder<Invoice?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final inv = snap.data;
          if (inv == null) return const EmptyState(icon: Icons.receipt_long_outlined, title: 'الفاتورة غير موجودة');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        NetImage(url: inv.store?.logoUrl, width: 52, height: 52, radius: 14),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(inv.store?.name ?? 'متجر', style: Theme.of(context).textTheme.titleMedium),
                              Text(Fmt.dateTime(inv.createdAt), style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        StatusChip(inv.statusLabel, color: invoiceStatusColor(inv.status)),
                      ],
                    ),
                    const Divider(height: 28),
                    _row(context, 'مبلغ الفاتورة', Fmt.money(inv.amount)),
                    _row(context, 'نسبة الكاش باك', Fmt.percent(inv.cashbackPercent)),
                    _row(context, 'الكاش باك المستحق', Fmt.money(inv.cashbackAmount), highlight: true),
                    if (inv.invoiceNumber != null) _row(context, 'رقم الفاتورة', inv.invoiceNumber!),
                    if (inv.invoiceDate != null) _row(context, 'تاريخ الفاتورة', Fmt.date(inv.invoiceDate)),
                  ],
                ),
              ),
              if (inv.rejectionReason != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.danger.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.danger),
                          SizedBox(width: 6),
                          Text('سبب الرفض', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(inv.rejectionReason!),
                    ],
                  ),
                ),
              ],
              if (inv.adminNote != null) ...[
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ملاحظة الإدارة', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(inv.adminNote!),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مسار الفاتورة', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    _timeline(context, inv),
                  ],
                ),
              ),
              if (inv.rating != null) ...[
                const SizedBox(height: 12),
                AppCard(
                  child: Row(
                    children: [
                      const Text('تقييمك: ', style: TextStyle(fontWeight: FontWeight.w700)),
                      Stars(rating: inv.rating!, size: 18),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.success : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(BuildContext context, Invoice inv) {
    final steps = [
      ('تم الرفع', true),
      ('تحليل الفاتورة', inv.status != 'uploaded'),
      ('تدقيق الإدارة', ['pending_merchant', 'approved', 'rejected', 'credited'].contains(inv.status)),
      ('قرار المتجر', ['approved', 'rejected', 'credited'].contains(inv.status)),
      ('إضافة للرصيد', inv.status == 'credited' || inv.status == 'approved'),
    ];
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: steps[i].$2 ? AppColors.success : Theme.of(context).dividerTheme.color,
                      shape: BoxShape.circle,
                    ),
                    child: steps[i].$2
                        ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                        : null,
                  ),
                  if (i < steps.length - 1)
                    Container(
                      width: 2,
                      height: 26,
                      color: steps[i].$2 ? AppColors.success.withOpacity(0.4) : Theme.of(context).dividerTheme.color,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  steps[i].$1,
                  style: TextStyle(
                    fontWeight: steps[i].$2 ? FontWeight.w700 : FontWeight.w400,
                    color: steps[i].$2 ? null : Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// رفع فاتورة جديدة.
class NewInvoiceScreen extends StatefulWidget {
  const NewInvoiceScreen({super.key, this.storeId});
  final String? storeId;

  @override
  State<NewInvoiceScreen> createState() => _NewInvoiceScreenState();
}

class _NewInvoiceScreenState extends State<NewInvoiceScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _number = TextEditingController();
  final _comment = TextEditingController();
  final _picker = ImagePicker();

  Store? _store;
  List<Store> _stores = [];
  final List<XFile> _images = [];
  DateTime _date = DateTime.now();
  int _rating = 0;
  bool _anonymous = false;
  bool _busy = false;
  bool _loadingStores = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final api = AppScope.read(context).api;
    try {
      final list = await api.stores(limit: 200);
      if (!mounted) return;
      setState(() {
        _stores = list;
        _store = list.where((s) => s.id == widget.storeId).firstOrNull;
        _loadingStores = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStores = false);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _number.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_images.length >= 3) {
      toast(context, 'الحد الأقصى 3 صور', error: true);
      return;
    }
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 82, maxWidth: 1800);
      if (file != null) setState(() => _images.add(file));
    } catch (e) {
      if (mounted) toast(context, 'تعذّر فتح الكاميرا أو المعرض', error: true);
    }
  }

  Future<void> _submit() async {
    if (_store == null) {
      toast(context, 'اختر المتجر أولًا', error: true);
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_images.isEmpty) {
      toast(context, 'أضف صورة الفاتورة', error: true);
      return;
    }
    setState(() => _busy = true);
    final api = AppScope.read(context).api;
    try {
      final draft = DateTime.now().millisecondsSinceEpoch.toString();
      final paths = <String>[];
      for (final img in _images) {
        final bytes = await img.readAsBytes();
        final ext = img.name.split('.').last.toLowerCase();
        final path = await api.uploadInvoiceImage(draft, bytes, ext.isEmpty ? 'jpg' : ext);
        paths.add(path);
      }
      await api.submitInvoice(
        storeId: _store!.id,
        amount: double.parse(_amount.text.replaceAll(',', '')),
        invoiceNumber: _number.text.trim().isEmpty ? null : _number.text.trim(),
        invoiceDate: _date,
        imagePaths: paths,
        rating: _rating == 0 ? null : _rating,
        comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
        anonymous: _anonymous,
      );
      if (!mounted) return;
      toast(context, 'تم رفع الفاتورة بنجاح، بانتظار التدقيق');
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
      appBar: AppBar(title: const Text('رفع فاتورة')),
      body: _loadingStores
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const SectionTitle('المتجر'),
                  DropdownButtonFormField<Store>(
                    value: _store,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'اختر المتجر',
                      prefixIcon: Icon(Icons.storefront_rounded),
                    ),
                    items: _stores
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text('${s.name} — ${Fmt.percent(s.cashbackPercent)}', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _store = v),
                    validator: (v) => v == null ? 'اختر المتجر' : null,
                  ),
                  if (_store != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.brand.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 17, color: AppColors.brand),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'الحد الأدنى ${Fmt.money(_store!.minInvoiceAmount)} • الكاش باك ${Fmt.percent(_store!.cashbackPercent)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.brandDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionTitle('بيانات الفاتورة'),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'مبلغ الفاتورة (د.ع)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').replaceAll(',', ''));
                      if (n == null || n <= 0) return 'أدخل مبلغًا صحيحًا';
                      if (_store != null && n < _store!.minInvoiceAmount) {
                        return 'المبلغ أقل من الحد الأدنى ${Fmt.money(_store!.minInvoiceAmount)}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _number,
                    decoration: const InputDecoration(
                      labelText: 'رقم الفاتورة (اختياري)',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'تاريخ الفاتورة',
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                      ),
                      child: Text(Fmt.date(_date)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('صور الفاتورة'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pick(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_rounded, size: 18),
                          label: const Text('كاميرا'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pick(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded, size: 18),
                          label: const Text('المعرض'),
                        ),
                      ),
                    ],
                  ),
                  if (_images.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 90,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: kIsWeb
                                  ? Image.network(_images[i].path, width: 90, height: 90, fit: BoxFit.cover)
                                  : Image.file(File(_images[i].path), width: 90, height: 90, fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: () => setState(() => _images.removeAt(i)),
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                                  child: const Icon(Icons.close_rounded, size: 13, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionTitle('قيّم تجربتك (اختياري)'),
                  AppCard(
                    child: Column(
                      children: [
                        Stars(
                          rating: _rating,
                          size: 30,
                          onChanged: (v) => setState(() => _rating = v),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _comment,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'اكتب ملاحظتك عن المتجر...',
                            border: InputBorder.none,
                            filled: false,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _anonymous,
                          onChanged: (v) => setState(() => _anonymous = v),
                          title: const Text('نشر التقييم بدون اسمي', style: TextStyle(fontSize: 13)),
                        ),
                      ],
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
                        : const Text('إرسال الفاتورة'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'بإرسال الفاتورة أنت تؤكد صحة البيانات، وأي تلاعب يؤدي لإيقاف الحساب.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                        ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
