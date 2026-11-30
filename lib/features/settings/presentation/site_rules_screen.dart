import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/site_rule.dart';
import 'package:impulse_stop/features/settings/application/settings_actions.dart';
import 'package:material_ui/material_ui.dart';

/// Manage the site whitelist (never interrupt) and blacklist (always offer
/// a pause).
class SiteRulesScreen extends ConsumerStatefulWidget {
  const SiteRulesScreen({super.key});

  @override
  ConsumerState<SiteRulesScreen> createState() => _SiteRulesScreenState();
}

class _SiteRulesScreenState extends ConsumerState<SiteRulesScreen> {
  final _domain = TextEditingController();
  SiteRuleType _type = SiteRuleType.blacklist;
  String? _error;

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final ok = await ref
        .read(settingsActionsProvider)
        .addSiteRule(_domain.text, _type);
    if (!mounted) return;
    setState(() => _error = ok ? null : 'Enter a website, e.g. shop.example');
    if (ok) _domain.clear();
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(siteRulesProvider);
    final actions = ref.read(settingsActionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Websites')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ConstrainedContent(
            maxWidth: Breakpoints.readableMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                SectionCard(
                  title: 'Add a website',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      TextField(
                        key: const Key('site-rule-domain'),
                        controller: _domain,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: 'Website',
                          hintText: 'shop.example',
                          errorText: _error,
                        ),
                        onSubmitted: (_) => unawaited(_add()),
                      ),
                      SegmentedButton<SiteRuleType>(
                        segments: [
                          for (final t in SiteRuleType.values)
                            ButtonSegment(value: t, label: Text(t.label)),
                        ],
                        selected: {_type},
                        onSelectionChanged: (s) =>
                            setState(() => _type = s.first),
                      ),
                      FilledButton(
                        key: const Key('site-rule-add'),
                        onPressed: () => unawaited(_add()),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
                for (final type in SiteRuleType.values)
                  SectionCard(
                    title: type.label,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(switch (type) {
                          SiteRuleType.whitelist =>
                            'ImpulseStop stays out of the way on these sites, '
                                'e.g. your weekly groceries.',
                          SiteRuleType.blacklist =>
                            'ImpulseStop always offers a pause on these '
                                'sites.',
                        }, style: Theme.of(context).textTheme.bodySmall),
                        for (final rule in rules.where((r) => r.type == type))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(rule.domain),
                            trailing: IconButton(
                              tooltip: 'Remove ${rule.domain}',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () =>
                                  unawaited(actions.removeSiteRule(rule.id)),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
