import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors.dart';
import 'models.dart';

/// طبقة الوصول إلى قاعدة البيانات — كل الاستعلامات تمر من هنا.
class Api {
  Api(this._db);
  final SupabaseClient _db;

  SupabaseClient get db => _db;
  User? get user => _db.auth.currentUser;
  String? get uid => _db.auth.currentUser?.id;

  // ─────────────────────────── الملف الشخصي ───────────────────────────

  Future<Profile?> myProfile() async {
    final id = uid;
    if (id == null) return null;
    final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<void> updateProfile({
    String? fullName,
    String? governorateId,
    String? areaId,
    String? avatarUrl,
  }) async {
    final id = uid;
    if (id == null) throw const AppError('انتهت الجلسة. سجّل الدخول مرة أخرى');
    final patch = <String, dynamic>{'updated_at': DateTime.now().toIso8601String()};
    if (fullName != null) patch['full_name'] = fullName;
    if (governorateId != null) patch['governorate_id'] = governorateId;
    if (areaId != null) patch['area_id'] = areaId;
    if (avatarUrl != null) patch['avatar_url'] = avatarUrl;
    await _db.from('profiles').update(patch).eq('id', id);
  }

  Future<void> deleteMyAccount() async {
    await _db.rpc('delete_my_account');
    await _db.auth.signOut();
  }

  // ─────────────────────────── البيانات المرجعية ───────────────────────────

  Future<List<Governorate>> governorates() async {
    final rows = await _db
        .from('governorates')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return (rows as List).map((e) => Governorate.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<Category>> categories() async {
    final rows = await _db
        .from('categories')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return (rows as List).map((e) => Category.fromMap(e as Map<String, dynamic>)).toList();
  }

  // ─────────────────────────── المتاجر ───────────────────────────

  Future<List<Store>> stores({
    String? governorateId,
    String? categoryId,
    String? search,
    bool featuredOnly = false,
    int limit = 60,
  }) async {
    var q = _db.from('stores').select().eq('is_active', true).eq('is_hidden', false);
    if (governorateId != null) q = q.eq('governorate_id', governorateId);
    if (categoryId != null) q = q.eq('category_id', categoryId);
    if (featuredOnly) q = q.eq('is_featured', true);
    if (search != null && search.trim().isNotEmpty) {
      q = q.or('name.ilike.%${search.trim()}%,description.ilike.%${search.trim()}%');
    }
    final rows = await q.order('is_featured', ascending: false).order('rating_avg', ascending: false).limit(limit);
    return (rows as List).map((e) => Store.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Store?> store(String id) async {
    final row = await _db.from('stores').select().eq('id', id).maybeSingle();
    return row == null ? null : Store.fromMap(row);
  }

  Future<List<Offer>> offers({String? governorateId, int limit = 40}) async {
    final rows = await _db
        .from('offers')
        .select('*, stores(*)')
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Offer.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<Review>> storeReviews(String storeId, {int limit = 30}) async {
    final rows = await _db
        .from('reviews')
        .select('*, profiles(full_name)')
        .eq('store_id', storeId)
        .eq('is_hidden', false)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Review.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> submitReview({
    required String storeId,
    required int rating,
    String? comment,
    bool anonymous = false,
  }) async {
    await _db.rpc('submit_store_review', params: {
      'p_store_id': storeId,
      'p_rating': rating,
      'p_comment': comment,
      'p_is_anonymous': anonymous,
    });
  }

  // ─────────────────────────── المفضلة ───────────────────────────

  Future<Set<String>> favoriteIds() async {
    final id = uid;
    if (id == null) return {};
    final rows = await _db.from('favorites').select('store_id').eq('user_id', id);
    return (rows as List).map((e) => (e as Map)['store_id'] as String).toSet();
  }

  Future<List<Store>> favorites() async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db
        .from('favorites')
        .select('store_id, created_at, stores(*)')
        .eq('user_id', id)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => (e as Map<String, dynamic>)['stores'])
        .whereType<Map<String, dynamic>>()
        .map(Store.fromMap)
        .toList();
  }

  Future<void> toggleFavorite(String storeId, bool add) async {
    final id = uid;
    if (id == null) throw const AppError('انتهت الجلسة. سجّل الدخول مرة أخرى');
    if (add) {
      await _db.from('favorites').upsert({'user_id': id, 'store_id': storeId});
    } else {
      await _db.from('favorites').delete().eq('user_id', id).eq('store_id', storeId);
    }
  }

  // ─────────────────────────── الفواتير ───────────────────────────

  Future<List<Invoice>> myInvoices({String? status, int limit = 50}) async {
    final id = uid;
    if (id == null) return [];
    var q = _db.from('invoices').select('*, stores(*)').eq('customer_id', id);
    if (status != null) q = q.eq('status', status);
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return (rows as List).map((e) => Invoice.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Invoice?> invoice(String id) async {
    final row = await _db.from('invoices').select('*, stores(*)').eq('id', id).maybeSingle();
    return row == null ? null : Invoice.fromMap(row);
  }

  Future<String> submitInvoice({
    required String storeId,
    required double amount,
    String? invoiceNumber,
    DateTime? invoiceDate,
    String? invoiceTime,
    List<String> imagePaths = const [],
    int? rating,
    String? comment,
    bool anonymous = false,
  }) async {
    final res = await _db.rpc('submit_invoice', params: {
      'p_store_id': storeId,
      'p_amount': amount,
      'p_invoice_number': invoiceNumber,
      'p_invoice_date': (invoiceDate ?? DateTime.now()).toIso8601String().substring(0, 10),
      'p_invoice_time': invoiceTime,
      'p_image_paths': imagePaths,
      'p_rating': rating,
      'p_comment': comment,
      'p_is_anonymous': anonymous,
      'p_ai_report': null,
      'p_ai_confidence': null,
      'p_ai_match_score': null,
      'p_duplicate_hash': null,
    });
    return res is String ? res : (res as Map?)?['id']?.toString() ?? '';
  }

  Future<String> uploadInvoiceImage(String invoiceDraftId, List<int> bytes, String ext) async {
    final id = uid;
    if (id == null) throw const AppError('انتهت الجلسة. سجّل الدخول مرة أخرى');
    final path = '$id/$invoiceDraftId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _db.storage.from('invoices').uploadBinary(
          path,
          bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
          fileOptions: const FileOptions(upsert: true),
        );
    return path;
  }

  // ─────────────────────────── المحفظة ───────────────────────────

  Future<Wallet> wallet() async {
    final id = uid;
    if (id == null) return const Wallet();
    final row = await _db.from('wallets').select().eq('user_id', id).maybeSingle();
    return row == null ? const Wallet() : Wallet.fromMap(row);
  }

  Future<List<WalletTx>> walletTransactions({int limit = 50}) async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db
        .from('wallet_transactions')
        .select()
        .eq('user_id', id)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => WalletTx.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<Withdrawal>> withdrawals() async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db
        .from('withdrawals')
        .select()
        .eq('user_id', id)
        .order('created_at', ascending: false);
    return (rows as List).map((e) => Withdrawal.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<PayoutMethod>> payoutMethods() async {
    final rows = await _db
        .from('payout_methods')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return (rows as List).map((e) => PayoutMethod.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<PayoutAccount>> payoutAccounts() async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db.from('payout_accounts').select().eq('user_id', id);
    return (rows as List).map((e) => PayoutAccount.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> savePayoutAccount({
    required String methodId,
    required String holder,
    required String value,
  }) async {
    final id = uid;
    if (id == null) throw const AppError('انتهت الجلسة. سجّل الدخول مرة أخرى');
    await _db.from('payout_accounts').insert({
      'user_id': id,
      'method_id': methodId,
      'account_holder': holder,
      'account_value': value,
    });
  }

  Future<void> requestWithdrawal({
    required double amount,
    required String methodId,
    required String holder,
    required String value,
    String? notes,
  }) async {
    await _db.rpc('request_withdrawal', params: {
      'p_amount': amount,
      'p_method_id': methodId,
      'p_account_holder': holder,
      'p_account_value': value,
      'p_notes': notes,
    });
  }

  // ─────────────────────────── الإشعارات ───────────────────────────

  Future<List<AppNotification>> notifications({int limit = 60}) async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', id)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => AppNotification.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<int> unreadCount() async {
    final id = uid;
    if (id == null) return 0;
    final rows = await _db.from('notifications').select('id').eq('user_id', id).eq('is_read', false);
    return (rows as List).length;
  }

  Future<void> markAllRead() async {
    await _db.rpc('mark_all_notifications_read');
  }

  // ─────────────────────────── الدعم ───────────────────────────

  Future<List<SupportTicket>> tickets() async {
    final id = uid;
    if (id == null) return [];
    final rows = await _db
        .from('support_tickets')
        .select()
        .eq('user_id', id)
        .order('last_message_at', ascending: false);
    return (rows as List).map((e) => SupportTicket.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<SupportMessage>> ticketMessages(String ticketId) async {
    final rows = await _db
        .from('support_messages')
        .select()
        .eq('ticket_id', ticketId)
        .order('created_at');
    return (rows as List).map((e) => SupportMessage.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> createTicket({
    required String subject,
    required String message,
    String category = 'other',
  }) async {
    await _db.rpc('create_support_ticket', params: {
      'p_category': category,
      'p_subject': subject,
      'p_message': message,
      'p_attachment_url': null,
    });
  }

  Future<void> replyTicket(String ticketId, String body) async {
    await _db.rpc('support_reply', params: {
      'p_ticket_id': ticketId,
      'p_body': body,
      'p_attachment_url': null,
    });
  }

  // ─────────────────────────── الإعدادات ───────────────────────────

  Future<Map<String, dynamic>> settings() async {
    final rows = await _db.from('app_settings').select('key, value');
    return {
      for (final r in (rows as List)) (r as Map)['key'] as String: r['value'],
    };
  }

  // ─────────────────────────── التاجر ───────────────────────────

  Future<MerchantStats> merchantStats() async {
    final res = await _db.rpc('merchant_dashboard_stats');
    if (res is Map<String, dynamic>) return MerchantStats.fromMap(res);
    if (res is List && res.isNotEmpty) return MerchantStats.fromMap(res.first as Map<String, dynamic>);
    return const MerchantStats();
  }

  Future<List<Invoice>> merchantInvoices({String? status, int limit = 60}) async {
    final storeId = (await myProfile())?.merchantStoreId;
    if (storeId == null) return [];
    var q = _db.from('invoices').select('*, stores(*)').eq('store_id', storeId);
    if (status != null) q = q.eq('status', status);
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return (rows as List).map((e) => Invoice.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> merchantDecide(String invoiceId, String decision, {String? reason}) async {
    await _db.rpc('merchant_decide_invoice', params: {
      'p_invoice_id': invoiceId,
      'p_decision': decision,
      'p_reason': reason,
    });
  }

  Future<void> merchantReplyReview(String reviewId, String reply) async {
    await _db.rpc('merchant_reply_review', params: {
      'p_review_id': reviewId,
      'p_reply': reply,
    });
  }

  // ─────────────────────────── الإدارة ───────────────────────────

  Future<AdminStats> adminStats() async {
    final res = await _db.rpc('admin_dashboard_stats');
    if (res is Map<String, dynamic>) return AdminStats.fromMap(res);
    if (res is List && res.isNotEmpty) return AdminStats.fromMap(res.first as Map<String, dynamic>);
    return const AdminStats();
  }

  Future<List<Invoice>> adminInvoices({String? status, int limit = 80}) async {
    var q = _db.from('invoices').select('*, stores(*)');
    if (status != null) q = q.eq('status', status);
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return (rows as List).map((e) => Invoice.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> adminDecide(String invoiceId, String decision, {String? reason, double? override}) async {
    await _db.rpc('admin_decide_invoice', params: {
      'p_invoice_id': invoiceId,
      'p_decision': decision,
      'p_reason': reason,
      'p_cashback_override': override,
    });
  }

  Future<List<Store>> adminStores({String? search}) async {
    var q = _db.from('stores').select();
    if (search != null && search.trim().isNotEmpty) {
      q = q.ilike('name', '%${search.trim()}%');
    }
    final rows = await q.order('created_at', ascending: false).limit(200);
    return (rows as List).map((e) => Store.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> adminUpsertStore(Map<String, dynamic> params) async {
    await _db.rpc('admin_upsert_store', params: params);
  }

  Future<List<Review>> adminReviews({bool? hidden, int limit = 100}) async {
    final res = await _db.rpc('admin_list_reviews', params: {
      'p_store_id': null,
      'p_hidden': hidden,
      'p_limit': limit,
    });
    final list = res is List ? res : (res is Map ? [res] : []);
    return list.map((e) => Review.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> adminSetReviewHidden(String reviewId, bool hidden, {String? reason}) async {
    await _db.rpc('admin_set_review_hidden', params: {
      'p_review_id': reviewId,
      'p_hidden': hidden,
      'p_reason': reason,
    });
  }

  Future<void> adminReplyReview(String reviewId, String reply) async {
    await _db.rpc('admin_reply_review', params: {'p_review_id': reviewId, 'p_reply': reply});
  }

  Future<void> adminDeleteReview(String reviewId) async {
    await _db.rpc('admin_delete_review', params: {'p_review_id': reviewId});
  }

  Future<void> adminSaveSetting(String key, dynamic value) async {
    await _db.rpc('admin_save_setting', params: {'p_key': key, 'p_value': value});
  }

  Future<void> adminUpsertCategory(Map<String, dynamic> params) async {
    await _db.rpc('admin_upsert_category', params: params);
  }

  Future<void> adminDeleteCategory(String id) async {
    await _db.rpc('admin_delete_category', params: {'p_id': id});
  }

  Future<void> adminUpsertGovernorate(Map<String, dynamic> params) async {
    await _db.rpc('admin_upsert_governorate', params: params);
  }

  Future<void> adminUpsertOffer(Map<String, dynamic> params) async {
    await _db.rpc('admin_upsert_offer', params: params);
  }

  Future<void> adminDeleteOffer(String id) async {
    await _db.rpc('admin_delete_offer', params: {'p_id': id});
  }

  Future<List<Withdrawal>> adminWithdrawals({String? status}) async {
    var q = _db.from('withdrawals').select();
    if (status != null) q = q.eq('status', status);
    final rows = await q.order('created_at', ascending: false).limit(200);
    return (rows as List).map((e) => Withdrawal.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> adminDecideWithdrawal(String id, String decision, {String? note}) async {
    await _db.rpc('accountant_decide_withdrawal', params: {
      'p_withdrawal_id': id,
      'p_decision': decision,
      'p_note': note,
    });
  }

  Future<List<Profile>> adminUsers({String? search}) async {
    final res = await _db.rpc('admin_list_users', params: {'p_search': search});
    final list = res is List ? res : (res is Map ? [res] : []);
    return list.map((e) => Profile.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<void> adminSetUserRole(String userId, String roleKey) async {
    await _db.rpc('admin_set_user_role', params: {'p_user_id': userId, 'p_role_key': roleKey});
  }

  Future<void> adminUnbindDevice(String userId) async {
    await _db.rpc('admin_unbind_device', params: {'p_user_id': userId});
  }

  Future<void> adminResetPassword(String userId, String newPassword) async {
    await _db.rpc('admin_reset_password', params: {'p_user_id': userId, 'p_new_password': newPassword});
  }

  Future<List<Map<String, dynamic>>> auditLog({int limit = 100}) async {
    final rows = await _db
        .from('audit_log')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).cast<Map<String, dynamic>>();
  }
}
