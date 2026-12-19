# Box Office War v60 — Autonomous Executive Assistants

`AssistantSystem` (`packages/bow_sim/lib/src/systems/assistant_system.dart`) introduces eight persistent, opt-in executive assistants covering every division of the company:

1. `movieStudio` — Movie Studio Assistant
2. `ott` — OTT Executive Assistant
3. `gameStudio` — Game Studio Assistant
4. `social` — Social Platform Assistant
5. `cinema` — Cinema Management Assistant
6. `marketing` — Marketing Assistant
7. `finance` — Finance Assistant
8. `strategy` — Corporate Strategy Assistant

## Safety-First Defaults

- **OFF by default:** Every assistant initializes with `enabled = false` and `mode = AssistantMode.manual`.
- **Migrated saves stay manual:** Upgrading a v50–v52.1 save never enables autonomous actions.
- **No silent autonomy:** Calling `setEnabled(state, role, true)` when mode is `manual` transitions to `AssistantMode.advisory` — never directly to `autonomous`.
- **Emergency Stop:** `AssistantSystem.setEmergencyStop(state, true)` halts all autonomous execution immediately across every role while letting existing contracts and scheduled obligations settle normally.

## Operating Modes

| Mode | Behavior | Spending |
| --- | --- | --- |
| `manual` | Inactive; player runs everything | `$0` |
| `advisory` | Evaluates candidates and logs recommendations only | `$0` |
| `autonomous` | Executes qualifying actions inside limits, cash reserves, restrictions, and approval policy | Bounded |

## Budget & Governance Controls

Each `AssistantProfile` enforces:

- Rolling spend caps (`dailyLimitM`, `weeklyLimitM`, `monthlyLimitM`, `annualLimitM`)
- Single-action ceiling (`maxTransactionM`) and project cap (`maxProjectBudgetM`)
- Mandatory cash floor (`minCashReserveM`) protecting operations
- Maximum authorized debt (`maxAuthorizedDebtM`) and active project cap (`maxActiveProjects`)
- Approval threshold (`approvalThresholdM`) and per-category gates (`AssistantApprovalPolicy`: large productions, acquisitions, loans, equity issuance, exclusive talent, series renewals, price changes, market expansion, layoffs, major licensing)
- Named policy restrictions (`AssistantSystem.restrictionIds`), e.g. `no_new_debt`, `no_equity`, `no_acquisitions`, `protect_franchises`, `no_sell_ip`, `no_layoffs`, `no_price_above_market`

Actions blocked by policy or awaiting CEO sign-off queue inside `state.empire.approvals`, resolvable via `AssistantSystem.approve` / `AssistantSystem.reject`.

## Custom Tasks & Preset Goals

`AssistantSystem.translateTask` parses natural-language player directives into measurable `AssistantGoal` records (target metric, baseline `startValue`, `targetValue`, `deadlineDay`) and rejects vague unparseable strings with a clear failure message. Quick presets are exposed via `AssistantSystem.presetsFor(role)`, and live progress is tracked via `AssistantSystem.objectiveProgress(state, profile)`.

## Observability

- Bounded decision log per role (`maxDecisionsPerRole = 60`)
- Pending approval queue (`maxApprovals = 14`)
- Weekly & monthly `ExecutiveReport` summaries (`maxReports = 14`)
