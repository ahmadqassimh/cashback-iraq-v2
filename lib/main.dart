import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router.dart';
import 'app/state.dart';
import 'app/theme.dart';
import 'core/env.dart';
import 'data/api.dart';
import 'data/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar', null);

  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );

  final client = Supabase.instance.client;
  final state = AppState(AuthService(client), Api(client));
  await state.boot();

  runApp(CashbackApp(state: state));
}

class CashbackApp extends StatefulWidget {
  const CashbackApp({super.key, required this.state});
  final AppState state;

  @override
  State<CashbackApp> createState() => _CashbackAppState();
}

class _CashbackAppState extends State<CashbackApp> {
  late final GoRouter _router = buildRouter(widget.state);

  @override
  void initState() {
    super.initState();
    widget.state.auth.changes.listen(widget.state.onAuthEvent);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: AnimatedBuilder(
        animation: widget.state,
        builder: (context, _) => MaterialApp.router(
          title: 'كاش باك العراق',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.state.themeMode,
          routerConfig: _router,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
