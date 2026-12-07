import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/router.dart';
import 'package:multipos/app/theme.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:provider/provider.dart';

class MultiPosApp extends StatefulWidget {
  const MultiPosApp({super.key});

  @override
  State<MultiPosApp> createState() => _MultiPosAppState();
}

class _MultiPosAppState extends State<MultiPosApp> {
  final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<AppStore, ThemeMode>(
      (store) => store.themeMode,
    );
    return MaterialApp.router(
      title: 'Multi POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: _router,
      scrollBehavior: const _AppScrollBehavior(),
    );
  }
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}
