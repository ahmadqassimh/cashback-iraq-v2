import 'package:supabase_flutter/supabase_flutter.dart';

/// تحويل أخطاء الخادم إلى رسائل عربية مفهومة.
class AppError implements Exception {
  final String message;
  final String? code;
  const AppError(this.message, {this.code});

  @override
  String toString() => message;

  static const Map<String, String> _codes = {
    'device_mismatch': 'هذا الحساب مفعّل على جهاز آخر. تواصل مع الدعم لنقله',
    'device_taken': 'يوجد حساب مسجّل على هذا الجهاز مسبقًا',
    'phone_taken': 'رقم الهاتف مسجّل مسبقًا',
    'wrong_credentials': 'رقم الهاتف أو كلمة المرور غير صحيحة',
    'rate_limited': 'محاولات كثيرة. انتظر قليلًا ثم حاول',
    'duplicate_invoice': 'هذه الفاتورة مرفوعة مسبقًا',
    'below_minimum': 'المبلغ أقل من الحد الأدنى لهذا المتجر',
    'daily_limit_reached': 'وصلت للحد اليومي لعدد الفواتير',
    'insufficient_balance': 'المبلغ أكبر من الرصيد المتاح',
    'reason_required': 'سبب الرفض مطلوب',
    'no_purchase_at_store': 'لا يوجد شراء مسجّل من هذا المتجر',
    'file_too_large': 'حجم الملف كبير جدًا',
    'bad_type': 'نوع الملف غير مدعوم',
    'weak_password': 'كلمة المرور 8 أحرف على الأقل',
    'invalid_phone': 'رقم الهاتف غير صحيح. اكتبه بصيغة 07XXXXXXXXX',
    'session_expired': 'انتهت الجلسة. سجّل الدخول مرة أخرى',
    'ai_failed': 'تعذّر تحليل الفاتورة',
  };

  static AppError from(Object e) {
    if (e is AppError) return e;
    if (e is AuthException) {
      final m = e.message.toLowerCase();
      if (m.contains('invalid login')) return const AppError('رقم الهاتف أو كلمة المرور غير صحيحة');
      if (m.contains('already registered')) return const AppError('رقم الهاتف مسجّل مسبقًا');
      if (m.contains('password')) return const AppError('كلمة المرور 8 أحرف على الأقل');
      return AppError(e.message);
    }
    if (e is PostgrestException) {
      final raw = e.message;
      for (final k in _codes.keys) {
        if (raw.contains(k)) return AppError(_codes[k]!, code: k);
      }
      if (e.code == '23505') return const AppError('هذه البيانات مسجّلة مسبقًا');
      if (e.code == '42501') return const AppError('ليس لديك صلاحية لهذا الإجراء');
      return AppError(raw);
    }
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('Failed host lookup')) {
      return const AppError('تحقّق من اتصالك بالإنترنت وحاول مرة أخرى');
    }
    if (s.contains('TimeoutException')) {
      return const AppError('انتهت مهلة الاتصال. حاول مرة أخرى');
    }
    return const AppError('حدث خطأ غير متوقع');
  }
}
