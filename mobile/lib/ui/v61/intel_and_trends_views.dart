/// Box Office War v61.0.0 — Content Research Lab, Cinema Bookings,
/// Social Creators & Organic Trends, Trade News Network, Historical Analytics
/// & Personalized Focus Modes.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ResearchAndBookingsView extends StatefulWidget {
  const ResearchAndBookingsView({super.key, required this.controller});
  final GameController controller;

  @override
  State<ResearchAndBookingsView> createState() =>
      _ResearchAndBookingsViewState();
}

class _ResearchAndBookingsViewState extends State<ResearchAndBookingsView> {
  String _genre = 'action';
  String _market = 'us_ca';
  double _budget = 25.0;

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final rep = ResearchLabSystem.analyzeMovieConcept(
      w,
      title: 'Concept',
      genreId: _genre,
      marketId: _market,
      scale: MovieScale.mid,
      budgetM: _budget,
    );
    final bookings = w.v61.cinemaBookings.where((b) => b.active).take(12).toList();
    final trends = w.v61.trends.take(10).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Content research lab (observable market data)'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _genre,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Genre'),
                      items: const [
                        DropdownMenuItem(value: 'action', child: Text('Action')),
                        DropdownMenuItem(value: 'drama', child: Text('Drama')),
                        DropdownMenuItem(value: 'scifi', child: Text('Sci-Fi')),
                        DropdownMenuItem(value: 'horror', child: Text('Horror')),
                        DropdownMenuItem(value: 'comedy', child: Text('Comedy')),
                        DropdownMenuItem(value: 'thriller', child: Text('Thriller')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _genre = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _market,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Market'),
                      items: [
                        for (final m in MarketsData.markets)
                          DropdownMenuItem(value: m.id, child: Text(m.shortName)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _market = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Concept Budget: ${SimMath.formatMoney(_budget)}', style: t.bodySmall),
              Slider(
                min: 5.0,
                max: 180.0,
                value: _budget,
                onChanged: (v) => setState(() => _budget = SimMath.round1(v)),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  StatChip(label: 'Downside', value: SimMath.formatMoney(rep.downsideRevenueM), color: c.bad),
                  StatChip(label: 'Base', value: SimMath.formatMoney(rep.baseRevenueM), color: c.gold),
                  StatChip(label: 'Upside', value: SimMath.formatMoney(rep.upsideRevenueM), color: c.good),
                  StatChip(label: 'Break-Even', value: SimMath.formatMoney(rep.breakEvenGrossM)),
                  StatChip(label: 'Clashes', value: '${rep.clashCount}'),
                ],
              ),
              const SizedBox(height: 4),
              Text(rep.verdict, style: t.bodySmall?.copyWith(color: c.gold)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SectionHeader('Live social trends', trailing: '${trends.length} active'),
        if (trends.isEmpty)
          PanelCard(child: Text('Organic trends emerge automatically from real releases & marketing.', style: t.bodySmall))
        else
          for (final tr in trends) ...[
            PanelCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr.topic, style: t.titleMedium),
                        Text('${tr.kind.toUpperCase()} · Sentiment ${(tr.sentiment * 100).round()}%', style: t.bodySmall),
                      ],
                    ),
                  ),
                  Text('Heat ${tr.heat.round()}', style: t.labelSmall?.copyWith(color: c.gold)),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        const SizedBox(height: 10),
        SectionHeader('Title-level cinema bookings', trailing: '${bookings.length} active'),
        if (bookings.isEmpty)
          PanelCard(child: Text('Acquire a cinema chain and open movies to inspect live bookings & splits.', style: t.bodySmall))
        else
          for (final b in bookings) ...[
            PanelCard(
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  StatChip(label: 'Movie #${b.movieId}', value: '${b.screens} scr'),
                  StatChip(label: 'Gross', value: SimMath.formatMoney(b.grossM)),
                  StatChip(label: 'Studio', value: SimMath.formatMoney(b.distributorShareM), color: c.ottAccent),
                  StatChip(label: 'Cinema', value: SimMath.formatMoney(b.exhibitorShareM), color: c.good),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }
}

class NewsAndAnalyticsView extends StatefulWidget {
  const NewsAndAnalyticsView({super.key, required this.controller});
  final GameController controller;

  @override
  State<NewsAndAnalyticsView> createState() => _NewsAndAnalyticsViewState();
}

class _NewsAndAnalyticsViewState extends State<NewsAndAnalyticsView> {
  String _section = 'all';

  @override
  Widget build(BuildContext context) {
    final w = widget.controller.state!;
    final c = context.bow;
    final t = Theme.of(context).textTheme;
    final snaps = w.v61.analyticsHistory;
    final articles = w.v61.articles
        .where((a) => _section == 'all' || a.section == _section)
        .take(20)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        const SectionHeader('Focus mode (personalize your empire view)'),
        PanelCard(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in const ['full', 'movie', 'ott', 'games', 'social'])
                ChoiceChip(
                  selected: w.v61.playerFocusMode == m,
                  label: Text(m.toUpperCase()),
                  onSelected: (_) {
                    w.v61.playerFocusMode = m;
                    widget.controller.persistAndNotify();
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SectionHeader('Historical empire analytics', trailing: '${snaps.length} months'),
        PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Group Valuation (\$M)', style: t.labelSmall?.copyWith(color: c.gold)),
              const SizedBox(height: 4),
              MiniLineChart(
                values: snaps.map((s) => s.groupValuationM).toList(),
                labels: snaps.map((s) => s.periodLabel).toList(),
                color: c.gold,
                unitPrefix: '\$',
                unitSuffix: 'M',
              ),
              const SizedBox(height: 10),
              Text('OTT Paid Subscribers (M)', style: t.labelSmall?.copyWith(color: c.ottAccent)),
              const SizedBox(height: 4),
              MiniLineChart(
                values: snaps.map((s) => s.ottSubsM).toList(),
                labels: snaps.map((s) => s.periodLabel).toList(),
                color: c.ottAccent,
                unitSuffix: 'M',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const SectionHeader('Industry trade news network'),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final sec in const ['all', 'box_office', 'games', 'social', 'rumors']) ...[
                ChoiceChip(
                  selected: _section == sec,
                  label: Text(sec.replaceAll('_', ' ').toUpperCase()),
                  onSelected: (_) => setState(() => _section = sec),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (articles.isEmpty)
          PanelCard(child: Text('Advance time to generate confirmed trade news & rumors.', style: t.bodySmall))
        else
          for (final a in articles) ...[
            PanelCard(
              borderColor: a.isRumor ? c.warn.withValues(alpha: 0.65) : c.line,
              onTap: () => showFeedback(
                context,
                '${a.isRumor ? 'UNCONFIRMED RUMOR' : 'CONFIRMED'}: ${a.body}',
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${a.isRumor ? 'RUMOR · ' : ''}${a.section.replaceAll('_', ' ').toUpperCase()} · Day ${a.day}',
                    style: t.labelSmall?.copyWith(color: a.isRumor ? c.warn : c.ottAccent),
                  ),
                  const SizedBox(height: 2),
                  Text(a.headline, style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text(a.body, style: t.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
      ],
    );
  }
}
