/// Static definitions for all 12 global entertainment markets plus India's
/// distinct regional language film & streaming industries.
library;

class LanguageIndustryDef {
  const LanguageIndustryDef({
    required this.id,
    required this.name,
    required this.marketId,
    required this.shareOfMarket,
    required this.avgTicketUsd,
    required this.ottAffinity,
    required this.preferredGenres,
  });

  final String id;
  final String name;
  final String marketId;
  final double shareOfMarket;
  final double avgTicketUsd;
  final double ottAffinity;
  final List<String> preferredGenres;
}

class MarketDef {
  const MarketDef({
    required this.id,
    required this.name,
    required this.shortName,
    required this.totalScreens,
    required this.plfScreens,
    required this.avgSeatsPerScreen,
    required this.showsPerDay,
    required this.avgTicketUsd,
    required this.plfTicketPremium,
    required this.populationMillions,
    required this.householdsMillions,
    required this.streamingAdoption,
    required this.affordabilityIndex,
    required this.studioRentalShare,
    required this.adCpmUsd,
    required this.regulationStrictness,
    required this.localQuotaShare,
    required this.growthRateAnnual,
    required this.piracyBaseline,
    required this.languages,
    required this.genreWeights,
    required this.isDomesticHub,
  });

  final String id;
  final String name;
  final String shortName;
  final int totalScreens;
  final int plfScreens;
  final int avgSeatsPerScreen;
  final int showsPerDay;
  final double avgTicketUsd;
  final double plfTicketPremium;
  final double populationMillions;
  final double householdsMillions;
  final double streamingAdoption; // 0..1 reachable households today
  final double affordabilityIndex; // 0.15..1.25 price sensitivity
  final double studioRentalShare; // fraction of gross paid to distributor/studio
  final double adCpmUsd; // OTT advertising revenue per 1,000 impressions
  final double regulationStrictness; // 0..1 affects approvals & censorship
  final double localQuotaShare; // required local content share (EU etc.)
  final double growthRateAnnual; // market expansion / contraction
  final double piracyBaseline; // 0..100
  final List<String> languages;
  final Map<String, double> genreWeights;
  final bool isDomesticHub;

  /// Total theoretical daily ticket capacity across all seats in this market.
  double get dailySeatCapacity =>
      totalScreens * showsPerDay * avgSeatsPerScreen.toDouble();

  /// Addressable streaming households right now (finite market cap).
  double get addressableOttHouseholdsM =>
      householdsMillions * streamingAdoption;
}

class MarketsData {
  MarketsData._();

  static const List<MarketDef> markets = [
    MarketDef(
      id: 'us_ca',
      name: 'United States & Canada',
      shortName: 'US/CA',
      totalScreens: 42000,
      plfScreens: 2400,
      avgSeatsPerScreen: 145,
      showsPerDay: 5,
      avgTicketUsd: 11.4,
      plfTicketPremium: 1.48,
      populationMillions: 375,
      householdsMillions: 145,
      streamingAdoption: 0.84,
      affordabilityIndex: 1.0,
      studioRentalShare: 0.54,
      adCpmUsd: 24.0,
      regulationStrictness: 0.18,
      localQuotaShare: 0.0,
      growthRateAnnual: 0.015,
      piracyBaseline: 14,
      languages: ['English', 'French', 'Spanish'],
      genreWeights: {'action': 1.18, 'scifi': 1.2, 'horror': 1.15, 'animation': 1.15, 'comedy': 1.08, 'drama': 0.92},
      isDomesticHub: true,
    ),
    MarketDef(
      id: 'india',
      name: 'India',
      shortName: 'IND',
      totalScreens: 9800,
      plfScreens: 320,
      avgSeatsPerScreen: 220,
      showsPerDay: 5,
      avgTicketUsd: 2.35,
      plfTicketPremium: 1.85,
      populationMillions: 1440,
      householdsMillions: 310,
      streamingAdoption: 0.44,
      affordabilityIndex: 0.24,
      studioRentalShare: 0.46,
      adCpmUsd: 3.4,
      regulationStrictness: 0.42,
      localQuotaShare: 0.0,
      growthRateAnnual: 0.095,
      piracyBaseline: 34,
      languages: ['Hindi', 'Marathi', 'Tamil', 'Telugu', 'Malayalam', 'Kannada', 'Bengali', 'Punjabi', 'Gujarati', 'English'],
      genreWeights: {'action': 1.32, 'drama': 1.18, 'thriller': 1.15, 'romance': 1.20, 'musical': 1.28, 'sports': 1.16, 'horror': 1.05},
      isDomesticHub: true,
    ),
    MarketDef(
      id: 'uk',
      name: 'United Kingdom',
      shortName: 'UK',
      totalScreens: 4600,
      plfScreens: 340,
      avgSeatsPerScreen: 135,
      showsPerDay: 5,
      avgTicketUsd: 10.6,
      plfTicketPremium: 1.45,
      populationMillions: 68,
      householdsMillions: 29,
      streamingAdoption: 0.78,
      affordabilityIndex: 0.94,
      studioRentalShare: 0.46,
      adCpmUsd: 18.5,
      regulationStrictness: 0.25,
      localQuotaShare: 0.15,
      growthRateAnnual: 0.018,
      piracyBaseline: 15,
      languages: ['English'],
      genreWeights: {'drama': 1.15, 'comedy': 1.12, 'thriller': 1.12, 'fantasy': 1.15, 'truecrime': 1.18},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'europe',
      name: 'Continental Europe',
      shortName: 'EUR',
      totalScreens: 29000,
      plfScreens: 950,
      avgSeatsPerScreen: 130,
      showsPerDay: 4,
      avgTicketUsd: 8.9,
      plfTicketPremium: 1.40,
      populationMillions: 450,
      householdsMillions: 195,
      streamingAdoption: 0.68,
      affordabilityIndex: 0.80,
      studioRentalShare: 0.44,
      adCpmUsd: 14.0,
      regulationStrictness: 0.52,
      localQuotaShare: 0.30, // Genuine EU audiovisual quota (Canada/AU NOT counted!)
      growthRateAnnual: 0.022,
      piracyBaseline: 19,
      languages: ['French', 'German', 'Spanish', 'Italian', 'Polish', 'Dutch'],
      genreWeights: {'drama': 1.22, 'animation': 1.12, 'romance': 1.08, 'thriller': 1.08, 'historical': 1.15},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'china',
      name: 'China',
      shortName: 'CHN',
      totalScreens: 86000,
      plfScreens: 2600,
      avgSeatsPerScreen: 120,
      showsPerDay: 5,
      avgTicketUsd: 5.9,
      plfTicketPremium: 1.55,
      populationMillions: 1410,
      householdsMillions: 495,
      streamingAdoption: 0.62,
      affordabilityIndex: 0.42,
      studioRentalShare: 0.25, // Foreign revenue-share cap vs higher local share
      adCpmUsd: 6.2,
      regulationStrictness: 0.82,
      localQuotaShare: 0.55,
      growthRateAnnual: 0.045,
      piracyBaseline: 26,
      languages: ['Mandarin', 'Cantonese'],
      genreWeights: {'action': 1.28, 'scifi': 1.24, 'war': 1.22, 'animation': 1.20, 'fantasy': 1.18, 'horror': 0.52},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'japan',
      name: 'Japan',
      shortName: 'JPN',
      totalScreens: 3650,
      plfScreens: 210,
      avgSeatsPerScreen: 155,
      showsPerDay: 5,
      avgTicketUsd: 10.2,
      plfTicketPremium: 1.38,
      populationMillions: 124,
      householdsMillions: 55,
      streamingAdoption: 0.64,
      affordabilityIndex: 0.86,
      studioRentalShare: 0.48,
      adCpmUsd: 15.0,
      regulationStrictness: 0.22,
      localQuotaShare: 0.0,
      growthRateAnnual: 0.012,
      piracyBaseline: 12,
      languages: ['Japanese'],
      genreWeights: {'animation': 1.48, 'anime': 1.60, 'scifi': 1.16, 'fantasy': 1.15, 'horror': 1.12},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'south_korea',
      name: 'South Korea',
      shortName: 'KOR',
      totalScreens: 3400,
      plfScreens: 260,
      avgSeatsPerScreen: 148,
      showsPerDay: 5,
      avgTicketUsd: 9.1,
      plfTicketPremium: 1.44,
      populationMillions: 51,
      householdsMillions: 22,
      streamingAdoption: 0.76,
      affordabilityIndex: 0.78,
      studioRentalShare: 0.47,
      adCpmUsd: 12.5,
      regulationStrictness: 0.28,
      localQuotaShare: 0.20,
      growthRateAnnual: 0.032,
      piracyBaseline: 15,
      languages: ['Korean'],
      genreWeights: {'thriller': 1.34, 'drama': 1.24, 'horror': 1.22, 'action': 1.20, 'romance': 1.18},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'se_asia',
      name: 'Southeast Asia',
      shortName: 'SEA',
      totalScreens: 7400,
      plfScreens: 280,
      avgSeatsPerScreen: 165,
      showsPerDay: 5,
      avgTicketUsd: 3.8,
      plfTicketPremium: 1.55,
      populationMillions: 685,
      householdsMillions: 175,
      streamingAdoption: 0.48,
      affordabilityIndex: 0.34,
      studioRentalShare: 0.43,
      adCpmUsd: 4.8,
      regulationStrictness: 0.44,
      localQuotaShare: 0.10,
      growthRateAnnual: 0.082,
      piracyBaseline: 36,
      languages: ['Indonesian', 'Thai', 'Vietnamese', 'Tagalog', 'Malay', 'English'],
      genreWeights: {'horror': 1.36, 'action': 1.24, 'romance': 1.16, 'animation': 1.15, 'comedy': 1.12},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'latam',
      name: 'Latin America',
      shortName: 'LATAM',
      totalScreens: 14500,
      plfScreens: 480,
      avgSeatsPerScreen: 160,
      showsPerDay: 5,
      avgTicketUsd: 4.1,
      plfTicketPremium: 1.52,
      populationMillions: 660,
      householdsMillions: 185,
      streamingAdoption: 0.56,
      affordabilityIndex: 0.38,
      studioRentalShare: 0.44,
      adCpmUsd: 5.5,
      regulationStrictness: 0.34,
      localQuotaShare: 0.12,
      growthRateAnnual: 0.068,
      piracyBaseline: 32,
      languages: ['Spanish', 'Portuguese'],
      genreWeights: {'animation': 1.28, 'horror': 1.26, 'action': 1.20, 'comedy': 1.14, 'sports': 1.22, 'romance': 1.15},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'middle_east',
      name: 'Middle East',
      shortName: 'MENA',
      totalScreens: 2400,
      plfScreens: 190,
      avgSeatsPerScreen: 150,
      showsPerDay: 5,
      avgTicketUsd: 9.8,
      plfTicketPremium: 1.62,
      populationMillions: 310,
      householdsMillions: 68,
      streamingAdoption: 0.52,
      affordabilityIndex: 0.72,
      studioRentalShare: 0.45,
      adCpmUsd: 9.8,
      regulationStrictness: 0.62,
      localQuotaShare: 0.05,
      growthRateAnnual: 0.088,
      piracyBaseline: 28,
      languages: ['Arabic', 'English', 'Hindi'],
      genreWeights: {'action': 1.28, 'scifi': 1.16, 'comedy': 1.14, 'family': 1.18, 'horror': 0.85},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'africa',
      name: 'Africa',
      shortName: 'AFR',
      totalScreens: 1900,
      plfScreens: 85,
      avgSeatsPerScreen: 175,
      showsPerDay: 4,
      avgTicketUsd: 3.1,
      plfTicketPremium: 1.48,
      populationMillions: 1450,
      householdsMillions: 265,
      streamingAdoption: 0.24,
      affordabilityIndex: 0.22,
      studioRentalShare: 0.42,
      adCpmUsd: 2.9,
      regulationStrictness: 0.36,
      localQuotaShare: 0.10,
      growthRateAnnual: 0.115,
      piracyBaseline: 38,
      languages: ['English', 'French', 'Swahili', 'Yoruba', 'Hausa', 'Arabic'],
      genreWeights: {'action': 1.26, 'drama': 1.20, 'comedy': 1.22, 'romance': 1.16, 'musical': 1.18},
      isDomesticHub: false,
    ),
    MarketDef(
      id: 'australia',
      name: 'Australia & NZ',
      shortName: 'ANZ',
      totalScreens: 2700,
      plfScreens: 185,
      avgSeatsPerScreen: 138,
      showsPerDay: 5,
      avgTicketUsd: 11.1,
      plfTicketPremium: 1.45,
      populationMillions: 32,
      householdsMillions: 13,
      streamingAdoption: 0.80,
      affordabilityIndex: 0.96,
      studioRentalShare: 0.47,
      adCpmUsd: 19.5,
      regulationStrictness: 0.20,
      localQuotaShare: 0.05,
      growthRateAnnual: 0.025,
      piracyBaseline: 18,
      languages: ['English'],
      genreWeights: {'action': 1.16, 'comedy': 1.14, 'scifi': 1.15, 'animation': 1.14, 'drama': 1.04},
      isDomesticHub: false,
    ),
  ];

  /// India's distinct regional language entertainment industries.
  static const List<LanguageIndustryDef> indiaLanguages = [
    LanguageIndustryDef(id: 'hindi', name: 'Hindi', marketId: 'india', shareOfMarket: 0.40, avgTicketUsd: 2.8, ottAffinity: 0.95, preferredGenres: ['action', 'drama', 'romance', 'musical', 'thriller']),
    LanguageIndustryDef(id: 'telugu', name: 'Telugu', marketId: 'india', shareOfMarket: 0.18, avgTicketUsd: 2.4, ottAffinity: 0.86, preferredGenres: ['action', 'fantasy', 'drama', 'comedy']),
    LanguageIndustryDef(id: 'tamil', name: 'Tamil', marketId: 'india', shareOfMarket: 0.15, avgTicketUsd: 2.2, ottAffinity: 0.88, preferredGenres: ['action', 'thriller', 'drama', 'scifi']),
    LanguageIndustryDef(id: 'malayalam', name: 'Malayalam', marketId: 'india', shareOfMarket: 0.08, avgTicketUsd: 2.1, ottAffinity: 0.94, preferredGenres: ['thriller', 'drama', 'truecrime', 'comedy']),
    LanguageIndustryDef(id: 'kannada', name: 'Kannada', marketId: 'india', shareOfMarket: 0.07, avgTicketUsd: 2.3, ottAffinity: 0.80, preferredGenres: ['action', 'drama', 'fantasy']),
    LanguageIndustryDef(id: 'marathi', name: 'Marathi', marketId: 'india', shareOfMarket: 0.04, avgTicketUsd: 2.0, ottAffinity: 0.78, preferredGenres: ['drama', 'comedy', 'musical', 'biopic']),
    LanguageIndustryDef(id: 'bengali', name: 'Bengali', marketId: 'india', shareOfMarket: 0.035, avgTicketUsd: 1.9, ottAffinity: 0.82, preferredGenres: ['drama', 'thriller', 'romance']),
    LanguageIndustryDef(id: 'punjabi', name: 'Punjabi', marketId: 'india', shareOfMarket: 0.025, avgTicketUsd: 2.3, ottAffinity: 0.80, preferredGenres: ['comedy', 'romance', 'musical', 'drama']),
    LanguageIndustryDef(id: 'gujarati', name: 'Gujarati', marketId: 'india', shareOfMarket: 0.02, avgTicketUsd: 2.1, ottAffinity: 0.74, preferredGenres: ['comedy', 'drama', 'family']),
  ];

  static MarketDef byId(String id) {
    for (final m in markets) {
      if (m.id == id) return m;
    }
    return markets.first;
  }

  static LanguageIndustryDef? indiaLanguageById(String id) {
    for (final l in indiaLanguages) {
      if (l.id == id.toLowerCase()) return l;
    }
    return null;
  }
}
