/// Fictional default industry ecosystem: rival studios, rival streamers,
/// indie companies, cinema chains, distributors, agencies, banks, ad agencies,
/// film festivals, and awards ceremonies.
library;

import '../models/enums.dart';

class SeedCompanyDef {
  const SeedCompanyDef({
    required this.id,
    required this.name,
    required this.kind,
    required this.strategy,
    required this.homeMarketId,
    required this.cashM,
    required this.debtM,
    required this.rep,
    required this.aggression,
    required this.overheadWeeklyM,
    this.hasOtt = false,
    this.ottPlatformName = '',
    this.initialSubsM = 0,
    this.cinemaScreens = 0,
    this.languages = const ['English'],
  });

  final String id;
  final String name;
  final CompanyKind kind;
  final RivalStrategy strategy;
  final String homeMarketId;
  final double cashM;
  final double debtM;
  final double rep;
  final double aggression;
  final double overheadWeeklyM;
  final bool hasOtt;
  final String ottPlatformName;
  final double initialSubsM;
  final int cinemaScreens;
  final List<String> languages;
}

class SeedFestivalDef {
  const SeedFestivalDef({
    required this.id,
    required this.name,
    required this.marketId,
    required this.month,
    required this.dayOfMonth,
    required this.preferredGenres,
    required this.prestige,
    required this.prizeM,
    required this.entryFeeM,
  });

  final String id;
  final String name;
  final String marketId;
  final int month;
  final int dayOfMonth;
  final List<String> preferredGenres;
  final double prestige;
  final double prizeM;
  final double entryFeeM;
}

class SeedAwardShowDef {
  const SeedAwardShowDef({
    required this.id,
    required this.name,
    required this.medium, // movie, tv, critic, regional, audience
    required this.month,
    required this.marketId,
    required this.prestige,
    required this.bonusPrizeM,
    required this.categories,
  });

  final String id;
  final String name;
  final String medium;
  final int month;
  final String marketId;
  final double prestige;
  final double bonusPrizeM;
  final List<String> categories;
}

class SeedCinemaChainDef {
  const SeedCinemaChainDef({
    required this.id,
    required this.name,
    required this.marketId,
    required this.screens,
    required this.plfScreens,
    required this.defaultStudioShare,
    required this.valuationM,
  });

  final String id;
  final String name;
  final String marketId;
  final int screens;
  final int plfScreens;
  final double defaultStudioShare;
  final double valuationM;
}

class WorldSeedData {
  WorldSeedData._();

  static const List<SeedCompanyDef> companies = [
    // Rival Movie Studios
    SeedCompanyDef(
      id: 'apex_pictures',
      name: 'Apex Pictures',
      kind: CompanyKind.studio,
      strategy: RivalStrategy.blockbuster,
      homeMarketId: 'us_ca',
      cashM: 340,
      debtM: 95,
      rep: 76,
      aggression: 0.88,
      overheadWeeklyM: 2.2,
    ),
    SeedCompanyDef(
      id: 'dreadworks',
      name: 'DreadWorks Entertainment',
      kind: CompanyKind.studio,
      strategy: RivalStrategy.horrorSpecialist,
      homeMarketId: 'us_ca',
      cashM: 95,
      debtM: 15,
      rep: 54,
      aggression: 0.72,
      overheadWeeklyM: 0.65,
    ),
    SeedCompanyDef(
      id: 'lantern_house',
      name: 'Lantern House Films',
      kind: CompanyKind.indieProd,
      strategy: RivalStrategy.prestige,
      homeMarketId: 'uk',
      cashM: 78,
      debtM: 10,
      rep: 72,
      aggression: 0.56,
      overheadWeeklyM: 0.55,
    ),
    SeedCompanyDef(
      id: 'monsoon_studios',
      name: 'Monsoon Talkies',
      kind: CompanyKind.studio,
      strategy: RivalStrategy.regional,
      homeMarketId: 'india',
      cashM: 120,
      debtM: 22,
      rep: 62,
      aggression: 0.74,
      overheadWeeklyM: 0.70,
      languages: ['Hindi', 'Telugu', 'Tamil', 'Marathi'],
    ),
    SeedCompanyDef(
      id: 'sunburst_family',
      name: 'Sunburst Animation & Family',
      kind: CompanyKind.conglomerate,
      strategy: RivalStrategy.family,
      homeMarketId: 'us_ca',
      cashM: 390,
      debtM: 120,
      rep: 80,
      aggression: 0.68,
      overheadWeeklyM: 2.5,
      hasOtt: true,
      ottPlatformName: 'Sunburst+',
      initialSubsM: 28.0,
    ),
    // Rival Streaming Platforms
    SeedCompanyDef(
      id: 'streamnova',
      name: 'StreamNova',
      kind: CompanyKind.streamer,
      strategy: RivalStrategy.premiumOtt,
      homeMarketId: 'us_ca',
      cashM: 420,
      debtM: 210,
      rep: 78,
      aggression: 0.85,
      overheadWeeklyM: 2.9,
      hasOtt: true,
      ottPlatformName: 'StreamNova',
      initialSubsM: 54.0,
    ),
    SeedCompanyDef(
      id: 'pulseplay',
      name: 'PulsePlay Media',
      kind: CompanyKind.streamer,
      strategy: RivalStrategy.adOtt,
      homeMarketId: 'india',
      cashM: 185,
      debtM: 45,
      rep: 58,
      aggression: 0.80,
      overheadWeeklyM: 1.4,
      hasOtt: true,
      ottPlatformName: 'PulsePlay',
      initialSubsM: 36.0,
      languages: ['Hindi', 'Tamil', 'Telugu', 'English'],
    ),
    SeedCompanyDef(
      id: 'arenastream',
      name: 'ArenaStream Global',
      kind: CompanyKind.streamer,
      strategy: RivalStrategy.sportsOtt,
      homeMarketId: 'europe',
      cashM: 260,
      debtM: 90,
      rep: 64,
      aggression: 0.78,
      overheadWeeklyM: 2.1,
      hasOtt: true,
      ottPlatformName: 'ArenaStream',
      initialSubsM: 19.5,
      languages: ['English', 'Spanish', 'French', 'German'],
    ),
    // Independent Production / Regional Distributors
    SeedCompanyDef(
      id: 'han_river',
      name: 'Han River Pictures',
      kind: CompanyKind.indieProd,
      strategy: RivalStrategy.regional,
      homeMarketId: 'south_korea',
      cashM: 82,
      debtM: 18,
      rep: 66,
      aggression: 0.64,
      overheadWeeklyM: 0.52,
      languages: ['Korean'],
    ),
    SeedCompanyDef(
      id: 'sakura_reel',
      name: 'Sakura Reel Works',
      kind: CompanyKind.distributor,
      strategy: RivalStrategy.family,
      homeMarketId: 'japan',
      cashM: 140,
      debtM: 25,
      rep: 68,
      aggression: 0.58,
      overheadWeeklyM: 0.85,
      languages: ['Japanese'],
    ),
    // Supporting entities (Multiple talent agencies, bank, ad agencies)
    SeedCompanyDef(
      id: 'crest_talent',
      name: 'Crestline Talent Agency',
      kind: CompanyKind.agency,
      strategy: RivalStrategy.prestige,
      homeMarketId: 'us_ca',
      cashM: 110,
      debtM: 10,
      rep: 70,
      aggression: 0.50,
      overheadWeeklyM: 0.45,
    ),
    SeedCompanyDef(
      id: 'marlowe_agency',
      name: 'Marlowe & Vance Talent',
      kind: CompanyKind.agency,
      strategy: RivalStrategy.blockbuster,
      homeMarketId: 'uk',
      cashM: 95,
      debtM: 12,
      rep: 68,
      aggression: 0.62,
      overheadWeeklyM: 0.40,
    ),
    SeedCompanyDef(
      id: 'kestrel_mgmt',
      name: 'Kestrel Artists India',
      kind: CompanyKind.agency,
      strategy: RivalStrategy.regional,
      homeMarketId: 'india',
      cashM: 65,
      debtM: 6,
      rep: 64,
      aggression: 0.58,
      overheadWeeklyM: 0.32,
      languages: ['Hindi', 'Tamil', 'Telugu', 'Marathi'],
    ),
    SeedCompanyDef(
      id: 'meridian_bank',
      name: 'Meridian Media Bank',
      kind: CompanyKind.bank,
      strategy: RivalStrategy.blockbuster,
      homeMarketId: 'us_ca',
      cashM: 1500,
      debtM: 0,
      rep: 82,
      aggression: 0.40,
      overheadWeeklyM: 0.30,
    ),
    SeedCompanyDef(
      id: 'marque_ads',
      name: 'Marquee Global Ads',
      kind: CompanyKind.adAgency,
      strategy: RivalStrategy.adOtt,
      homeMarketId: 'uk',
      cashM: 90,
      debtM: 8,
      rep: 66,
      aggression: 0.55,
      overheadWeeklyM: 0.40,
    ),
    SeedCompanyDef(
      id: 'pulse_media',
      name: 'Pulse Digital Media',
      kind: CompanyKind.adAgency,
      strategy: RivalStrategy.adOtt,
      homeMarketId: 'us_ca',
      cashM: 75,
      debtM: 6,
      rep: 63,
      aggression: 0.64,
      overheadWeeklyM: 0.35,
    ),
  ];

  static const List<SeedCinemaChainDef> cinemaChains = [
    SeedCinemaChainDef(id: 'regal_star', name: 'RegalStar Cinemas', marketId: 'us_ca', screens: 14500, plfScreens: 950, defaultStudioShare: 0.54, valuationM: 680),
    SeedCinemaChainDef(id: 'amc_orbit', name: 'Orbit Multiplex', marketId: 'us_ca', screens: 11200, plfScreens: 780, defaultStudioShare: 0.55, valuationM: 540),
    SeedCinemaChainDef(id: 'pvr_bharat', name: 'BharatPlex Cinemas', marketId: 'india', screens: 3400, plfScreens: 140, defaultStudioShare: 0.47, valuationM: 290),
    SeedCinemaChainDef(id: 'euro_screen', name: 'EuroScreen Group', marketId: 'europe', screens: 7800, plfScreens: 320, defaultStudioShare: 0.44, valuationM: 410),
    SeedCinemaChainDef(id: 'jade_palace', name: 'Jade Palace Theatres', marketId: 'china', screens: 22000, plfScreens: 880, defaultStudioShare: 0.25, valuationM: 610),
    SeedCinemaChainDef(id: 'k_cine', name: 'K-Cine Multiplex', marketId: 'south_korea', screens: 1650, plfScreens: 140, defaultStudioShare: 0.48, valuationM: 220),
    SeedCinemaChainDef(id: 'toho_star', name: 'Nippon Screen Co.', marketId: 'japan', screens: 1450, plfScreens: 95, defaultStudioShare: 0.49, valuationM: 210),
    SeedCinemaChainDef(id: 'sol_latam', name: 'CineSol Americas', marketId: 'latam', screens: 4200, plfScreens: 160, defaultStudioShare: 0.44, valuationM: 240),
  ];

  static const List<SeedFestivalDef> festivals = [
    SeedFestivalDef(id: 'snowfall', name: 'Snowfall Film Festival', marketId: 'us_ca', month: 1, dayOfMonth: 22, preferredGenres: ['drama', 'thriller', 'horror', 'documentary', 'truecrime'], prestige: 1.0, prizeM: 2.5, entryFeeM: 0.6),
    SeedFestivalDef(id: 'berlin_crown', name: 'Northern Lights Festival', marketId: 'europe', month: 2, dayOfMonth: 18, preferredGenres: ['drama', 'war', 'documentary', 'romance'], prestige: 1.25, prizeM: 3.5, entryFeeM: 0.8),
    SeedFestivalDef(id: 'azure_coast', name: 'Azure Coast Festival', marketId: 'europe', month: 5, dayOfMonth: 16, preferredGenres: ['drama', 'thriller', 'musical', 'romance', 'fantasy'], prestige: 1.45, prizeM: 6.0, entryFeeM: 1.2),
    SeedFestivalDef(id: 'busan_wave', name: 'Harbor Wave Festival', marketId: 'south_korea', month: 10, dayOfMonth: 8, preferredGenres: ['thriller', 'drama', 'anime', 'action'], prestige: 1.15, prizeM: 3.0, entryFeeM: 0.7),
    SeedFestivalDef(id: 'laguna', name: 'Laguna Cinema Festival', marketId: 'europe', month: 9, dayOfMonth: 4, preferredGenres: ['drama', 'war', 'scifi', 'animation'], prestige: 1.35, prizeM: 5.0, entryFeeM: 1.0),
    SeedFestivalDef(id: 'mumbai_reel', name: 'Mumbai World Showcase', marketId: 'india', month: 10, dayOfMonth: 26, preferredGenres: ['drama', 'musical', 'thriller', 'action', 'sports'], prestige: 1.10, prizeM: 2.8, entryFeeM: 0.5),
  ];

  static const List<SeedAwardShowDef> awardShows = [
    SeedAwardShowDef(
      id: 'golden_reel',
      name: 'The Golden Reel Awards',
      medium: 'movie',
      month: 3,
      marketId: 'us_ca',
      prestige: 1.5,
      bonusPrizeM: 10.0,
      categories: ['Best Picture', 'Best Director', 'Best Screenplay', 'Best Lead Actor', 'Best Visual Craft', 'Best Score', 'Best Animated Feature'],
    ),
    SeedAwardShowDef(
      id: 'crown_tv',
      name: 'The Crown Television Awards',
      medium: 'tv',
      month: 9,
      marketId: 'us_ca',
      prestige: 1.35,
      bonusPrizeM: 6.0,
      categories: ['Best Drama Series', 'Best Limited Series', 'Best Comedy Series', 'Best Showrunner', 'Best Streaming Original'],
    ),
    SeedAwardShowDef(
      id: 'global_critics',
      name: 'World Critics Circle',
      medium: 'critic',
      month: 1,
      marketId: 'uk',
      prestige: 1.2,
      bonusPrizeM: 2.5,
      categories: ['Critics Film of the Year', 'Critics Series of the Year', 'Best Foreign Feature'],
    ),
    SeedAwardShowDef(
      id: 'bharat_prism',
      name: 'Bharat Screen Honours',
      medium: 'regional',
      month: 4,
      marketId: 'india',
      prestige: 1.15,
      bonusPrizeM: 3.5,
      categories: ['Best Regional Film', 'Best Pan-India Blockbuster', 'Best Web Series'],
    ),
    SeedAwardShowDef(
      id: 'peoples_choice',
      name: 'Global Audience Choice',
      medium: 'audience',
      month: 11,
      marketId: 'us_ca',
      prestige: 1.0,
      bonusPrizeM: 4.0,
      categories: ['Fan Favorite Film', 'Fan Favorite Series', 'Breakout Phenomenon'],
    ),
  ];
}
