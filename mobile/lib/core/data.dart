/// Static content for the native Box Office War simulation.
/// Every row is data, not UI: the engine reads these tables directly.
library;

class GenreDef {
  const GenreDef(this.id, this.name, this.glyph, this.mass, this.legsAdj, this.intlShare, this.critic, this.aud, this.merch, this.budgetBias,
      {this.openBoost = 1.0});
  final String id, name, glyph;
  final double mass, legsAdj, intlShare, merch, budgetBias, openBoost;
  final int critic, aud;
}

class SeriesFormatDef {
  const SeriesFormatDef(this.id, this.name, this.glyph, this.episodes, this.costMult, this.buzz, this.desc);
  final String id, name, glyph, desc;
  final int episodes;
  final double costMult, buzz;
}

class ScaleDef {
  const ScaleDef(this.id, this.name, this.glyph, this.bMin, this.bMax, this.preMin, this.preMax, this.shootMin, this.shootMax,
      this.postMin, this.postMax, this.openBase, this.mktRate, this.devCost);
  final String id, name, glyph;
  final double bMin, bMax, openBase, mktRate, devCost;
  final int preMin, preMax, shootMin, shootMax, postMin, postMax;
  double get bDefault => bMin + (bMax - bMin) * 0.45;
}

class ArchetypeDef {
  const ArchetypeDef(this.id, this.name, this.glyph, this.cash, this.rep, this.overhead, this.devBonus, this.flopPenalty, this.sub);
  final String id, name, glyph, sub;
  final double cash, overhead, devBonus, flopPenalty;
  final int rep;
}

class ScenarioDef {
  const ScenarioDef(this.id, this.name, this.glyph, this.cash, this.debt, this.rep, this.overhead, this.flopPenalty, this.devBonus, this.desc,
      {this.goalFilms = 0, this.goalGross = 0, this.deadline = 0});
  final String id, name, glyph, desc;
  final double cash, debt, overhead, flopPenalty, devBonus, goalGross;
  final int rep, goalFilms, deadline;
}

class DifficultyDef {
  const DifficultyDef(this.id, this.name, this.rent, this.eventRate, this.desc);
  final String id, name, desc;
  final double rent, eventRate;
}

class RatingDef {
  const RatingDef(this.id, this.glyph, this.open, this.critic, this.desc);
  final String id, glyph, desc;
  final double open;
  final int critic;
}

class OptionDef {
  const OptionDef(this.id, this.name, this.value, this.legs, this.desc);
  final String id, name, desc;
  final double value, legs;
}

class PlatformDef {
  const PlatformDef(this.id, this.name, this.glyph, this.generosity, this.subsBase, this.desc);
  final String id, name, glyph, desc;
  final double generosity, subsBase;
}

class ThemeDef {
  const ThemeDef(this.id, this.name, this.glyph, this.loves, this.hates);
  final String id, name, glyph;
  final List<String> loves, hates;
  String moodFor(String genre) => loves.contains(genre) ? 'love' : (hates.contains(genre) ? 'clash' : 'neutral');
}

class LocationDef {
  const LocationDef(this.id, this.name, this.glyph, this.rebate, this.cap, this.vfx, this.desc);
  final String id, name, glyph, desc;
  final double rebate, cap, vfx;
}

class RivalDef {
  const RivalDef(this.name, this.glyph, this.style, this.blurb, this.aggression);
  final String name, glyph, style, blurb;
  final double aggression;
}

class AssetDef {
  const AssetDef(
    this.id,
    this.name,
    this.category,
    this.glyph,
    this.blurb, {
    required this.cost,
    this.growth = 1.7,
    this.income = 0,
    this.upkeep = 0,
    this.maxLevel = 5,
    this.openBonus = 0,
    this.legsBonus = 0,
    this.qualityBonus = 0,
    this.grossBonus = 0,
    this.prodDiscount = 0,
    this.overrunCut = 0,
    this.incomeGrowth = 0.22,
    this.repBonus = 0,
  });
  final String id, name, category, glyph, blurb;
  final double cost, growth, income, upkeep, incomeGrowth;
  final int maxLevel;
  final double openBonus, legsBonus, qualityBonus, grossBonus, prodDiscount, overrunCut, repBonus;

  double costAt(int owned) => (cost * _pow(growth, owned) * 10).round() / 10;
  double incomeAt(int owned) => owned <= 0 ? 0 : income * (1 + incomeGrowth * (owned - 1));
  double upkeepAt(int owned) => owned <= 0 ? 0 : upkeep * (1 + 0.12 * (owned - 1));
  double _pow(double x, int e) {
    var r = 1.0;
    for (var i = 0; i < e; i++) {
      r *= x;
    }
    return r;
  }
}

class FestivalDef {
  const FestivalDef(this.id, this.name, this.glyph, this.weekOfYear, this.loves, this.prestige, this.prize, this.desc);
  final String id, name, glyph, desc;
  final int weekOfYear;
  final List<String> loves;
  final double prestige, prize;
}

class CrisisTemplate {
  const CrisisTemplate(this.id, this.title, this.body, this.options);
  final String id, title, body;
  final List<CrisisOption> options;
}

class CrisisOption {
  const CrisisOption(this.label, this.cash, this.rep, this.result);
  final String label, result;
  final double cash;
  final int rep;
}

class CriticDef {
  const CriticDef(this.name, this.outlet, this.harsh, this.loves, this.hates);
  final String name, outlet;
  final int harsh;
  final List<String> loves, hates;
}

class GameData {
  GameData._();

  static const String version = '1.0.0';

  static const List<GenreDef> genres = [
    GenreDef('action', 'Action', '💥', 1.25, -0.10, 0.63, -4, 4, 1.10, 1.15),
    GenreDef('scifi', 'Sci-Fi', '🛸', 1.20, -0.05, 0.60, 0, 3, 1.20, 1.20),
    GenreDef('fantasy', 'Fantasy', '🐉', 1.12, 0.05, 0.58, 1, 2, 1.35, 1.20),
    GenreDef('animation', 'Animation', '🧸', 1.20, 0.45, 0.60, 4, 5, 1.50, 1.10),
    GenreDef('comedy', 'Comedy', '🎭', 1.05, 0.0, 0.33, -5, 3, 0.70, 0.85),
    GenreDef('horror', 'Horror', '🕯', 0.92, -0.35, 0.48, -8, 0, 0.50, 0.60, openBoost: 1.45),
    GenreDef('thriller', 'Thriller', '🔎', 0.90, 0.05, 0.42, 2, 1, 0.50, 0.85),
    GenreDef('drama', 'Drama', '🎬', 0.70, 0.25, 0.42, 7, -3, 0.25, 0.75),
    GenreDef('romance', 'Romance', '🌹', 0.80, 0.15, 0.35, 2, 2, 0.40, 0.70),
    GenreDef('musical', 'Musical', '🎼', 0.95, 0.30, 0.40, 4, 2, 0.80, 0.90),
    GenreDef('western', 'Western', '🐎', 0.82, 0.12, 0.34, 3, 1, 0.45, 0.90),
    GenreDef('war', 'War', '🎖', 0.95, 0.14, 0.50, 4, 3, 0.35, 1.10),
    GenreDef('sports', 'Sports', '🏆', 0.90, 0.22, 0.28, 2, 6, 0.60, 0.80),
    GenreDef('concert', 'Concert Film', '🎤', 1.00, -0.45, 0.45, 1, 7, 0.95, 0.35, openBoost: 1.40),
    GenreDef('truecrime', 'True Crime', '🕵', 0.78, 0.06, 0.32, 2, 2, 0.20, 0.60),
  ];

  static const List<GenreDef> seriesGenres = [
    GenreDef('reality', 'Reality', '📺', 0.9, 0, 0.2, -3, 2, 0.5, 0.6),
    GenreDef('documentary', 'Documentary', '🎙', 0.8, 0, 0.2, 5, 1, 0.2, 0.6),
  ];

  static const List<SeriesFormatDef> seriesFormats = [
    SeriesFormatDef('standard', 'Standard Series', '📺', 8, 1.0, 1.0, 'Eight episodes with a steady audience build.'),
    SeriesFormatDef('docuseries', 'Prestige Docuseries', '🎙', 4, 0.65, 1.18, 'Four investigative episodes. Critics love it, burn is low.'),
    SeriesFormatDef('special', 'Comedy / Event Special', '🎤', 2, 0.45, 1.05, 'A fast two-night event with a quick turnaround.'),
    SeriesFormatDef('limited', 'Limited Event', '🌟', 6, 1.6, 1.35, 'A starry six-part mini-series with a big opening buzz.'),
  ];

  static const List<ScaleDef> scales = [
    ScaleDef('indie', 'Indie', '🎬', 4, 25, 2, 4, 4, 6, 4, 7, 9, 0.55, 2),
    ScaleDef('mid', 'Mid-Budget', '🎥', 28, 90, 3, 5, 6, 9, 7, 11, 30, 0.60, 5),
    ScaleDef('tentpole', 'Tentpole', '🌌', 110, 280, 4, 6, 9, 13, 12, 18, 100, 0.85, 12),
  ];

  static const List<ArchetypeDef> archetypes = [
    ArchetypeDef('auteur', 'Indie Auteur', '🎬', 45, 38, 0.4, 6, 0.7, 'Critical darling, tiny war chest. Development is cheaper and flops hurt less.'),
    ArchetypeDef('producer', 'Rising Producer', '💼', 130, 28, 0.9, 2, 1.0, 'A balanced start with enough cash for a mid-budget bet.'),
    ArchetypeDef('mogul', 'Mogul Backing', '🚁', 420, 22, 2.2, 0, 1.5, 'Deep pockets, impatient investors. Overhead is high and flops hurt more.'),
  ];

  static const List<ScenarioDef> scenarios = [
    ScenarioDef('producer_school', 'First Film Lab', '🎓', -20, 0, 4, 0, 0, 1,
        'A guided first campaign: release one film, earn \$20M worldwide and learn the loop in 52 weeks.', goalFilms: 1, goalGross: 20, deadline: 52),
    ScenarioDef('standard', 'Standard', '🎬', 0, 0, 0, 0, 0, 0, 'Found a studio and climb from nothing.'),
    ScenarioDef('turnaround', 'Turnaround', '🧯', -20, 180, -6, 0.2, 0, 0, 'You inherited a sinking lot: \$180M debt and a bruised name. Survive and rebuild.'),
    ScenarioDef('goldenage', 'Golden Age', '👑', 260, 0, 10, 0.8, 0.4, 0, 'A war chest and a pedigree, but the town expects trophies.'),
    ScenarioDef('indiedarling', 'Indie Darling', '🌹', -35, 0, 12, -0.2, 0.55, 5, 'Festival credibility, tiny bank account. Script quality is everything.'),
    ScenarioDef('franchise', 'Franchise Machine', '🏰', 180, 60, 4, 1.3, 1.2, 0, 'You bought a beloved legacy franchise. Feed it fresh entries without burning it out.'),
  ];

  static const List<DifficultyDef> difficulties = [
    DifficultyDef('easy', 'Easy', 1.12, 0.8, 'Rentals +12%, milder events'),
    DifficultyDef('normal', 'Normal', 1.0, 1.0, 'The industry as it is'),
    DifficultyDef('hard', 'Hard', 0.88, 1.3, 'Rentals −12%, harsher events'),
  ];

  static const List<RatingDef> ratings = [
    RatingDef('PG-13', '🍿', 1.0, 0, 'Four-quadrant. The masses show up.'),
    RatingDef('R', '🔞', 0.88, 4, '12% lower opening, but critics like it darker.'),
  ];

  static const List<OptionDef> patterns = [
    OptionDef('wide', 'Wide release', 1.08, 0.0, '+8% opening, everywhere at once.'),
    OptionDef('platform', 'Platform rollout', 0.75, 0.35, '−25% opening, much longer legs.'),
  ];

  static const List<OptionDef> rollouts = [
    OptionDef('day', 'Day-and-date worldwide', 1.0, 0.0, 'One weekend across the planet.'),
    OptionDef('staggered', 'Staggered international', 0.88, 0.15, '−12% opening, stronger international build.'),
  ];

  static const List<int> windows = [17, 45, 90];

  static const List<PlatformDef> platforms = [
    PlatformDef('streamflix', 'StreamFlix', 'S', 1.22, 58, 'The giant. Pays big, cancels fast.'),
    PlatformDef('bingebox', 'BingeBox', 'B', 1.08, 52, 'Binge-first. Loves comfort TV.'),
    PlatformDef('prestigemax', 'PrestigeMax', 'P', 1.12, 50, 'Awards darling. Prestige over profit.'),
    PlatformDef('magicplus', 'Magic+', 'M', 1.15, 54, 'Family empire. Four-quadrant only.'),
    PlatformDef('orbittv', 'OrbitTV', 'O', 0.92, 60, 'Budget streamer. Lowballs, but loyal.'),
    PlatformDef('cinemavault', 'CinemaVault', 'C', 1.06, 48, 'Cinephile haven with prestige curation.'),
    PlatformDef('animepulse', 'AnimePulse', 'A', 1.10, 55, 'Youth and animation powerhouse.'),
    PlatformDef('primeaction', 'PrimeAction', 'X', 1.20, 56, 'Adrenaline and popcorn hits.'),
  ];

  static const List<String> talentRoles = ['actor', 'director', 'writer', 'producer'];

  static const List<ThemeDef> themes = [
    ThemeDef('heist', 'Heist', '💰', ['action', 'thriller', 'comedy', 'truecrime'], ['musical', 'animation']),
    ThemeDef('revenge', 'Revenge', '🗡', ['thriller', 'drama', 'action', 'western'], ['comedy', 'concert']),
    ThemeDef('firstlove', 'First Love', '🌸', ['romance', 'drama', 'musical'], ['horror', 'war']),
    ThemeDef('dystopia', 'Dystopia', '🏚', ['scifi', 'thriller', 'war'], ['comedy', 'romance']),
    ThemeDef('buddies', 'Buddy Adventure', '🤝', ['comedy', 'action', 'animation'], ['truecrime', 'drama']),
    ThemeDef('haunted', 'Haunted House', '🕯', ['horror', 'thriller', 'truecrime'], ['musical', 'sports']),
    ThemeDef('courtroom', 'Courtroom', '⚖️', ['drama', 'thriller', 'truecrime'], ['fantasy', 'animation']),
    ThemeDef('space', 'Space Frontier', '🛰', ['scifi', 'action', 'fantasy'], ['romance', 'western']),
    ThemeDef('biopic', 'Rise & Fall', '📈', ['drama', 'musical', 'sports', 'war'], ['horror', 'scifi']),
    ThemeDef('zombies', 'Outbreak', '🧟', ['horror', 'action', 'thriller'], ['romance', 'musical']),
    ThemeDef('underdog', 'Underdog Story', '🔔', ['sports', 'drama', 'comedy'], ['scifi', 'fantasy']),
    ThemeDef('timeloop', 'Time Loop', '⏳', ['scifi', 'comedy', 'romance', 'fantasy'], ['western', 'war']),
    ThemeDef('spy', 'Spy Conspiracy', '🕶', ['action', 'thriller', 'war'], ['animation', 'musical']),
    ThemeDef('homecoming', 'Family Homecoming', '🏡', ['drama', 'romance', 'comedy'], ['horror', 'action']),
  ];

  static const List<LocationDef> locations = [
    LocationDef('home', 'Studio backlot', '🏠', 0.0, 0, 0.0, 'Full control, no rebate.'),
    LocationDef('la', 'Los Angeles', '🌴', 0.20, 28, 0.0, '20% rebate, capped at \$28M.'),
    LocationDef('london', 'London', '🎡', 0.22, 30, 0.0, '22% rebate and strong crafts.'),
    LocationDef('atlanta', 'Atlanta', '🍑', 0.26, 32, 0.0, '26% rebate, capped at \$32M.'),
    LocationDef('australia', 'Australia', '🦘', 0.30, 36, 0.5, '30% rebate, far from the press.'),
    LocationDef('india', 'Mumbai', '🇮🇳', 0.24, 18, 0.0, '24% rebate, capped at \$18M.'),
  ];

  static const List<RivalDef> rivals = [
    RivalDef('Apex Pictures', '🦈', 'tentpole', 'Blockbuster factory', 0.9),
    RivalDef('Lantern & Co', '🏮', 'prestige', 'Awards bait specialists', 0.6),
    RivalDef('Nimbus Studios', '☁️', 'balanced', 'Volume hitters', 0.7),
  ];

  static const List<FestivalDef> festivals = [
    FestivalDef('snowfall', 'Snowfall Festival', '❄️', 9, ['drama', 'thriller', 'truecrime', 'horror', 'romance'], 1.0, 4, 'The indie marketplace. Scrappy discoveries get bought here.'),
    FestivalDef('azure', 'Azure Coast Festival', '🌴', 20, ['drama', 'musical', 'romance', 'fantasy', 'western'], 1.4, 7, 'The pale-blue carpet. Auteurs and foreign-language gems.'),
    FestivalDef('laguna', 'Laguna Film Festival', '🛶', 36, ['drama', 'war', 'musical', 'animation', 'romance'], 1.2, 6, 'Old-world prestige: where awards season quietly begins.'),
    FestivalDef('harvest', 'Harvest Telluride', '🍂', 43, ['drama', 'western', 'war', 'thriller', 'truecrime'], 0.9, 3, 'No market, no fuss. Pure awards-momentum screenings.'),
  ];

  static const List<CriticDef> critics = [
    CriticDef('Mara Voss', 'The Marquee', 4, ['drama', 'musical', 'war'], ['comedy', 'horror']),
    CriticDef('Theo Grant', 'Reel Review', 0, ['action', 'scifi', 'animation'], ['drama']),
    CriticDef('Ines Duarte', 'Cinefile', 2, ['drama', 'romance', 'thriller'], ['concert']),
    CriticDef('Jonas Pike', 'Box Seat', 6, ['comedy', 'horror', 'action'], ['war', 'western']),
    CriticDef('Aiko Tan', 'Frame & Form', 1, ['animation', 'fantasy', 'scifi'], ['truecrime']),
    CriticDef('Ruth Okafor', 'The Daily Slate', 3, ['truecrime', 'drama', 'western'], ['fantasy']),
    CriticDef('Cal Mendez', 'Popcorn Weekly', -2, ['action', 'comedy', 'sports'], ['drama', 'war']),
  ];

  static const List<String> criticRave = ['A full-throated triumph.', 'The rare crowd-pleaser with a soul.', 'You will leave the theater changed.'];
  static const List<String> criticGood = ['A confident, well-made night out.', 'Sharp craft and a big heart.', 'It knows exactly what it is, and delivers.'];
  static const List<String> criticMixed = ['Ambitious, uneven, never boring.', 'A few great scenes in search of a film.', 'It nearly works.'];
  static const List<String> criticBad = ['A picture at war with itself.', 'Two hours you will never get back.', 'The credits are the best part.'];

  static const List<CrisisTemplate> crises = [
    CrisisTemplate('onset_feud', 'Feud on set', 'Two stars stopped speaking between takes. The crew is picking sides and the trades have noticed.', [
      CrisisOption('Mediate privately', -1.5, 1, 'Both stars return to set. The story dies down.'),
      CrisisOption('Go public and pick a side', 0, -4, 'The feud becomes a headline. The picture loses some shine.'),
    ]),
    CrisisTemplate('leak', 'Script leak', 'Pages from an unreleased picture are circulating online. Fans are guessing the ending.', [
      CrisisOption('Add a new ending', -3, 1, 'Reshoots keep the secret. The twist stays unspoiled.'),
      CrisisOption('Lean into the leak', 1.2, -2, 'The mystery becomes a marketing hook, but critics call it a stunt.'),
    ]),
    CrisisTemplate('casting', 'Casting controversy', 'A casting choice has divided the audience. Social feeds are loud and brands are watching.', [
      CrisisOption('Stand by the actor', 0, -2, 'The studio keeps its word. Some of the noise follows the release.'),
      CrisisOption('Issue a careful statement', -0.8, 0, 'The story fades after a day.'),
    ]),
    CrisisTemplate('rival_smear', 'Rival smear campaign', 'A rival studio is briefing reporters that your slate is in trouble.', [
      CrisisOption('Counter with receipts', -2, 2, 'The trades correct the record. Your standing firms up.'),
      CrisisOption('Ignore it', 0, -2, 'The story runs for another week.'),
    ]),
    CrisisTemplate('injury', 'Star injured', 'Your lead took a fall during a stunt. Production could lose a week.', [
      CrisisOption('Pause and pay for recovery', -2.5, 0, 'The shoot pauses. The star heals properly.'),
      CrisisOption('Shoot around the lead', -0.8, -1, 'The schedule holds, but the cut feels patched.'),
    ]),
  ];

  // ── Asset catalogue: the studio's buildable systems ──────────────────────
  // category: lot, exhibition, marketing, empire, international, games, talent.
  static const List<AssetDef> assets = [
    // Studio lot, facilities and technology
    AssetDef('backlot', 'Backlot expansion', 'lot', '🎬', 'More standing sets and stages. Weekly production burn −4% per level.', cost: 28, upkeep: 0.25, prodDiscount: 0.04),
    AssetDef('vfx', 'VFX house', 'lot', '🌌', 'In-house effects. Tentpoles gain quality and post-production costs fall.', cost: 34, upkeep: 0.35, qualityBonus: 3, prodDiscount: 0.03),
    AssetDef('soundstage', 'Soundstage complex', 'lot', '🎙', 'More stages under one roof. Every picture gets a small quality lift.', cost: 24, upkeep: 0.25, qualityBonus: 2),
    AssetDef('screening', 'Screening rooms', 'lot', '🍿', 'Test screenings cost less and reach a better audience.', cost: 12, upkeep: 0.1, qualityBonus: 1),
    AssetDef('animation', 'Animation studio', 'lot', '🧸', 'Animation and fantasy pictures gain quality and legs.', cost: 38, upkeep: 0.4, qualityBonus: 2, legsBonus: 0.06),
    AssetDef('music', 'Scoring stage', 'lot', '🎼', 'Original scores lift critic scores and soundtrack sales.', cost: 16, upkeep: 0.15, income: 0.5, qualityBonus: 1),
    AssetDef('cameras', 'Digital camera lab', 'lot', '📷', 'Premium cameras for tentpoles. Quality and opening lift.', cost: 22, upkeep: 0.2, qualityBonus: 2, openBonus: 0.02),
    AssetDef('virtual', 'Virtual production', 'lot', '🖥', 'LED volumes cut burn and raise the ceiling of effects pictures.', cost: 46, upkeep: 0.45, prodDiscount: 0.05, qualityBonus: 2),
    AssetDef('esg', 'Green lot programme', 'lot', '🌱', 'Solar stages and recycling. Lower overhead and a better public name.', cost: 18, upkeep: 0.05, income: 0.0, openBonus: 0.01),
    AssetDef('security', 'Studio security', 'lot', '🛡', 'Stops leaks and fires. Lower crisis damage.', cost: 10, upkeep: 0.1, qualityBonus: 0),
    // Exhibition: theatres, PLF, events
    AssetDef('circuit', 'Circuit screens', 'exhibition', '🎞', 'Own cinema screens. Every wide release gets a bigger opening and a longer tail.', cost: 55, upkeep: 0.5, income: 1.4, openBonus: 0.04, legsBonus: 0.06, grossBonus: 0.03),
    AssetDef('plf', 'PLF auditoriums', 'exhibition', '🍿', 'Premium large format screens add ticket surcharge and press buzz.', cost: 30, upkeep: 0.25, income: 0.8, openBonus: 0.04, legsBonus: 0.04),
    AssetDef('concessions', 'Concessions programme', 'exhibition', '🥤', 'Better food, higher spend per head. Weekly exhibition income.', cost: 14, upkeep: 0.1, income: 0.9),
    AssetDef('eventcinema', 'Event cinema unit', 'exhibition', '🎭', 'One-night concerts, operas and finale events between film runs.', cost: 20, upkeep: 0.15, income: 1.1, repBonus: 1),
    AssetDef('discount', 'Discount Tuesday', 'exhibition', '🎟', 'A circuit-wide price programme that fills weekday seats.', cost: 12, upkeep: 0.05, income: 0.7, legsBonus: 0.04),
    // Marketing, PR and audiences
    AssetDef('social', 'Social newsroom', 'marketing', '📱', 'In-house viral team. Every release gets a buzz and opening lift.', cost: 18, upkeep: 0.2, openBonus: 0.03, legsBonus: 0.02),
    AssetDef('trailers', 'Trailer house', 'marketing', '🎬', 'Better trailers stretch the marketing budget further.', cost: 15, upkeep: 0.12, openBonus: 0.03),
    AssetDef('pr', 'PR war room', 'marketing', '📰', 'Full-time crisis team. Smaller standing loss and faster recovery.', cost: 16, upkeep: 0.18, repBonus: 2),
    AssetDef('conventions', 'Fan convention tour', 'marketing', '🎪', 'Comic panels and fan events build a loyal opening base.', cost: 14, upkeep: 0.12, income: 0.5, openBonus: 0.02, legsBonus: 0.03),
    AssetDef('awardsfund', 'Awards war chest', 'marketing', '🏆', 'A standing FYC fund. More nominations, more standing every year.', cost: 32, upkeep: 0.3, repBonus: 2, qualityBonus: 1),
    // Empire: businesses beyond the film slate
    AssetDef('merch', 'Merchandise line', 'empire', '👕', 'T-shirts, toys and tie-ins. Each level multiplies catalogue merchandise income.', cost: 16, upkeep: 0.15, income: 1.2, incomeGrowth: 0.35, legsBonus: 0.01),
    AssetDef('store', 'Retail stores', 'empire', '🏬', 'Own shops and a web store sell the catalogue all year.', cost: 45, upkeep: 0.4, income: 2.0, incomeGrowth: 0.3),
    AssetDef('publishing', 'Publishing arm', 'empire', '📚', 'Novels, comics and art books extend every franchise.', cost: 24, upkeep: 0.2, income: 0.9, openBonus: 0.01, legsBonus: 0.02),
    AssetDef('label', 'Music label', 'empire', '🎵', 'Sign artists, release albums and tour. Weekly music income.', cost: 55, upkeep: 0.35, income: 2.2, incomeGrowth: 0.25),
    AssetDef('themePark', 'Theme park', 'empire', '🎡', 'A destination built on your franchises. Huge weekly income, heavy upkeep.', cost: 180, growth: 1.6, upkeep: 3.0, income: 12.0, incomeGrowth: 0.3, maxLevel: 3),
    AssetDef('stage', 'Stage division', 'empire', '🎭', 'Broadway houses and touring shows. Adds standing and a steady cheque.', cost: 75, upkeep: 0.7, income: 3.3, repBonus: 2, openBonus: 0.01),
    AssetDef('sports', 'Sports division', 'empire', '🏟', 'Own a team and fill a stadium. Strong weekly income and local standing.', cost: 110, upkeep: 1.1, income: 5.0, incomeGrowth: 0.25, repBonus: 1),
    AssetDef('streamer', 'Studio streamer', 'empire', '📡', 'Launch and grow your own platform. Subscriber income scales with each level.', cost: 85, growth: 1.8, upkeep: 1.2, income: 5.5, incomeGrowth: 0.28, maxLevel: 6, openBonus: 0.01),
    AssetDef('livetv', 'Live TV channel', 'empire', '🔴', 'A 24/7 channel with advertising and carriage fees.', cost: 65, upkeep: 0.8, income: 3.5, incomeGrowth: 0.25, maxLevel: 6),
    AssetDef('studio', 'Game studio HQ', 'empire', '🎮', 'In-house developers and engine tech. Games ship cheaper and score higher.', cost: 42, upkeep: 0.4, income: 0.8, qualityBonus: 0),
    // International and rights
    AssetDef('officeLondon', 'London office', 'international', '🇬🇧', 'European production and marketing hub. International gross rises.', cost: 38, upkeep: 0.35, income: 1.0, grossBonus: 0.035),
    AssetDef('officeTokyo', 'Tokyo office', 'international', '🇯🇵', 'Asian distribution and local-language tie-ins.', cost: 38, upkeep: 0.35, income: 1.0, grossBonus: 0.035),
    AssetDef('officeSeoul', 'Seoul office', 'international', '🇰🇷', 'A regional hub for format deals and localization.', cost: 32, upkeep: 0.3, income: 0.9, grossBonus: 0.03),
    AssetDef('dub', 'Dubbing and localization', 'international', '🗣', 'Day-and-date dubs in cold territories lift foreign gross.', cost: 15, upkeep: 0.12, grossBonus: 0.05),
    AssetDef('format', 'Format rights desk', 'international', '🔄', 'License your stories for remakes. Weekly royalties from every territory.', cost: 24, upkeep: 0.15, income: 1.2, incomeGrowth: 0.3),
    AssetDef('physical', 'Physical media plant', 'international', '📀', 'Blu-ray, vinyl and collector editions sell long after the run.', cost: 22, upkeep: 0.18, income: 1.0, legsBonus: 0.02),
    AssetDef('library', 'Library vault', 'international', '🗄', 'Restore and license the back catalogue for a growing annuity.', cost: 28, upkeep: 0.15, income: 1.15, incomeGrowth: 0.3),
    // Talent and games
    AssetDef('agency', 'In-house talent agency', 'talent', '🕴', 'Agency commissions and cheaper star deals.', cost: 36, upkeep: 0.3, income: 0.7, prodDiscount: 0.03),
    AssetDef('school', 'Actors studio', 'talent', '🎓', 'Trains contract players. Better cast skill and chemistry.', cost: 22, upkeep: 0.2, qualityBonus: 2),
    AssetDef('scouting', 'Scouting network', 'talent', '🔭', 'Finds cheaper scripts, locations and hidden gems.', cost: 14, upkeep: 0.12, openBonus: 0.01, prodDiscount: 0.02),
    AssetDef('engine', 'Game engine tech', 'games', '🧩', 'Shared tools for every game project. Shorter dev time and higher scores.', cost: 26, upkeep: 0.2, qualityBonus: 1, income: 0.4),
    AssetDef('handheld', 'Handheld hardware', 'games', '🕹', 'License your own handheld platform and collect royalties weekly.', cost: 70, upkeep: 0.7, income: 3.2, incomeGrowth: 0.25, maxLevel: 3),
    AssetDef('console', 'First-party console', 'games', '🎮', 'A three-stage hardware programme with live overrun risk and royalties.', cost: 140, upkeep: 1.4, income: 7.0, incomeGrowth: 0.25, maxLevel: 3),
  ];

  static AssetDef? asset(String id) {
    for (final a in assets) {
      if (a.id == id) return a;
    }
    return null;
  }

  static GenreDef genre(String id) {
    for (final g in genres) {
      if (g.id == id) return g;
    }
    for (final g in seriesGenres) {
      if (g.id == id) return g;
    }
    return genres[7]; // drama is the neutral profile
  }

  static ScaleDef scale(String id) {
    for (final s in scales) {
      if (s.id == id) return s;
    }
    return scales[1];
  }

  static ThemeDef? theme(String id) {
    for (final t in themes) {
      if (t.id == id) return t;
    }
    return null;
  }

  static LocationDef location(String id) {
    for (final l in locations) {
      if (l.id == id) return l;
    }
    return locations.first;
  }

  static PlatformDef platform(String id) {
    for (final p in platforms) {
      if (p.id == id) return p;
    }
    return platforms.first;
  }

  static FestivalDef festival(String id) {
    for (final f in festivals) {
      if (f.id == id) return f;
    }
    return festivals.first;
  }

  static RatingDef rating(String id) {
    for (final r in ratings) {
      if (r.id == id) return r;
    }
    return ratings.first;
  }

  static OptionDef pattern(String id) => patterns.firstWhere((p) => p.id == id, orElse: () => patterns.first);
  static OptionDef rollout(String id) => rollouts.firstWhere((p) => p.id == id, orElse: () => rollouts.first);

  static const Map<String, List<String>> titles = {
    'action': ['Iron Protocol', 'Crimson Horizon', 'Final Reckoning', 'Steel Vengeance', 'Rogue Directive', 'Last Kingdom', 'Broken Legacy', 'Zero Hour', 'Savage Line', 'Blood Impact'],
    'scifi': ['Neon Horizon', 'Stellar Cascade', 'Quantum Protocol', 'Silent Entity', 'Orbital Frontier', 'Chrome Signal', 'Event Apex', 'Parallax Drift', 'Void Codex', 'Genesis Rift'],
    'fantasy': ['The Ember Crown', 'The Hollow Throne', 'The Silver Blade', 'The Ashen Kingdom', 'The Verdant Covenant', 'The Shattered Road', 'The Gilded Gates', 'The Crimson Saga'],
    'animation': ['Pip & the Great Beyond', 'Bolt Saves the World', 'Luna: A Wild Tale', 'Tiny & the Lost City', "Migo's Big Adventure", 'Rusty & Friends Forever', 'Peanut: Rise of the Fluff', 'Zuzu & the Star Sea'],
    'comedy': ["My Best Friend's Wedding", 'The Worst Vacation', 'Nobody Wants Mascot', 'Employee of Christmas', 'We Broke Band', 'Grandma Boss', 'Totally Roadtrip', 'How to Lose Baby'],
    'horror': ['The Whispering House', 'Smile Lake', 'The Long Dark', 'Night of Night', 'The Hollow Watchers', "Don't Breathe", 'The Attic Beneath', 'Crawl Doll', 'They Follow Hours'],
    'thriller': ['The Silent Witness', 'Gone Girl', 'The Girl From Home', 'No Way Out', 'Behind Closed Doors', 'The Inside Job', 'Cold Case', 'Safe Harbor', 'The Missing Place'],
    'drama': ['The Weight of Water', 'A Gentle December', 'Fields of Grace', 'The Last Goodbye', 'Ordinary Men', 'Paper Stars', "Somebody's Son", 'The Long Way Home', 'Bitter Harvest', 'Black Symphony'],
    'romance': ['Love & Other Words', 'The Summer We Fell', 'Letters to Berlin', 'Two Weeks in Lisbon', 'Almost Perfect', 'Meet Me at Midnight', 'Every Little Lie', 'Falling for You', 'Love Again'],
    'musical': ['Sing! Street', 'The Rhythm of the Night', 'Dance Machine', 'Voices Carry Us', 'Encore & Encore', 'Beat of the City', 'The Melody Club', 'Moonlight Society'],
    'western': ['The Dust Riders', 'Red Territory', 'The Last Outlaw', 'Blood on the Mesa', 'Hard Country', 'The Pale Rider', 'Six Bullets', 'Dry Creek', 'Dead Frontier'],
    'war': ['The Long Retreat', 'Iron Ridge', 'Cold Convoy', 'The Last Battalion', 'Silent Harbor', 'Broken Winter', 'November Crossing', 'Ashes of Sky', 'Fire Front'],
    'sports': ['The Underdogs Season', 'Final Whistle', 'Overtime Round', 'The Comeback Court', 'Ninety Minutes', 'Full Count', 'The Long Shot', 'Home Run', 'Last Mile'],
    'concert': ['Live at the Forum', 'One Night Only', 'The Farewell Tour', 'Stadium Lights', 'Unplugged: The Reunion', 'Encore: Midnight Set', 'World Tour: Homecoming'],
    'truecrime': ['The Confession', 'Case File: Room 12', 'The Vanishing of Marisol Vega', 'Dial M for Murder', 'The Lakeside Killer', 'Cold Case: Silence', 'The Long Investigation'],
  };

  static const List<String> blurbs = [
    'A retired stuntman takes one last job and uncovers a cartel ghost fleet.',
    'Humanity\'s first faster-than-light crew wakes 400 years off course. Earth is silent.',
    'A blacksmith\'s apprentice forges a blade that remembers its former owners.',
    'A stubborn little robot opens a bakery in a town that hates new things.',
    'A destination wedding is hijacked by the bride\'s ex, who is now the officiant.',
    'A sleep-study lab discovers something feeds on the fourth stage of dreams.',
    'A translator overhears a sentence that should not exist.',
    'A jailed pianist gets one weekend of freedom to play for his dying mother.',
    'Two rival food-truck owners get stuck catering the same wedding.',
    'A shuttered theatre puts on one final show with the neighborhood misfits.',
    'A widowed rancher rides three states to bury a man who wronged her.',
    'A field surgeon\'s unit is cut off for eleven days behind the line.',
    'A disgraced coach takes over the worst youth team in the league.',
    'Three sold-out nights, one farewell, and a band that has not spoken in years.',
    'A cold-case podcast finds the one witness everyone forgot.',
  ];

  static const List<String> firstNames = [
    'Jack', 'Elias', 'Roman', 'Kai', 'Dante', 'Micah', 'Orion', 'Caleb', 'Leon', 'Adrian', 'Marcus', 'Theo', 'Rhys', 'Julian', 'Miles',
    'Nico', 'Amir', 'Diego', 'Ravi', 'Kenji', 'Idris', 'Mateo', 'Finn', 'Xavier', 'Gideon', 'Ezra', 'Malik', 'Aaron', 'Ava', 'Nova',
    'Seraphina', 'Maya', 'Juno', 'Isla', 'Celeste', 'Naomi', 'Priya', 'Zara', 'Elena', 'Freya', 'Amara', 'Lucia', 'Tessa', 'Rhea', 'Kira',
    'Anika', 'Simone', 'Valentina', 'Odessa', 'Meera', 'Aiko', 'Camila', 'Sienna', 'Delphine', 'Imogen', 'Zoe', 'Nadia', 'Leah', 'Clara', 'Iris',
  ];

  static const List<String> lastNames = [
    'Vance', 'Sterling', 'Marlowe', 'Castellano', 'Okafor', 'Lindqvist', 'Beaumont', 'Nakamura', 'Delacroix', 'Volkov', 'Ashford', 'Ramirez',
    'Whitlock', 'Osei', 'Kapoor', 'Tanaka', 'Moreau', 'Halloran', 'Ferreira', 'Novak', 'Adeyemi', 'Kuznetsov', 'Petrov', 'Solemani', 'Draven',
    'Winters', 'Marchetti', 'Okonkwo', 'St. Clair', 'Abdalla', 'Bennett', 'Calloway', 'Duvall', 'Ellison', 'Fairbanks', 'Granger', 'Hensley',
    'Ibarra', 'Jarvis', 'Kessler', 'Langley', 'Mercer', 'North', 'Ortega', 'Prescott', 'Quinlan', 'Rourke', 'Sinclair', 'Thorne', 'Ueda',
  ];

  static const List<String> studioNameSuggestions = ['Night Build 390', 'Lighthouse Pictures', 'Ember & Oak', 'Silver Reel Studios', 'Lantern House', 'Northstar Films'];

  static const List<String> abilityNames = [
    'Opening Draw', 'Critics\' Favorite', 'Crowd-Pleaser', 'Legs Engine', 'Budget Hawk', 'Crisis Fixer', 'Genre Shapeshifter',
    'Method Chameleon', 'Awards Darling', 'Global Icon', 'Steady Hand', 'Punch-Up Artist', 'Franchise Anchor', 'Cult Magnet',
  ];

  static const List<String> abilityBlurbs = [
    '+6% opening weekend', '+3 critic score', '+3 audience score', '+12% box-office legs', '−4% overrun risk', '−5% overrun risk',
    'Counts as genre fit in any genre', '+3 overall score', '+8% award odds', '+10% international share', '−3% overrun risk',
    '+2 audience score as writer', '+10% opening on sequels', '+15% box-office legs',
  ];

  static const Map<String, String> roleGlyph = {'actor': '🎭', 'director': '🎬', 'writer': '✍️', 'producer': '💼'};
}
