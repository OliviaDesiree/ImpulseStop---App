import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:impulse_stop/features/settings/application/settings_actions.dart';
import 'package:impulse_stop/features/settings/presentation/settings_dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Edit or delete anything ImpulseStop stores, manage site rules, and
/// switch demo personas.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final rules = ref.watch(siteRulesProvider);
    final actions = ref.read(settingsActionsProvider);

    if (profile == null) return const SizedBox.shrink();

    String money(double v) =>
        formatMoney(v, currencyCode: profile.currencyCode);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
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
                  title: 'About you',
                  child: Column(
                    children: [
                      _Tile(
                        icon: Icons.badge_outlined,
                        title: 'Name',
                        value: profile.name,
                        onTap: () async {
                          final name = await editText(
                            context,
                            title: 'Name',
                            initial: profile.name,
                          );

                          if (name != null && name.isNotEmpty) {
                            await actions.updateProfile(
                              (p) => p.copyWith(name: name),
                            );
                          }
                        },
                      ),
                      _Tile(
                        icon: Icons.payments_outlined,
                        title: 'Monthly income',
                        value: money(profile.monthlyIncome),
                        onTap: () async {
                          final v = await editAmount(
                            context,
                            title: 'Monthly income',
                            initial: profile.monthlyIncome,
                            max: 8000,
                            divisions: 160,
                            format: money,
                          );

                          if (v != null) {
                            await actions.updateProfile(
                              (p) => p.copyWith(
                                monthlyIncome: v,
                                monthlyBudget:
                                    p.monthlyBudget.clamp(0, v),
                              ),
                            );
                          }
                        },
                      ),
                      _Tile(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Monthly budget',
                        value: money(profile.monthlyBudget),
                        onTap: () async {
                          final v = await editAmount(
                            context,
                            title: 'Monthly budget',
                            initial: profile.monthlyBudget,
                            max: profile.monthlyIncome > 0
                                ? profile.monthlyIncome
                                : 50,
                            format: money,
                          );

                          if (v != null) {
                            await actions.updateProfile(
                              (p) => p.copyWith(monthlyBudget: v),
                            );
                          }
                        },
                      ),
                      _Tile(
                        icon: Icons.schedule_outlined,
                        title: 'Hourly wage',
                        value: profile.hasHourlyWage
                            ? '${money(profile.hourlyWage)}/h'
                            : 'Not applicable',
                        onTap: () async {
                          final v = await editAmount(
                            context,
                            title: 'Hourly wage',
                            initial: profile.hourlyWage,
                            max: 80,
                            divisions: 160,
                            format: (v) => v == 0
                                ? 'Not applicable'
                                : '${money(v)}/h',
                          );

                          if (v != null) {
                            await actions.updateProfile(
                              (p) => p.copyWith(hourlyWage: v),
                            );
                          }
                        },
                      ),
                      _Tile(
                        icon: Icons.format_list_numbered,
                        title: 'Spending categories',
                        value: profile.categoryRanking
                            .take(3)
                            .map((c) => c.label)
                            .join(', '),
                        onTap: () async {
                          final r = await editRanking(
                            context,
                            profile.categoryRanking,
                          );

                          if (r != null) {
                            await actions.updateProfile(
                              (p) => p.copyWith(categoryRanking: r),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                SectionCard(
                  title: 'Savings goals',
                  trailing: IconButton(
                    tooltip: 'Add goal',
                    icon: const Icon(Icons.add),
                    onPressed: () async {
                      final goal = await editGoal(
                        context,
                        format: money,
                      );

                      if (goal != null) {
                        await actions.saveGoal(goal);
                      }
                    },
                  ),
                  child: profile.goals.isEmpty
                      ? const Text('No goals yet.')
                      : Column(
                          children: [
                            for (final (i, goal)
                                in profile.goals.indexed)
                              _GoalTile(
                                goal: goal,
                                isTop: i == 0,
                                money: money,
                                actions: actions,
                              ),
                          ],
                        ),
                ),

                // Commitment rules
                SectionCard(
                  title: 'Personal commitments',
                  child: Column(
                    children: [
                      _Tile(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Monthly spending cap',
                        value: profile.commitmentMonthlyCap <= 0
                            ? 'Off'
                            : money(profile.commitmentMonthlyCap),
                        onTap: () async {
                          final cap = await editAmount(
                            context,
                            title: 'Monthly spending cap',
                            initial: profile.commitmentMonthlyCap,
                            max: 3000,
                            divisions: 160,
                            format: (v) =>
                                v == 0 ? 'Off' : money(v.roundToDouble()),
                          );

                          if (cap != null) {
                            await actions.updateProfile(
                              (p) => p.copyWith(
                                commitmentMonthlyCap: cap,
                              ),
                            );
                          }
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.weekend_outlined),
                        title: const Text('No-buy weekends'),
                        subtitle: const Text(
                          'Pause before making purchases on Saturdays '
                          'and Sundays.',
                        ),
                        value: profile.commitmentNoBuyWeekends,
                        onChanged: (value) {
                          unawaited(
                            actions.updateProfile(
                              (p) => p.copyWith(
                                commitmentNoBuyWeekends: value,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                SectionCard(
                  title: 'Websites',
                  child: _Tile(
                    icon: Icons.language,
                    title: 'Whitelist and blacklist',
                    value:
                        '${rules.where((r) => r.type == SiteRuleType.whitelist).length} never interrupted, '
                        '${rules.where((r) => r.type == SiteRuleType.blacklist).length} always paused',
                    onTap: () => context.goTo(
                      const SiteRulesRoute(),
                    ),
                  ),
                ),

                SectionCard(
                  title: 'Demo personas',
                  child: Column(
                    children: [
                      for (final persona in DemoPersona.values)
                        _Tile(
                          icon: Icons.person_outline,
                          title: 'Switch to ${persona.displayName}',
                          value: persona.tagline,
                          onTap: () async {
                            final ok = await confirm(
                              context,
                              title: 'Load ${persona.displayName}?',
                              message:
                                  'This replaces your profile, history and '
                                  'site rules on this device.',
                              confirmLabel: 'Load persona',
                            );

                            if (ok) {
                              await actions.loadPersona(persona);
                            }
                          },
                        ),
                    ],
                  ),
                ),

                SectionCard(
                  title: 'Your data',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      const Text(
                        'Everything ImpulseStop knows about you is stored '
                        'only on this device. Nothing is sent anywhere.',
                      ),
                      // TODO(data): export to a file so users can see and
                      // keep a copy of everything stored.
                      OutlinedButton.icon(
                        icon: const Icon(Icons.history_toggle_off),
                        label: const Text('Clear reflection history'),
                        onPressed: () async {
                          final ok = await confirm(
                            context,
                            title: 'Clear history?',
                            message:
                                'All past reflections will be removed. '
                                'Your profile and goals stay.',
                            confirmLabel: 'Clear history',
                          );

                          if (ok) {
                            await actions.clearHistory();
                          }
                        },
                      ),
                      OutlinedButton.icon(
                        key: const Key('delete-everything'),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete all my data'),
                        onPressed: () async {
                          final ok = await confirm(
                            context,
                            title: 'Delete everything?',
                            message:
                                'Your profile, goals, history and site rules '
                                'will be removed from this device. You will '
                                'start again from onboarding.',
                            confirmLabel: 'Delete everything',
                          );

                          if (ok) {
                            await actions.deleteEverything();
                          }
                        },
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

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}

enum _GoalAction { edit, top, delete }

class _GoalTile extends StatelessWidget {
  const _GoalTile({
    required this.goal,
    required this.isTop,
    required this.money,
    required this.actions,
  });

  final Goal goal;
  final bool isTop;
  final String Function(double) money;
  final SettingsActions actions;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          isTop ? Icons.flag : Icons.flag_outlined,
        ),
        title: Text(goal.title),
        subtitle: Text(
          '${money(goal.savedAmount)} of ${money(goal.targetAmount)}'
          '${isTop ? ' · top goal' : ''}',
        ),
        trailing: PopupMenuButton<_GoalAction>(
          tooltip: 'Goal options',
          onSelected: (action) async {
            switch (action) {
              case _GoalAction.edit:
                final updated = await editGoal(
                  context,
                  format: money,
                  initial: goal,
                );

                if (updated != null) {
                  await actions.saveGoal(updated);
                }

              case _GoalAction.top:
                await actions.makeTopGoal(goal.id);

              case _GoalAction.delete:
                unawaited(actions.deleteGoal(goal.id));
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: _GoalAction.edit,
              child: Text('Edit'),
            ),
            if (!isTop)
              const PopupMenuItem(
                value: _GoalAction.top,
                child: Text('Make top goal'),
              ),
            const PopupMenuItem(
              value: _GoalAction.delete,
              child: Text('Delete'),
            ),
          ],
        ),
      );
}
