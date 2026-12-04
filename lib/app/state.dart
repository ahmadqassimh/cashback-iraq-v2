import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/api.dart';
import '../data/auth.dart';
import '../data/models.dart';

/// حالة التطبيق العامة: الجلسة، الملف، الثيم، المحافظة، المفضلة.
class AppState extends ChangeNotifier {
  AppState(this.auth, this.api);

  final AuthService auth;
  final Api api;

  Profile? profile;
  ThemeMode themeMode = ThemeMode.system;
  String? governorateId;
  Set<String> favorites = {};
  int unread = 0;
  bool booting = true;

  bool get signedIn => auth.isSignedIn;
  String? get uid => auth.user?.id;

  Future<void> boot() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('theme_mode');
    themeMode = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    governorateId = prefs.getString('governorate_id');
    if (signedIn) {
      await refreshProfile();
      await refreshFavorites();
      await refreshUnread();
    }
    booting = false;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      profile = await auth.profile();
    } catch (_) {
      profile = null;
    }
    notifyListeners();
  }

  Future<void> refreshFavorites() async {
    try {
      favorites = await api.favoriteIds();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshUnread() async {
    try {
      unread = await api.unreadCount();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }

  Future<void> setGovernorate(String? id) async {
    governorateId = id;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove('governorate_id');
    } else {
      await prefs.setString('governorate_id', id);
    }
  }

  Future<void> toggleFavorite(String storeId) async {
    final add = !favorites.contains(storeId);
    if (add) {
      favorites.add(storeId);
    } else {
      favorites.remove(storeId);
    }
    notifyListeners();
    try {
      await api.toggleFavorite(storeId, add);
    } catch (_) {
      if (add) {
        favorites.remove(storeId);
      } else {
        favorites.add(storeId);
      }
      notifyListeners();
      rethrow;
    }
  }

  Future<void> afterAuth() async {
    await refreshProfile();
    await refreshFavorites();
    await refreshUnread();
    notifyListeners();
  }

  Future<void> signOut() async {
    await auth.signOut();
    profile = null;
    favorites = {};
    unread = 0;
    notifyListeners();
  }

  void onAuthEvent(AuthState state) {
    if (state.event == AuthChangeEvent.signedOut) {
      profile = null;
      favorites = {};
      unread = 0;
      notifyListeners();
    }
  }
}

/// الوصول إلى الحالة من أي مكان في الشجرة.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود في الشجرة');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود في الشجرة');
    return scope!.notifier!;
  }
}
