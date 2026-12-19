/// Core domain enumerations shared cleanly across all simulation modules.
library;

enum CareerOrigin {
  indieProducer('indie_producer', 'Independent Movie Producer'),
  establishedStudio('established_studio', 'Established Film Studio'),
  indieOttStartup('indie_ott', 'Independent OTT Startup'),
  establishedStreamer('established_streamer', 'Established Streaming Platform'),
  cinemaDistributor('cinema_distributor', 'Cinema Distribution Company'),
  conglomerate('conglomerate', 'Entertainment Conglomerate'),
  sandbox('sandbox', 'Custom Sandbox');

  const CareerOrigin(this.id, this.label);
  final String id;
  final String label;

  static CareerOrigin fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => CareerOrigin.indieProducer,
      );
}

enum DifficultyLevel {
  easy('easy', 'Easy', 1.12, 0.80, 0.85),
  normal('normal', 'Normal', 1.00, 1.00, 1.00),
  hard('hard', 'Hard', 0.88, 1.25, 1.20),
  mogul('mogul', 'Mogul', 0.80, 1.45, 1.35);

  const DifficultyLevel(
    this.id,
    this.label,
    this.revenueMult,
    this.eventRate,
    this.costMult,
  );

  final String id;
  final String label;
  final double revenueMult;
  final double eventRate;
  final double costMult;

  static DifficultyLevel fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => DifficultyLevel.normal,
      );
}

enum ContentType {
  movie('movie', 'Movie'),
  webSeries('web_series', 'Web Series'),
  tvShow('tv_show', 'TV Show'),
  documentary('documentary', 'Documentary'),
  animation('animation', 'Animation'),
  anime('anime', 'Anime'),
  reality('reality', 'Reality Show'),
  standup('standup', 'Stand-Up Comedy'),
  shortFilm('short_film', 'Short Film'),
  liveEvent('live_event', 'Live Event'),
  sportsBroadcast('sports', 'Sports Broadcast');

  const ContentType(this.id, this.label);
  final String id;
  final String label;

  static ContentType fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ContentType.movie,
      );
}

enum OriginSourceType {
  originalStory('original', 'Original Story'),
  purchasedScript('script', 'Purchased Screenplay'),
  acquiredIp('ip', 'Acquired IP'),
  bookAdaptation('novel', 'Novel Adaptation'),
  comicAdaptation('comic', 'Comic Adaptation'),
  remake('remake', 'Remake'),
  reboot('reboot', 'Reboot'),
  sequel('sequel', 'Sequel'),
  prequel('prequel', 'Prequel'),
  spinOff('spinoff', 'Spin-Off'),
  universeEntry('universe', 'Cinematic Universe Entry'),
  legacySequel('legacy_sequel', 'Legacy Sequel'),
  crossover('crossover', 'Crossover');

  const OriginSourceType(this.id, this.label);
  final String id;
  final String label;

  static OriginSourceType fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => OriginSourceType.originalStory,
      );
}

enum MovieScale {
  micro('micro', 'Micro-Budget'),
  indie('indie', 'Indie'),
  mid('mid', 'Mid-Budget'),
  event('event', 'Event Feature'),
  tentpole('tentpole', 'Tentpole Blockbuster');

  const MovieScale(this.id, this.label);
  final String id;
  final String label;

  static MovieScale fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => MovieScale.mid,
      );
}

enum ProductionPhase {
  development('development', 'Development'),
  preProduction('pre_production', 'Pre-Production'),
  shooting('shooting', 'Principal Photography'),
  reshoot('reshoot', 'Reshoots'),
  postProduction('post_production', 'Post-Production'),
  ready('ready', 'Ready for Release'),
  released('released', 'Released'),
  cancelled('cancelled', 'Cancelled');

  const ProductionPhase(this.id, this.label);
  final String id;
  final String label;

  static ProductionPhase fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ProductionPhase.development,
      );
}

enum ReleaseStrategy {
  wide('wide', 'Wide Release'),
  limited('limited', 'Limited Release'),
  platformRollout('platform', 'Platform Rollout'),
  intlFirst('intl_first', 'International-First'),
  festivalFirst('festival_first', 'Festival-First'),
  dayAndDate('day_and_date', 'Day-and-Date Theatrical + OTT'),
  theatricalExclusive('theatrical_exclusive', 'Theatrical Exclusive'),
  directToOtt('direct_ott', 'Direct-to-OTT'),
  pvod('pvod', 'Premium VOD');

  const ReleaseStrategy(this.id, this.label);
  final String id;
  final String label;

  static ReleaseStrategy fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ReleaseStrategy.theatricalExclusive,
      );
}

enum SubscriptionPlanType {
  fast('fast', 'Free Ad-Supported (FAST)'),
  adSupported('avod', 'Ad-Supported Tier'),
  mobileOnly('mobile', 'Mobile-Only'),
  basic('basic', 'Basic'),
  standard('standard', 'Standard'),
  premium('premium', 'Premium 4K'),
  family('family', 'Family Plan'),
  annual('annual', 'Annual Plan'),
  bundle('bundle', 'Multi-Service Bundle'),
  ppv('ppv', 'Pay-Per-View'),
  tvod('tvod', 'Transactional VOD');

  const SubscriptionPlanType(this.id, this.label);
  final String id;
  final String label;

  bool get isFree => this == fast;
  bool get hasAds => this == fast || this == adSupported;
  bool get isTransactional => this == ppv || this == tvod;

  static SubscriptionPlanType fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => SubscriptionPlanType.standard,
      );
}

enum StreamingQuality {
  sd('sd', '480p SD', 0.6),
  hd('hd', '1080p HD', 1.0),
  uhd('uhd', '4K HDR', 1.65),
  imaxEnhanced('imax_enhanced', 'IMAX Enhanced 4K', 2.1);

  const StreamingQuality(this.id, this.label, this.bandwidthMult);
  final String id;
  final String label;
  final double bandwidthMult;

  static StreamingQuality fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => StreamingQuality.hd,
      );
}

enum SeriesFormat {
  pilot('pilot', 'Pilot Order'),
  limited('limited', 'Limited Series'),
  multiSeason('multi_season', 'Multi-Season Drama'),
  anthology('anthology', 'Anthology Series'),
  procedural('procedural', 'Procedural'),
  sitcom('sitcom', 'Sitcom'),
  reality('reality', 'Reality Series'),
  docuseries('docuseries', 'Documentary Series'),
  animation('animation', 'Animated Series'),
  franchiseSpinoff('spinoff', 'Franchise Spin-Off');

  const SeriesFormat(this.id, this.label);
  final String id;
  final String label;

  static SeriesFormat fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => SeriesFormat.multiSeason,
      );
}

enum SeriesReleaseStrategy {
  weekly('weekly', 'Weekly Episode Drop'),
  binge('binge', 'Full-Season Binge'),
  twoPart('two_part', 'Two-Part Split'),
  multiLaunch('multi_launch', '3-Ep Launch + Weekly'),
  eventPremiere('event', 'Special-Event Premiere');

  const SeriesReleaseStrategy(this.id, this.label);
  final String id;
  final String label;

  static SeriesReleaseStrategy fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => SeriesReleaseStrategy.weekly,
      );
}

enum RightsScope {
  exclusiveWorldwide('excl_ww', 'Exclusive Worldwide'),
  regional('regional', 'Regional Exclusive'),
  firstWindow('first_window', 'First-Window (Pay-1)'),
  nonExclusive('non_excl', 'Non-Exclusive'),
  limitedTime('limited', 'Limited-Time License'),
  permanentOwnership('permanent', 'Permanent Ownership'),
  outputDeal('output', 'Output Deal'),
  multiPicture('multi_pic', 'Multi-Picture Contract'),
  preBuy('pre_buy', 'Pre-Buy Deal'),
  catalogPack('catalog', 'Catalog Acquisition');

  const RightsScope(this.id, this.label);
  final String id;
  final String label;

  bool get isExclusive =>
      this == exclusiveWorldwide ||
      this == regional ||
      this == firstWindow ||
      this == permanentOwnership ||
      this == preBuy;

  static RightsScope fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => RightsScope.nonExclusive,
      );
}

enum TalentRole {
  director('director', 'Director'),
  writer('writer', 'Screenwriter'),
  producer('producer', 'Producer'),
  showrunner('showrunner', 'Showrunner'),
  leadActor('lead_actor', 'Lead Actor'),
  supportingActor('supporting_actor', 'Supporting Actor'),
  cinematographer('cinematographer', 'Cinematographer'),
  editor('editor', 'Editor'),
  composer('composer', 'Composer'),
  productionDesigner('production_designer', 'Production Designer'),
  vfxSupervisor('vfx_supervisor', 'VFX Supervisor'),
  stuntTeam('stunt_team', 'Stunt Team');

  const TalentRole(this.id, this.label);
  final String id;
  final String label;

  bool get isActor => this == leadActor || this == supportingActor;

  static TalentRole fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => TalentRole.leadActor,
      );
}

enum CompanyKind {
  studio('studio', 'Movie Studio'),
  streamer('streamer', 'Streaming Platform'),
  conglomerate('conglomerate', 'Entertainment Conglomerate'),
  indieProd('indie_prod', 'Independent Production Co.'),
  cinemaChain('cinema_chain', 'Cinema Chain'),
  distributor('distributor', 'Distribution Company'),
  agency('agency', 'Talent Agency'),
  bank('bank', 'Financial Institution'),
  adAgency('ad_agency', 'Advertising Agency');

  const CompanyKind(this.id, this.label);
  final String id;
  final String label;

  static CompanyKind fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => CompanyKind.studio,
      );
}

enum RivalStrategy {
  blockbuster('blockbuster', 'Blockbuster Studio'),
  horrorSpecialist('horror', 'Low-Budget Horror Specialist'),
  prestige('prestige', 'Prestige Film Studio'),
  regional('regional', 'Regional Movie Producer'),
  family('family', 'Family Entertainment Co.'),
  premiumOtt('premium_ott', 'Premium Streaming Service'),
  adOtt('ad_ott', 'Ad-Supported Mass Streamer'),
  sportsOtt('sports_ott', 'Sports-Focused Streamer');

  const RivalStrategy(this.id, this.label);
  final String id;
  final String label;

  static RivalStrategy fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => RivalStrategy.blockbuster,
      );
}

enum ExpansionType {
  gaming('gaming', 'Gaming Division'),
  merchandise('merchandise', 'Merchandise Licensing'),
  music('music', 'Music Label'),
  themeParks('theme_parks', 'Theme Parks'),
  cinemaOwnership('cinema_ownership', 'Cinema Ownership'),
  sportsBroadcasting('sports_broadcasting', 'Sports Broadcasting'),
  liveTv('live_tv', 'Live Television'),
  animationFacility('animation_facility', 'Animation Studio Facility'),
  vfxFacility('vfx_facility', 'VFX Facility'),
  talentAgency('talent_agency', 'Talent Agency');

  const ExpansionType(this.id, this.label);
  final String id;
  final String label;

  static ExpansionType fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => ExpansionType.merchandise,
      );
}

enum NewsCategory {
  boxOfficeRecord('box_office_record', 'Box Office'),
  streamingMilestone('streaming_milestone', 'Streaming'),
  upcomingRelease('upcoming_release', 'Releases'),
  casting('casting', 'Casting'),
  productionDelay('production_delay', 'Production'),
  franchise('franchise', 'Franchise'),
  priceChange('price_change', 'Pricing'),
  subscriptionWar('subscription_war', 'OTT Wars'),
  acquisition('acquisition', 'M&A'),
  talentDispute('talent_dispute', 'Talent'),
  awards('awards', 'Awards'),
  strike('strike', 'Labor'),
  financialCrisis('financial_crisis', 'Finance'),
  bankruptcy('bankruptcy', 'Insolvency');

  const NewsCategory(this.id, this.label);
  final String id;
  final String label;

  static NewsCategory fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => NewsCategory.upcomingRelease,
      );
}
