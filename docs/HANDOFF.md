# Pass The Game handoff

Handoff snapshot: **December 1, 2026**, at the end of rmurrish's second turn, built
with Claude Sonnet 5.5. Earlier handoffs are kept in [`docs/handoffs/`](handoffs/):
[Nov 16, cee.wtf](handoffs/2026-11-16-cee.wtf.md) (the hall, prism connector and card
game in depth), [Nov 17, tesseract](handoffs/2026-11-17-tesseract.md) (saves and
tooling) and [Nov 22, eternaldensity](handoffs/2026-11-22-eternaldensity.md) (the
Observatory game, Workshop, UI and controllers).

New here? Start with [Getting started](GETTING_STARTED.md), then
[`Changes.md`](../Changes.md), which has an entry for every feature below.

## What changed this turn

The game now has an ending, and every room has something in it. In order of how
much a player notices:

- **A way out.** The west exit opens once every winnable minigame is won (the arcade
  doesn't count); a time machine waits in a night courtyard, and getting in plays the
  opening's warp in reverse and rolls the credits. New entries in `MiniGames.REGISTRY`
  are required automatically (`scenes/exit/exit_rules.gd`).
- **05 Calendar is a game: The Count of Days** (`minigames/calendar/`). Maya calendar
  arithmetic: step the day wheels and rain each maize plot on its day, in any order.
  It can only be played once the room's engine is charged: find a sugar cube, put it
  on the floor in that room, and fed jellies fly through its hoops to charge the
  coils (`scenes/escape/calendar_station.gd`, `sugar.gd`). This is the one new game;
  rooms 07 and 08 are left blank for you.
- **The hall is longer** (29 m, with eight chambers). From the entrance on the north
  wall: Egypt, empty 07, Observatory, then the Refraction Hall wall; on the south:
  Workshop, Calendar, 08, Brothers. The hall has a pill-shaped atrium dome with
  planting and grow lights, a second small dome over the entrance, and banks of wall
  machinery (`hall_atrium*.gd`, `hall_greebles.gd`, `hub_details.gd`).
- **People.** Visitors from many times and places (`blends/characters/townsfolk.py`,
  `travellers.py`) talk, work at the machinery and sit at a conference table, arriving
  through bay 07's portal (`hall_people.gd`, `conference.gd`, `bay_portal.gd`). Six
  green aliens host room 08, meet in it and wander; one is always home (`aliens.gd`).
  Officers share the entry desk, which has the controls mat and a card naming the next
  test (`entry_desk.gd`, `duty_roster.gd`, `objectives.gd`).
- **Jellies** (`jellyfish.gd`): a cheap MultiMesh flock in the hall that fly like
  boids, perch in the atrium and chase sugar. Tune them at the **BLOOPS** unit set into
  the south wall (`jelly_panel.gd`); settings are saved per save slot.
- **The secret break room** (`secret_room.gd`, `break_*.gd`, `mug.gd`): a coffee
  station with joke mugs, the status table of all eight rooms, six live security-camera
  feeds, and the CHRONO RAIDER cabinet with side art.
- **Room dressing in each room's own style**: a 1950s machine room (Workshop), a stone
  Maya court (Calendar), furnished Egypt, a salvaged-ship Observatory with a DJ desk you
  can play, raised-floor grating and music only heard inside (`observatory_*.gd`), and
  a frame for each doorway (`door_frames.gd`).
- **In-world signs** (`hall_signs.gd`): door signs, apparatus cards and the hall's name
  are made of each room's materials and lit by its lamps, worded by whoever works
  there. Door numbers are pips, never numerals.
- **Smaller things.** Beating Little Brother earns his lucky card; the first-person
  hands stay tucked away unless they have something to do; the crosshair targets by
  visible surfaces (nearest first), so doors work from point blank; loading text is on
  theme; Blender is in the credits.

## What changed for you

- **Anyone adding a minigame** should know the exit now requires it. Register it in
  `autoload/minigames.gd` and it is counted; list it in `UNWINNABLE` in `exit_rules.gd`
  only if it can't be won. Wire its win to the `STAGES` in `egg_board.gd` (the
  Observatory and Calendar are done) and add its station to `Objectives.AFTER_BEAM`
  (`scenes/escape/objectives.gd`) so the desk card and officer can point to it.
- **Hall coordinates moved.** Everything west of the Refraction Hall was shifted 7 m;
  read positions from `hub_architecture.gd` (`ROOM_SPECS`) rather than old notes. The
  optics puzzle's Egypt constants moved with Egypt (`optics_model.gd`).
- **Light limits are raised** in `project.godot` (`max_renderable_lights=64`,
  `max_lights_per_object=24`); the hall has more than 32 lights.
- **Palette is append-only** (`blends/palette/palette.py`): add colours at the end and
  rerun it, or existing models change. Rigged character `.glb` imports need
  `import_script/path="res://assets/characters/post_import.gd"`.
- **UI rules grew**: targeting, the desk, the "placer" group (a press with no target
  asks it before shrugging), hands and signage are in
  [`UI_PATTERNS.md`](UI_PATTERNS.md).
- **Credits**: `ui/credits.gd` still has rmurrish's older entry; this turn's work has
  not been added to it. See the note at the top of that file before changing it.

## What a player can do now

| Place | Current behavior |
| --- | --- |
| 01 Egypt Fractal | Open from the start; the first win reveals two prisms. |
| Hall optics | Route green light to Door 2; relight Egypt after the Workshop. |
| 02 Roman Flow | Opens after the optics puzzle. |
| 03 The Brothers | Little Brother (his win gives a card) and Older Brother; hall and bonus cards join the deck. |
| 04 Workshop | The Engineer's time loop; Fuse and the sun-disc revisit afterwards. |
| 05 Calendar | The Count of Days, after charging the engine with sugar and jellies. |
| 06 Observatory | The Sigil Press; the room is a ship with a playable DJ desk. |
| 07, 08 | 07 is empty and is where visitors arrive; 08 is the aliens' room and has no game. |
| Break room | Coffee, the status table, camera feeds and CHRONO RAIDER. Reached from a hall panel. |
| Exit | Opens when all are won; time machine and credits. |

## Where to make changes

| Area | Main entry points |
| --- | --- |
| Room placement, titles, notes | `scenes/escape/hub_architecture.gd` (`ROOM_SPECS`, `notes`) |
| Door frames and signs | `door_frames.gd`, `hall_signs.gd` (+ the Brothers' own in `brothers_room.gd`) |
| Wall machinery and the BLOOPS bay | `hub_details.gd` (`BLOOPS_HOLE`), `hall_greebles.gd`, `scenes/room/greebles.gd` |
| Next-test guidance | `objectives.gd`, `objective_console.gd`, `room.gd` (`_objective_place`) |
| Visitors, aliens, jellies | `conference.gd`, `hall_people.gd`, `aliens.gd`, `jellyfish.gd`, `sugar.gd` |
| Break room | `secret_room.gd`, `break_coffee.gd` (mug jokes), `break_cameras.gd` (feeds), `egg_board.gd` |
| Calendar | `minigames/calendar/`, `scenes/escape/calendar_station.gd` |
| Observatory room and game | `observatory_den.gd`, `observatory_ship.gd`, `observatory_music.gd`; `minigames/observatory/` |
| Loading text | `autoload/scene_manager.gd` (`LOADING_MESSAGES`) |
| Characters and props | `blends/` (see its README); Blender 5.3 |

## Plans not reached

- Rooms 07 and 08 have no games; the aliens' room is the natural home for one.
- Older Brother's reward for a next hall connector; Roman Flow's win leads nowhere.
- Card work: deck editing, controller support for the journal, friend-group art, a
  balance pass (see the earlier handoffs).
- Visitors reuse eight models between them; more, and a speaking line each, would
  make the conference table livelier.
- Alien language, the Nebula Sap's origin and other jokes were left to whoever
  writes them. Mug jokes are the list at the top of `break_coffee.gd`.

## Known limits and useful checks

- **Nothing was playtested by hand this turn.** Looks were checked with still
  screenshots (a throwaway Web export and headless Chrome), and behaviour with the
  headless suites. Browser frame rate was never measured; the hall has many more
  lights, characters and a flock, and the break room renders camera feeds while you
  are inside. Check performance on a modest machine.
- **Saves**: older saves close the exit until the Calendar is won. Jelly settings are
  saved, so changed defaults only show after "Reset" on BLOOPS.
- **Flaky suites**: `music_test` (audio underruns) and, rarely, `workshop_pad_test`
  fail in full runs and pass alone. Rerun them by name before suspecting a change.
- `cards_transition_render_test` needs a real window and is skipped headless.
- The full suite at handoff: **57 passed, 1 skipped, ~3,400 checks**, about 2.5
  minutes (`python3 tools/run_tests.py`).

A focused playtest: New game → walk the hall (jellies, desk, visitors) → find a sugar
cube → charge the Calendar engine → play The Count of Days → check the desk card moves
to the next test → open the break room panel (east wall, south-east corner) and
read the status table and cameras.

## Verification and working habits

Automated checks run headless and muted; browser checks use a background tab with
`?muted=1`. Rebuild the Web playtest after gameplay or presentation changes and keep
commits small and one per feature; see [`AGENTS.md`](../AGENTS.md).
