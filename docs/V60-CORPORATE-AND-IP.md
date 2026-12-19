# Box Office War v60 — Corporate Groups, Shared IP & Tech Eras

## Corporate Group & Subsidiaries (`CorporateSystem`)

Every subsidiary is a full `CompanyEntity` linked via `parentCompanyId` and `divisionId`, carrying its own ledger, debt, assets, and statements.

- `foundSubsidiary`: Incorporates a wholly-owned subsidiary for a `$1.5M` `otherOperating` fee plus balance-sheet `subsidiaryCapital` transfer.
- `injectCapital`: Moves cash from parent to subsidiary through `subsidiaryCapital` (balance-sheet only).
- `payDividendUp`: Transfers surplus cash above the debt-adjusted reserve (`$2M + 15% debt`) up to the parent via `dividend`.
- `sellSubsidiary`: Cash-conserving open-market divestiture to an independent active buyer (`acquisition` outflow on buyer, `divestiture` inflow on seller, ownership transfers to buyer).
- `consolidated`: Aggregates cash, debt, assets, liabilities, revenues, expenses, and per-division net P&L across the parent and active subsidiaries while eliminating `intercompanyLicense` and `intercompanyServices` flows from consolidated operating net.

## Shared IP Registry & Licensing (`IpRegistrySystem`)

`state.empire.ipAssets` maintains up to `180` registered IP records synchronized monthly (and on demand via `IpRegistrySystem.sync`):

- **Sources:** All `FranchiseEntity` records, released/grossing `MovieEntity` records (with age decay & critic scaling), multi-season `SeriesEntity` records, and live/revenue-generating `GameProject` records.
- **No fabricated value:** Every `commercialValueM` is derived strictly from recorded box office gross, ancillary revenue, series revenue/views, game lifetime revenue/MAU, scores, and fanbase.
- **Preservation:** Sync preserves `protectedAsset`, `licensingDeals`, `licensingRevenueM`, and `createdDay`. Player-group, protected, licensed, and franchise assets are never evicted by the cap.
- **Protection & licensing:** `setProtected` blocks external third-party licensing while still permitting same-group transfers.
  - Same corporate group → both sides book `TxCategory.intercompanyLicense` (eliminated in `CorporateSystem.consolidated`).
  - Independent third party → cash-conserving bookings using `ipLicensingIn` / `gameDevelopment` / `socialProduct` / `ottContentLicenseIn` (licensee) and `gameLicensingOut` / `socialLicensing` / `catalogLicensingOut` (licensor).

## Technological Era Progression (`EraSystem`)

| Era | Year | Key Business Lines |
| --- | --- | --- |
| Traditional Cinema | 1900 | `movieStudio`, `cinemaChain` |
| Home Video Era | 1980 | `homeVideo` |
| Digital Distribution | 1995 | `animationStudio` |
| Online Subscriptions | 2007 | `ottPlatform` |
| Mobile Gaming | 2010 | `gameStudio`, `gamePublisher` |
| Social Video | 2014 | `socialPlatform` |
| Premium Streaming | 2019 | — |
| Creator Economy | 2023 | `creatorAgency`, `ipLicensing` |
| Advanced Entertainment Tech | 2032 | All lines |

Sandbox mode or `state.empire.sandboxUnlockAll` opens every era immediately. Standard careers progress with the simulated calendar and may explicitly advance via `EraSystem.unlockEra`.
