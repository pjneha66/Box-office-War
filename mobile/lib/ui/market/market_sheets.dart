/// Interactive modal sheets for the Market desk:
/// - Celebrity Portrait Profile (agency, contract, booking, filmography, 3-Pic deal)
/// - Rights Auction Room (uses `activeOttPlatform`, strict bid validation, all bids)
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../visuals/cinematic_art.dart';
import '../widgets/common_widgets.dart';

Future<void> showTalentProfileSheet({
  required BuildContext context,
  required GameController controller,
  required TalentMember talent,
}) async {
  final w = controller.state!;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final free = talent.isAvailableOn(w.calendar.dayIndex);
        final agencyName = w.companyById(talent.agencyId)?.name ?? talent.agencyId;
        final contractedCo = talent.contractedCompanyId.isNotEmpty
            ? (w.companyById(talent.contractedCompanyId)?.name ?? talent.contractedCompanyId)
            : '';
        final alreadyContractedOther = talent.contractedCompanyId.isNotEmpty &&
            talent.contractedCompanyId != w.playerCompanyId &&
            talent.contractProjectsLeft > 0;
        final retainer = SimMath.round2(talent.salaryM * 3 * 0.45);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          builder: (_, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Row(
                children: [
                  CelebrityPortrait(
                    name: talent.name,
                    id: talent.id,
                    age: talent.age,
                    starPower: talent.starPower,
                    awards: talent.awardsCount,
                    size: 64,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(talent.name, style: t.headlineSmall),
                        Text(
                          '${talent.role.label} · Age ${talent.age} · ${talent.language}',
                          style: t.bodySmall?.copyWith(color: c.gold),
                        ),
                        Text(
                          free
                              ? 'Available · Agency: $agencyName'
                              : 'Booked on "${talent.bookedProjectTitle}" until ${w.calendar.resolve(talent.bookedUntilDay).shortLabel}',
                          style: t.labelSmall?.copyWith(color: free ? c.good : c.warn),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PanelCard(
                child: Wrap(
                  spacing: 14,
                  runSpacing: 10,
                  children: [
                    StatChip(label: 'Skill', value: '${talent.skill.round()}'),
                    StatChip(label: 'Star Power', value: talent.starPower.toStringAsFixed(1)),
                    StatChip(label: 'Reputation', value: '${talent.reputation.round()}'),
                    StatChip(label: 'Popularity', value: '${talent.popularity.round()}'),
                    StatChip(label: 'Salary', value: SimMath.formatMoney(talent.salaryM)),
                    StatChip(label: 'Awards', value: '${talent.awardsCount}'),
                    StatChip(label: 'Fatigue', value: '${talent.fatigue.round()}%'),
                    StatChip(label: 'Earnings', value: SimMath.formatMoney(talent.careerEarningsM)),
                  ],
                ),
              ),
              if (contractedCo.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Exclusive Contract: $contractedCo (${talent.contractProjectsLeft} project(s) remaining)',
                  style: t.bodySmall?.copyWith(color: c.ottAccent),
                ),
              ],
              if (talent.genreCompatibility.isNotEmpty) ...[
                const SizedBox(height: 10),
                const SectionHeader('Genre compatibility'),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final entry in talent.genreCompatibility.entries)
                      Chip(
                        label: Text('${ContentData.genre(entry.key).name} ${entry.value.toStringAsFixed(2)}×'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
              if (!talent.retired) ...[
                const SizedBox(height: 12),
                ActionButton(
                  label: alreadyContractedOther
                      ? 'Contracted to $contractedCo'
                      : 'Sign 3-Project Exclusive (${SimMath.formatMoney(retainer)})',
                  color: c.gold,
                  onPressed: alreadyContractedOther
                      ? null
                      : () {
                          final r = controller.perform((st) => TalentAwardsEventsSystem.signMultiProjectContract(
                                st,
                                companyId: st.playerCompanyId,
                                talentId: talent.id,
                                projectsCount: 3,
                              ));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                ),
              ],
              const SizedBox(height: 14),
              SectionHeader('Filmography', trailing: '${talent.filmography.length} credits'),
              if (talent.filmography.isEmpty)
                Text('No tracked studio credits yet.', style: t.bodySmall)
              else
                for (final f in talent.filmography.reversed) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: PanelCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${f.title} (${f.year})', style: t.titleMedium),
                                Text('${f.role} · Quality ${f.quality.round()}', style: t.bodySmall),
                              ],
                            ),
                          ),
                          if (f.wonAward) Icon(Icons.emoji_events_rounded, color: c.gold, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showAuctionDetailSheet({
  required BuildContext context,
  required GameController controller,
  required RightsAuction auction,
}) async {
  final w = controller.state!;
  final title = w.titleById(auction.titleId);
  final minBid = (auction.highestBid?.offerM ?? auction.reservePriceM) + 0.5;
  final bidCtrl = TextEditingController(text: minBid.toStringAsFixed(1));

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final t = Theme.of(ctx).textTheme;
        final c = ctx.bow;
        final curPlat = controller.activeOttPlatform;
        final isSeller = auction.sellerCompanyId == w.playerCompanyId;
        final sortedBids = [...auction.bids]..sort((a, b) => b.offerM.compareTo(a.offerM));

        return Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title?.title ?? 'Auction #${auction.id}', style: t.titleLarge),
                Text(
                  '${auction.scope.label} · Reserve ${SimMath.formatMoney(auction.reservePriceM)} · Closes ${w.calendar.resolve(auction.closesDay).shortLabel}',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 10),
                SectionHeader('All bids', trailing: '${sortedBids.length} offer(s)'),
                if (sortedBids.isEmpty)
                  Text('No bids submitted yet.', style: t.bodySmall)
                else
                  for (final b in sortedBids)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(b.bidderName, style: t.bodyMedium)),
                          Text(SimMath.formatMoney(b.offerM), style: t.titleMedium?.copyWith(color: c.gold)),
                        ],
                      ),
                    ),
                if (!auction.resolved) ...[
                  const SizedBox(height: 12),
                  if (!isSeller && curPlat != null) ...[
                    TextField(
                      controller: bidCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Bid from ${curPlat.name} (\$M, > ${SimMath.formatMoney(auction.highestBid?.offerM ?? auction.reservePriceM * 0.8)})',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ActionButton(
                        label: 'Submit Competitive Bid',
                        color: c.ottAccent,
                        onPressed: () {
                          final val = double.tryParse(bidCtrl.text.trim());
                          if (val == null || !val.isFinite || val <= 0) {
                            showFeedback(ctx, 'Enter a valid numeric bid amount.', error: true);
                            return;
                          }
                          final r = controller.perform((st) => RightsSystem.placeBid(
                                st,
                                auctionId: auction.id,
                                platformId: curPlat.id,
                                offerM: val,
                              ));
                          showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                          setModal(() {});
                        },
                      ),
                    ),
                  ],
                  if (isSeller) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ActionButton(
                        label: 'Accept Highest Bid & Close',
                        color: c.good,
                        onPressed: sortedBids.isEmpty
                            ? null
                            : () {
                                final r = controller.perform((st) => RightsSystem.resolveAuction(st, auction.id));
                                showFeedback(ctx, r.ok ? r.message : r.error, error: !r.ok);
                                if (r.ok) Navigator.pop(ctx);
                              },
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
  bidCtrl.dispose();
}
