/// نماذج البيانات — مطابقة لمخطط قاعدة البيانات الحيّ.
library;

double? _d(dynamic v) => v == null ? null : (v as num).toDouble();
int? _i(dynamic v) => v == null ? null : (v as num).toInt();
DateTime? _t(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
List<String> _ls(dynamic v) =>
    v == null ? const [] : (v as List).map((e) => e.toString()).toList();

class Profile {
  final String id;
  final String? fullName;
  final String? phone;
  final String role;
  final String status;
  final String? avatarUrl;
  final String? governorateId;
  final String? areaId;
  final bool mustChangePassword;
  final String? merchantStoreId;

  const Profile({
    required this.id,
    this.fullName,
    this.phone,
    this.role = 'customer',
    this.status = 'active',
    this.avatarUrl,
    this.governorateId,
    this.areaId,
    this.mustChangePassword = false,
    this.merchantStoreId,
  });

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'staff' || role == 'admin';
  bool get isMerchant => role == 'merchant';
  bool get isBlocked => status == 'blocked';

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: m['full_name'] as String?,
        phone: m['phone'] as String?,
        role: (m['role'] ?? 'customer').toString(),
        status: (m['status'] ?? 'active').toString(),
        avatarUrl: m['avatar_url'] as String?,
        governorateId: m['governorate_id'] as String?,
        areaId: m['area_id'] as String?,
        mustChangePassword: m['must_change_password'] == true,
        merchantStoreId: m['merchant_store_id'] as String?,
      );
}

class Governorate {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? slug;
  final double? lat;
  final double? lng;
  final bool isActive;

  const Governorate({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.slug,
    this.lat,
    this.lng,
    this.isActive = true,
  });

  factory Governorate.fromMap(Map<String, dynamic> m) => Governorate(
        id: m['id'] as String,
        nameAr: (m['name_ar'] ?? '').toString(),
        nameEn: m['name_en'] as String?,
        slug: m['slug'] as String?,
        lat: _d(m['lat']),
        lng: _d(m['lng']),
        isActive: m['is_active'] != false,
      );
}

class Category {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? icon;
  final int sortOrder;

  const Category({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.icon,
    this.sortOrder = 0,
  });

  factory Category.fromMap(Map<String, dynamic> m) => Category(
        id: m['id'] as String,
        nameAr: (m['name_ar'] ?? '').toString(),
        nameEn: m['name_en'] as String?,
        icon: m['icon'] as String?,
        sortOrder: _i(m['sort_order']) ?? 0,
      );
}

class Store {
  final String id;
  final String name;
  final String? slug;
  final String? description;
  final String? logoUrl;
  final String? coverUrl;
  final List<String> photos;
  final String? phone;
  final String? address;
  final double? lat;
  final double? lng;
  final String? governorateId;
  final String? areaId;
  final String? categoryId;
  final double cashbackPercent;
  final double minInvoiceAmount;
  final double? maxCashbackAmount;
  final List<String> excludedItems;
  final Map<String, dynamic>? workingHours;
  final double ratingAvg;
  final int ratingCount;
  final bool isActive;
  final bool isFeatured;
  final bool isHidden;
  final String? cashbackTermsAr;
  final String? cashbackTermsEn;
  final String? approvalStatus;
  final DateTime? createdAt;

  const Store({
    required this.id,
    required this.name,
    this.slug,
    this.description,
    this.logoUrl,
    this.coverUrl,
    this.photos = const [],
    this.phone,
    this.address,
    this.lat,
    this.lng,
    this.governorateId,
    this.areaId,
    this.categoryId,
    this.cashbackPercent = 0,
    this.minInvoiceAmount = 0,
    this.maxCashbackAmount,
    this.excludedItems = const [],
    this.workingHours,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.isActive = true,
    this.isFeatured = false,
    this.isHidden = false,
    this.cashbackTermsAr,
    this.cashbackTermsEn,
    this.approvalStatus,
    this.createdAt,
  });

  factory Store.fromMap(Map<String, dynamic> m) => Store(
        id: m['id'] as String,
        name: (m['name'] ?? '').toString(),
        slug: m['slug'] as String?,
        description: m['description'] as String?,
        logoUrl: m['logo_url'] as String?,
        coverUrl: m['cover_url'] as String?,
        photos: _ls(m['photos']),
        phone: m['phone'] as String?,
        address: m['address'] as String?,
        lat: _d(m['lat']),
        lng: _d(m['lng']),
        governorateId: m['governorate_id'] as String?,
        areaId: m['area_id'] as String?,
        categoryId: m['category_id'] as String?,
        cashbackPercent: _d(m['cashback_percent']) ?? 0,
        minInvoiceAmount: _d(m['min_invoice_amount']) ?? 0,
        maxCashbackAmount: _d(m['max_cashback_amount']),
        excludedItems: _ls(m['excluded_items']),
        workingHours: m['working_hours'] as Map<String, dynamic>?,
        ratingAvg: _d(m['rating_avg']) ?? 0,
        ratingCount: _i(m['rating_count']) ?? 0,
        isActive: m['is_active'] != false,
        isFeatured: m['is_featured'] == true,
        isHidden: m['is_hidden'] == true,
        cashbackTermsAr: m['cashback_terms_ar'] as String?,
        cashbackTermsEn: m['cashback_terms_en'] as String?,
        approvalStatus: m['approval_status'] as String?,
        createdAt: _t(m['created_at']),
      );
}

class Invoice {
  final String id;
  final String customerId;
  final String storeId;
  final String status;
  final double amount;
  final String? invoiceNumber;
  final DateTime? invoiceDate;
  final String? invoiceTime;
  final double cashbackPercent;
  final double cashbackAmount;
  final double? aiConfidence;
  final int? rating;
  final String? comment;
  final String? rejectionReason;
  final String? adminNote;
  final DateTime? createdAt;
  final DateTime? merchantDeadline;
  final Store? store;

  const Invoice({
    required this.id,
    required this.customerId,
    required this.storeId,
    required this.status,
    required this.amount,
    this.invoiceNumber,
    this.invoiceDate,
    this.invoiceTime,
    this.cashbackPercent = 0,
    this.cashbackAmount = 0,
    this.aiConfidence,
    this.rating,
    this.comment,
    this.rejectionReason,
    this.adminNote,
    this.createdAt,
    this.merchantDeadline,
    this.store,
  });

  factory Invoice.fromMap(Map<String, dynamic> m) => Invoice(
        id: m['id'] as String,
        customerId: m['customer_id'] as String,
        storeId: m['store_id'] as String,
        status: (m['status'] ?? 'uploaded').toString(),
        amount: _d(m['amount']) ?? 0,
        invoiceNumber: m['invoice_number'] as String?,
        invoiceDate: _t(m['invoice_date']),
        invoiceTime: m['invoice_time'] as String?,
        cashbackPercent: _d(m['cashback_percent']) ?? 0,
        cashbackAmount: _d(m['cashback_amount']) ?? 0,
        aiConfidence: _d(m['ai_confidence']),
        rating: _i(m['rating']),
        comment: m['comment'] as String?,
        rejectionReason: m['rejection_reason'] as String?,
        adminNote: m['admin_note'] as String?,
        createdAt: _t(m['created_at']),
        merchantDeadline: _t(m['merchant_deadline']),
        store: m['stores'] is Map<String, dynamic>
            ? Store.fromMap(m['stores'] as Map<String, dynamic>)
            : null,
      );

  String get statusLabel => switch (status) {
        'uploaded' => 'تم الرفع',
        'ai_processing' => 'جارٍ التحليل',
        'ai_failed' => 'تعذّر التحليل',
        'pending_review' => 'قيد التدقيق',
        'pending_merchant' => 'بانتظار المتجر',
        'approved' => 'مقبولة',
        'rejected' => 'مرفوضة',
        'needs_info' => 'يحتاج معلومات',
        'credited' => 'أُضيف للرصيد',
        _ => status,
      };
}

class Wallet {
  final double availableBalance;
  final double pendingBalance;
  final double totalEarned;
  final double totalWithdrawn;
  final String currency;

  const Wallet({
    this.availableBalance = 0,
    this.pendingBalance = 0,
    this.totalEarned = 0,
    this.totalWithdrawn = 0,
    this.currency = 'IQD',
  });

  factory Wallet.fromMap(Map<String, dynamic> m) => Wallet(
        availableBalance: _d(m['available_balance']) ?? 0,
        pendingBalance: _d(m['pending_balance']) ?? 0,
        totalEarned: _d(m['total_earned']) ?? 0,
        totalWithdrawn: _d(m['total_withdrawn']) ?? 0,
        currency: (m['currency'] ?? 'IQD').toString(),
      );
}

class WalletTx {
  final String id;
  final String type;
  final double amount;
  final double? balanceAfter;
  final String? description;
  final DateTime? createdAt;

  const WalletTx({
    required this.id,
    required this.type,
    required this.amount,
    this.balanceAfter,
    this.description,
    this.createdAt,
  });

  factory WalletTx.fromMap(Map<String, dynamic> m) => WalletTx(
        id: m['id'] as String,
        type: (m['type'] ?? '').toString(),
        amount: _d(m['amount']) ?? 0,
        balanceAfter: _d(m['balance_after']),
        description: m['description'] as String?,
        createdAt: _t(m['created_at']),
      );

  bool get isCredit => type == 'cashback_credit' || type == 'withdrawal_refund';
}

class Withdrawal {
  final String id;
  final double amount;
  final String status;
  final String? accountHolder;
  final String? accountValue;
  final String? notes;
  final String? adminNote;
  final DateTime? createdAt;

  const Withdrawal({
    required this.id,
    required this.amount,
    required this.status,
    this.accountHolder,
    this.accountValue,
    this.notes,
    this.adminNote,
    this.createdAt,
  });

  factory Withdrawal.fromMap(Map<String, dynamic> m) => Withdrawal(
        id: m['id'] as String,
        amount: _d(m['amount']) ?? 0,
        status: (m['status'] ?? 'new').toString(),
        accountHolder: m['account_holder'] as String?,
        accountValue: m['account_value'] as String?,
        notes: m['notes'] as String?,
        adminNote: m['admin_note'] as String?,
        createdAt: _t(m['created_at']),
      );

  String get statusLabel => switch (status) {
        'new' => 'قيد المراجعة',
        'under_review' => 'قيد المراجعة',
        'approved' => 'مقبول',
        'transferring' => 'جارٍ التحويل',
        'completed' => 'تم التحويل',
        'rejected' => 'مرفوض',
        'needs_info' => 'يحتاج معلومات',
        _ => status,
      };
}

class PayoutMethod {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? icon;
  final String? accountLabel;
  final String? instructions;
  final double minAmount;

  const PayoutMethod({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.icon,
    this.accountLabel,
    this.instructions,
    this.minAmount = 0,
  });

  factory PayoutMethod.fromMap(Map<String, dynamic> m) => PayoutMethod(
        id: m['id'] as String,
        nameAr: (m['name_ar'] ?? '').toString(),
        nameEn: m['name_en'] as String?,
        icon: m['icon'] as String?,
        accountLabel: m['account_label'] as String?,
        instructions: m['instructions'] as String?,
        minAmount: _d(m['min_amount']) ?? 0,
      );
}

class PayoutAccount {
  final String id;
  final String methodId;
  final String accountHolder;
  final String accountValue;
  final bool isDefault;

  const PayoutAccount({
    required this.id,
    required this.methodId,
    required this.accountHolder,
    required this.accountValue,
    this.isDefault = false,
  });

  factory PayoutAccount.fromMap(Map<String, dynamic> m) => PayoutAccount(
        id: m['id'] as String,
        methodId: m['method_id'] as String,
        accountHolder: (m['account_holder'] ?? '').toString(),
        accountValue: (m['account_value'] ?? '').toString(),
        isDefault: m['is_default'] == true,
      );
}

class Offer {
  final String id;
  final String storeId;
  final String title;
  final String? description;
  final String? imageUrl;
  final double cashbackPercent;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isActive;
  final Store? store;

  const Offer({
    required this.id,
    required this.storeId,
    required this.title,
    this.description,
    this.imageUrl,
    this.cashbackPercent = 0,
    this.startsAt,
    this.endsAt,
    this.isActive = true,
    this.store,
  });

  factory Offer.fromMap(Map<String, dynamic> m) => Offer(
        id: m['id'] as String,
        storeId: m['store_id'] as String,
        title: (m['title'] ?? '').toString(),
        description: m['description'] as String?,
        imageUrl: m['image_url'] as String?,
        cashbackPercent: _d(m['cashback_percent']) ?? 0,
        startsAt: _t(m['starts_at']),
        endsAt: _t(m['ends_at']),
        isActive: m['is_active'] != false,
        store: m['stores'] is Map<String, dynamic>
            ? Store.fromMap(m['stores'] as Map<String, dynamic>)
            : null,
      );
}

class Review {
  final String id;
  final String storeId;
  final String customerId;
  final int rating;
  final String? comment;
  final bool isAnonymous;
  final String? merchantReply;
  final String? adminReply;
  final bool isHidden;
  final DateTime? createdAt;
  final String? customerName;

  const Review({
    required this.id,
    required this.storeId,
    required this.customerId,
    required this.rating,
    this.comment,
    this.isAnonymous = false,
    this.merchantReply,
    this.adminReply,
    this.isHidden = false,
    this.createdAt,
    this.customerName,
  });

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: m['id'] as String,
        storeId: m['store_id'] as String,
        customerId: m['customer_id'] as String,
        rating: _i(m['rating']) ?? 0,
        comment: m['comment'] as String?,
        isAnonymous: m['is_anonymous'] == true,
        merchantReply: m['merchant_reply'] as String?,
        adminReply: m['admin_reply'] as String?,
        isHidden: m['is_hidden'] == true,
        createdAt: _t(m['created_at']),
        customerName: m['profiles'] is Map<String, dynamic>
            ? (m['profiles'] as Map<String, dynamic>)['full_name'] as String?
            : null,
      );
}

class AppNotification {
  final String id;
  final String title;
  final String? body;
  final String? type;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    this.body,
    this.type,
    this.isRead = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        title: (m['title'] ?? '').toString(),
        body: m['body'] as String?,
        type: m['type'] as String?,
        isRead: m['is_read'] == true,
        createdAt: _t(m['created_at']),
      );
}

class SupportTicket {
  final String id;
  final int? ticketNumber;
  final String subject;
  final String? category;
  final String status;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  const SupportTicket({
    required this.id,
    this.ticketNumber,
    required this.subject,
    this.category,
    this.status = 'open',
    this.lastMessageAt,
    this.createdAt,
  });

  factory SupportTicket.fromMap(Map<String, dynamic> m) => SupportTicket(
        id: m['id'] as String,
        ticketNumber: _i(m['ticket_number']),
        subject: (m['subject'] ?? '').toString(),
        category: m['category'] as String?,
        status: (m['status'] ?? 'open').toString(),
        lastMessageAt: _t(m['last_message_at']),
        createdAt: _t(m['created_at']),
      );

  String get statusLabel => switch (status) {
        'open' => 'مفتوحة',
        'waiting_customer' => 'بانتظار ردك',
        'waiting_staff' => 'بانتظار الموظف',
        'closed' => 'مغلقة',
        _ => status,
      };
}

class SupportMessage {
  final String id;
  final String ticketId;
  final String authorId;
  final bool isStaff;
  final String body;
  final String? attachmentUrl;
  final DateTime? createdAt;

  const SupportMessage({
    required this.id,
    required this.ticketId,
    required this.authorId,
    required this.isStaff,
    required this.body,
    this.attachmentUrl,
    this.createdAt,
  });

  factory SupportMessage.fromMap(Map<String, dynamic> m) => SupportMessage(
        id: m['id'] as String,
        ticketId: m['ticket_id'] as String,
        authorId: m['author_id'] as String,
        isStaff: m['is_staff'] == true,
        body: (m['body'] ?? '').toString(),
        attachmentUrl: m['attachment_url'] as String?,
        createdAt: _t(m['created_at']),
      );
}

class AdminStats {
  final int pendingInvoices;
  final int todayInvoices;
  final double todayCashback;
  final int totalUsers;
  final int activeStores;
  final double totalCashback;
  final int pendingWithdrawals;

  const AdminStats({
    this.pendingInvoices = 0,
    this.todayInvoices = 0,
    this.todayCashback = 0,
    this.totalUsers = 0,
    this.activeStores = 0,
    this.totalCashback = 0,
    this.pendingWithdrawals = 0,
  });

  factory AdminStats.fromMap(Map<String, dynamic> m) => AdminStats(
        pendingInvoices: _i(m['pending_invoices']) ?? 0,
        todayInvoices: _i(m['today_invoices']) ?? 0,
        todayCashback: _d(m['today_cashback']) ?? 0,
        totalUsers: _i(m['total_users']) ?? 0,
        activeStores: _i(m['active_stores']) ?? 0,
        totalCashback: _d(m['total_cashback']) ?? 0,
        pendingWithdrawals: _i(m['pending_withdrawals']) ?? 0,
      );
}

class MerchantStats {
  final int pendingInvoices;
  final int monthInvoices;
  final double totalSales;
  final double avgRating;
  final int ratingCount;

  const MerchantStats({
    this.pendingInvoices = 0,
    this.monthInvoices = 0,
    this.totalSales = 0,
    this.avgRating = 0,
    this.ratingCount = 0,
  });

  factory MerchantStats.fromMap(Map<String, dynamic> m) => MerchantStats(
        pendingInvoices: _i(m['pending_invoices']) ?? 0,
        monthInvoices: _i(m['month_invoices']) ?? 0,
        totalSales: _d(m['total_sales']) ?? 0,
        avgRating: _d(m['avg_rating']) ?? 0,
        ratingCount: _i(m['rating_count']) ?? 0,
      );
}
