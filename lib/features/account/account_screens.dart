import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// الإشعارات.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<AppNotification>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AppNotification>> _load() async {
    final state = AppScope.read(context);
    final list = await state.api.notifications();
    await state.api.markAllRead();
    await state.refreshUnread();
    return list;
  }

  IconData _icon(String? type) => switch (type) {
        'invoice' => Icons.receipt_long_rounded,
        'wallet' => Icons.account_balance_wallet_rounded,
        'withdrawal' => Icons.account_balance_rounded,
        'review' => Icons.star_rounded,
        'support' => Icons.support_agent_rounded,
        _ => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: FutureBuilder<List<AppNotification>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'لا توجد إشعارات',
              message: 'ستصلك هنا تحديثات الفواتير والمحفظة.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final n = list[i];
              return AppCard(
                padding: const EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(_icon(n.type), size: 18, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  style: TextStyle(
                                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              if (!n.isRead)
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
                                ),
                            ],
                          ),
                          if (n.body != null) ...[
                            const SizedBox(height: 3),
                            Text(n.body!, style: Theme.of(context).textTheme.bodySmall),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            Fmt.ago(n.createdAt),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.55),
                                ),
                          ),
                        ],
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

/// الدعم الفني.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  late Future<List<SupportTicket>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.tickets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الدعم الفني')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/support/new');
          if (mounted) setState(() => _future = AppScope.read(context).api.tickets());
        },
        icon: const Icon(Icons.add_comment_rounded),
        label: const Text('تذكرة جديدة'),
      ),
      body: FutureBuilder<List<SupportTicket>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.support_agent_rounded,
              title: 'لا توجد تذاكر',
              message: 'افتح تذكرة إذا واجهت أي مشكلة، وسنرد عليك بأسرع وقت.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = list[i];
              return AppCard(
                onTap: () => context.push('/support/${t.id}'),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.confirmation_number_rounded,
                          size: 19, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.subject, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          const SizedBox(height: 3),
                          Text(
                            '#${t.ticketNumber ?? ''} • ${Fmt.ago(t.lastMessageAt ?? t.createdAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    StatusChip(
                      t.statusLabel,
                      color: t.status == 'closed' ? AppColors.lightMuted : AppColors.brand,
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

/// محادثة تذكرة.
class TicketChatScreen extends StatefulWidget {
  const TicketChatScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final _controller = TextEditingController();
  late Future<List<SupportMessage>> _future;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.ticketMessages(widget.ticketId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await AppScope.read(context).api.replyTicket(widget.ticketId, text);
      _controller.clear();
      setState(() => _future = AppScope.read(context).api.ticketMessages(widget.ticketId));
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AppScope.of(context).uid;
    return Scaffold(
      appBar: AppBar(title: const Text('المحادثة')),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<SupportMessage>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyState(icon: Icons.chat_bubble_outline_rounded, title: 'لا توجد رسائل');
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final m = list[i];
                    final mine = m.authorId == uid;
                    return Align(
                      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: mine
                              ? AppColors.brand
                              : Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(mine ? 16 : 4),
                            bottomRight: Radius.circular(mine ? 4 : 16),
                          ),
                          border: mine
                              ? null
                              : Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.transparent),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (m.isStaff)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  'فريق الدعم',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: mine ? Colors.white70 : AppColors.brand,
                                  ),
                                ),
                              ),
                            Text(
                              m.body,
                              style: TextStyle(color: mine ? Colors.white : null, height: 1.5),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              Fmt.ago(m.createdAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: mine ? Colors.white60 : Theme.of(context).textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                border: Border(top: BorderSide(color: Theme.of(context).dividerTheme.color ?? Colors.transparent)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'اكتب رسالتك...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// تذكرة جديدة.
class NewTicketScreen extends StatefulWidget {
  const NewTicketScreen({super.key});

  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _category = 'invoice';
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AppScope.read(context).api.createTicket(
            subject: _subject.text.trim(),
            message: _message.text.trim(),
            category: _category,
          );
      if (!mounted) return;
      toast(context, 'تم إنشاء التذكرة');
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
      appBar: AppBar(title: const Text('تذكرة جديدة')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'نوع المشكلة'),
              items: const [
                DropdownMenuItem(value: 'invoice', child: Text('فاتورة')),
                DropdownMenuItem(value: 'wallet', child: Text('محفظة أو سحب')),
                DropdownMenuItem(value: 'account', child: Text('حساب أو تسجيل')),
                DropdownMenuItem(value: 'store', child: Text('متجر')),
                DropdownMenuItem(value: 'other', child: Text('أخرى')),
              ],
              onChanged: (v) => setState(() => _category = v ?? 'other'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _subject,
              decoration: const InputDecoration(labelText: 'الموضوع'),
              validator: (v) => (v ?? '').trim().length < 4 ? 'اكتب موضوعًا واضحًا' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _message,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'تفاصيل المشكلة',
                alignLabelWithHint: true,
              ),
              validator: (v) => (v ?? '').trim().length < 10 ? 'اكتب تفاصيل أكثر' : null,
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
                  : const Text('إرسال التذكرة'),
            ),
          ],
        ),
      ),
    );
  }
}

/// الإعدادات.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف الحساب'),
        content: const Text(
          'سيتم حذف حسابك وبياناتك نهائيًا. لا يمكن التراجع عن هذا الإجراء. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف نهائي', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final state = AppScope.read(context);
    try {
      await state.api.deleteMyAccount();
      if (!mounted) return;
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      toast(context, AppError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = state.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        children: [
          AppCard(
            onTap: () => context.push('/profile'),
            child: Row(
              children: [
                AppAvatar(name: p?.fullName, url: p?.avatarUrl, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p?.fullName ?? 'مستخدم', style: Theme.of(context).textTheme.titleMedium),
                      Text(p?.phone ?? '', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('المظهر'),
          AppCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                for (final e in const [
                  (ThemeMode.light, 'فاتح', Icons.light_mode_rounded),
                  (ThemeMode.dark, 'داكن', Icons.dark_mode_rounded),
                  (ThemeMode.system, 'حسب النظام', Icons.brightness_auto_rounded),
                ])
                  RadioListTile<ThemeMode>(
                    value: e.$1,
                    groupValue: state.themeMode,
                    onChanged: (v) => state.setTheme(v!),
                    title: Row(
                      children: [
                        Icon(e.$3, size: 18),
                        const SizedBox(width: 10),
                        Text(e.$2),
                      ],
                    ),
                    dense: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('الحساب'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.person_outline_rounded,
                  title: 'الملف الشخصي',
                  onTap: () => context.push('/profile'),
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'تغيير كلمة المرور',
                  onTap: () => context.push('/change-password'),
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.favorite_border_rounded,
                  title: 'المفضلة',
                  onTap: () => context.push('/favorites'),
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'الإشعارات',
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('المساعدة'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.support_agent_rounded,
                  title: 'الدعم الفني',
                  onTap: () => context.push('/support'),
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.policy_outlined,
                  title: 'الشروط وسياسة الخصوصية',
                  onTap: () => context.push('/policies'),
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.info_outline_rounded,
                  title: 'عن التطبيق',
                  subtitle: 'الإصدار 2.0.0',
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'كاش باك العراق',
                    applicationVersion: '2.0.0',
                    children: const [
                      Text('تطبيق استرداد الكاش باك من المتاجر العراقية. ارفع فاتورتك واستلم كاش باك على محفظتك.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.logout_rounded,
                  title: 'تسجيل الخروج',
                  onTap: () async {
                    await state.signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
                const Divider(height: 1),
                SettingsRow(
                  icon: Icons.delete_forever_rounded,
                  title: 'حذف الحساب',
                  danger: true,
                  onTap: _busy ? null : _deleteAccount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

/// الملف الشخصي.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  List<Governorate> _govs = [];
  String? _govId;
  bool _busy = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final state = AppScope.read(context);
    _name.text = state.profile?.fullName ?? '';
    _govId = state.profile?.governorateId;
    try {
      final govs = await state.api.governorates();
      if (mounted) setState(() => _govs = govs);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 3) {
      toast(context, 'اكتب اسمك الكامل', error: true);
      return;
    }
    setState(() => _busy = true);
    final state = AppScope.read(context);
    try {
      await state.api.updateProfile(fullName: _name.text.trim(), governorateId: _govId);
      await state.refreshProfile();
      if (!mounted) return;
      toast(context, 'تم حفظ التغييرات');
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
    final p = AppScope.of(context).profile;
    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(child: AppAvatar(name: p?.fullName, url: p?.avatarUrl, size: 92)),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    p?.phone ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _govId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'المحافظة',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  items: _govs
                      .map((g) => DropdownMenuItem(value: g.id, child: Text(g.nameAr)))
                      .toList(),
                  onChanged: (v) => setState(() => _govId = v),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Text('حفظ'),
                ),
              ],
            ),
    );
  }
}

/// الشروط والسياسات.
class PoliciesScreen extends StatelessWidget {
  const PoliciesScreen({super.key});

  static const _sections = [
    (
      'شروط الاستخدام',
      'باستخدامك تطبيق كاش باك العراق فإنك توافق على هذه الشروط. التطبيق وسيط بينك وبين المتاجر المشاركة لاسترداد جزء من قيمة مشترياتك. '
          'يجب أن تكون الفاتورة حقيقية وصادرة من المتجر نفسه، وأي محاولة تلاعب أو رفع فواتير مزيفة تؤدي إلى إيقاف الحساب ومصادرة الرصيد.'
    ),
    (
      'سياسة الكاش باك',
      'تُحسب نسبة الكاش باك حسب ما هو معلن في صفحة كل متجر وقت الشراء. لا يُحتسب الكاش باك على المنتجات المستثناة أو على الفواتير الأقل من الحد الأدنى. '
          'قد يخضع الكاش باك لحد أقصى لكل فاتورة. تُضاف قيمة الكاش باك إلى رصيدك بعد قبول الفاتورة من المتجر أو الإدارة.'
    ),
    (
      'سياسة السحب',
      'يمكنك طلب سحب رصيدك عبر طرق السحب المتاحة داخل التطبيق بعد بلوغ الحد الأدنى. تُراجع الطلبات خلال 1–3 أيام عمل. '
          'تأكد من صحة بيانات الحساب؛ التطبيق غير مسؤول عن التحويل لحساب خاطئ أدخلته أنت.'
    ),
    (
      'سياسة الخصوصية',
      'نجمع الاسم ورقم الهاتف وصور الفواتير وبيانات الاستخدام لتشغيل الخدمة. لا نبيع بياناتك لأي طرف ثالث. '
          'تُستخدم صور الفواتير للتحقق من صحة العملية فقط، وتُحفظ بشكل آمن. يمكنك طلب حذف حسابك وبياناتك في أي وقت من الإعدادات.'
    ),
    (
      'سياسة التقييمات',
      'يمكنك تقييم المتاجر بعد رفع فاتورة. تُنشر التقييمات كما هي، ويمكنك اختيار النشر بدون اسمك. '
          'نحتفظ بحق إخفاء التقييمات التي تحتوي إساءة أو محتوى غير لائق.'
    ),
    (
      'التواصل والدعم',
      'لأي استفسار أو مشكلة، افتح تذكرة من قسم الدعم الفني داخل التطبيق. نرد عادة خلال 24 ساعة في أيام العمل.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشروط والسياسات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final s in _sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.$1, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(s.$2, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.75)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
