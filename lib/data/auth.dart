import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env.dart';
import '../core/errors.dart';
import 'models.dart';

/// إدارة الجلسة والتسجيل — الهاتف يُحوَّل إلى بريد داخلي.
class AuthService {
  AuthService(this._db);
  final SupabaseClient _db;

  static const _deviceKey = 'device_hash';

  /// بصمة جهاز ثابتة محليًا (تُستخدم لربط الحساب بجهاز واحد).
  Future<String> deviceHash() async {
    final prefs = await SharedPreferences.getInstance();
    var h = prefs.getString(_deviceKey);
    if (h == null) {
      final seed = '${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().hashCode}';
      h = sha256.convert(utf8.encode(seed)).toString();
      await prefs.setString(_deviceKey, h);
    }
    return h;
  }

  Session? get session => _db.auth.currentSession;
  User? get user => _db.auth.currentUser;
  bool get isSignedIn => session != null;

  Stream<AuthState> get changes => _db.auth.onAuthStateChange;

  Future<void> signIn({required String phone, required String password}) async {
    if (!Env.isValidPhone(phone)) throw const AppError('رقم الهاتف غير صحيح. اكتبه بصيغة 07XXXXXXXXX');
    if (password.length < 8) throw const AppError('كلمة المرور 8 أحرف على الأقل');
    final hash = await deviceHash();
    try {
      await _db.rpc('pre_login_check', params: {
        'p_phone': Env.normalizePhone(phone),
        'p_device_hash': hash,
      });
    } on PostgrestException catch (e) {
      throw AppError.from(e);
    }
    try {
      await _db.auth.signInWithPassword(
        email: Env.emailForPhone(phone),
        password: password,
      );
    } catch (e) {
      try {
        await _db.rpc('register_failed_login', params: {
          'p_phone': Env.normalizePhone(phone),
          'p_device_hash': hash,
        });
      } catch (_) {}
      throw AppError.from(e);
    }
    try {
      await _db.rpc('post_login_success', params: {
        'p_device_hash': hash,
        'p_platform': 'flutter',
      });
    } catch (_) {}
  }

  Future<void> signUp({
    required String phone,
    required String password,
    required String fullName,
  }) async {
    if (!Env.isValidPhone(phone)) throw const AppError('رقم الهاتف غير صحيح. اكتبه بصيغة 07XXXXXXXXX');
    if (password.length < 8) throw const AppError('كلمة المرور 8 أحرف على الأقل');
    if (fullName.trim().length < 3) throw const AppError('اكتب اسمك الكامل');
    final hash = await deviceHash();
    try {
      await _db.auth.signUp(
        email: Env.emailForPhone(phone),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': Env.normalizePhone(phone),
          'device_hash': hash,
        },
      );
    } catch (e) {
      throw AppError.from(e);
    }
    if (_db.auth.currentSession == null) {
      await _db.auth.signInWithPassword(
        email: Env.emailForPhone(phone),
        password: password,
      );
    }
    try {
      await _db.rpc('post_login_success', params: {
        'p_device_hash': hash,
        'p_platform': 'flutter',
      });
    } catch (_) {}
  }

  Future<void> signOut() => _db.auth.signOut();

  Future<void> changePassword(String current, String next) async {
    if (next.length < 8) throw const AppError('كلمة المرور 8 أحرف على الأقل');
    final email = user?.email;
    if (email == null) throw const AppError('انتهت الجلسة. سجّل الدخول مرة أخرى');
    await _db.auth.signInWithPassword(email: email, password: current);
    await _db.auth.updateUser(UserAttributes(password: next));
    final id = user?.id;
    if (id != null) {
      await _db.from('profiles').update({'must_change_password': false}).eq('id', id);
    }
  }

  Future<Profile?> profile() async {
    final id = user?.id;
    if (id == null) return null;
    final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }
}
