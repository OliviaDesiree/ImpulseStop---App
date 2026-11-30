import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/router/app_router.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/theme/app_theme.dart';
import 'package:impulse_stop/features/reflection/presentation/purchase_trigger_listener.dart';
import 'package:material_ui/material_ui.dart';

class ImpulseStopApp extends ConsumerWidget {
  const ImpulseStopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'ImpulseStop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
      // Any purchase trigger, from any source, opens the reflection modal
      // over whatever is currently on screen.
      builder: (context, child) => PurchaseTriggerListener(
        onTrigger: (trigger) =>
            router.pushTo<void>(ReflectionRoute(triggerId: trigger.id)),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
