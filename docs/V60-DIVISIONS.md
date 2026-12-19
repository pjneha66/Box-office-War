# Box Office War v60 — New Operating Divisions

## 1. Game Development & Publishing (`GameStudioSystem`)

- **Era gate:** `BusinessLine.gameStudio` (Mobile Gaming era, `2010+`).
- **Studio tiers:** `indie` (`$2.5M`), `mobile` (`$6M`), `midSize` (`$18M`), `aaa` (`$60M`), max 6 studios per company.
- **Engines:** `inhouse`, `unity_like`, `unreal_like`, `proprietary` (cost multiplier vs quality bonus).
- **14 genres** (`action` through `casual`), **6 fictionalized platforms** (`android`, `ios`, `pc`, `console`, `handheld`, `cloud`), **4 monetization models** (`premium`, `freeToPlay`, `adSupported`, `subscription`).
- **Pipeline stages:** `concept` → `design` → `prototype` → `production` → `alpha` → `beta` → `qa` → `releasePrep` → `launched` / `liveOps` → `endOfSupport` (or `cancelled`).
- **Forecasting & guards:** `minBudgetM` rejects severely underfunded builds; concurrent project caps scale by tier (1 indie, 2 mobile, 3 mid/AAA); `forecast()` projects quality, units, revenue, server cost, and net before greenlighting.
- **Controls:** `expandStudio`, `upgradeTech`, `addMarketing`, `runQaPass`, `cancelProject`, `retireGame`.
- **Economics:** Monthly tick settles unit/MTX/subscription revenue, platform commissions, server hosting, studio payroll, and post-launch marketing strictly through `games` ledger categories.

## 2. Social Media Platforms (`SocialPlatformSystem`)

- **Era gate:** `BusinessLine.socialPlatform` (Social Video era, `2014+`).
- **Categories:** `shortVideo`, `longVideo`, `photo`, `microblog`, `community`, `liveStreaming`, `creatorSubscription`, `fanCommunity` (max 4 per company).
- **Build stages:** `concept` → `prototype` → `backend` → `mobileApp` → `recommendations` → `creatorTools` → `adTools` → `beta` → `launched` / `scaling`.
- **Capabilities:** Upgradable `infra` (1–10, caps reachable MAU), `moderation` (1–5), `recsys` (1–10), `adtech` (1–10), `creatorTools` (1–10).
- **Budgets & growth:** Monthly creator fund, marketing, and moderation budgets drive appeal, engagement minutes, retention, and churn. Regional expansion (`expandMarket`) is blocked until public launch.
- **Invariants:** `DAU <= MAU` is enforced during ticks and checked by `SaveValidator`; all ad, subscription, creator payout, infra, moderation, and product spend book through `social` ledger categories.

## 3. Cinema Exhibition Operations (`CinemaOpsSystem`)

- **Acquisition:** Delegates to `MaSystem.acquireCinemaChain` so exhibition chains transfer identically to standard M&A and initializes `CinemaOpsState`.
- **Operations:**
  - `addScreens`: Capex screen expansion bounded by regional market capacity.
  - `upgradePlf`: Converts regular screens to premium large format (higher average ticket).
  - `setPricing`: Adjusts `ticketPriceIndex` (`0.7–1.6x`) and `concessionSpendPerPatron` (`$0–$12`).
  - `performMaintenance`: Reduces `maintenanceBacklog` (`0–100`) to preserve attendance and opex efficiency.
- **Accounting:** Weekly settlement computes `filmShare = gross * (1 - market.studioRentalShare)` plus concessions minus opex & maintenance, keeping studio rental share and exhibitor share strictly disjoint (zero double-counting).
- **Legacy migration helper:** `createLegacyOwnedChain` converts legacy v48/v49 screen counts into full `CinemaChainEntity` objects.
