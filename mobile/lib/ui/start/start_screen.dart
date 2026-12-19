/// Career Launch & Custom Sandbox setup featuring dual GLSL backdrops
/// (`studio_lot.frag` + `title_rays.frag`), origin career ladder previews,
/// inline validation, sandbox sliders, and offline legacy save import.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/bow_shaders.dart';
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
  bool _importing = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ottCtrl.dispose();
    _seedCtrl.dispose();
    super.dispose();
  }

  String _careerPathPreview(CareerOrigin o) => switch (o) {
        CareerOrigin.indieOttStartup ||
        CareerOrigin.establishedStreamer =>
          'Regional Startup → Established Service → Global Streamer → Market Leader',
        CareerOrigin.conglomerate =>
          'Ind. Entertainment Group → Integrated Studio & Streamer → Global Media Empire',
        _ =>
          'Independent Filmmaker → Production House → Major Studio → Global Distributor',
      };

  Future<void> _launch() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      showFeedback(context, 'Enter a company name (at least 2 characters).', error: true);
      return;
    }
    final def = ContentData.originDef(_origin);
    if (def.startsWithOtt && _ottCtrl.text.trim().length < 2) {
      showFeedback(context, 'Enter a streaming platform name (at least 2 characters).', error: true);
      return;
    }
    await widget.controller.startNewCareer(
      companyName: name,
      origin: _origin,
      difficulty: _difficulty,
      startYear: _startYear,
      primaryMarketId: _marketId,
      seed: _seedCtrl.text.trim().isEmpty ? 'BOW2025' : _seedCtrl.text.trim(),
      ottName: _ottCtrl.text.trim(),
      customCashM: _origin == CareerOrigin.sandbox ? _customCash : null,
      customDebtM: _origin == CareerOrigin.sandbox ? _customDebt : null,
      customRep: _origin == CareerOrigin.sandbox ? _customRep : null,
    );
  }

  Future<void> _showImportDialog() async {
    final ctrl = TextEditingController();
    final err = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Import Save (v51 / v50 / v49 / v48.4)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 6,
                decoration: const InputDecoration(hintText: 'Paste JSON or base64url export code'),
              ),
              if (_importing) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('Cancel')),
            ActionButton(
              label: _importing ? 'Importing…' : 'Import',
              onPressed: _importing
                  ? null
                  : () async {
                      setDlg(() => _importing = true);
                      final res = await widget.controller.importSaveOrLegacy(ctrl.text);
                      if (ctx.mounted) {
                        setDlg(() => _importing = false);
                        Navigator.pop(ctx, res);
                      }
                    },
            ),
          ],
        ),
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
          BowShaderBackdrop(
            kind: BowShaderKind.studioLot,
            warmth: 1.05,
            reducedMotion: widget.controller.reducedMotion,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.bg.withValues(alpha: 0.35),
                  c.bg.withValues(alpha: 0.88),
                  c.bg,
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 700;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: wide ? 40 : 16, vertical: 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: BowShaderBackdrop(
                              kind: BowShaderKind.titleRays,
                              warmth: 1.35,
                              opacity: 0.45,
                              reducedMotion: widget.controller.reducedMotion,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: c.gold.withValues(alpha: 0.45)),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'OFFLINE · MOVIE STUDIO & OTT SIMULATOR',
                                      style: t.labelMedium?.copyWith(color: c.gold),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'BOX OFFICE WAR',
                                      style: t.headlineSmall?.copyWith(fontSize: 32, letterSpacing: 1.8),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'v51 — Build a cinema empire, launch streaming wars, dominate global charts.',
                                      style: t.bodySmall?.copyWith(color: c.text.withValues(alpha: 0.85)),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const SectionHeader('Choose your origin'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final o in ContentData.careerOrigins)
                                ChoiceChip(
                                  label: Text(o.origin.label),
                                  selected: _origin == o.origin,
                                  onSelected: (_) => setState(() => _origin = o.origin),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          PanelCard(
                            borderColor: c.gold.withValues(alpha: 0.4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(def.tagline, style: t.titleMedium),
                                const SizedBox(height: 4),
                                Text(
                                  'Cash ${SimMath.formatMoney(def.startingCashM)} · Debt ${SimMath.formatMoney(def.startingDebtM)} · Rep ${def.startingRep.round()}'
                                  '${def.startsWithOtt ? ' · Includes OTT Platform' : ''}',
                                  style: t.bodySmall?.copyWith(color: c.gold),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Path: ${_careerPathPreview(_origin)}',
                                  style: t.labelSmall?.copyWith(color: c.ottAccent),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Goal: ${def.objectiveTitle} — ${def.objectiveDesc}',
                                  style: t.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          PanelCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                                  key: ValueKey('mkt_$_marketId'),
                                  isExpanded: true,
                                  initialValue: _marketId,
                                  decoration: const InputDecoration(labelText: 'Home Market'),
                                  items: [
                                    for (final m in MarketsData.markets)
                                      DropdownMenuItem(
                                        value: m.id,
                                        child: Text(m.name, overflow: TextOverflow.ellipsis),
                                      ),
                                  ],
                                  onChanged: (v) => setState(() => _marketId = v ?? 'us_ca'),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<DifficultyLevel>(
                                        key: ValueKey('diff_$_difficulty'),
                                        isExpanded: true,
                                        initialValue: _difficulty,
                                        decoration: const InputDecoration(labelText: 'Difficulty'),
                                        items: [
                                          for (final d in DifficultyLevel.values)
                                            DropdownMenuItem(value: d, child: Text(d.label, overflow: TextOverflow.ellipsis)),
                                        ],
                                        onChanged: (v) => setState(() => _difficulty = v ?? DifficultyLevel.normal),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: DropdownButtonFormField<int>(
                                        key: ValueKey('yr_$_startYear'),
                                        isExpanded: true,
                                        initialValue: _startYear,
                                        decoration: const InputDecoration(labelText: 'Start Year'),
                                        items: [
                                          for (final y in [2015, 2020, 2025, 2030])
                                            DropdownMenuItem(value: y, child: Text('$y')),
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
                                  Text('Custom Cash: ${SimMath.formatMoney(_customCash)}', style: t.bodySmall),
                                  Slider(
                                    min: 50,
                                    max: 3000,
                                    value: _customCash,
                                    onChanged: (v) => setState(() => _customCash = SimMath.round1(v)),
                                  ),
                                  Text('Custom Debt: ${SimMath.formatMoney(_customDebt)}', style: t.bodySmall),
                                  Slider(
                                    min: 0,
                                    max: 500,
                                    value: _customDebt,
                                    onChanged: (v) => setState(() => _customDebt = SimMath.round1(v)),
                                  ),
                                  Text('Custom Reputation: ${_customRep.round()}', style: t.bodySmall),
                                  Slider(
                                    min: 10,
                                    max: 95,
                                    value: _customRep,
                                    onChanged: (v) => setState(() => _customRep = v),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          ActionButton(
                            label: 'Launch Empire',
                            icon: Icons.rocket_launch_rounded,
                            onPressed: _launch,
                          ),
                          const SizedBox(height: 8),
                          ActionButton(
                            label: 'Import Save / Legacy Code',
                            outlined: true,
                            color: c.ottAccent,
                            icon: Icons.upload_file_rounded,
                            onPressed: _showImportDialog,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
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
