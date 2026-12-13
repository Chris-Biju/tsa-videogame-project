# TSA Game 2026 - Project Handoff Guide

This guide describes the Godot project as it is implemented now. It is intended
to help a new developer or coding assistant find the source of truth, understand
how the scenes connect, and add unfinished features without duplicating game
rules in the UI.

## 1. Quick orientation

- Open [`project.godot`](./project.godot) in Godot. It sets
  [`scenes/main.tscn`](./scenes/main.tscn) as the startup scene.
- The project is configured for Godot 4.7, a 1280x720 viewport, canvas-item
  stretching, Forward+ rendering, and Jolt 3D physics. The current gameplay is
  primarily 2D Control-based UI; no 3D gameplay system is wired up.
- [`scripts/ContentDB.gd`](./scripts/ContentDB.gd) is the catalog of definitions
  and balance values. [`scripts/game_state.gd`](./scripts/game_state.gd) is the
  runtime playthrough and the authority for game rules.
- [`INTEGRATION.md`](./INTEGRATION.md) is the short wiring reference. This file
  expands it with the scene/script inventory, implemented behavior, and known
  gaps.
- There are no automated test files, save/load system, export presets, or
  external runtime dependencies in the tracked project.

The game is a colony-management prototype. A player chooses a leader class,
manages a 5x4 flat colony map, places priced buildings, watches resources and
morale, resolves a weekly Risium quota, accepts a subset of villager quests,
and handles a small set of weekly events. Some UI and catalog content describes
systems that have not been implemented yet; those are listed in section 5.

## 2. Project structure

```text
tsa-26-27-videogame/
|-- project.godot                 Godot settings, startup scene, autoloads
|-- INTEGRATION.md                Short architecture and integration rules
|-- PROJECT_GUIDE.md              This detailed handoff
|-- scripts/
|   |-- ContentDB.gd               Static content and balance definitions
|   `-- game_state.gd              Runtime state and game rules
|-- scenes/
|   |-- main.tscn                  Startup wrapper
|   |-- GameRoot.tscn              Persistent screen and popup host
|   |-- game_root.gd               Scene flow and weekly popup sequence
|   |-- screen_manager.gd          Full-screen navigation
|   |-- notification_layer.gd      Queued short notifications
|   |-- TechScreen.tscn / tech_screen.gd
|   `-- ui/
|       `-- ResourceReport.tscn / resource_report.gd
|-- *.tscn                         Colony, character, quest and event UI scenes
`-- *.gd                           Controllers and display helpers for those scenes
```

The old `tsa-game-2026/` and `tsa-game-2026-(4.6)/` paths are not tracked
source projects in this repository; any local `.godot` contents there are
generated editor caches. Treat `tsa-26-27-videogame/project.godot` as the
project to open.

### Runtime ownership and data flow

`project.godot` registers two autoloads:

1. **`ContentDB`** provides definitions: resources, characters, buildings,
   quest templates and dialogue, events, technologies, player classes, map
   dimensions, and numerical tuning values. Runtime code should read/copy
   definitions rather than mutate them.
2. **`GameState`** owns the current playthrough: resources, week, leader, XP,
   buildings, research, quests, events, and reports. It validates requests,
   applies changes, and emits `state_changed` and
   `notification_requested` (plus `level_up` when appropriate).

Screens render `GameState` and call its request methods. They do not update
resources, buildings, or quests themselves, and they do not navigate directly
to one another. A mutation emits `state_changed`; visible screens redraw from
the current state. Failed requests use a reason string or a notification.

```text
project.godot
  `-- main.tscn
       `-- GameRoot
            |-- ScreenManager -- character select / colony / quests / research
            |-- ModalLayer ---- resource report / event / dialogue / level-up
            `-- NotificationLayer

UI request -> GameState validation + mutation -> state_changed -> UI refresh
                                          `----> notification_requested -> toast
```

### Startup and main play loop

1. `main.tscn` instances `GameRoot.tscn`.
2. `game_root.gd` connects the screen, state-notification, and modal signals,
   then shows `character_select`.
3. Character confirmation calls `GameState.start_new_game(class_id)`, shows
   the colony screen, and offers the first eligible villager quest.
4. On **End Week**, GameRoot checks `get_week_block_reason()` and calls
   `GameState.advance_week()`. It shows the resulting resource report, then the
   current event (if any), and then offers another eligible villager quest.
5. From the colony, Quests and Research navigate to their full-screen scenes;
   their Back buttons return to Colony. The event banner opens the current
   event outside the end-of-week sequence.

`ScreenManager` currently recognizes `character_select`, `colony`, `quests`,
and `tech`. To add a full-screen view, register its PackedScene in
`scenes/screen_manager.gd` and have the screen emit
`navigate_requested(screen_name)`. Modal popups belong in `GameRoot.tscn`'s
`ModalLayer` and are wired by `game_root.gd`; avoid adding duplicate editor
connections for signals already connected there.

### Weekly resolution order

`GameState.advance_week()` resolves the current week in this order:

1. Add operational building production and Empire supply. An active
   `pause_external_delivery` event suppresses only its specified resource.
2. Pay weekly upkeep; shortages reduce morale, and resources cannot go below 0.
3. Deliver or fail the current Risium quota and apply its reward/penalty.
4. Fail accepted villager quests whose deadline has expired.
5. Increment the week. If the time limit is not over, add the next quota, roll
   and immediately apply the next event, then publish the report and refresh
   the UI.

An event rolled for the next week is therefore already reflected in colony
state before that week's production is resolved. Events are randomly selected
and only the immediately previous event is excluded.

## 3. Scene inventory

The `.tscn` files define node trees and layout; attached `.gd` scripts implement
behavior. "Standalone" means the script contains an F6 preview path for
testing; it does not mean the scene is a normal startup entry point.

| Scene | Role and current behavior |
|---|---|
| [`scenes/main.tscn`](./scenes/main.tscn) | Minimal startup wrapper that instances `GameRoot`. No game logic. |
| [`scenes/GameRoot.tscn`](./scenes/GameRoot.tscn) | Persistent `Control` root. Hosts `ScreenManager`, a `ModalLayer` containing `ResourceReport`, `WeeklyEvents`, `QuestConversation`, and `LevelUpPopup`, and the `NotificationLayer`. |
| [`character_select_screen.tscn`](./character_select_screen.tscn) | Four leader cards (Engineer, Scientist, Diplomat, Commander), a generated description area, and a confirm button. Card selection/confirmation is handled by its script. |
| [`colony_screen.tscn`](./colony_screen.tscn) | Colony layout: `TopBar`, map, tile details/actions, Quests/Research navigation, End Week, event banner, and overlaid `BuildMenu`. |
| [`ColonyMap.tscn`](./ColonyMap.tscn) | A `GridContainer` populated at runtime with 20 `ColonyTile` instances. |
| [`ColonyTile.tscn`](./ColonyTile.tscn) | One clickable 128x128 tile with terrain, building, condition, selection, and click-area nodes. Terrain currently uses the project icon. |
| [`Building.tscn`](./Building.tscn) | Building visual placed over a tile. Has a texture rect and text label; current building art is not supplied, so names/status carry the visual. |
| [`ColonyPanel.tscn`](./ColonyPanel.tscn) | Selected-tile details with Build and Repair buttons. |
| [`BuildMenu.tscn`](./BuildMenu.tscn) | Modal-style dimmed panel; its script creates category headers and building buttons from `ContentDB`. |
| [`top_bar.tscn`](./top_bar.tscn) | Progress bar and labels for week, level/XP, resources, population/housing, morale, and warning. |
| [`quest_screen.tscn`](./quest_screen.tscn) | Quest list and details/action panel for active quests and up to five recent finished quests. |
| [`quest_conversation.tscn`](./quest_conversation.tscn) | Dialogue/quest offer modal with speaker, text, summary, Accept, and Decline controls. |
| [`scenes/TechScreen.tscn`](./scenes/TechScreen.tscn) | Research list and detail/action panel. Research entries are shown, but all current entries have TBD costs. |
| [`weekly_events.tscn`](./weekly_events.tscn) | Event title, description, effect/result, and Continue modal. |
| [`scenes/ui/ResourceReport.tscn`](./scenes/ui/ResourceReport.tscn) | End-of-week report modal populated from `advance_week()` output. |
| [`level_up_popup.tscn`](./level_up_popup.tscn) | Level-up modal displaying level and a class bonus label; the displayed bonus is not yet a gameplay modifier. |
| [`scenes/ui.tscn`](./scenes/ui.tscn) | Empty `Node2D` scene; currently unused. |

## 4. Script inventory

| Script | Responsibility and implemented behavior |
|---|---|
| [`scripts/ContentDB.gd`](./scripts/ContentDB.gd) | Autoloaded static catalog and helper lookups/formatters. Defines 9 resource IDs, character definitions, building data, terrain-action data, 19 villager quest templates and dialogue, 5 weekly events, 3 placeholder technologies, 4 leader classes, map dimensions, starting resources, weekly supply/upkeep, XP, quota and repair tuning. `cost_tbd` and `null` values are intentional incomplete content. |
| [`scripts/game_state.gd`](./scripts/game_state.gd) | Autoloaded runtime state and rules. Starts/reset games, tracks resources and buildings, validates placement/repair/research/quest requests, resolves weeks/events/quotas/deadlines, awards XP and emits UI signals. This is the source of truth for gameplay mutations. |
| [`scenes/game_root.gd`](./scenes/game_root.gd) | Connects screen and modal signals; sequences character selection, colony entry, report/event/quest popups, game-over messaging, and notifications. |
| [`scenes/screen_manager.gd`](./scenes/screen_manager.gd) | Maps screen IDs to scenes, instantiates one full-screen scene at a time, and forwards `navigate_requested`. |
| [`scenes/notification_layer.gd`](./scenes/notification_layer.gd) | Displays queued `GameState.notify()` messages for 2.5 seconds each. |
| [`scenes/tech_screen.gd`](./scenes/tech_screen.gd) | Builds the technology list from `ContentDB`, shows cost/unlocks/block reason, and requests research from `GameState`. Includes standalone preview initialization. |
| [`scenes/ui/resource_report.gd`](./scenes/ui/resource_report.gd) | Formats the report dictionary into week and bullet lines, then emits `closed` when continued. |
| [`character_select_screen.gd`](./character_select_screen.gd) | Populates leader cards from `PLAYER_CLASSES`, shows starting perk/bonus/stats, manages selection, and emits `character_confirmed`. |
| [`colony_screen.gd`](./colony_screen.gd) | Coordinates map selection, tile panel, build/repair requests, navigation, event details, end-week request, and state-driven refresh. Includes standalone preview initialization. |
| [`colony_map.gd`](./colony_map.gd) | Builds the 5x4 tile grid, refreshes each cell from `GameState`, tracks selection, and emits the selected coordinates. |
| [`colony_tile.gd`](./colony_tile.gd) | Displays a tile's terrain/building/status and emits selection on click. Creates/removes a `Building` visual; game data remains in GameState. |
| [`building.gd`](./building.gd) | Displays building name and operational/damaged/unstable tint/status. It is a view, not a building data owner. |
| [`colony_panel.gd`](./colony_panel.gd) | Displays selected tile/building details, repair cost, and action availability. Its static `describe_building()` helper is reused by BuildMenu. |
| [`build_menu.gd`](./build_menu.gd) | Lists all catalog buildings by category, shows cost/effects and placement-block reasons, then emits the selected building ID. Actual placement is requested by ColonyScreen. |
| [`top_bar.gd`](./top_bar.gd) | Maps the status dictionary to the progress, week, level, resource, population/housing, morale, and warning labels. |
| [`quest_screen.gd`](./quest_screen.gd) | Renders active and recent quests, their deadline/progress/status, and available hand-in action; asks GameState to complete a quest. Includes standalone preview initialization. |
| [`quest_conversation.gd`](./quest_conversation.gd) | Plays quest-specific dialogue from ContentDB and emits the selected quest on Accept/Decline. If run directly with F6, starts a random sample conversation. |
| [`weekly_events.gd`](./weekly_events.gd) | Displays a supplied event and emits Continue. If run directly with F6, selects a random event for preview. |
| [`level_up_popup.gd`](./level_up_popup.gd) | Listens to `GameState.level_up`, displays the level and named percentage bonus, and hides on Continue. |

Support files:

- [`icon.svg`](./icon.svg) is the project icon and a temporary image used for
  terrain/portraits. `icon.svg.import` is Godot import metadata.
- `.uid` files are Godot script/resource identifiers; keep them paired with
  their source resource and let Godot manage them.
- `.godot/` and imported caches are generated/editor-local data and are ignored
  by Git. `.gitignore`, `.gitattributes`, and `.editorconfig` hold repository
  hygiene and text-formatting rules.

## 5. What is implemented, and what is not

### Working gameplay rules

- **New game:** starts at week 1 of 52, population 1000, morale 100, and 5 of
  each listed resource. Leader starting bonuses are added. The map has 5
  columns x 4 rows; all tiles currently report `Flat`.
- **Building:** the menu lists catalog definitions. Placement checks valid
  building ID, designed cost, required tech, map bounds, occupancy, and
  affordability. Successful builds spend resources, add an operational
  instance, apply any one-time morale change, track build quests, award 5 XP,
  notify, and refresh. Available priced buildings are the five housing
  definitions and four shops. Other catalog buildings have TBD costs and are
  blocked.
- **Repair:** damaged/unstable buildings can be repaired for 50% of their
  defined build cost, rounded up per resource. Repair restores operational
  status. Operational buildings cannot be repaired.
- **Production and upkeep:** operational buildings add `output_per_week` as
  Kristals and `production_per_week` to their configured resource. The
  skyscraper has 100 weekly Kristal output. All colonies also receive the
  catalog's weekly outside supply and pay Oxygen upkeep. An Oxygen shortage
  reduces morale by 10; resource totals do not go below zero.
- **Quota:** a quota is created each week. It requires `3 + 2 * (week - 1)`
  Risium, is delivered automatically at the end of the week, and grants the
  configured success reward or failure penalty.
- **Villager quests:** only `build`, `deliver`, and `spend_resources` objective
  types are offerable. Build quests need an existing target with a designed
  cost; building the target tracks progress and can complete the quest.
  Deliver/spend quests can be handed in when affordable and consume the inputs.
  Successful quests apply configured effects and award 25 XP; failed quests
  apply the configured morale penalty. Fresh quests are preferred over
  previously finished quests.
- **Research:** UI, state tracking, unlock checks, and cost handling exist.
  Research awards 15 XP. Currently every technology has `cost_tbd: true`, so
  no research can be completed and its gated buildings remain locked.
- **Events:** oxygen shipment delay suppresses outside Oxygen for its affected
  week; harvester instability and dust damage can mark an operational building
  unstable/damaged; repair restores it. A discovered deposit currently only
  displays text. Worker disruption reads `morale_change`, but the current
  event definition omits that value, so it currently changes morale by zero.
- **XP/leader:** XP thresholds are `100 * current level`. Each level increments
  the selected class's primary stat and opens the level-up popup. The
  class-specific `level_bonus` is displayed but has no applied gameplay effect.
- **UI feedback:** GameState notifications are queued and shown one at a time;
  screens refresh from the shared state signal.

### Known incomplete or placeholder systems

- No save/load, settings, title/menu flow, multiplayer, or automated test
  suite is present. Starting a new game resets the in-memory playthrough.
- Terraform actions exist only as catalog data. There is no action UI or rule
  implementation; `terraform_progress` currently remains at its initial 0.
- Terrain is uniformly Flat. Resource deposits, placement restrictions by
  location, and the `discover_deposit` event's deposit effect are not
  implemented.
- Several building definitions have TBD costs/outputs: storage, factory, bank,
  park, garden, resource harvesters, atmosphere pumps, and CO2 factory.
  Storage capacity, loans, expeditions, food, and building-specific production
  beyond the implemented generic output fields are not simulated.
- Many quest templates intentionally use unsupported objectives (investigate,
  compound, choice, expedition, loan, terraform, etc.). They are not offered.
  `breathing_tax` and location-specific intent are not currently validated;
  quest completion only supports the three objective types listed above.
- Character art and building art are not present; placeholder icon/color/text
  visuals are used. The condition icon node is only toggled by state.
- Housing capacity is displayed but does not limit population. Population is
  initialized and can be affected by generic effects, but no workforce,
  housing, food, or population simulation currently consumes it.
- The progress bar is wired to `terraform_progress`, but no implemented rule
  advances it.

Treat quest descriptions, event descriptions, and catalog data as design
intent, not proof that their gameplay has been implemented. For the actual
behavior, check the corresponding `GameState` method and the caller.

## 6. Recommended workflow for adding a feature

Use the existing state -> request -> refresh pattern. Keep balance/content
separate from mutation rules and presentation.

1. **Choose the owner.** Add reusable definitions and tunable numbers to
   `ContentDB`; add per-playthrough fields and rules to `GameState`. Do not
   put costs or objective rules only in a screen script.
2. **Define the runtime contract.** Add a `GameState` query for displayable
   status/block reasons and a request method for mutations. Validate all
   preconditions in GameState, return a success result where useful, and
   notify the player on rejected requests. Mutations should emit
   `state_changed`.
3. **Connect the UI.** Build or update the `.tscn` layout and its controller.
   The UI reads state, disables invalid actions with the same block reason,
   and calls the GameState request. It should not directly mutate state or
   depend on another screen's node tree.
4. **Wire navigation and overlays.** Register new full screens in
   `scenes/screen_manager.gd`. For modal flows, add the scene under
   `GameRoot.tscn`'s `ModalLayer` and connect it in `game_root.gd`. Keep the
   screen's navigation event as `navigate_requested`.
5. **Handle content-driven systems end to end.** For a new quest objective,
   implement objective checks, progress, completion/expiry effects, UI
   affordances, and sample content before adding its type to
   `SUPPORTED_QUEST_TYPES`. For a new event `effect_type`, add its behavior in
   `GameState._apply_event()` and return a player-facing result. For new
   building fields, make sure production, display, and placement validation
   all use the same definition.
6. **Exercise the flow.** Use F5 for the full game. The Colony, Quest, Tech,
   QuestConversation, and WeeklyEvents scenes include F6 preview behavior.
   Check both the successful path and invalid/insufficient-resource paths;
   verify that resources, reports, deadlines, notifications, and all open
   screens agree after `state_changed`.
7. **Update the handoff.** Revise this guide and `INTEGRATION.md` when the
   ownership rules, scene flow, or implemented feature status changes. There
   are currently no automated tests, so add focused tests when introducing
   rules that can regress.

For reference, the existing request methods include `try_place_building()`,
`try_repair_building()`, `try_research()`, `accept_quest()`,
`try_complete_quest()`, `add_xp()`, and `advance_week()`. The scene integration
rules are also summarized in [`INTEGRATION.md`](./INTEGRATION.md).
