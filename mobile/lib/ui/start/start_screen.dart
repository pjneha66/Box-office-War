/// Career Launch & Custom Sandbox setup supporting all 7 origins, configurable
/// starting year, primary global market (incl. India), difficulty, seed, and
/// offline legacy save import (v50 / native-v49 / web-v48.4).
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.controller});
  final GameController controller;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  final _nameCtrl = TextEditingController(text: 'Prism Entertainment');
  final _ottCtrl = TextEditingController(text: 'Prism+');
  final _seedCtrl = TextEditingController(text: 'BOW2025');
  CareerOrigin _origin = CareerOrigin.conglomerate;
  DifficultyLevel _difficulty = DifficultyLevel.normal;
  String _marketId = 'us_ca';
  int _startYear = 2025;
  double _customCash = 1200;
  double _customDebt = 0;
  double _customRep = 55;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ottCtrl.dispose();
    _seedCtrl.dispose();
    super.dispose();
  }

  Future<void> _showImportDialog() async {
    final ctrl = TextEditingController();
    final err = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Save (v50 / v49 / v48.4)'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste JSON or base64url export code',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
          ActionButton(
            label: 'Import',
            onPressed: () async {
              final res = await widget.controller.importSaveOrLegacy(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx, res);
            },
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || err == null) return;
    if (err.isNotEmpty) {
      showFeedback(context, err, error: true);
    } else if (widget.controller.lastMigrationNotice.isNotEmpty) {
      showFeedback(context, 'Save imported & migrated cleanly.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final def = ContentData.originDef(_origin);

    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ShaderBackdrop(
            asset: 'shaders/title_rays.frag',
            reducedMotion: widget.controller.reducedMotion,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.bg.withValues(alpha: 0.45), c.bg.withValues(alpha: 0.94), c.bg],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 820 : 540),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
                      children: [
                        Text('BOX OFFICE WAR · V50', style: t.labelMedium?.copyWith(color: c.accent)),
                        const SizedBox(height: 6),
                        Text('Movie & OTT\nBusiness Simulator', style: t.headlineSmall?.copyWith(fontSize: 30, height: 1.08)),
                        const SizedBox(height: 8),
                        Text(
                          'Fully offline. Seeded simulation. Build a film studio, a streaming giant, or a global entertainment empire.',
                          style: t.bodySmall?.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 18),
                        PanelCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionHeader('1. Choose career origin'),
                              for (final o in ContentData.careerOrigins) ...[
                                Material(
                                  color: _origin == o.origin ? c.accent.withValues(alpha: 0.14) : c.surfaceAlt,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => setState(() => _origin = o.origin),
                                    child: Container(
                                      constraints: const BoxConstraints(minHeight: 54),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _origin == o.origin ? c.accent : c.line,
                                          width: _origin == o.origin ? 1.4 : 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(o.origin.label, style: t.titleMedium?.copyWith(fontSize: 14)),
                                                Text(o.tagline, style: t.bodySmall?.copyWith(fontSize: 11.5)),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(SimMath.formatMoney(o.startingCash), style: t.labelMedium?.copyWith(color: c.gold)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        PanelCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionHeader('2. Company & world setup'),
                              TextField(
                                controller: _nameCtrl,
                                decoration: const InputDecoration(labelText: 'Company Name'),
                              ),
                              if (def.startsWithOtt) ...[
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _ottCtrl,
                                  decoration: const InputDecoration(labelText: 'Streaming Platform Name'),
                                ),
                              ],
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _marketId,
                                decoration: const InputDecoration(labelText: 'Primary Home Market'),
                                items: [
                                  for (final m in MarketsData.markets)
                                    DropdownMenuItem(value: m.id, child: Text('${m.name} (${m.shortName})')),
                                ],
                                onChanged: (v) => setState(() => _marketId = v ?? 'us_ca'),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<DifficultyLevel>(
                                      value: _difficulty,
                                      decoration: const InputDecoration(labelText: 'Difficulty'),
                                      items: [
                                        for (final d in DifficultyLevel.values)
                                          DropdownMenuItem(value: d, child: Text(d.label)),
                                      ],
                                      onChanged: (v) => setState(() => _difficulty = v ?? DifficultyLevel.normal),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<int>(
                                      value: _startYear,
                                      decoration: const InputDecoration(labelText: 'Start Year'),
                                      items: const [
                                        DropdownMenuItem(value: 2015, child: Text('2015')),
                                        DropdownMenuItem(value: 2020, child: Text('2020')),
                                        DropdownMenuItem(value: 2025, child: Text('2025')),
                                        DropdownMenuItem(value: 2030, child: Text('2030')),
                                      ],
                                      onChanged: (v) => setState(() => _startYear = v ?? 2025),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _seedCtrl,
                                decoration: const InputDecoration(labelText: 'Deterministic World Seed'),
                              ),
                              if (_origin == CareerOrigin.sandbox) ...[
                                const SizedBox(height: 10),
                                Text('Custom Sandbox Cash: ${SimMath.formatMoney(_customCash)}', style: t.bodySmall),
                                Slider(min: 50, max: 3000, value: _customCash, onChanged: (v) => setState(() => _customCash = SimMath.round1(v))),
                                Text('Custom Sandbox Debt: ${SimMath.formatMoney(_customDebt)}', style: t.bodySmall),
                                Slider(min: 0, max: 500, value: _customDebt, onChanged: (v) => setState(() => _customDebt = SimMath.round1(v))),
                                Text('Custom Sandbox Reputation: ${_customRep.round()}', style: t.bodySmall),
                                Slider(min: 10, max: 95, value: _customRep, onChanged: (v) => setState(() => _customRep = v)),
                              ],
                              const SizedBox(height: 12),
                              Text('Objective: ${def.objectiveTitle} — ${def.objectiveDesc}', style: t.bodySmall),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ActionButton(
                          label: 'Launch Empire',
                          icon: Icons.rocket_launch_rounded,
                          onPressed: () => widget.controller.startNewCareer(
                            companyName: _nameCtrl.text,
                            origin: _origin,
                            difficulty: _difficulty,
                            startYear: _startYear,
                            primaryMarketId: _marketId,
                            seed: _seedCtrl.text,
                            ottName: _ottCtrl.text,
                            customCashM: _origin == CareerOrigin.sandbox ? _customCash : null,
                            customDebtM: _origin == CareerOrigin.sandbox ? _customDebt : null,
                            customRep: _origin == CareerOrigin.sandbox ? _customRep : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ActionButton(
                          label: 'Import Save (v50 / v49 / v48.4)',
                          icon: Icons.file_upload_outlined,
                          outlined: true,
                          color: c.ottAccent,
                          onPressed: _showImportDialog,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
