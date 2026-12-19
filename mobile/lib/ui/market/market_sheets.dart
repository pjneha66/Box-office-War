/// Modal sheets for Market tab: Talent Career & Filmography + Interactive
/// Rights Auction Bidding.
library;

import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import '../../services/game_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

Future<void> showTalentProfileSheet({
  required BuildContext context,
  required GameController controller,
  required WorldState world,
  required TalentMember person,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text(person.name, style: t.titleLarge),
            Text(
              '${person.role.label} · Age ${person.age} · ${person.language} · ${MarketsData.byId(person.homeMarketId).shortName}',
              style: t.bodySmall,
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                KpiTile(label: 'Skill / Pop', value: '${person.skill.round()} / ${person.popularity.round()}'),
                KpiTile(label: 'Star Power', value: person.starPower.toStringAsFixed(1), valueColor: c.gold),
                KpiTile(label: 'Career Earnings', value: SimMath.formatMoney(person.careerEarningsM)),
                KpiTile(label: 'Fatigue / Awards', value: '${person.fatigue.round()}% · ${person.awardsCount}'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              person.contractProjectsLeft > 0
                  ? 'Contracted (${person.contractProjectsLeft} projects left)'
                  : 'Free Agent · Quote ${SimMath.formatMoney(person.salaryM)}',
              style: t.bodyMedium,
            ),
            const SizedBox(height: 8),
            ActionButton(
              label: 'Sign 3-Project Deal (${SimMath.formatMoney(SimMath.round2(person.salaryM * 3 * 0.45))})',
              outlined: true,
              onPressed: () {
                final r = controller.perform((st) => TalentAwardsEventsSystem.signMultiProjectContract(
                      st,
                      companyId: st.playerCompanyId,
                      talentId: person.id,
                      projectsCount: 3,
                    ));
                Navigator.pop(ctx);
                showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
              },
            ),
            const SizedBox(height: 12),
            SectionHeader('Filmography', trailing: '${person.filmography.length} credits'),
            if (person.filmography.isEmpty)
              Text('No tracked v50 credits yet.', style: t.bodySmall)
            else
              for (final cr in person.filmography.reversed) ...[
                PanelCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text('${cr.title} (${cr.year}) · ${cr.role}', style: t.bodyMedium)),
                      Text('Q ${cr.quality.round()}', style: t.labelSmall?.copyWith(color: c.gold)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],
          ],
        ),
      );
    },
  );
}

Future<void> showAuctionDetailSheet({
  required BuildContext context,
  required GameController controller,
  required WorldState world,
  required RightsAuction auction,
}) async {
  final minBid = ((auction.highestBid?.offerM ?? auction.reservePriceM) * 1.05).clamp(0.5, 2000.0);
  final bidCtrl = TextEditingController(text: minBid.toStringAsFixed(1));
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.bow.surface,
    builder: (ctx) {
      final c = ctx.bow;
      final t = Theme.of(ctx).textTheme;
      final title = world.titleById(auction.titleId);
      final plat = world.playerPrimaryPlatform;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Auction · ${title?.title ?? 'Title'}', style: t.titleLarge),
            Text('${auction.scope.label} · Reserve ${SimMath.formatMoney(auction.reservePriceM)} · Closes D${auction.closesDay}', style: t.bodySmall),
            const SizedBox(height: 10),
            const SectionHeader('Current bids'),
            if (auction.bids.isEmpty)
              Text('No bids submitted yet.', style: t.bodySmall)
            else
              for (final b in ([...auction.bids]..sort((x, y) => y.offerM.compareTo(x.offerM))).take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(b.bidderName, style: t.bodyMedium)),
                      Text(SimMath.formatMoney(b.offerM), style: t.titleMedium?.copyWith(color: c.gold)),
                    ],
                  ),
                ),
            if (plat != null && auction.sellerCompanyId != world.playerCompanyId) ...[
              const SizedBox(height: 10),
              TextField(
                controller: bidCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Your Bid (\$M)'),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Place Bid for ${plat.name}',
                  color: c.ottAccent,
                  onPressed: () {
                    final amt = double.tryParse(bidCtrl.text) ?? minBid;
                    final r = controller.perform((st) => RightsSystem.placeBid(
                          st,
                          auctionId: auction.id,
                          platformId: plat.id,
                          offerM: amt,
                        ));
                    Navigator.pop(ctx);
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
            if (auction.sellerCompanyId == world.playerCompanyId) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ActionButton(
                  label: 'Accept Highest Bid',
                  color: c.gold,
                  onPressed: () {
                    final r = controller.perform((st) => RightsSystem.resolveAuction(st, auction.id));
                    Navigator.pop(ctx);
                    showFeedback(context, r.ok ? r.message : r.error, error: !r.ok);
                  },
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
  bidCtrl.dispose();
}
