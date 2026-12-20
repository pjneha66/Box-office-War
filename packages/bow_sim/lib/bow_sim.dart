/// Public API barrel for the pure Dart Box Office War v50 simulation engine.
/// Zero Flutter imports — safe for CLI tools, Dart VM tests, isolates, and Flutter UI.
library bow_sim;

// Core
export 'src/core/calendar.dart';
export 'src/core/ids.dart';
export 'src/core/ledger.dart';
export 'src/core/math_utils.dart';
export 'src/core/result.dart';
export 'src/core/rng.dart';

// Data
export 'src/data/content_data.dart';
export 'src/data/markets_data.dart';
export 'src/data/name_pools.dart';
export 'src/data/world_seed.dart';

// Models
export 'src/models/company.dart';
export 'src/models/content_lifecycle_models.dart';
export 'src/models/enums.dart';
export 'src/models/empire_models.dart';
export 'src/models/events_awards.dart';
export 'src/models/finance.dart';
export 'src/models/franchise.dart';
export 'src/models/movie.dart';
export 'src/models/ott.dart';
export 'src/models/rights.dart';
export 'src/models/series.dart';
export 'src/models/talent.dart';
export 'src/models/v51_models.dart';
export 'src/models/v52_models.dart';
export 'src/models/v61_models.dart';
export 'src/models/v62_models.dart';
export 'src/models/v70_models.dart';
export 'src/models/world_state.dart';

// Pure rule modules
export 'src/systems/rules_box_office.dart';
export 'src/systems/rules_finance.dart';
export 'src/systems/rules_ott.dart';

// Simulation systems
export 'src/systems/box_office_system.dart';
export 'src/systems/charts_system.dart';
export 'src/systems/content_lifecycle_system.dart';
export 'src/systems/finance_system.dart';
export 'src/systems/franchise_system.dart';
export 'src/systems/gameplay_systems.dart';
export 'src/systems/ma_system.dart';
export 'src/systems/marketing_system.dart';
export 'src/systems/movie_system.dart';
export 'src/systems/ott_system.dart';
export 'src/systems/rights_system.dart';
export 'src/systems/rival_ai_system.dart';
export 'src/systems/series_system.dart';
export 'src/systems/audience_cohort_system.dart';
export 'src/systems/marketing_campaign_system.dart';
export 'src/systems/strategic_rival_system.dart';
export 'src/systems/talent_negotiation_system.dart';
export 'src/systems/talent_events_awards_system.dart';
export 'src/systems/windows_synergy_system.dart';
export 'src/systems/analytics_news_system.dart';
export 'src/systems/assistant_budget_engine.dart';
export 'src/systems/assistant_intelligence.dart';
export 'src/systems/assistant_system.dart';
export 'src/systems/cinema_ops_system.dart';
export 'src/systems/corporate_system.dart';
export 'src/systems/creative_studio_system.dart';
export 'src/systems/era_system.dart';
export 'src/systems/game_publishing_system.dart';
export 'src/systems/game_studio_system.dart';
export 'src/systems/ip_registry_system.dart';
export 'src/systems/research_lab_system.dart';
export 'src/systems/shared_audience_system.dart';
export 'src/systems/social_platform_system.dart';
export 'src/systems/social_trends_system.dart';
export 'src/systems/streaming_empire_system.dart';
export 'src/systems/universe_system.dart';
export 'src/systems/world_factory.dart';
export 'src/systems/world_simulation.dart';

// Persistence & Migrations
export 'src/persistence/save_migrations.dart';
export 'src/persistence/save_repository.dart';
export 'src/persistence/save_schema.dart';
export 'src/persistence/save_validator.dart';
