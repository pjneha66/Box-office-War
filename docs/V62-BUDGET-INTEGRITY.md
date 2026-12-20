# Box Office War v62.0.0 — Budget, Commitment & Approval Integrity

## 1. Unified Paying-Entity Liquidity Hierarchy

All automated spending and manual CEO approval execution pass through `AssistantBudgetEngine` + `AssistantGovernance`:

1. **Emergency Stop** — Halts all new commitments immediately.
2. **Entity Mode & Permission Gate** — `AssistantGovernance.checkEntityAndPermission(...)` validates entity mode (`off`/`manual`/`advisory`/`autonomous`) and granular permission key.
3. **Role & Entity Spending Caps** — Enforces daily, weekly, monthly, annual, and per-transaction caps (`AssistantLimits`).
4. **Actual Paying Company Liquidity** — Evaluates `freeCashForCompanyM(state, payerCompanyId)` rather than unsegregated group totals.
5. **Protected Reserves** — Subtracts `minCashReserveM`, `emergencyLiquidityM`, `playerReservedCashM`, active budget reservations, and open project commitments.

Spending nothing remains a valid outcome whenever a candidate fails risk, affordability, or permission checks.

## 2. Open Project Commitments (Movies + Series)

Previously (`v61`), `existingCommitmentsM()` subtracted `m.totalCostM` (which included expensed marketing) instead of production spend `m.spentM`, and `AssistantBudgetEngine.companyOpenProjectCommitmentsM()` omitted active `SeriesEntity` seasons.

In `v62`:
- Active movies reserve `(m.budgetM - m.spentM).clamp(0.0, m.budgetM)`.
- Active `SeriesEntity` seasons reserve `(sn.totalBudgetM - sn.spentM).clamp(0.0, sn.totalBudgetM)`.
- Ongoing recurring monthly obligations (`recurringMonthlyM`) are checked alongside immediate upfront cash (`costM`) and remaining commitments (`commitmentM`).
- Each reservation uses a unique `actionKey` so the same obligation is never double-counted.

## 3. Approval Request Persistence & Revalidation

`AssistantApproval` now persists the full transaction contract across JSON export, save/reload, and schema migration:

| Field | Purpose |
|---|---|
| `costM` | Immediate upfront disbursement |
| `commitmentM` | Remaining non-immediate project/contract commitment |
| `recurringMonthlyM` | Ongoing monthly operating obligation |
| `requiredReserveM` | Cash reserve floor that must remain intact post-commit |
| `maxAuthorizedCostM` | Hard ceiling preventing cost-drift overrun at execution |
| `payerCompanyId` | Exact paying company ledger ID |
| `entityKey` | Exact business entity authorized (e.g. `ott:3`, `game_studio:2`) |
| `permissionKey` | Required `AssistantPermission` key |
| `expiresDay` | Expiry deadline enforced on approval |

When `AssistantSystem.approve(state, approvalId)` runs:
1. Rejects expired or non-pending requests.
2. Re-runs `AssistantGovernance.checkEntityAndPermission(...)` — if the player turned that business `OFF`, revoked the permission, or hit Emergency Stop *after* the request was created, approval is blocked!
3. Re-runs `AssistantBudgetEngine.checkAffordability(...)` using the persisted `commitmentM`, `recurringMonthlyM`, `requiredReserveM`, and `payerCompanyId`.
4. Rejects execution if actual cost would exceed `maxAuthorizedCostM`.

## 4. Save Migration Policy (`v60`/`v61` → `v62`)

- `WorldState.currentSchemaVersion` is bumped to **`62`** (persisted under `'v62'`).
- `SaveMigrations.loadOrMigrate(...)` accepts all prior editions (`web-v48.4`, `native-v49`, `v50`, `v51`, `v51.1`, `v52`, `v52.1`, `v60`, `v61`).
- New `v62` governance permissions (`entityAllowedPermissions`, `entityDeniedPermissions`, `entityModes`) initialize **empty**, so **no new autonomous authority is ever auto-enabled on migrated saves**.
- Existing `OFF`, `Manual`, `Advisory`, and `Autonomous` modes and saved financial ledgers are preserved untouched.
- `SaveValidator` checks that all `ContentProposal` budgets and `AssistantApproval` costs/commitments are finite and non-negative.

## 5. Exact Loan Repayment Integrity

`FinanceSystem.repayLoan(state, companyId: ..., amountM: ..., loanId: ...)` now accepts an explicit `loanId`. When the Finance assistant chooses the highest-APR loan, it passes `loanId: loan.id`, eliminating the v61 mismatch where repayment drained loans in list order instead of the chosen high-interest instrument.
