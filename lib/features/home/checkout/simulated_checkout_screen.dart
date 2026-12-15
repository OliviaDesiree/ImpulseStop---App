import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/features/home/checkout/demo_products.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_providers.dart';
import 'package:material_ui/material_ui.dart';

/// A fake shop page. Tapping Buy fires a [SimulatedCheckoutTrigger], exactly
/// as the future browser extension will fire its own trigger. This screen
/// never opens the reflection flow itself.
class SimulatedCheckoutScreen extends ConsumerStatefulWidget {
  const SimulatedCheckoutScreen({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<SimulatedCheckoutScreen> createState() =>
      _SimulatedCheckoutScreenState();
}

class _SimulatedCheckoutScreenState
    extends ConsumerState<SimulatedCheckoutScreen> {
  bool _waiting = false;

  Future<void> _buy(DemoProduct product) async {
    setState(() => _waiting = true);
    final outcome = await ref
        .read(simulatedCheckoutSourceProvider)
        .buy(
          productId: product.id,
          itemName: product.name,
          price: product.price,
          merchant: product.merchant,
          categoryHint: product.category,
        );
    if (!mounted) return;
    setState(() => _waiting = false);

    final message = switch (outcome) {
      null => 'Whitelisted site: ImpulseStop stayed out of the way.',
      ReflectionOutcome.bought => 'Order placed (simulated).',
      ReflectionOutcome.skipped => 'Okay, nothing was bought.',
      ReflectionOutcome.decideLater =>
        "Saved for later. You'll find it in your history.",
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final product = DemoProducts.byId(widget.productId);
    return Scaffold(
      appBar: AppBar(
        title: Text(product?.merchant ?? 'Demo shop'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Chip(label: Text('Simulated')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          ConstrainedContent(
            maxWidth: Breakpoints.readableMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (product == null)
                  const Text("This demo product doesn't exist.")
                else
                  _ProductCard(
                    product: product,
                    waiting: _waiting,
                    onBuy: () => _buy(product),
                  ),
                Text(
                  'Try another product',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in DemoProducts.all)
                      ChoiceChip(
                        label: Text(p.name ?? 'Unreadable listing'),
                        selected: p.id == widget.productId,
                        onSelected: (_) =>
                            context.goTo(CheckoutRoute(productId: p.id)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.waiting,
    required this.onBuy,
  });

  final DemoProduct product;
  final bool waiting;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            // TODO(design): product imagery for user tests.
            PlaceholderSlot(
              icon: product.category?.icon ?? Icons.image_not_supported,
              label: 'Product photo',
              minHeight: 180,
            ),
            Text(product.name ?? '???', style: text.headlineSmall),
            Text(
              product.price == null
                  ? 'Price unreadable'
                  : formatMoney(product.price!),
              style: text.titleLarge,
            ),
            Text(product.description),
            FilledButton.icon(
              key: const Key('buy-button'),
              onPressed: waiting ? null : onBuy,
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text(waiting ? 'Waiting for you…' : 'Buy now'),
            ),
          ],
        ),
      ),
    );
  }
}
