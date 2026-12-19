/// Canonical static definitions for genres, subgenres, scales, formats,
/// locations, camera formats, marketing actions, and the 7 career origins.
library;

import '../models/enums.dart';

class GenreDef {
  const GenreDef({
    required this.id,
    required this.name,
    required this.subgenres,
    required this.massAppeal,
    required this.legsAdj,
    required this.criticBias,
    required this.audienceBias,
    required this.budgetBias,
    required this.openBoost,
    required this.ottReplayValue,
    required this.bingeScore,
    required this.merchPotential,
  });

  final String id;
  final String name;
  final List<String> subgenres;
  final double massAppeal;
  final double legsAdj;
  final double criticBias;
  final double audienceBias;
  final double budgetBias;
  final double openBoost;
  final double ottReplayValue;
  final double bingeScore;
  final double merchPotential;
}

class ScaleDef {
  const ScaleDef({
    required this.scale,
    required this.name,
    required this.minBudget,
    required this.maxBudget,
    required this.defaultBudget,
    required this.devCost,
    required this.preWeeks,
    required this.shootWeeks,
    required this.postWeeks,
    required this.recommendedMarketingRatio,
    required this.targetWideScreensUs,
  });

  final MovieScale scale;
  final String name;
  final double minBudget;
  final double maxBudget;
  final double defaultBudget;
  final double devCost;
  final int preWeeks;
  final int shootWeeks;
  final int postWeeks;
  final double recommendedMarketingRatio;
  final int targetWideScreensUs;
}

class CareerOriginDef {
  const CareerOriginDef({
    required this.origin,
    required this.tagline,
    required this.startingCash,
    required this.startingDebt,
    required this.startingRep,
    required this.weeklyOverhead,
    required this.startsWithOtt,
    required this.initialOttSubsM,
    required this.startsWithCinemaScreens,
    required this.initialCatalogCount,
    required this.objectiveTitle,
    required this.objectiveDesc,
    required this.isSandbox,
  });

  final CareerOrigin origin;
  final String tagline;
  final double startingCash;
  final double startingDebt;
  final double startingRep;
  final double weeklyOverhead;
  final bool startsWithOtt;
  final double initialOttSubsM;
  final int startsWithCinemaScreens;
  final int initialCatalogCount;
  final String objectiveTitle;
  final String objectiveDesc;
  final bool isSandbox;
}

class FilmingLocationDef {
  const FilmingLocationDef({
    required this.id,
    required this.name,
    required this.marketId,
    required this.taxRebateRate,
    required this.rebateCapM,
    required this.craftBonus,
    required this.costMultiplier,
  });

  final String id;
  final String name;
  final String marketId;
  final double taxRebateRate;
  final double rebateCapM;
  final double craftBonus;
  final double costMultiplier;
}

class CameraFormatDef {
  const CameraFormatDef({
    required this.id,
    required this.name,
    required this.costM,
    required this.craftBonus,
    required this.plfAppeal,
  });

  final String id;
  final String name;
  final double costM;
  final double craftBonus;
  final double plfAppeal;
}

class MarketingActionDef {
  const MarketingActionDef({
    required this.id,
    required this.name,
    required this.baseCostM,
    required this.reachGain,
    required this.awarenessGain,
    required this.interestGain,
    required this.sentimentShift,
    required this.advanceBoost,
    required this.maxUses,
  });

  final String id;
  final String name;
  final double baseCostM;
  final double reachGain; // 0..1
  final double awarenessGain; // 0..1
  final double interestGain; // 0..1
  final double sentimentShift; // -1..1
  final double advanceBoost; // 0..1
  final int maxUses;
}

class ThemeDef {
  const ThemeDef({
    required this.id,
    required this.name,
    required this.loves,
    required this.clashes,
  });

  final String id;
  final String name;
  final List<String> loves;
  final List<String> clashes;

  double qualityBonusFor(String genreId) {
    if (loves.contains(genreId)) return 4.5;
    if (clashes.contains(genreId)) return -4.0;
    return 0.0;
  }
}

class ContentData {
  ContentData._();

  static const List<GenreDef> genres = [
    GenreDef(id: 'action', name: 'Action', subgenres: ['Spy', 'Martial Arts', 'Heist', 'Disaster'], massAppeal: 1.24, legsAdj: -0.08, criticBias: -3, audienceBias: 4, budgetBias: 1.15, openBoost: 1.05, ottReplayValue: 0.78, bingeScore: 0.85, merchPotential: 1.1),
    GenreDef(id: 'scifi', name: 'Sci-Fi', subgenres: ['Space Opera', 'Cyberpunk', 'Time Travel', 'Hard Sci-Fi'], massAppeal: 1.20, legsAdj: -0.02, criticBias: 1, audienceBias: 3, budgetBias: 1.22, openBoost: 1.04, ottReplayValue: 0.88, bingeScore: 0.90, merchPotential: 1.25),
    GenreDef(id: 'fantasy', name: 'Fantasy', subgenres: ['High Fantasy', 'Mythology', 'Urban Fantasy'], massAppeal: 1.14, legsAdj: 0.08, criticBias: 1, audienceBias: 2, budgetBias: 1.20, openBoost: 1.00, ottReplayValue: 0.90, bingeScore: 0.92, merchPotential: 1.35),
    GenreDef(id: 'animation', name: 'Animation', subgenres: ['Family Adventure', 'Musical Anim', 'Adult Anim'], massAppeal: 1.22, legsAdj: 0.45, criticBias: 4, audienceBias: 5, budgetBias: 1.08, openBoost: 0.96, ottReplayValue: 1.0, bingeScore: 0.86, merchPotential: 1.50),
    GenreDef(id: 'anime', name: 'Anime', subgenres: ['Shonen', 'Mecha', 'Slice of Life', 'Dark Fantasy'], massAppeal: 0.96, legsAdj: 0.22, criticBias: 5, audienceBias: 6, budgetBias: 0.55, openBoost: 1.10, ottReplayValue: 0.98, bingeScore: 1.0, merchPotential: 1.40),
    GenreDef(id: 'comedy', name: 'Comedy', subgenres: ['Rom-Com', 'Satire', 'Buddy', 'Parody'], massAppeal: 1.04, legsAdj: 0.04, criticBias: -3, audienceBias: 3, budgetBias: 0.78, openBoost: 0.95, ottReplayValue: 0.92, bingeScore: 0.84, merchPotential: 0.65),
    GenreDef(id: 'horror', name: 'Horror', subgenres: ['Supernatural', 'Slasher', 'Folk Horror', 'Psychological'], massAppeal: 0.92, legsAdj: -0.32, criticBias: -6, audienceBias: 0, budgetBias: 0.48, openBoost: 1.42, ottReplayValue: 0.66, bingeScore: 0.76, merchPotential: 0.55),
    GenreDef(id: 'thriller', name: 'Thriller', subgenres: ['Mystery', 'Noir', 'Crime', 'Legal'], massAppeal: 0.92, legsAdj: 0.10, criticBias: 2, audienceBias: 2, budgetBias: 0.75, openBoost: 0.96, ottReplayValue: 0.82, bingeScore: 0.98, merchPotential: 0.45),
    GenreDef(id: 'drama', name: 'Drama', subgenres: ['Biopic', 'Period', 'Family', 'Social'], massAppeal: 0.74, legsAdj: 0.28, criticBias: 7, audienceBias: -1, budgetBias: 0.70, openBoost: 0.85, ottReplayValue: 0.70, bingeScore: 0.88, merchPotential: 0.25),
    GenreDef(id: 'romance', name: 'Romance', subgenres: ['Contemporary', 'Period', 'Drama-Rom'], massAppeal: 0.84, legsAdj: 0.16, criticBias: 1, audienceBias: 3, budgetBias: 0.62, openBoost: 0.94, ottReplayValue: 0.88, bingeScore: 0.86, merchPotential: 0.35),
    GenreDef(id: 'musical', name: 'Musical', subgenres: ['Stage Adaptation', 'Pop Musical', 'Music Biopic'], massAppeal: 0.96, legsAdj: 0.30, criticBias: 4, audienceBias: 3, budgetBias: 0.92, openBoost: 0.96, ottReplayValue: 0.90, bingeScore: 0.72, merchPotential: 0.80),
    GenreDef(id: 'family', name: 'Family', subgenres: ['Live-Action Adventure', 'Holiday', 'Animal'], massAppeal: 1.12, legsAdj: 0.35, criticBias: 1, audienceBias: 4, budgetBias: 0.88, openBoost: 0.92, ottReplayValue: 0.95, bingeScore: 0.80, merchPotential: 1.25),
    GenreDef(id: 'war', name: 'War / Historical', subgenres: ['WWII', 'Epic', 'Modern Combat'], massAppeal: 0.92, legsAdj: 0.18, criticBias: 4, audienceBias: 2, budgetBias: 1.05, openBoost: 0.94, ottReplayValue: 0.68, bingeScore: 0.80, merchPotential: 0.30),
    GenreDef(id: 'sports', name: 'Sports', subgenres: ['Underdog', 'Documentary', 'Championship'], massAppeal: 0.90, legsAdj: 0.22, criticBias: 2, audienceBias: 5, budgetBias: 0.72, openBoost: 0.92, ottReplayValue: 0.76, bingeScore: 0.78, merchPotential: 0.65),
    GenreDef(id: 'truecrime', name: 'True Crime', subgenres: ['Investigation', 'Cold Case', 'Heist Doc'], massAppeal: 0.76, legsAdj: 0.10, criticBias: 3, audienceBias: 2, budgetBias: 0.45, openBoost: 0.90, ottReplayValue: 0.74, bingeScore: 0.96, merchPotential: 0.20),
    GenreDef(id: 'documentary', name: 'Documentary', subgenres: ['Nature', 'History', 'Culture', 'Science'], massAppeal: 0.64, legsAdj: 0.22, criticBias: 6, audienceBias: 2, budgetBias: 0.32, openBoost: 0.75, ottReplayValue: 0.72, bingeScore: 0.76, merchPotential: 0.18),
  ];

  static const List<ScaleDef> scales = [
    ScaleDef(scale: MovieScale.micro, name: 'Micro-Budget', minBudget: 0.5, maxBudget: 4.0, defaultBudget: 2.0, devCost: 0.4, preWeeks: 2, shootWeeks: 3, postWeeks: 3, recommendedMarketingRatio: 0.60, targetWideScreensUs: 600),
    ScaleDef(scale: MovieScale.indie, name: 'Indie', minBudget: 4.0, maxBudget: 22.0, defaultBudget: 12.0, devCost: 1.8, preWeeks: 3, shootWeeks: 5, postWeeks: 5, recommendedMarketingRatio: 0.55, targetWideScreensUs: 1850),
    ScaleDef(scale: MovieScale.mid, name: 'Mid-Budget', minBudget: 22.0, maxBudget: 85.0, defaultBudget: 48.0, devCost: 4.8, preWeeks: 4, shootWeeks: 8, postWeeks: 8, recommendedMarketingRatio: 0.62, targetWideScreensUs: 3250),
    ScaleDef(scale: MovieScale.event, name: 'Event Feature', minBudget: 85.0, maxBudget: 165.0, defaultBudget: 120.0, devCost: 9.0, preWeeks: 5, shootWeeks: 11, postWeeks: 11, recommendedMarketingRatio: 0.75, targetWideScreensUs: 3950),
    ScaleDef(scale: MovieScale.tentpole, name: 'Tentpole Blockbuster', minBudget: 165.0, maxBudget: 320.0, defaultBudget: 215.0, devCost: 14.0, preWeeks: 6, shootWeeks: 14, postWeeks: 15, recommendedMarketingRatio: 0.85, targetWideScreensUs: 4450),
  ];

  static const List<CareerOriginDef> careerOrigins = [
    CareerOriginDef(
      origin: CareerOrigin.indieProducer,
      tagline: 'Scrappy war chest, creative freedom, festival hunger.',
      startingCash: 55,
      startingDebt: 0,
      startingRep: 32,
      weeklyOverhead: 0.28,
      startsWithOtt: false,
      initialOttSubsM: 0,
      startsWithCinemaScreens: 0,
      initialCatalogCount: 2,
      objectiveTitle: 'Breakout Feature',
      objectiveDesc: 'Ship 3 profitable theatrical features or reach 55 reputation.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.establishedStudio,
      tagline: 'Deep backlot, theatrical muscle, investor scrutiny.',
      startingCash: 240,
      startingDebt: 65,
      startingRep: 58,
      weeklyOverhead: 0.85,
      startsWithOtt: false,
      initialOttSubsM: 0,
      startsWithCinemaScreens: 0,
      initialCatalogCount: 12,
      objectiveTitle: 'Box Office Leader',
      objectiveDesc: 'Lead annual worldwide gross and stay above 50 reputation.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.indieOttStartup,
      tagline: 'A lean streaming app fighting incumbents for subscribers.',
      startingCash: 95,
      startingDebt: 15,
      startingRep: 30,
      weeklyOverhead: 0.65,
      startsWithOtt: true,
      initialOttSubsM: 0.85,
      startsWithCinemaScreens: 0,
      initialCatalogCount: 8,
      objectiveTitle: 'Reach 10M Paid Subs',
      objectiveDesc: 'Grow to 10M paying subscribers with positive OTT EBITDA.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.establishedStreamer,
      tagline: 'Scale platform, heavy content burn, high churn stakes.',
      startingCash: 280,
      startingDebt: 140,
      startingRep: 54,
      weeklyOverhead: 1.60,
      startsWithOtt: true,
      initialOttSubsM: 12.5,
      startsWithCinemaScreens: 0,
      initialCatalogCount: 24,
      objectiveTitle: 'Global Streaming Crown',
      objectiveDesc: 'Hold #1 OTT market share in 4+ markets with <4.5% monthly churn.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.cinemaDistributor,
      tagline: 'Regional circuits, P&A leverage, distribution fees.',
      startingCash: 165,
      startingDebt: 40,
      startingRep: 44,
      weeklyOverhead: 1.10,
      startsWithOtt: false,
      initialOttSubsM: 0,
      startsWithCinemaScreens: 1200,
      initialCatalogCount: 6,
      objectiveTitle: 'Exhibition Titan',
      objectiveDesc: 'Expand owned screens past 3,500 while maintaining profitable releases.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.conglomerate,
      tagline: 'Dual studio + streamer powerhouse under quarterly board pressure.',
      startingCash: 460,
      startingDebt: 220,
      startingRep: 68,
      weeklyOverhead: 1.75,
      startsWithOtt: true,
      initialOttSubsM: 22.0,
      startsWithCinemaScreens: 850,
      initialCatalogCount: 30,
      objectiveTitle: 'Dual-Engine Dynasty',
      objectiveDesc: 'Grow company valuation past \$4B with both divisions profitable.',
      isSandbox: false,
    ),
    CareerOriginDef(
      origin: CareerOrigin.sandbox,
      tagline: 'Unlimited runway, no insolvency, test any strategy.',
      startingCash: 1200,
      startingDebt: 0,
      startingRep: 55,
      weeklyOverhead: 0.80,
      startsWithOtt: true,
      initialOttSubsM: 6.0,
      startsWithCinemaScreens: 400,
      initialCatalogCount: 14,
      objectiveTitle: 'Open Sandbox',
      objectiveDesc: 'Experiment freely across Movies, OTT, M&A, and global markets.',
      isSandbox: true,
    ),
  ];

  static const List<FilmingLocationDef> locations = [
    FilmingLocationDef(id: 'la_backlot', name: 'Los Angeles Backlot', marketId: 'us_ca', taxRebateRate: 0.16, rebateCapM: 24, craftBonus: 2.5, costMultiplier: 1.05),
    FilmingLocationDef(id: 'atlanta', name: 'Atlanta Soundstages', marketId: 'us_ca', taxRebateRate: 0.28, rebateCapM: 35, craftBonus: 1.0, costMultiplier: 0.94),
    FilmingLocationDef(id: 'london', name: 'London / Pinewood', marketId: 'uk', taxRebateRate: 0.25, rebateCapM: 34, craftBonus: 3.0, costMultiplier: 1.04),
    FilmingLocationDef(id: 'budapest', name: 'Budapest / Prague', marketId: 'europe', taxRebateRate: 0.30, rebateCapM: 28, craftBonus: 1.5, costMultiplier: 0.82),
    FilmingLocationDef(id: 'mumbai', name: 'Mumbai Film City', marketId: 'india', taxRebateRate: 0.24, rebateCapM: 18, craftBonus: 1.2, costMultiplier: 0.58),
    FilmingLocationDef(id: 'hyderabad', name: 'Hyderabad Studios', marketId: 'india', taxRebateRate: 0.26, rebateCapM: 20, craftBonus: 1.8, costMultiplier: 0.56),
    FilmingLocationDef(id: 'seoul', name: 'Seoul / Busan', marketId: 'south_korea', taxRebateRate: 0.25, rebateCapM: 22, craftBonus: 2.8, costMultiplier: 0.86),
    FilmingLocationDef(id: 'tokyo', name: 'Tokyo / Toho', marketId: 'japan', taxRebateRate: 0.20, rebateCapM: 18, craftBonus: 2.6, costMultiplier: 0.95),
    FilmingLocationDef(id: 'australia', name: 'Queensland / Sydney', marketId: 'australia', taxRebateRate: 0.30, rebateCapM: 38, craftBonus: 2.0, costMultiplier: 0.92),
    FilmingLocationDef(id: 'canada', name: 'Toronto / Vancouver', marketId: 'us_ca', taxRebateRate: 0.27, rebateCapM: 30, craftBonus: 1.8, costMultiplier: 0.88),
  ];

  static const List<CameraFormatDef> cameraFormats = [
    CameraFormatDef(id: 'digital_4k', name: 'Digital Cinema 4K', costM: 0.0, craftBonus: 0.0, plfAppeal: 1.0),
    CameraFormatDef(id: 'anamorphic_35', name: '35mm Anamorphic', costM: 1.8, craftBonus: 2.5, plfAppeal: 1.08),
    CameraFormatDef(id: 'large_format_65', name: 'Large Format 65mm', costM: 4.5, craftBonus: 4.0, plfAppeal: 1.25),
    CameraFormatDef(id: 'imax_70mm', name: 'IMAX-Grade 70mm', costM: 9.0, craftBonus: 5.5, plfAppeal: 1.48),
  ];

  static const List<MarketingActionDef> marketingActions = [
    MarketingActionDef(id: 'posters', name: 'Poster Campaign', baseCostM: 0.8, reachGain: 0.08, awarenessGain: 0.07, interestGain: 0.04, sentimentShift: 0.02, advanceBoost: 0.02, maxUses: 2),
    MarketingActionDef(id: 'teaser', name: 'Teaser Drop', baseCostM: 1.8, reachGain: 0.14, awarenessGain: 0.12, interestGain: 0.09, sentimentShift: 0.04, advanceBoost: 0.04, maxUses: 1),
    MarketingActionDef(id: 'trailer', name: 'Main Trailer Launch', baseCostM: 4.2, reachGain: 0.24, awarenessGain: 0.22, interestGain: 0.15, sentimentShift: 0.06, advanceBoost: 0.09, maxUses: 2),
    MarketingActionDef(id: 'character_posters', name: 'Character Posters', baseCostM: 1.1, reachGain: 0.09, awarenessGain: 0.06, interestGain: 0.06, sentimentShift: 0.03, advanceBoost: 0.02, maxUses: 2),
    MarketingActionDef(id: 'promo_event', name: 'Promotional Event', baseCostM: 2.8, reachGain: 0.12, awarenessGain: 0.11, interestGain: 0.10, sentimentShift: 0.07, advanceBoost: 0.05, maxUses: 2),
    MarketingActionDef(id: 'press_tour', name: 'Press Interviews & Tour', baseCostM: 2.4, reachGain: 0.13, awarenessGain: 0.10, interestGain: 0.08, sentimentShift: 0.05, advanceBoost: 0.04, maxUses: 2),
    MarketingActionDef(id: 'social_campaign', name: 'Social Media Blitz', baseCostM: 3.0, reachGain: 0.20, awarenessGain: 0.15, interestGain: 0.12, sentimentShift: 0.04, advanceBoost: 0.06, maxUses: 3),
    MarketingActionDef(id: 'influencers', name: 'Influencer Campaign', baseCostM: 1.9, reachGain: 0.15, awarenessGain: 0.11, interestGain: 0.11, sentimentShift: 0.03, advanceBoost: 0.05, maxUses: 3),
    MarketingActionDef(id: 'intl_marketing', name: 'International Marketing', baseCostM: 5.5, reachGain: 0.22, awarenessGain: 0.18, interestGain: 0.13, sentimentShift: 0.04, advanceBoost: 0.07, maxUses: 2),
    MarketingActionDef(id: 'fan_screenings', name: 'Fan Screenings', baseCostM: 1.5, reachGain: 0.06, awarenessGain: 0.06, interestGain: 0.12, sentimentShift: 0.10, advanceBoost: 0.06, maxUses: 2),
    MarketingActionDef(id: 'advance_sales', name: 'Advance Ticket Push', baseCostM: 2.6, reachGain: 0.10, awarenessGain: 0.08, interestGain: 0.10, sentimentShift: 0.03, advanceBoost: 0.18, maxUses: 2),
    MarketingActionDef(id: 'premiere', name: 'Red-Carpet Premiere', baseCostM: 3.6, reachGain: 0.14, awarenessGain: 0.13, interestGain: 0.13, sentimentShift: 0.09, advanceBoost: 0.08, maxUses: 1),
  ];

  static const List<ThemeDef> themes = [
    ThemeDef(id: 'heist', name: 'Heist & Con', loves: ['action', 'thriller', 'comedy'], clashes: ['musical', 'documentary']),
    ThemeDef(id: 'revenge', name: 'Revenge', loves: ['action', 'thriller', 'drama'], clashes: ['comedy', 'family']),
    ThemeDef(id: 'coming_of_age', name: 'Coming of Age', loves: ['drama', 'comedy', 'romance', 'animation'], clashes: ['war', 'horror']),
    ThemeDef(id: 'dystopia', name: 'Dystopian Survival', loves: ['scifi', 'thriller', 'action'], clashes: ['comedy', 'romance']),
    ThemeDef(id: 'mythic', name: 'Mythic Quest', loves: ['fantasy', 'action', 'animation', 'anime'], clashes: ['truecrime', 'documentary']),
    ThemeDef(id: 'haunted', name: 'Haunted Mystery', loves: ['horror', 'thriller'], clashes: ['musical', 'sports']),
    ThemeDef(id: 'underdog', name: 'Underdog Triumph', loves: ['sports', 'drama', 'family', 'musical'], clashes: ['horror', 'scifi']),
    ThemeDef(id: 'conspiracy', name: 'Spy Conspiracy', loves: ['thriller', 'action', 'truecrime'], clashes: ['family', 'romance']),
    ThemeDef(id: 'found_family', name: 'Found Family', loves: ['family', 'animation', 'comedy', 'scifi'], clashes: ['horror', 'war']),
    ThemeDef(id: 'rise_fall', name: 'Rise & Fall', loves: ['drama', 'war', 'documentary', 'truecrime'], clashes: ['comedy', 'family']),
  ];

  static const List<String> ageRatings = ['G', 'PG', 'PG-13', 'R', 'NC-17'];

  /// Accurate rules & formulas reference shown in the in-game Field Guide.
  static const List<({String title, String body})> fieldGuideEntries = [
    (
      title: 'Box Office Split (Gross ≠ Profit)',
      body: 'Worldwide gross is divided between exhibitors (theaters keep ~46–75% depending on market) and studio rentals. China pays ~25% on foreign films; US/CA pays ~54% blended (sliding scale +4% wk 1, −4% wk 5+). International presales pay cash upfront but give foreign rentals to the buyer.',
    ),
    (
      title: 'Seat Capacity & Screen Dynamics',
      body: 'Daily box office = Screens × Shows × Seats × Ticket Price × Occupancy (capped at 98%). Exhibitors honor a 2-week booking floor before slashing weak wide releases; high occupancy (>42%) automatically expands screens.',
    ),
    (
      title: 'Release Windows & Pay-1 Trade-Off',
      body: 'Exclusive theatrical windows protect box-office legs and maximize Pay-1 licensing bids. Day-and-date boosts instant streaming signups while hurting holdover legs and increasing piracy. Each movie settles Pay-1 exactly once: sell for cash OR retain exclusively on your own OTT platform.',
    ),
    (
      title: 'OTT Finite Markets & Unit Economics',
      body: 'Each of the 12 global markets has a finite pool of addressable households. Growth depends on catalog appeal, originals, freshness, pricing vs local affordability, localization, uptime, and rivals. Realistic margins after content replenishment, billing, CDN, and marketing average ~14–24%.',
    ),
    (
      title: 'ARPU, Churn, CAC & LTV',
      body: 'ARPU = (Subscription + Ad Revenue) / Total Active Users. Ad impressions model ~50% sell-through fill rate and regional CPMs (\$2.90 Africa to \$24 US/CA). LTV = (ARPU × 0.55) / Monthly Churn. Healthy monthly churn sits between 2.5% and 6.5%.',
    ),
    (
      title: 'Accounting, Debt & Insolvency',
      body: 'All money flows through one ledger with idempotency keys preventing duplicate payments. Operating net excludes financing (loans, bonds, IPOs, buybacks, dividends). Interest is paid in cash — never added onto principal. Stay below 125% of your credit limit for 10 weeks to avoid bankruptcy.',
    ),
  ];

  static const Map<String, double> ratingOpenMult = {
    'G': 0.96,
    'PG': 1.04,
    'PG-13': 1.00,
    'R': 0.87,
    'NC-17': 0.56,
  };

  static const Map<String, double> ratingCriticBonus = {
    'G': 1.0,
    'PG': 0.0,
    'PG-13': 0.0,
    'R': 3.5,
    'NC-17': 4.5,
  };

  static GenreDef genre(String id) =>
      genres.firstWhere((g) => g.id == id, orElse: () => genres[8]); // drama

  static ScaleDef scaleDef(MovieScale scale) =>
      scales.firstWhere((s) => s.scale == scale, orElse: () => scales[2]);

  static CareerOriginDef originDef(CareerOrigin origin) =>
      careerOrigins.firstWhere((o) => o.origin == origin,
          orElse: () => careerOrigins.first);

  static FilmingLocationDef location(String id) =>
      locations.firstWhere((l) => l.id == id, orElse: () => locations.first);

  static CameraFormatDef cameraFormat(String id) =>
      cameraFormats.firstWhere((c) => c.id == id,
          orElse: () => cameraFormats.first);

  static MarketingActionDef marketingAction(String id) =>
      marketingActions.firstWhere((a) => a.id == id,
          orElse: () => marketingActions.first);

  static ThemeDef? theme(String id) {
    for (final t in themes) {
      if (t.id == id) return t;
    }
    return null;
  }
}
