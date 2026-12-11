import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_providers.dart';
import 'package:material_ui/material_ui.dart';

/// The app-open surface of the positive-reinforcement feature.
///
/// Sits at the top of the home screen so the first thing the user reads on
/// opening the app is what their restraint has added up to, rather than what
/// they have spent. Renders the offline template on the first frame and swaps
/// in the model's wording when it arrives, so there is never a spinner and
/// never an empty card.
class EncouragementCard extends ConsumerWidget {
  const EncouragementCard({
    this.surface = EncouragementSurface.appOpen,
    super.key,
  });

  final EncouragementSurface surface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final encouragement = ref.watch(resolvedEncouragementProvider(surface));
    if (encouragement == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final text = theme.textTheme;

    return SectionCard(
      title: 'Your momentum',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (encouragement.highlight case final highlight?) ...[
            Text(
              highlight,
              key: const Key('encouragement-highlight'),
              style: text.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            encouragement.message,
            key: const Key('encouragement-message'),
            style: text.bodyLarge,
          ),
        ],
      ),
    );
  }
}
