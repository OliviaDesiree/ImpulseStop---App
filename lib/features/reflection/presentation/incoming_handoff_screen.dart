import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Receives a purchase handed over by the Chrome extension.
///
/// This screen is never really seen: it dispatches the purchase and sends
/// the user to the home screen, and the reflection modal opens on top of it
/// the moment the hub announces the trigger.
///
/// The order matters. Home is put underneath *first*, because the modal is
/// pushed on top of whatever is on screen, and `/incoming` is not somewhere
/// to come back to when the reflection closes.
class IncomingHandoffScreen extends ConsumerStatefulWidget {
  const IncomingHandoffScreen({required this.handoff, super.key});

  final IncomingHandoffRoute handoff;

  @override
  ConsumerState<IncomingHandoffScreen> createState() =>
      _IncomingHandoffScreenState();
}

class _IncomingHandoffScreenState extends ConsumerState<IncomingHandoffScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consume());
  }

  void _consume() {
    if (!mounted) return;

    // Read the source before navigating: this widget is about to be removed,
    // and the dispatch must not be tied to its lifetime.
    final source = ref.read(browserExtensionSourceProvider);
    final handoff = widget.handoff;

    context.goTo(const HomeRoute());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        source.handoff(
          sourceId: handoff.sourceId,
          itemName: handoff.itemName,
          price: handoff.price,
          merchant: handoff.merchant,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
