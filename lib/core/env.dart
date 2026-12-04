/// إعدادات البيئة — مفتاح anon فقط، لا يُوضع أي مفتاح خدمة في التطبيق.
class Env {
  static const String supabaseUrl = 'https://jywhlgzpooeidadkhlrx.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp5d2hsZ3pwb29laWRhZGtobHJ4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU4ODQzODYsImV4cCI6MjExMTQ2MDM4Nn0.7vOB4OC3djDDU8rAnmTjN26ZR66JjWZLrzVmFDpgvMM';

  /// نطاق البريد الداخلي المشتق من رقم الهاتف.
  static const String emailDomain = 'cashbackiq.app';

  static String emailForPhone(String phone) => 'p${normalizePhone(phone)}@$emailDomain';

  /// توحيد رقم الهاتف العراقي إلى صيغة 07XXXXXXXXX.
  static String normalizePhone(String raw) {
    var p = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (p.startsWith('00964')) p = '0${p.substring(5)}';
    if (p.startsWith('964')) p = '0${p.substring(3)}';
    if (p.startsWith('7') && p.length == 10) p = '0$p';
    return p;
  }

  static bool isValidPhone(String raw) {
    final p = normalizePhone(raw);
    return RegExp(r'^07[0-9]{9}$').hasMatch(p);
  }
}
