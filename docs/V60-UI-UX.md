# Box Office War v60 — Flutter UI & UX Design

## Navigation Architecture

To keep phone portrait navigation comfortable at `320px`, `360px`, `390px`, and `412px` widths, the bottom `NavigationBar` retains **5 destinations**: `Home`, `Movies`, `OTT`, `Market`, `Company`. Tablet/landscape (`>=720px`) continues switching to `NavigationRail`.

The v60 Entertainment Empire experience integrates cleanly through:

- **`HomeTab` Command Strip:** Displays current `TechEra`, active game studio / social platform counts, pending CEO approvals count, and Emergency Stop alert state. Tapping jumps directly to `Company -> Empire`.
- **`CompanyTab` `Empire` Sub-Tab (index 1):** Mounts `EmpireHubView` (`['Finance', 'Empire', 'Expansions', 'Awards', 'Saves', 'Guide', 'Settings']`). `AppShell` shortcuts are updated accordingly (`studio -> 2`, `settings -> 6`), and `_navNonce` guarantees deep-link jumps switch cleanly.

## Modular Screens (`mobile/lib/ui/empire/`)

| File | Views | Key Capabilities |
| --- | --- | --- |
| `empire_hub.dart` | `EmpireHubView` | Horizontal `SubTabRail`, Tech Era & Emergency Stop banner, consolidated KPI grid, pending approvals queue, quick-launch links, executive reports |
| `assistant_views.dart` | `AssistantsView` | 8-role selector, enable switch, Manual/Advisory/Autonomous chips, primary/secondary objectives, custom task dialog + quick presets, spending limits dialog, restriction filter chips, approval threshold slider, measurable goal progress bars, decision log |
| `divisions_views.dart` | `GameStudiosView`, `SocialPlatformsView`, `CinemaOpsView` | Era-lock notices, studio founding/expansion/tech upgrades, game greenlight wizard with live forecast, QA/marketing/cancel/retire; social founding, 5 capability upgrades, market expansion; cinema acquisition, screen buildout, PLF conversion, pricing slider, maintenance repair |
| `corporate_ip_views.dart` | `CorporateGroupView`, `IpAndErasView` | Eliminated consolidated P&L & division breakdown, subsidiary founding/capital injection/dividends/sale; era unlocks, shared IP registry sync & protection toggles |

## Phone-First & Theme Compliance

- Reuses `PanelCard`, `KpiTile`, `SubTabRail`, `ActionButton`, `SectionHeader`, `StatChip`, and `showFeedback` from `common_widgets.dart`.
- All touch targets honor `>=44dp` sizing; rows use `Expanded` / `Wrap` to prevent horizontal overflow on `320px` screens.
- Uses `context.bow` tokens (`BowColors.dark` and `BowColors.light`) for consistent contrast across both themes.
- Intermediate slider drags invoke `notifyUiOnly()` and commit via `perform(...)` on `onChangeEnd` to avoid disk-write stalls.
- `mobile/lib/ui/start/start_screen.dart` and `company_tab.dart` version/import labels updated to `v60`.
