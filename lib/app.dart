import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/providers.dart';

class CanyonsApp extends ConsumerWidget {
  const CanyonsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Canyons Connect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      // Temporary: plugins (go_router, Firebase UI bits, etc.) may still import
      // package:flutter/material. Remove once those deps ship material_ui builds.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(
            // ignore: deprecated_member_use
            child: child ?? const SizedBox.shrink(),
          ),
    );
  }
}
