/// Fictional name pools, title templates, critic profiles, and custom DB import
/// validator so users can supply their own companies, titles, and talent offline.
library;

class CriticProfileDef {
  const CriticProfileDef(this.name, this.outlet, this.harshness, this.loves, this.hates);
  final String name;
  final String outlet;
  final double harshness;
  final List<String> loves;
  final List<String> hates;
}

class NamePools {
  NamePools._();

  static const List<String> firstNames = [
    'Aarav', 'Rohan', 'Priya', 'Ananya', 'Vikram', 'Meera', 'Kabir', 'Diya',
    'Arjun', 'Kavya', 'Siddharth', 'Nisha', 'Elias', 'Maya', 'Roman', 'Isla',
    'Dante', 'Celeste', 'Kai', 'Naomi', 'Marcus', 'Elena', 'Kenji', 'Aiko',
    'Min-Jae', 'Seo-Yeon', 'Mateo', 'Lucia', 'Idris', 'Amara', 'Julian', 'Clara',
    'Nico', 'Tessa', 'Amir', 'Nadia', 'Diego', 'Valentina', 'Ezra', 'Freya',
    'Soren', 'Zara', 'Theo', 'Simone', 'Ravi', 'Shreya', 'Dev', 'Rhea',
  ];

  static const List<String> lastNames = [
    'Kapoor', 'Mehta', 'Iyer', 'Nair', 'Deshmukh', 'Kulkarni', 'Reddy', 'Menon',
    'Chatterjee', 'Malhotra', 'Vance', 'Sterling', 'Marlowe', 'Okafor', 'Lindqvist',
    'Nakamura', 'Tanaka', 'Park', 'Kim', 'Castellano', 'Delacroix', 'Moreau',
    'Ramirez', 'Ferreira', 'Novak', 'Volkov', 'Ashford', 'Mercer', 'Sinclair',
    'Thorne', 'Ortega', 'Prescott', 'Halloran', 'Bennett', 'Solemani', 'Adeyemi',
    'Kessler', 'Ibarra', 'Quinlan', 'Ueda',
  ];

  static const List<String> rivalMoviePrefixes = [
    'Crimson', 'Silent', 'Iron', 'Midnight', 'Golden', 'Broken', 'Neon', 'Last',
    'Velvet', 'Glass', 'Rising', 'Shadow', 'Silver', 'Hollow', 'Final', 'Ember',
    'Shattered', 'Solar', 'Coastal', 'Obsidian', 'Winter', 'Wild', 'Paper', 'Grand',
  ];

  static const List<String> rivalMovieNouns = [
    'Horizon', 'Protocol', 'Crown', 'Witness', 'Empire', 'Signal', 'Reckoning',
    'Passage', 'Harbor', 'Legacy', 'Drift', 'Oath', 'Meridian', 'Crossing',
    'Frontier', 'Echo', 'Storm', 'Promise', 'Labyrinth', 'Symphony', 'Vow', 'Dawn',
  ];

  static const List<String> seriesPrefixes = [
    'The', 'House of', 'Beyond', 'Night', 'Dark', 'City of', 'Little', 'Zero',
    'False', 'Cold', 'White', 'Red', 'First', 'Hidden', 'Crown of', 'Lost',
  ];

  static const List<String> seriesNouns = [
    'Monsoon', 'Harbor', 'Heirs', 'Archive', 'District', 'Lineage', 'Signals',
    'Ward', 'Circuit', 'Alibi', 'Ashes', 'Vows', 'Shore', 'Syndicate', 'Borough',
    'Ledger', 'Echoes', 'Tower',
  ];

  static const List<CriticProfileDef> critics = [
    CriticProfileDef('Mara Voss', 'The Marquee', 3.5, ['drama', 'war', 'documentary'], ['horror']),
    CriticProfileDef('Theo Grant', 'Reel Review', 0.0, ['action', 'scifi', 'animation'], []),
    CriticProfileDef('Ines Duarte', 'Cinefile Quarterly', 2.0, ['drama', 'romance', 'thriller'], []),
    CriticProfileDef('Jonas Pike', 'Box Seat', 4.5, ['horror', 'comedy', 'action'], ['musical']),
    CriticProfileDef('Aiko Tan', 'Frame & Form', 1.0, ['anime', 'animation', 'fantasy'], ['truecrime']),
    CriticProfileDef('Ruth Okafor', 'The Daily Slate', 2.5, ['truecrime', 'drama', 'documentary'], ['fantasy']),
    CriticProfileDef('Siddharth Rao', 'Celluloid India', 1.5, ['musical', 'drama', 'thriller', 'sports'], []),
    CriticProfileDef('Cal Mendez', 'Popcorn Weekly', -2.0, ['action', 'family', 'comedy', 'sports'], []),
  ];

  static const List<String> loglines = [
    'A veteran sound engineer uncovers a hidden message buried inside a classic film reel.',
    'Two estranged siblings inherit a failing coastal cinema and race to save its last season.',
    'A deep-space relay operator hears a distress call sent ten years from the future.',
    'During monsoon floods, a detective interrogates the sole witness inside a blacked-out train.',
    'An ambitious choreographer gambles everything on a genre-bending stadium musical.',
    'A small-town cricket coach fights municipal corruption to keep the academy alive.',
    'A whistleblower inside a global streamer leaks the algorithm behind a vanished documentary.',
    'A folklore archivist discovers a coastal village that forgets one person every autumn.',
    'A retired stunt pilot takes one final charter flight across a disputed mountain pass.',
    'Four rival chefs lock themselves in a heritage manor for a high-stakes culinary showdown.',
  ];

  /// Validates and extracts custom company/talent/title packs imported offline.
  static Map<String, List<String>> validateCustomPack(Map<String, dynamic> raw) {
    List<String> cleanList(String key, {int maxItems = 200}) {
      final v = raw[key];
      if (v is! List) return const [];
      return v
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty && s.length <= 64)
          .take(maxItems)
          .toList();
    }

    return {
      'companies': cleanList('companies', maxItems: 60),
      'talentNames': cleanList('talentNames', maxItems: 200),
      'movieTitles': cleanList('movieTitles', maxItems: 200),
      'seriesTitles': cleanList('seriesTitles', maxItems: 200),
    };
  }
}
