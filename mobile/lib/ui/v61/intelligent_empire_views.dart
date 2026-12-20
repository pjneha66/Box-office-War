/// Box Office War v61.0.0 — Assistant 2.0 (Tasks, Entity Profiles,
/// Budget Reservations, Evaluations) & Creative Studio / Casting / Universe views.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AssistantTasksAndProfilesView extends StatefulWidget {
  const AssistantTasksAndProfilesView({super.key, required this.controller});
  final GameController controller;

  @override
  State<AssistantTasksAndProfilesView> createState() =>
      _AssistantTasksAndProfilesViewState();
}

class _AssistantTasksAndProfilesViewState
    extends State<AssistantTasksAndProfilesView> {
  AssistantRole _role = AssistantRole.ott;

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final freeCash = AssistantBudgetEngine.freeCashForCompanyM(
      w,
      w.playerCompanyId,
      assistantMinReserveM: w.empire.assistant(_role).limits.minCashReserveM,
    );
    final reserved =
        AssistantBudgetEngine.activeReservedM(w, w.playerCompanyId);
    final tasks = w.v61.tasks.take(25).toList();
    final evals = w.v61.evaluations.take(8).toList();
    final plan = w.v61.planFor(_role.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Unified budget & cash reservations'),
        PanelCard(
          child: Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              StatChip(
                label: 'Free Cash',
                value: SimMath.formatMoney(freeCash),
                color: c.good,
              ),
              StatChip(
                label: 'Reserved',
                value: SimMath.formatMoney(reserved),
                color: reserved > 0 ? c.warn : c.text,
              ),
              StatChip(
                label: 'Emergency Floor',
                value: SimMath.formatMoney(w.v61.emergencyLiquidityM),
              ),
              StatChip(
                label: 'Player Reserve',
                value: SimMath.formatMoney(w.v61.playerReservedCashM),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const SectionHeader('Strategic plan & multi-task manager'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<AssistantRole>(
                value: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Assistant Role'),
                items: [
                  for (final r in AssistantRole.values)
                    DropdownMenuItem(value: r, child: Text(r.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: 6),
              Text('Annual: ${plan.annualObjective}', style: t.bodySmall),
              Text('Monthly: ${plan.monthlyPlan}', style: t.bodySmall),
              if (plan.risks.isNotEmpty)
                Text(
                  'Risks: ${plan.risks.join(' · ')}',
                  style: t.bodySmall?.copyWith(color: c.warn),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionButton(
                    label: 'Assign Task',
                    icon: Icons.add_task_rounded,
                    onPressed: () => _openAddTaskDialog(context),
                  ),
                  ActionButton(
                    label: 'Evaluate Now',
                    outlined: true,
                    color: c.ottAccent,
                    onPressed: () {
                      AssistantSystem.evaluateAssistant(
                        w,
                        _role,
                        kind: 'monthly',
                        periodLabel:
                            '${w.calendar.current.monthName} ${w.calendar.year}',
                      );
                      widget.controller.persistAndNotify();
                      showFeedback(
                          context, 'Recorded performance review for ${_role.label}.');
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          PanelCard(
              child: Text(
                  'No structured tasks yet. Assign measurable targets above.',
                  style: t.bodySmall))
        else
          for (final tk in tasks) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(tk.name,
                              style: t.titleMedium,
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 6),
                      Text(
                        tk.status.label,
                        style: t.labelSmall?.copyWith(
                          color: tk.status == AssistantTaskStatus.completed
                              ? c.good
                              : (tk.status == AssistantTaskStatus.failed ||
                                      tk.status == AssistantTaskStatus.blocked
                                  ? c.bad
                                  : c.ottAccent),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: tk.progress.clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: c.surfaceAlt,
                      color: c.gold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tk.roleId} · ${tk.completionPct}% · Target ${tk.targetValue.toStringAsFixed(1)} · Budget ${SimMath.formatMoney(tk.maxBudgetM)}',
                    style: t.bodySmall,
                  ),
                  if (!tk.status.isTerminal)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          final res = widget.controller
                              .perform((ws) => AssistantSystem.cancelTask(ws, tk.id));
                          showFeedback(context, res.message, error: !res.ok);
                        },
                        child: const Text('Cancel Task'),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        const SizedBox(height: 10),
        const SectionHeader('Per-business management profiles'),
        for (final p in w.platformsOwnedBy(w.playerCompanyId)) ...[
          _entityTile(context, w, 'ott:${p.id}', 'OTT · ${p.name}'),
          const SizedBox(height: 6),
        ],
        for (final s in w.empire.gameStudios
            .where((x) => x.ownerCompanyId == w.playerCompanyId)) ...[
          _entityTile(context, w, 'game_studio:${s.id}', 'Games · ${s.name}'),
          const SizedBox(height: 6),
        ],
        for (final sp in w.empire.socialPlatforms
            .where((x) => x.ownerCompanyId == w.playerCompanyId)) ...[
          _entityTile(context, w, 'social:${sp.id}', 'Social · ${sp.name}'),
          const SizedBox(height: 6),
        ],
        if (evals.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionHeader('Recent performance evaluations'),
          for (final ev in evals) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${ev.roleId} · ${ev.periodLabel}',
                      style: t.labelSmall?.copyWith(color: c.gold)),
                  const SizedBox(height: 2),
                  Text(ev.summary, style: t.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ],
    );
  }

  Widget _entityTile(
      BuildContext context, WorldState w, String key, String label) {
    final ep = AssistantSystem.entityProfileFor(w, key, fallbackLabel: label);
    return PanelCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  '${ep.enabled ? ep.mode.toUpperCase() : 'MANUAL'} · Cap ${SimMath.formatMoney(ep.annualBudgetM)}/yr · Spent ${SimMath.formatMoney(ep.spentYearM)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Switch(
            value: ep.enabled,
            onChanged: (v) {
              widget.controller.perform(
                (ws) => AssistantSystem.configureEntityProfile(
                  ws,
                  entityKey: key,
                  label: label,
                  enabled: v,
                  mode: v ? 'autonomous' : 'manual',
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openAddTaskDialog(BuildContext context) async {
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign Task (${_role.label})'),
        content: TextField(
          controller: text,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText:
                'e.g. Reach 50 million subscribers and keep annual spending under \$150M.',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ActionButton(
              label: 'Parse & Assign',
              onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final res = widget.controller.perform(
        (ws) => AssistantSystem.parseStructuredTasks(ws, _role, text.text),
      );
      showFeedback(context, res.message, error: !res.ok);
    }
    text.dispose();
  }
}

class CreativeStudioAndUniverseView extends StatelessWidget {
  const CreativeStudioAndUniverseView({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Creative screenplay studio'),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ActionButton(
              label: 'New Screenplay',
              icon: Icons.edit_document,
              onPressed: () => _openNewScriptDialog(context),
            ),
            ActionButton(
              label: 'New Character',
              outlined: true,
              color: c.ottAccent,
              onPressed: () => _openNewCharacterDialog(context),
            ),
            ActionButton(
              label: 'New Universe',
              outlined: true,
              color: c.gold,
              onPressed: () => _openNewUniverseDialog(context),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (w.v61.scriptProjects.isEmpty)
          PanelCard(
              child: Text(
                  'Develop scripts with drafts, table reads & diminishing revisions before greenlighting.',
                  style: t.bodySmall))
        else
          for (final sp in w.v61.scriptProjects.take(15)) ...[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(sp.title, style: t.titleMedium)),
                      Text('Draft ${sp.draftNumber} · Q${sp.overallQuality.round()}',
                          style: t.labelSmall?.copyWith(color: c.gold)),
                    ],
                  ),
                  Text(
                    '${sp.genreId.toUpperCase()} · ${sp.status.toUpperCase()} · Rev ${sp.revisionsCount}/${sp.maxRevisions}'
                    '${sp.revisionDaysLeft > 0 ? ' · ${sp.revisionDaysLeft}d left' : ''}',
                    style: t.bodySmall,
                  ),
                  if (sp.producerNotes.isNotEmpty)
                    Text(sp.producerNotes,
                        style: t.bodySmall?.copyWith(color: c.muted)),
                  if (sp.status != 'greenlit') ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('Revise Ending'),
                          onPressed: () {
                            final r = controller.perform((ws) =>
                                CreativeStudioSystem.reviseScript(ws, sp.id,
                                    mode: 'ending'));
                            showFeedback(context, r.message, error: !r.ok);
                          },
                        ),
                        ActionChip(
                          label: const Text('Table Read'),
                          onPressed: () {
                            final r = controller.perform((ws) =>
                                CreativeStudioSystem.conductReading(ws, sp.id));
                            showFeedback(context, r.message, error: !r.ok);
                          },
                        ),
                        ActionChip(
                          label: const Text('Greenlight (\$20M)'),
                          onPressed: () {
                            final r = controller.perform((ws) =>
                                CreativeStudioSystem.promoteToMovie(ws,
                                    scriptId: sp.id,
                                    scale: MovieScale.mid,
                                    budgetM: 20.0));
                            showFeedback(context, r.message, error: !r.ok);
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        const SizedBox(height: 10),
        SectionHeader('Characters & fanbases',
            trailing: '${w.v61.characters.length} tracked'),
        for (final ch in w.v61.characters.take(12)) ...[
          PanelCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ch.name, style: t.titleMedium),
                      Text(
                        'Pop ${ch.popularity.round()} · Loyalty ${ch.fanLoyalty.round()} · Merch ${ch.merchDemand.round()}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final actor = w.talent
                        .where((tl) =>
                            !tl.retired &&
                            tl.role == TalentRole.leadActor &&
                            tl.isAvailableOn(w.calendar.dayIndex))
                        .firstOrNull;
                    if (actor == null) {
                      showFeedback(context, 'No available actor found.',
                          error: true);
                      return;
                    }
                    final res = controller.perform((ws) =>
                        CreativeStudioSystem.runAudition(ws,
                            characterId: ch.id, talentId: actor.id));
                    showFeedback(context, res.message, error: !res.ok);
                  },
                  child: const Text('Audition'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 10),
        SectionHeader('Cinematic universes',
            trailing: '${w.v61.universes.length} active'),
        for (final u in w.v61.universes) ...[
          PanelCard(
            borderColor: c.gold.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.name, style: t.titleMedium),
                Text(
                  'Continuity ${u.continuityScore.round()} · Satisfaction ${u.satisfactionScore.round()} · Phases ${u.phases.length} · Events ${u.events.length}',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 6),
                ActionButton(
                  label: '+ Plan Next Phase',
                  outlined: true,
                  color: c.gold,
                  onPressed: () {
                    final r = controller.perform((ws) =>
                        UniverseSystem.planPhase(ws, u.id,
                            title: 'Phase ${u.phases.length + 1}',
                            budgetTargetM: 180.0,
                            targetYear: w.calendar.year + u.phases.length + 1));
                    showFeedback(context, r.message, error: !r.ok);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Future<void> _openNewScriptDialog(BuildContext context) async {
    final title = TextEditingController();
    var genre = 'thriller';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New Screenplay'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title')),
              DropdownButtonFormField<String>(
                value: genre,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Genre'),
                items: const [
                  DropdownMenuItem(value: 'action', child: Text('Action')),
                  DropdownMenuItem(value: 'drama', child: Text('Drama')),
                  DropdownMenuItem(value: 'thriller', child: Text('Thriller')),
                  DropdownMenuItem(value: 'scifi', child: Text('Sci-Fi')),
                  DropdownMenuItem(value: 'horror', child: Text('Horror')),
                  DropdownMenuItem(value: 'comedy', child: Text('Comedy')),
                ],
                onChanged: (v) {
                  if (v != null) setS(() => genre = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ActionButton(
                label: 'Start (\$0.4M)',
                onPressed: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform((ws) => CreativeStudioSystem.createScript(
          ws,
          companyId: ws.playerCompanyId,
          title: title.text,
          genreId: genre));
      showFeedback(context, res.message, error: !res.ok);
    }
    title.dispose();
  }

  Future<void> _openNewCharacterDialog(BuildContext context) async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Fictional Character'),
        content: TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Character Name')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ActionButton(
              label: 'Create', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform((ws) =>
          CreativeStudioSystem.createCharacter(ws,
              companyId: ws.playerCompanyId, name: name.text));
      showFeedback(context, res.message, error: !res.ok);
    }
    name.dispose();
  }

  Future<void> _openNewUniverseDialog(BuildContext context) async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Cinematic Universe'),
        content: TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Universe Name')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ActionButton(
              label: 'Create', onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final res = controller.perform((ws) => UniverseSystem.createUniverse(ws,
          companyId: ws.playerCompanyId, name: name.text));
      showFeedback(context, res.message, error: !res.ok);
    }
    name.dispose();
  }
}
