# Box Office War v60 — Save Format, Migration & Safety Invariants

## Schema Version

- `WorldState.currentSchemaVersion` is **`60`**.
- All v60 expansion state serializes under the single additive key `'emp'` (`EmpireState.toJson()`), alongside additive `CompanyEntity` fields `parentCompanyId` and `divisionId`.
- `SaveEnvelope` continues placing `"v"` near the start of the payload and verifies checksums on load.

## Migration Matrix

| Source Schema | Source Edition | Upgrade Behavior |
| --- | --- | --- |
| `v: 1` (flat studio) | Native v49.0.0 | Migrates to v60; creates OTT platform if streamer level > 0; assistants default OFF |
| `v: 1..15` (`studio` map) | Web v48.4.0 | Sanitizes NaN/Inf, re-indexes collisions, migrates to v60; assistants default OFF |
| `v: 50..51` | v50 / v51 | Migrates legacy slots + defaults v60 `EmpireState` (assistants OFF) |
| `v: 52` | v51.1 | Adds v52 cohorts/contracts + v60 `EmpireState` (assistants OFF) |
| `v: 53` | v52.0 | Additive v52.1 defaults + v60 `EmpireState` (note: reports `sourceEdition: 'v52'` for backward test compatibility) |
| `v: 54..59` | v52.1 | Upgrades cleanly to v60 with migration report noting assistants default OFF |
| `v: 60` | Native v60 | Loads natively without migration warning |

## `SaveValidator` Invariants (v60 additions)

In addition to existing cash, debt, movie, OTT watch-hour, attention budget, talent contract, and exclusive license checks, `SaveValidator.validate` verifies:

- **Game studios:** `staff > 0`, finite `reputation`, finite non-negative `totalRevenueM`.
- **Game projects:** finite non-negative `budgetM` and `spentM`, `bugLevel` in `0..100`, finite `qualityOverall`.
- **Social platforms:** finite non-negative `mauM` / `dauM`, `dauM <= mauM + 0.05` (when `mauM > 0`), `churnMonthly` in `0..1`, finite non-negative `totalRevenueM`.
- **Cinema ops:** `ticketPriceIndex` in `0.5..2.0`, `maintenanceBacklog` in `0..100`.
- **Assistants:** finite non-negative `spentTodayM`, `spentWeekM`, `spentMonthM`, `spentYearM`.
- **IP registry:** finite non-negative `commercialValueM` and `licensingRevenueM`.

## Determinism & Ledger Integrity

- Every simulation tick advances strictly one day at a time (`WorldSimulation.advanceDay`) with zero wall-clock `DateTime.now()` writes.
- Every v60 monetary mutation routes through `CompanyLedger.earn` / `spend` with deterministic `idempotencyKey` strings.
- Intercompany transfers book strictly through balance-sheet categories (`intercompanyLicense`, `intercompanyServices`, `subsidiaryCapital`) and are excluded from consolidated operating net.
