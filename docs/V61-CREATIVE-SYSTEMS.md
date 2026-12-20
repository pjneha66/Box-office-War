# Box Office War v61.0.0 — Creative, Universe, Series, Publishing & Trends Systems

## Creative Development Studio (`creative_studio_system.dart`)

- Pre-greenlight `CreativeScriptProject` pipeline tracking `storyStructure`, `dialogueQuality`, `emotionalDepth`, `commercialPotential`, `originality`, and `budgetFeasibility`.
- Revision modes (`polish`, `ending`, `characters`, `dialogue`, `simplify_budget`, `age_shift`, `genre_shift`) consume time (`revisionDaysLeft`) and cash (`TxCategory.development`).
- **Anti-exploit guarantees:** Uncertain outcome swings (revisions can occasionally hurt pacing), exponential diminishing returns (`0.72^revisionsCount`), and a hard cap (`maxRevisions = 6`).
- Supports `hireWriter`, `conductReading` (identifies weakest craft area), and `promoteToMovie` (greenlights real `MovieEntity` linked via `linkedMovieId`).

## Fictional Characters & Casting (`CreativeStudioSystem`)

- `StoryCharacter` tracks age range, role importance, personality, required acting skill, genre suitability, continuity notes, popularity, fan loyalty, merchandise demand, fatigue, regional popularity, and appearances.
- `runAudition()` computes audition, director fit, and chemistry scores.
- `castTalent()` binds actors to real movie/series productions via `TxCategory.talentFee` with idempotency keys (zero double billing) and cleanly releases prior actors on replacement casting.
- `updateCharacterFromReception()` adjusts popularity/loyalty/merch strictly from real release performance.

## Cinematic Universe Builder (`universe_system.dart`)

- `CinematicUniverse` holds attached franchises, locations, timelines (`main`, `prequel`, `alternate`, `reboot`), `UniversePhase` plans (budgets, target years, dependencies), and `StoryEvent` logs.
- `validateCrossoverRights()` enforces same-group ownership across all crossover franchises and characters before canonizing crossovers.
- `tickYearly()` computes continuity, saturation fatigue, audience satisfaction, and phase advancement.

## Staggered Episode-Level Series Production (`series_system.dart`)

- Individual episodes now transition `delivered = true` progressively as season production advances (rather than flipping all episodes delivered simultaneously at day 0).

## Game Publishing & Live-Service (`game_publishing_system.dart`)

- Adds `GamePublishingDeal` contracts (advances, rev shares, platform exclusivity), wishlist/preorder progression, alpha/beta-only early access preview revenue (distinct from full launch), post-launch DLC packs, and end-of-support remasters.

## Persistent Social Creators & Organic Trends (`social_trends_system.dart`)

- Persistent `SocialCreatorProfile` roster with partnership contracts (`TxCategory.socialCreatorPayouts`), loyalty drift, and migration to competing stronger platforms when out of contract.
- Organic `SocialTrend` topics generated strictly from real active movies and live games; bounded awareness lift (`-0.14..+0.16`) with zero unlimited free sister-company ads.

## Research Lab, Shared Audience & News Network

- `ResearchLabSystem`: Observable market data report returning downside/base/upside revenue, break-even gross, clashes, comps, and verdict — strictly no hidden future RNG or rivals' secrets.
- `SharedAudienceSystem`: Reduces regional theatrical/OTT attention headroom (`0.72..1.0`) based on live video game MAU and social platform engagement.
- `AnalyticsNewsSystem`: Records true monthly `AnalyticsSnapshot` history (`max 120`), emits deduped interactive `IndustryArticle` news separating confirmed items from rumors (`max 60`), and executes rule-abiding rival expansion into games.
