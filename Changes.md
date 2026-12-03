# Changes

A record of each contribution to Pass The Game, oldest first. Each day is a
different contributor's turn, so commits are grouped by contributor and day.
Each turn's [handoff notes](docs/HANDOFF.md) describe the current state in more
depth; this file keeps the history of who added what.

## Amber Whitehead — November 15, 2026

### `dea8946` — Repository created

A one-line `README.md` started the project.

## rmurrish — November 15, 2026

### `dea473d` — Godot Web/mobile project with an intro, a first-person room and two puzzles

Built with Claude Sonnet 5.5; the commit squashes about seventeen smaller steps.

- **Framework.** A 2D story intro with shader backgrounds and procedural art; a
  first-person 3D hex-tile room with double doors, NPCs and interactable props;
  drag-to-look plus keyboard, gamepad and multi-touch on-screen controls that
  fade when other input is used; a minigame registry and launcher; a Web export
  preset and serve script.
- **Characters.** A Blender pipeline (`blends/`) with a shared append-only
  palette, box-part builder, standard rig and face module. Nine rigged
  characters with idle, blink, talk and head-turn animations: the Major and
  Colonel officers, the 50s Engineer, two Metric agents, the Posthuman
  (augmented), and Roman, Egyptian and Mayan figures. NPCs face the player
  while speaking.
- **Egypt Fractal** (Newton's Table). Park three pyramids on different colors of
  a Newton fractal to light three crystals. A shader draws the fractal and
  `newton_math.gd` checks basins on the CPU. Winning joins the pyramid tips with
  glowing ribbons.
- **Roman Flow** (Turing Table). A Gray–Scott reaction-diffusion simulation on
  the GPU, with rollers for its parameters and placeable glass pins. A
  worker-thread flood fill checks the maze goal; winning raises an aqueduct with
  running water.
- **Room.** Six stations in a larger hall, each with its character beside it;
  three placeholder stations after the example games were removed; round
  Egyptian, Roman and mainframe platforms; an industrial west door; instanced
  wall greebles; won games leave a trophy on their platform.
- **Fixes and tools.** NPC dialogue now survives Web exports (every NPC had said
  "Hello there."). Room benchmark, minigame screenshot and fake-result dev tools.

## cee.wtf — November 16, 2026

### `82d6510` — Refraction Hall, the prism connector, the Brothers' card game, sound and tests

Committed by Amber Whitehead. The commit message is brief;
[the handoff](docs/HANDOFF.md) written in this turn describes it in full.

- **Refraction Hall.** The room became a main hall with six square side
  chambers. Egypt Fractal and Roman Flow keep their rooms; rooms 04–06
  (Workshop, Calendar, Observatory) are furnished placeholders.
- **Prism connector.** Egypt's first win reveals two portable prisms with a
  camera reveal. The player carries one prism or lens at a time and routes a
  beam through yellow and blue lenses (making green) to unlock Roman Flow.
- **The Brothers' card game** (room 03). Little Brother teaches a three-lane
  creature/spell game; Older Brother plays four lanes with interception,
  diagonal attacks, lane swaps and finite reserves. Cards, score and turn bell
  sit on a physical 3D table reached by a live camera move from the hall. Five
  cards hidden around the hall join Older Brother's deck when found.
- **Balance laboratory.** Headless bots play the real card rules; Python tools
  produce HTML reports on pacing, card use and progression.
- **Sound.** A CC0 Kenney sound pass for cards, hall ambience, footsteps, optics
  and mechanisms, with a persistent mixer and a browser audition page.
- **Presentation and process.** A shared ivory/enamel/brass UI style; about
  twenty-four headless test suites; module guides; `docs/HANDOFF.md` and
  `AGENTS.md`.

## tesseract — November 17, 2026

### `bda8047` — Test fixes found by running the suite on Windows

On a clean checkout with Godot 4.7.2, three suites failed and one silently
skipped checks.

- `cards_motion_test`: wait out the slow first frames before timing the
  intercept animation. A timer created during a long startup frame expired
  before the animation moved.
- `cards_scene_test`: check the card stand that replaced Challenge 3's orb
  marker, which the station hides on purpose.
- `cards_transition_test`: expect the table FOV refitted to the resized window
  rather than the pre-resize 44°.
- `sim_runner_test`: write fixtures to Godot's user data folder instead of the
  macOS-only `/private/tmp`. On Windows the error skipped nine checks while the
  suite still reported no failures (68 → 77 checks).

### `31b544d` — UTF-8 file handling in the Python tools

Python defaults to the locale encoding (cp1252 on Windows), which failed to read
the card progression report template. All 22 `read_text`/`write_text` calls in
`tools/*.py` now pass `encoding="utf-8"`.

After both commits, all 23 headless Godot suites and 24 Python tests pass on
Windows. `cards_transition_render_test` needs a graphical renderer and was not
run headless.

### `f655096` — Changes.md

This file, recording each contribution grouped by contributor and day.

### `90d2771` — Optics handles no longer raise a script error

Pressing a prism's TURN or LIFT / PLACE control in the hall raised "Trying to get
a return value of a method that returns void" from `optics_device.gd`. The
handle chose between two signal emits with a one-line `if`/`else` expression,
which uses `emit()`'s missing return value. The signal still fired, so exported
builds kept working, but the editor's debugger stopped the game there and it
looked like a crash. The callback now uses an ordinary `if`/`else` statement.
The hall tests drive the optics controller directly, which is why they never
pressed a real handle and missed it.

### `70c3680` — Saved games

Progress now survives quitting and reloading, the handoff's planned "persistent
saves".

- **What is saved.** Everything in `Game`'s flags, completed minigames and found
  cards: wins and trophies, the prism rewards, the optics layout, the carried
  item, Door 2, found cards and which NPCs you've talked to. The player starts
  at the hall entrance as before.
- **When.** Autosave half a second after changes settle (so turning a prism
  wheel is one write), and when the window closes or loses focus. The file is
  `user://savegame.cfg`, stored in the browser on the Web. A new
  `autoload/save_game.gd` owns the versioned file format.
- **Intro.** With a save, "Skip intro" becomes **Continue** and a **New game**
  button appears; it asks for a second press before erasing progress. Skipping
  or finishing the story continues the save.
- **Tests stay isolated.** Autosave turns on only when the intro starts or
  continues a game, so tests and F6 scene runs never touch the real save. The
  new `save_game_test` (15 checks) covers the file format, version mismatch,
  autosave gating and batching, and Continue / New game.

### `415fb4d` — Title screen with three save slots

The game now opens on a title screen instead of the intro story.

- **Continue** resumes the most recently saved slot and goes straight to the
  hall. It appears only when a save exists.
- **New game** takes the first empty slot and plays the intro. If all three
  slots are full, it lists them so you can choose one to replace; replacing a
  slot takes a second press.
- **Load game** lists every slot with its progress (for example "Egypt ✓ · Door
  2 open · 3/5 cards") and when it was last played. Empty slots can't be loaded.
  Escape or gamepad B returns to the menu.
- Saves are now `user://save_slot_1.cfg` to `_3.cfg`. A save from the previous
  commit's single file moves into an empty slot 1 the first time the title
  screen opens.
- The intro returns to its original version with only "Skip intro"; the
  Continue / New game buttons from the previous commit moved to the title
  screen.
- `save_game_test` now has 32 checks, covering slots and the title screen with
  its own test slot files.

### `1d2455b` — Escape pause menu

Escape (or gamepad/touch B) opens a pause menu whenever it has nothing else to
do. Before this, Escape did nothing in the hall and left minigames immediately.

- **In the hall** the menu pauses the game and offers Resume, Sound and Quit to
  title. Quitting saves first.
- **In a minigame** it freezes the game and offers Resume, Leave *(minigame)*
  and Sound.
- Escape again resumes. The touch pad hides while the menu is open.
- **Existing Escape actions come first:** releasing a prism wheel, skipping the
  reward reveal, closing card dialogs, cancelling a swap and closing the Sound
  panel. Escape still leaves directly where the game already says it does: a
  solved Egypt or Roman puzzle, a decided card match, and the card table's
  entrance. The card rules text now mentions the menu.
- A new `PauseMenu` autoload holds the menu; minigames can override
  `_back_leaves()` to keep leaving directly. `pause_menu_test` (21 checks) drives
  real Escape presses through the hall, Egypt Fractal and Roman Flow.

### `357935e` — Resume minigames, Quit to title from them, and a real Roman Flow pause

Leaving a minigame unsolved now keeps your progress for the next visit, including
across quitting and reloading. Winning clears it, so a solved puzzle starts fresh.

- **Egypt Fractal** keeps its roller values and your angle around the table.
- **Roman Flow** keeps its rollers, placed pins, view mode and position. The
  pattern regrows from them; a pin you were carrying goes back to its tray.
- **Card duels** keep the match's seed, starting deck and every action, and
  replay them through the rules on return, so the match comes back exactly. Cards
  found in the meantime join the next match, not the saved one. If the replay no
  longer reproduces the saved state (say, after card stats change), a fresh match
  is dealt rather than a wrong one. A resumed match skips the rules introduction.
- **Quit to title** is now in the minigame menu too. It leaves the minigame
  (keeping its progress), saves, and opens the title screen. Closing the game
  mid-minigame also keeps its progress.
- **Roman Flow really pauses.** Its simulation runs on the GPU independently of
  scripts, so the pattern kept changing behind the menu; it now stops and
  restarts with the menu.
- Minigames opt in with `save_state()` and `resume_state`; the guide for adding a
  minigame explains how. `minigame_resume_test` (27 checks) covers all three
  games through the real menu and a reload from disk.

### `a0c4c25` — Texture imports no longer change when the editor opens

Opening the project in the Godot editor rewrote texture `.import` files, so every
contributor would see unexplained diffs. Godot's "Detect 3D" option switches a
lossless texture to lossy GPU compression the first time the editor sees it on a
3D model. For the characters' and props' flat-colored palette images that risks
shifted or bleeding colors, and it made committed settings depend on which scenes
someone happened to open.

- "Detect 3D" is now off in all 37 committed texture imports (27 character
  palettes, 9 prop palettes, the icon). They stay lossless, exactly as committed.
- `project.godot` sets the same default for textures added later.
- The setup guide explains that `.import` files are committed source (settings and
  stable asset IDs) while `.godot/` is the cache, and to revert any further
  editor rewrites rather than commit them.

### `4f54893` — Ignore Python bytecode

A root `.gitignore` keeps `tools/__pycache__/` and `*.pyc` out of the repository.
Compiled caches from running the tool tests had been committed by accident in
`31b544d`; they were removed from every commit of this turn before the pull request.

### `0c4ce0f` — Cross-platform Web build script

`python3 tools/build_web.py --serve` (`py -3` on Windows) builds and serves the
browser playtest on Windows, macOS or Linux, doing what `build_web.sh` and
`serve_web.sh` do on macOS/Linux. Those Bash scripts remain.

- It finds Godot from `--godot`, `GODOT`, PATH or `/Applications`, and stops
  with a clear message unless that Godot is 4.7.2, since an older Godot on PATH
  is easy to pick up by accident. On Windows it uses the `_console.exe` beside
  the windowed one so build output shows in the terminal.
- It creates `godot/build/.gdignore`, which the README's old PowerShell steps
  left out. Without it, Godot imported 95 exported and sound-audition files as
  project assets and packed them into the game: the Web build grew from 5.7 MB
  to 7.8 MB. Builds are back to 5.7 MB.
- Options: `--output`, `--port`, `--serve-only`. `tools/test_build_web.py` covers
  version matching, the Windows console executable and the search order.
- The READMEs and `AGENTS.md` now use the script; the PowerShell steps are gone.

### `245b2af` — One command for every check

`python3 tools/run_tests.py` (`py -3` on Windows) imports the project, runs every
Godot suite headless and muted, then the Python tool tests, and prints one
PASS/FAIL line per suite, the error lines of any failure, and a total. Before,
each of the 27 suites was a separate command spread through the test guide.
Logs go to `godot/build/test-logs/`. It accepts part of a suite name to run only
some, `--no-import`, `--godot`, and `--graphical` for the one window-only suite,
which is otherwise skipped with the reason shown.

### `7ce84bf` — Getting-started guide

`docs/GETTING_STARTED.md` is for someone new or a previous contributor coming
back: setup, checking everything works, the traps hit on a new machine, a quick
route through the game, what is open to work on (gathered from the handoff and
design notebook), and how earlier turns reached the repository, described as
history rather than rules. The README's "Start here" now leads with it and with
this file.

### `933ade5` — A script error fails a test suite

Godot exits normally after a GDScript error, quietly skipping the rest of that
suite while still reporting no failures (the same way `sim_runner_test` had hidden
nine checks). `tools/run_tests.py` now marks such a suite failed and shows the
error.

### `12b41f1` — Saves are readable JSON

Saves were Godot `ConfigFile` text, which can build objects and load resources
while a file is read; that matters once save files are committed as test data or
sent to someone. They are now ordinary JSON (save format version 2), e.g.
`user://save_slot_1.json`:

- Plain objects, arrays, strings, numbers and booleans. Godot value types are
  one-key tags such as `{"Vector2": [0.72, 1.44]}` and come back exactly; vector
  and color components are written as their shortest exact decimal. Nothing else
  can be saved or loaded.
- Code that restores state already reads plain dictionaries and converts numbers
  with `int()`/`float()`. Numbers can come back as decimals (`2` as `2.0`), so the
  card replay check now compares with `SaveGame.same_data()` instead of `==`. The
  guide for adding a minigame says the same.
- Old `.cfg` saves convert once when the title screen opens, keeping their save
  time. A file containing object or resource syntax is refused before it is read.

### `6fc70da` — Damaged save tags load as plain data

A hand-edited or damaged tag such as `{"Vector2": ["a", 1]}` stopped the save
loader with a script error. Now a tag only becomes its Godot type when every value
is a number of the right count; anything else loads as a plain dictionary.

### `d33b722` — All test suites in one Godot process

A full run started Godot 26 times, and a hang or compile error could stall it for
many minutes. Now:

- Every suite runs in **one Godot process**. Each suite extends
  `tests/test_suite.gd`, which supplies the few `SceneTree` members suites use,
  so only each suite's first line changed. `tests/run_suites.gd` runs them in
  turn, resetting the engine and autoloads between them.
- **A full run takes about 30 s with import; `--quick` (logic suites only) about
  2.5 s.** Before: about 45 s, and no quick option.
- **Failures are fast and specific.** A compile error anywhere stops the run in
  about 2 s, naming the file and line. A script error fails its suite at once
  and the rest continue in a fresh process. A suite running past 20 s is killed
  along with its whole Godot process tree (on Windows, killing only Godot's
  console wrapper had left the real process running).
- `--shuffle` and `--isolated` check that suites don't depend on each other. The
  docs now run single suites through the host.

### `4e7deea` — Unlimited save slots

Saves are no longer limited to three. **New game** always starts a new slot (the
next number, never reusing one), so it no longer asks which save to replace.
**Load game** lists every save newest first in a scrolling list, each with its
progress, when it was last played, and its own **Delete**, which takes a second
press. Slots are found by listing `user://save_slot_<n>.json` files.

### `01fe673` — Save editor

A developer tool for reaching any point in the game quickly and for inspecting
saves. In developer mode (running from the Godot editor, `?dev=1` on the Web
build, or a `--dev` launch option) the title screen shows **Save editor**; with
its scene open in the editor, F6 opens it directly. Normal players never see it.

- Open any save, or start from a blank one.
- Controls for wins, Egypt's revealed prisms, the reward cradles, the carried
  item, Door 2, found cards, and clearing a minigame's unfinished progress.
- The whole save as raw JSON, editable, for everything else (the optics layout,
  NPC flags, future contributors' flags). Values it has no control for are kept.
- Warnings when hall items no longer add up (2 prisms, 1 yellow lens, 1 blue lens
  across cradles, hand and optics mounts) or progress skips a step.
- **Save**, **Save as new slot**, and **Play (unsaved)**, which tries the state in
  the hall without writing any save.
- A win ticked here records only that it was won, so the Egypt and Roman Flow
  trophies, which are built from a real win's details, show nothing for it.

### `abd5163` — Save editor's Back button at the top

**‹ Back** now sits at the top left of the save editor rather than in the bottom
row of actions.

### `7cf1e9f` — Sound from the menus instead of a floating button

The floating **Sound** button, which sat over every screen, is gone. The mixer
opens from the title screen's new **Sound** item and from the pause menu, as
before; the mixer panel itself is unchanged.

### `7b65be3` — Handoff for this turn

`docs/HANDOFF.md` now describes the game at the end of this turn, including a
"What changed for you" section for each returning contributor. cee.wtf's handoff
is kept in `docs/handoffs/2026-11-16-cee.wtf.md`.

## Steve Likes Robots — November 18, 2026

Built using Codex (GPT 6.2 Sol Light) as orchestrator and Claude Opus 5.5 as builder,
on Windows with Godot 4.7.2.

### `2668650` — Keyboard and mouse movement inspired by Minecraft

- **Mouse look without holding a button.** In the hall the game captures the cursor
  (`scenes/room/mouse_capture.gd`); menus, Sound settings and minigames get it back.
  Browsers only lock the pointer after a real click or key press, and drop it on
  Escape or when the window loses focus, so while keyboard/mouse play is waiting for
  it a **Click to look around** card shows and the player doesn't move.
- **W/S walk, A/D strafe, Space jumps.** Walking follows the horizontal facing, so
  looking up or down never tilts or slows it, and diagonals are no faster. Jumping has
  gravity, collision and landing, and a press in the air does nothing. Space no
  longer interacts; E, Enter and F still do. The arrow keys still turn; gamepad and
  touch controls are unchanged.
- **Resuming is clean.** Keys held through a menu, dialogue or the click-to-look card
  do nothing until released, the view comes back exactly as it was, and pausing
  mid-jump continues the same jump.
- A/D still turn the prism wheel and steer in Egypt Fractal and Roman Flow. The wheel
  and the reward camera now stop only horizontal motion, so a player who grabs the
  wheel mid-jump still lands.
- `player_movement_test` covers facing, both pitch limits, speed, jumps, walls,
  falling, a low ceiling, pause, the key changes and the capture gate.

### `6fdd5dc` — Controls menu for changing keys

**Controls** in the pause menu (hall or minigame) lists every keyboard key, extra
keys included, each with a **Change** button.

- Change waits for one key. Escape cancels; the Back / pause row has **Use Escape** so
  Escape itself can still be chosen. A key another action uses is refused with a
  message naming that action. Nothing is swapped or unbound.
- Changes wait for **Apply**; **Back** asks before discarding them; **Restore
  defaults** asks first. The menu works with the mouse or the arrow keys, Enter and
  Escape, whatever the game keys are.
- `autoload/key_bindings.gd` holds the defaults, key names and saving. Choices are
  saved in `user://controls.cfg`, separate from saves and sound settings, and replace
  only keyboard events, so gamepad and touch stay as they were. A missing, damaged or
  invalid file falls back to the defaults and is left untouched; a failed save says
  so.
- `controls_menu_test` drives the real menu with real key and mouse events.

### `d5a4dd3` — Key prompts follow your keys

The interact prompt, dialogue, prism-wheel hint, click-to-look card, Egypt and Roman
Flow hints, card table rules and the puzzle close button all show the current keys,
named the way the player's keyboard layout prints them. Puzzle hints update when the
pause menu closes. On the Web, Godot cannot read the keyboard layout, so key names
fall back to the key's own name instead of logging an error on every refresh.

### `dae13d0` — More movement checks

The movement test also walks off a ledge (a real fall that keeps its momentum and
lands) and, in the real hall, checks that Space beside an NPC jumps without starting
the conversation while E still starts it.

### `ed029d5` — Credits screen

**Credits** on the title screen and in the pause menu: one scrolling page of who made
what, plus the Kenney sounds, both fonts and Godot. Back or Escape returns to the menu
that opened it, and the game stays paused. Entries live in `ui/credits.gd`, with a
note asking future contributors and AI agents to agree each entry with the person it
credits rather than guessing. `credits_test` covers both menus.

### `0c5364a` — Open credit questions

`ui/credits.gd` lists three attribution questions for the next contributor to
settle: who "the owner" was in cee.wtf's November 16 playtest, whether "tesseract" or
the fork account "tessprime" is the right name, and whether the other turns used AI
tools worth crediting.

### `8952b15`, `be0e801` and `28086b4` — An Easter egg

A small secret room is hidden in the hall for players to find; how to reach it is
described in the spoiler section of `godot/scenes/escape/README.md`. It holds two signs
and a decorative travellers' board whose pieces (one per stage, plus a phone for the
21st-century player) appear as stages are won. The room is left empty on purpose for
future developers to build on, and the board's Workshop, Calendar and Observatory
pieces wait for those stages: see `STAGES` in `godot/scenes/escape/egg_board.gd`.
Nothing about the room is saved and no progress depends on it. `secret_room_test` and
`egg_board_test` cover it.

## Patrick Doane — November 19, 2026

Built with Claude Opus 5.5 in Claude Code on macOS with Godot 4.7.2: Claude wrote the
code, drew the art in code and composed the music; Patrick designed with it, directed
and playtested. Subagents built CHRONO RAIDER, the music system and the radio's songs.

### `4563499`, `1db4f1f`, `514b724`, `8190cdc`, `ed2a0ea`, `8d75ed1`, `0f41f13`, `857acaf`, `541b233`, `3939fed` — 04 Workshop: the Engineer's time loop

Room 04 is now a hand-drawn 2D point-and-click story in the spirit of *Lost in Play*,
entered through a brass portal ring on the Workshop's wall: the Engineer's 1955 garage
lab, which "looks a bit hand-drawn from here. Nobody knows why." Everything is drawn
from code (`ink.gd`: wobbly boiling outlines, soft light and shade); there are no image
assets. The story (spoilers in `godot/minigames/workshop/README.md`):

- The Engineer walks in a moment after you, every visit, mourning his **Futurescope**,
  a TV that shows the future. The radio, opened up close (three stations, four screws
  on its back), gives up its tube.
- The Futurescope shows his cat Fuse, in red yarn with a sardine-tin lid on one ear,
  leaping on the Chrono-Oscillator's lever and vanishing into its portal. Then the
  portal opens by itself and that very cat walks out. Two cats; the clock stops; the
  Officer from the intro arrives to scoff and schedule the timeline for deletion.
- To close the loop, make the footage come true: sardines for the lid, the red yarn
  unwound from the cat from the future (nobody ever made it), the pegboard's copper
  wire for the blown fuse, the destination counter set to the footage's time, and a
  flashlight to make Fuse pounce on the lever. Anything different and the timeline is
  deleted, as the Officer promised: a glitch, a stamp and a harmless rewind to just
  before the lever, after which what differs flickers.
- To break it, lure the remaining cat away from the lever with a box in the sunbeam;
  the Engineer points out that the wire is all that keeps the portal open. Pull it.

The Engineer minds his things, gets put out as you rummage (his milk above all) and
only nudges when you're close. The flashlight makes Fuse pounce at almost anything.
Order is enforced: Fuse sleeps until the twin arrives. Playtest fixes along the way:
hover brightens instead of outlining, speech bubbles wrap their own lines, the footage
showed the wrong time (`8d75ed1`), shapes blinked when their wobbled outline folded
(`0f41f13`, `857acaf`). `workshop_story_test` plays it through (107 checks);
`tools/workshop_shot.tscn` renders scripted screenshots. A Workshop win places its
piece on the secret room's board.

### `14b289d`, `2ffecc8`, `c7c57f1` — Workshop odds and ends

Save slots list a Workshop win. The developer save editor gains Workshop jump points
(from the start, twin arrived, ready to send Fuse, loop closed) from
`godot/minigames/workshop/dev_stages.gd`. A trophy added in `14b289d` was removed after
playtesting.

### `fa3fea9`, `bb84be3` — CHRONO RAIDER, in the secret room

A 1985 arcade cabinet, contraband from across the 1963 line, stands in the secret room
running its attract mode. CHRONO RAIDER is the foundation of a horizontal shooter in
the spirit of ThunderForce and R-Type: three switchable weapons with levels, four speed
gears, cycling weapon capsules, a one-stage timeline and the CHRONARCH clock boss, title
and game-over screens and a local high score. It never reports a win, so saves and the
board are unaffected. `godot/minigames/arcade/README.md` lists what a design pass could
add. `arcade_test` covers it.

### `f1b7d8d`, `1b71add` — Procedural music

`godot/audio/music/` synthesizes chiptune music live from songs written in a small MML
dialect: pulse, triangle and noise voices, envelopes, vibrato, arpeggios, echo and
crossfades, on a new Music bus with its own Sound-panel slider. CHRONO RAIDER has a
title tune, a stage theme, a boss theme and jingles; the Workshop's radio has three
1950s stations (easy listening, a Bach-style minuet, a cha-cha-chá). `music_test` and
`radio_songs_test` check them by measurement; listen in the game.

### `aa6783d`, `ec77ed7`, `e2c9875` — Room revisits

A structure for rooms to affect each other, described in `docs/INTERCONNECTION.md` with
a recipe for adding more: `autoload/time_link.gd` (cross-room problems set off by wins,
and a tray where things sent from 1955 arrive in the hall), Futurescope channels that
show other rooms' futures, and bonus cards that join Older Brother's deck without
counting among the hall's five. After the Workshop is won:

- Fuse wanders into the hall and naps behind the optical relay cabinet; petting him
  finds the **Fuse** card.
- Egypt's room goes dark. The flashlight, sent through the Workshop's portal, fits a
  new lamp socket in the hall optics; through the yellow lens its beam goes through
  Egypt's doorway to a new sun disc and lights the room. The Egyptian's thanks is the
  **Sun Scarab** card. The lamp never opens Door 2.

Small changes to other areas: `room.gd` adds the revisits module, the optics gain the
second light, and the hub test's "optics stay east" rule exempts the lamp's two fittings.
`revisits_test` covers the chain, including reaching Fuse the way a player does.

### `78ab4ab` — Fixes from a review

A review of the whole turn found that bonus cards weren't reaching real matches (the
card table passed only the hall's five to the rules), two ways to leave the Workshop
mid-scene and come back stuck, a pegboard hook that could take the wire back out, and
the sun disc's glow going out on success. All fixed, with tests for each.

### This entry and the credits

Patrick Doane asked that Claude take most of the credit; `ui/credits.gd` says so.

## Daniel Pennypacker — November 20, 2026

Built with Claude Opus 5.5 in Claude Code, playtested with a PlayStation (DualSense)
controller and a mouse in the Web build. The rules this turn settled are written down in
[`docs/UI_PATTERNS.md`](docs/UI_PATTERNS.md).

### Controller support

- **Any pad, any slot.** Chrome put the DualSense in slot 2, and every pad binding made in
  code only listened to slot 0, so ✕ did nothing in menus. All bindings now listen to every
  pad, and ✕/○ confirm and cancel in menus.
- **One layout everywhere:** ✕ or R1 acts, R2 or □ is a thing's second action (R2 read per
  event, so quick analog taps count), ○ goes back (and in a minigame leaves it like its ×
  button), △ opens the pause menu, L1 jumps.
- **The Workshop** gets a stick-driven cursor, drawn as a hand-inked pointing hand.
- **The card tables** get a controller focus that steps between hand, lanes and bell, only
  between legal targets once a card is chosen; options pulse quietly and the current one
  has a bold white frame; a card with nowhere to go says why.
- **Drawn button icons** (`ui/pad_glyph.gd`) match the pad that is plugged in: PlayStation
  ✕ ○ □ △ in their colours and L1/R1/L2/R2, Xbox A B X Y and LB/RB/LT/RT, plain shapes for
  others. Prompts say Click / Right-click when no pad is plugged in.
- **Chrono Raider** already read every pad; it keeps its own shoulder and trigger buttons.

### A cleaner interface

- **Prompts.** A small caption under the crosshair (`[R1] Adjust prism B`), naming the
  thing; two actions stack with their keys aligned. Characters lost the name over their
  heads ("Talk to …" instead), and prism stands their floating tags (their letter is on the
  stand). The Click to look around card is gone.
- **Targeting** picks what the crosshair is on (a stand's body no longer targets its
  neighbour's knob) and outlines its silhouette in white.
- **First-person hands** swing while walking, reach to use or place (the right hand holds
  the item), wave when a conversation opens, and shrug, palms up, when an action does
  nothing here (an empty mount, nothing targeted, ○ with nothing to go back from).
- **Prism stands:** click / R1 adjusts, right-click / R2 / □ takes the prism into your hand.
- **In-world information:** the objective moved from a screen panel to a console by the
  entrance whose laser points at the next goal; the controls to a How to play placard;
  conversations to the bottom of the screen.
- **Smoother:** the font cache is warmed so the first speech bubble doesn't hitch; outline
  and laser shaders are warmed during the fade-in; the prompt no longer redraws every frame.

### Never losing your place

- The save records the room you were in and where you stood; Continue after a reload or a
  closed tab reopens that room (its progress is now snapshotted every few seconds) or puts
  you back on your spot. Leaving on purpose still returns to the hall.
- **Pause → Relaunch game** saves, reloads the page so the latest build runs, and continues
  straight back. The local server sends `Cache-Control: no-store`, so a reload always gets
  the latest build.

### Rules for Claude and other agents

[`docs/UI_PATTERNS.md`](docs/UI_PATTERNS.md) records the controller layout, button icons,
prompts, targeting, feedback and highlighting rules; `AGENTS.md` asks agents to read it
before UI work, and a project skill (`.claude/skills/ui-patterns`) carries the summary.

### Tests and tools

New suites: `workshop_pad_test`, `cards_pad_test`, `pad_back_test`, `objective_console_test`,
`fp_hands_test`, `hall_perf_test`; `minigame_resume_test` covers an interrupted visit. The
test runner's per-suite limit went from 20 s to 40 s (`workshop_story_test` takes ~19 s).

## eternaldensity — November 22, 2026

### `observatory` — The Observatory's Aetheric Foundry

Room 06 (Observatory) is now a playable minigame. A brass telescope mount, aether
valves and a layer crank forge sigil plates from a drifting strange-attractor particle
field. Five distinct sigils (Focus, Flow, Aether, Resonance, Void) are tuned, forged
and inscribed; each grants a bonus card (Sigil of Focus/Flow/Aether/Resonance/Void)
that joins Older Brother's deck. Collecting all five wins the game, places the
Observatory's piece on the travellers' board, and leaves a sigil-plate trophy on the
platform. Save/resume keeps knob angles, valve positions, layer progress and the
collected set. `observatory_test` (11 checks) covers the full forge loop.

Built with the real-testing skill's approach: a scene-level smoke test drives the
forge loop through the real minigame instance.

## rmurrish — November 30 – December 1, 2026

### The time machine, and an exit that opens

Built with Claude Sonnet 5.5.

- **The exit.** The west doors stay sealed until every winnable minigame is won
  (Egypt Fractal, Roman Flow, both card tables, the Workshop and the
  Observatory; the arcade does not count). The officer's refusal names what is
  left. Once all are won a message says the exit has unlatched, the objective
  console points there, and pressing the doors swings them open for good. New
  entries in `MiniGames.REGISTRY` are required automatically
  (`scenes/exit/exit_rules.gd`).
- **Outside.** A walled night courtyard with stars and a lit path.
- **The time machine.** A new Blender prop (`blends/props/time_machine.py`):
  red leather chair, brass console dated 1963, a spinning disc, two gimbal rings
  and a crystal.
- `exit_courtyard_test` covers the lock, walking out and reloading.

### Windows in the exit doors, and an ending

- The door windows are now real openings with clearer glass, so the time machine
  shows while the doors are still sealed.
- Getting in the machine seats you, spins it up and plays the ending: the opening's
  time-travel warp, then the credits rolling over it, then the title screen. Hold the
  main button or mouse to hurry; back leaves (`scenes/ending/`).

### The Calendar room

- A 4.6 m Maya calendar wheel (`blends/props/maya_calendar.py`) fills the back wall:
  the sun god's face, the 13 numbers in bar-and-dot numerals, 20 day signs and the
  19 Haab' months inside a toothed rim. The glyph carvings are stylised, not real writing.
- The chamber's ceiling is gone, opening into a two-gallery atrium with upright
  frosted windows, hanging vines, planters and lanterns, under a solid roof
  (`scenes/escape/calendar_atrium.gd`).

### The Workshop as a 1950s machine room

- 04 Workshop is painted industrial blue and lined with computer racks and desk
  consoles: blinking lamps, switches, buttons, meters, glowing vacuum tubes, patch
  cables, turning tape reels and round CRTs (`scenes/escape/workshop_computers.gd`).
- A short-pile mid-century carpet of boomerangs and starbursts, drawn by a shader
  (`scenes/escape/workshop_carpet.gd`).
- Wall sockets, with an orange extension cord from the east wall out into the main
  hall. The portal ring and platform are unchanged.
- `hall_dressing_test` covers both new rooms.

### The main hall's atrium

- From the flat ceiling at the old height, a pill-shaped opening rises a couple of
  metres under a smooth dome with a lit cove, shading deeper toward its crown (`scenes/escape/hall_atrium.gd`).
- The upright walls are softly lit ribbed panels between flaring columns, every
  third bay planted instead.
- A lobed planting trough and three arched beams at ceiling level, trailing vines,
  ferns, hanging bowls, swings and branch perches
  (`hall_atrium_planting.gd`; curved shapes in `hall_atrium_mesh.gd`).
- A brighter hall: six white lights in place of four tinted ones and a stronger,
  more neutral ambient light (this also brightens the side rooms and courtyard a
  little). The per-object light limit is raised to 16.
- The refraction emitter is in the same place, now hung from a beam.

### Pips on the doors

- The chamber signs show one to six dots, laid out like a die, instead of numerals
  (`ui/world_sign.gd`).

### The Egypt room

- Furnished as the quarters of a royal advisor who was a soldier first: a sandstone
  dado under whitewashed walls with painted borders and a kheker frieze, flagstones,
  palm-log and reed-mat ceiling, papyrus columns, a winged sun, linen hangings and
  rugs, a bed with headrest, folding stool, chest, jars, oil lamps, a scribe's table
  and a rack of spears, shield, sickle sword and bow
  (`scenes/escape/egypt_quarters.gd`, `egypt_surfaces.gd`).
- The dais, the sun disc and its beam, and the prism pedestal are left clear.

### The Observatory den

- A large window into space on the back wall, looked up along the line of sight so it
  shifts as you move: drifting stars, nebulae and a ringed planet. The sigil board
  moved to the west wall.
- The room is a salvaged ship's cabin: riveted rusty plate, a grated deck, hull ribs,
  patched pipework, looms of cable, a jack-in chair with mismatched tubes, caged work
  lamps and an extractor fan (`scenes/escape/observatory_ship.gd`).
- A DJ table with turning records and level lamps and speaker stacks that pulse on the
  beat. Falling green code is on two panels only: the table front and by the door
  (`scenes/escape/observatory_den.gd`).
- A quiet minimal-techno loop of about a minute, made with the game's own synth, that
  plays only inside the room (`observatory_song.gd`, `observatory_music.gd`). The
  Sound panel's Music slider and Mute apply.

### The Observatory game explains itself

- The table controls now match the others: A/D or the stick walks round, and turns
  a control once you hold it (it was W/S). Back lets go of a held control.
- A checklist for the current sigil, which way to turn each dial, a marker over the
  next control, and a reason whenever the lever does nothing
  (`minigames/observatory/observatory_guide.gd`).
- Fixed: the console screen could read RESOLVED while the crank stayed locked.

### The front desk

- The two signs by the entrance are replaced by a 1960s walnut desk
  (`scenes/escape/entry_desk.gd`) with the controls printed on a mat, a keyboard and
  a hologram of the hall to one side, and a card naming the next test.
- Pressing the card has the officer at the desk swivel and point; the laser is gone.
- A third officer, a Captain (`blends/characters/officer_captain.py`). The three take
  turns at the desk while the other two flank the exit, changing whenever you leave a
  table (`duty_roster.gd`, `officer_pose.gd`).

### A simpler Sigil Press

- The two valves are gone: aim with Azimuth and Elevation, sharpen with Focus.
  Moving the aim knocks the focus loose, and Focus stops short until the aim is true.
- The crank and press lever are one press wheel, which stamps after four turns.
- The two-handed reset is replaced by a Reset button for the current sigil and a Help
  button that shows and hides the checklist, turn directions and marker.
- Forged sigils appear on a wall behind the press (`observatory_sigils.gd`), and the
  last one is shown before the game closes.

### Hands on the DJ table

- The left platter wobbles the music back and forth in time, the right one changes the
  tempo (104 to 140 bpm, pitch with it), and four lit pads add or drop a shaker,
  arpeggio, toms and stabs (`scenes/escape/dj_control.gd`). The second button goes the
  other way on the platters.

### A new look for the Sigil Press

- The brass instrument is replaced by a salvaged metric machine
  (`minigames/observatory/observatory_rig.gd`): an eight-sided deck of riveted plate
  and circuitry with every control on its rim, a sensor head on a ring round the
  cloud that can no longer pass into the table, a low-set segment display, and a
  green and pink palette. The old model file is kept.

### Den adjustments

- The window shows only the starfield.
- The big code panel is on the wall beside the door, seen on the way out. On the DJ
  table the code is now small on the laptop and the level bars are large on the front.
- VR headsets by the chair and a wireframe screen on the wall it faces; the old tube
  cluster moved back along the wall.

### Jellyfish in the hall

- Colourful jellyfish roost on the atrium's swings, branches, beams, planting troughs
  and door signs, each with its own spot, and lift off now and then to bloop around
  and chase each other as boids (`scenes/escape/jellyfish.gd`). One mesh in one batch,
  pulsed and rippled by a shader; leading edge solid, tail nearly clear.
- A tuning desk on the south side (`jelly_panel.gd`) sets their number, speed,
  separation, alignment, cohesion, chase, sight, bloop and restlessness, sends them
  all up or home, and resets. Settings are saved.

### Targeting what you are looking at

- The crosshair now picks by the visible surfaces of things, nearest first, instead of
  the middle of their trigger zones: doors work from point blank, and a stand in front
  of you wins over one behind. Looking just over something close still means it.
- The jellyfish desk moved to the east bay of the south wall; it hid a found card.

### A longer hall, two more rooms, new jellies

- The hall is 7 m longer to the west. The Workshop, Calendar and Observatory doorways
  moved along, and two empty chambers (07 and 08) sit between the Brothers and the
  Calendar and between Egypt and the Observatory. The exit and courtyard, the desk,
  the officers and the wall fittings moved west with it.
- A second, smaller domed atrium over the entrance, and a bay of wall machinery
  (`scenes/escape/hall_greebles.gd`).
- The jellies are one smooth body with three long lobes. Their default settings now
  settle into two or three main clusters.
- The renderer's light limits are raised (the hall has more than 32 lights).

### The north wall reordered

- From the entrance: Egypt, the unopened 07, the Observatory, then the Refraction Hall
  wall at the far end beside the laser puzzle. Egypt's second light, its sun disc and
  prism pedestal, and two found cards moved with it.

### Loading lines

- The loading screen's messages are about the game now ("Resolving paradoxes…",
  "Gathering gamemakers…" and eight more). The browser overlay reads the same list
  from `autoload/scene_manager.gd`.

### A busier hall

- Four new travellers, all women (`blends/characters/townsfolk.py`): a Metric, a
  Roman guard, an Egyptian scribe and a Mayan astronomer.
- Eight people about the main hall (`scenes/escape/hall_people.gd`): pairs in
  conversation, others working at the wall machinery, and the Roman guard at the
  gate. Each can be talked to, then goes back to what they were doing.

### Aliens in the eighth room

- Six half-height green aliens (`blends/characters/alien.py`) host room 08. One
  always minds the room; the others wander the hall along paths checked to be clear,
  stop for anyone in the way, and take turns at home (`scenes/escape/aliens.gd`).
- Two green cells appended to the character palette.

### Sugar cubes

- Five sugar cubes are tucked about the hall. Carry one, look at a floor and use it to
  set it down; take it back the same way as anything else (`scenes/escape/sugar.gd`).
- Jellies keep coming, one after another, to placed cubes and to the end of the
  Workshop's extension cord; a fed jelly glows until it is home. They go into a
  chamber only when there is sugar in it, by the doorway.

### The Count of Days (05 Calendar)

- A new game (`minigames/calendar/`): walk round a stone court, step the Maya
  calendar's two meshing wheels by 1, 13 or 20 days, and rain each of three maize
  plots on its own day. HELP explains the stones and suggests presses.
- In the Calendar room an engine with three copper coils (`scenes/escape/calendar_station.gd`)
  has to be charged first: put sugar in the room and each fed jelly that flies the
  coils fills one of eight notches. The charge is kept.
- Winning it is now one of the seven required to open the exit, and it places the
  Maya temple on the travellers' board.

### The break room's greeting

- The wall says only "You found the secret break room".

### The break room as a walk-through

- Entering keeps you heading the way you were: the way back is behind you on the
  west wall, and coming out again you face into the hall. The arcade cabinet moved
  to the south wall and the greeting to the east.

### The travellers' table

- The break room's table is the hall in miniature as now laid out, with all eight
  chambers. A won game lights its chamber and stands its piece there; the exit
  lights when every game is won.

### Coffee in the break room

- A station on the east wall with coffee, tea and Nebula Sap, under a rack of the
  travellers' joke mugs with gaps for the ones in use
  (`scenes/escape/break_coffee.gd`, `mug.gd`).

### A conference table

- A table with four chairs in the hall (`scenes/escape/conference.gd`). A couple of
  travellers at a time come out of the seventh room, sit with paperwork, coffee, tea
  or something luminous, and leave. Carried mugs are plain or patterned.
- The aliens' walking code is shared with them (`walker.gd`).

### The aliens' meeting

- The aliens start in a ring in their room, facing each other, and walk away one by
  one.

### Nobody stuck at home

- No alien is the permanent minder. All of them wander; the last one in the room
  waits until another comes in, and one is called home if it waits too long.

### The front desk arranged for its user

- The keyboard now sits in front of the officer's left hand with its space bar
  nearest, the telephone by their right hand turned toward them.

### Security cameras

- Four cameras with screens on the break room's north wall
  (`scenes/escape/break_cameras.gd`): a fisheye down from the atrium, one outside
  the exit watching the time machine, the laser puzzle floor and the calendar engine.
  They only render while someone is in the room, one per frame.

### The den's meters

- The level bars, mixer lamps and speaker cones move as if the music is always
  playing, so you see it from the hall.

### The impound lot

- The camera outside the exit is labelled "IMPOUND LOT"; the captured time machine
  just happens to be parked in it.

### Hands out of the way

- The first-person hands are tucked below the view unless there is something for them
  to do: carrying, reaching, waving or shrugging.

### Mugs

- The lettering wraps round each mug instead of floating in front of it, and the mugs
  hang in a shuffled order with varied glazes.

### BLOOPS

- The jellies' tuning desk is now a wall unit in the greeble bank between room 08 and
  the Brothers, built like the machinery round it: stencilled channels, knobs, lamp
  segments and readouts, titled BLOOPS (`scenes/escape/jelly_panel.gd`). It is set into
  the wall, with that bay's panels rebuilt round the hole (`hub_details.gd`).

### Raised floor in the Observatory

- The cabin floor is open grating you can see through, with cable looms, pipes,
  junction boxes and support pedestals underneath (`observatory_ship.gd`).

### Travellers at the table

- The conference visitors are eight new models from their own times and places: a
  Viking-age trader, a Timbuktu scholar, an Edo poet, a Versailles guest, a Victorian
  engineer, a 1920s dancer, a 1977 disco regular and a 1993 grunge kid
  (`blends/characters/travellers.py`). Each has their own line.

### A door frame for every room

- Each chamber's entrance is now built like its room (`scenes/escape/door_frames.gd`):
  a sandstone pylon, a ship's bulkhead, riveted machine-room steel, a carved Maya
  arch, bare studwork for the unopened bay, a grown arch for the aliens, and marble
  columns round the Roman gate. The Brothers keep their walnut.

### Signs that live there

- Door signs, apparatus cards and the hall's name are now in-world objects: made of
  each room's materials, lit by its lamps instead of glowing, and worded by the people
  who work there (`scenes/escape/hall_signs.gd`). "Challenge awaits" is gone; the
  hall's name is stencilled on the wall. Door numbers are still pips.

### Calendar plots in any order

- The three maize plots of the Count of Days can be rained on in any order. Help works
  towards the nearest unwatered plot; older saves resume as before.

### The next test, always

- The desk card, the officer's pointing and the hologram marker now name the first test
  not yet won, in room order, after the beam is solved (Roman Flow, the Brothers, the
  Workshop, the Calendar, the Observatory), instead of staying on Roman Flow.

### Two more camera feeds, and Blender

- The break room's wall shows six feeds now, adding the front desk and the card parlour.
- Blender is acknowledged in the end credits (`ui/credits.gd`).

### Little Brother's card

- Beating Little Brother earns his lucky card (a bonus card, "Little Brother": cost 1,
  2 power, 5 health), which joins Older Brother's deck.

### Break room: ceiling and cabinet art

- The break room has a suspended acoustic-tile ceiling with four troffer light panels.
- The CHRONO RAIDER cabinet carries screen-printed side art made from captures of the
  game: a wave of clock drones on one side, the Chronarch boss on the other
  (`assets/arcade/`).

### Bay Seven's portal

- The empty seventh room has the 1950s workshop's brass portal on its west wall
  (`scenes/escape/bay_portal.gd`). The conference visitors now arrive from it and leave
  by it. It is scenery: no collision, nothing to use.

## Amber Whitehead — December 1, 2026

### `c672381` — Room 07: The Garden Engine

The seventh bay is a pachinko stand now, and its machine is alive: every peg is a
cell of Conway's Life. Plant pegs or step the garden, then pull the lever; the
automaton keeps beating while the ball falls, and only the seed vault in the
middle pocket wins.

- **The board** (`minigames/pachinko/pachinko_model.gd`). A 9 by 12 Life field with
  hard edges, a fixed chute down column two, three pockets and a ball under gravity.
  The model is pure and deterministic, so a seed, a generation and a pattern always
  give the same run; the tests drive it without a scene.
  An untouched seed drains to the left gutter, generation eleven reaches the vault,
  and a small painted deflector works too.
- **The cabinet** (`minigames/pachinko/pachinko.gd`, `pachinko_board.gd`). A drawn
  cabinet with a STEP and RESET bar, a DROP THE BALL lever, generation and peg
  counters, ball trail, pocket labels and a live peg field. A miss returns the garden
  exactly to its state when the lever was pulled; progress is saved between visits.
- **Controls.** A cell cursor moves with the stick, D-pad, arrows/WASD or the mouse;
  the main button is contextual, the second action (R2, Square, R) grows a
  generation from anywhere, and holding it grows continuously. Taps pick a cell
  directly.
- **The room** (`scenes/escape/pachinko_station.gd`, `pachinko_parlour.gd`). Bay
  seven has a 3D cabinet showing the same seed on its playfield, neon tubes, a prize
  shelf and a mat; its visitors' portal is untouched.
- **Progress.** Registered as a required stage, so it opens the exit like the other
  games; the front desk points at it after the Observatory, and its win lights the
  travellers' board with a new pachinko piece.

This 2D board was replaced later the same day by the 3D pea garden below.

### `9a014c1` — Mendel's Pea Garden: a 3D pea vine and Brother Gregor

Room 07 is fitted out as a monastery pea garden, and its machine is a 3D brass
trellis. The ball is a pea; the golden mother pod in the floor is the winning bed.

- **The vine automaton** (`minigames/pachinko/pachinko_model.gd`). 12 angular slots,
  12 levels, two rings. A planted pea climbs one level per generation, alternating a
  straight run with a one-slot turn; at level four the strand braids into a second
  one turning the other way. A blocked tip tries the other turn, then the other ring.
  The rule is local and deterministic, and the next generation is previewed in white.
- **The 3D chamber** (`pachinko_world.gd`, `pachinko.gd`). A fixed camera into a brass
  cage, pea vines with leaves and pods, three quiet rim cups, the mother pod ringed
  with peas, a trailing pea ball, and two flanking controls: a green grow hoop and a
  red-topped drop lever. Up/down moves between the soil ring and the controls;
  left/right chooses; the mouse picks bodies directly. Progress saves the peas and
  generation; a miss restores the bed exactly.
- **Brother Gregor and the garden** (`pachinko_parlour.gd`, `room.tscn`). A pea
  trellis on the east wall, a seed table with jars, the pea ledger chalkboard with
  Mendel's counts (315 round to 101 wrinkled; 787 tall to 277 short), seed crates and
  a straw mat. Brother Gregor (the mali scholar model) stands by the beds with lines
  about dominant and recessive peas, and the machine's notices speak in his voice.
- **Wiring** is unchanged: the stage is required, the front desk points at it after
  the Observatory, and the travellers' board lights its piece. The pea wins by
  landing in the centre pod; the rim is a miss.

This vine chamber was replaced later the same day by the pea studbook below.

### `38784e3` — Room 07: The Pea Studbook, a Mendelian breeding bench

The ball and the cabinet's pachinko board are gone. Room 07 is Brother Gregor's pea
garden, and its machine is a breeding bench with three specimen cards: the Wink, the
Lantern and the Pea Warlord.

- **Genetics** (`minigames/peas/pea_model.gd`). Four genes — size (T/t), eyes (E/e),
  glow (L/l, glowing is recessive), spikes (S/s) — with the genotype shown as letters
  and as physiology. A pod is deterministic: four children, one Punnett corner each,
  with true-breeding parents breeding true.
- **Three beds.** Each specimen comes from its own seed stock. Choose two parents,
  breed, read the four children, and present a pea that matches the card. Fresh stock
  restores the current bed. The exact crosses for all three are in the suite.
- **The bench** (`pea_world.gd`, `peas.gd`, `pea_art.gd`). A 3D wooden bench with four
  pea stands, parent rings, three brass actions (breed, present, fresh stock) and
  Brother Gregor behind it. Peas are built from their genes: size, one or two eyes,
  angry brows, spikes, a sprout and a glow light. Mouse picks stands and plaques; the
  stick/D-pad moves within the peas and out to the actions.
- **The room** (`pea_station.gd`, `pea_garden.gd`, `room.tscn`). The cabinet's niche
  shows the three specimens on stands under a PEA STUDBOOK marquee. The bay keeps the
  pea trellis, seed table and jars, the pea ledger (Mendel's 315:101 and 787:277) and
  Brother Gregor in person, now talking about parents, dominant traits and fresh stock.
- **Wiring.** The stage is `peas`, required by the exit, named on the desk card after
  the Observatory, and lit on the travellers' board. Old `pachinko` progress is ignored.

### `d4420b6` — Pea-garden plants

- Room 07's trellis now grows four bushy pea plants from a planter: thick climbing
  stems, pointed leaves, hanging pods, curling tendrils and small flowers
  (`scenes/escape/pea_garden.gd`). The old floating pods are gone.
- The bay's ceiling lamp is warm greenhouse light over the beds instead of the green
  accent glow, so the foliage and pods read as plants.
- Side shoots are kept short (about a quarter of a metre) so the plants read as
  bushes rather than bare sticks.
## Amber Whitehead — December 2, 2026

### `a2ebeb8` — Room 07: The Vine Loom, a second machine in the pea garden

Room 07 now holds two games. Against the west wall, a wooden loom grows a plant
from a grammar: the player builds an axiom from F, +, -, [ ] and X, chooses the X
and F productions, an angle and an iteration count, and matches three silhouette
cards — the Fan, the Candelabra and the Crown.

- **The grammar** (`minigames/lsystem/lsystem_model.gd`). A pure, deterministic
  L-system with three X productions (Bush, Weed, Fern), three F productions
  (Double, Fork, Fan), five angles and up to four iterations. A turtle turns the
  expanded string into stems, branches and tips; each target has tolerances on
  height, spread and branch count. Presenting a match advances the card; three
  matches finish the loom.
- **The bench** (`lsystem.gd`, `lsystem_world.gd`, `lsystem_art.gd`). A 2D editor
  panel of ordinary focusable buttons over a 3D terrarium: the player's plant in
  green, the card's silhouette ghost in gold. Controller, keyboard and mouse all
  reach the same buttons; a finished loom closes the ledger.
- **The room** (`scenes/escape/vine_loom.gd`). A framed loom, planter and VINE LOOM
  plaque stand against the room's west wall, showing a sample Fan until a saved win
  builds the winning plant from the grammar.
- **Wiring.** The stage is `lsystem`, registered and required; the front desk names
  it after the pea studbook, the exit now needs nine wins, and the travellers'
  board gains a vine piece (the pea studbook and the loom share room 07's tile,
  which lights when either is won).
- **Tests.** `lsystem_test` covers expansion, the turtle, the three cards, the
  editor's present path, saves and the room station; the affected hall suites were
  extended for the ninth win and the shared tile.

Full suite: 59 passed, 1 skipped, 3,561 checks.
### `0b1143a` — The Vine Loom: a hot-cold gauge

Tuning by trial was too opaque. The loom now answers every edit with a live
heat reading and the missing directions, rather than only a pass/fail at
present.

- **`heat()`** (`minigames/lsystem/lsystem_model.gd`) measures the cutting's
  height, spread and branches against the card's exact silhouette: 0 cold, 1 a
  match.
- **The gauge** (`lsystem.gd`) fills a LOOM HEAT bar from cold blue through
  amber to the card's teal, labels COLD/COOL/WARM/HOT/MATCH, and prints
  "It wants to be taller, wider, more branches" on every change. The present
  button still glows at the card's acceptable bands, and the panel opens with
  "Match the gold card's outline, then present it."
- **Tests** cover the bare cutting cold, a near cutting between, each card's
  own grammar hot, and the scene's gauge from a cold start to a full match.
- **`docs/UI_PATTERNS.md`** records the live-tuning feedback rule.

Full suite: 59 passed, 1 skipped, 3,570 checks.
### `2a73879` — The Vine Loom: one frame for the cutting and the card

The cutting and the card's gold ghost were each fitted and centred on their own
bounds, so equal grammars did not line up and the displayed heights could not be
compared. They now share one frame.

- **One scale** (`lsystem_world.gd`). Both plants use a fit from the taller and
  the wider of the two, and the same bounding-box centre, so heights and spreads
  are directly comparable and a matching cutting overlays the ghost exactly.
- **Real bounds** (`lsystem_model.gd`, `lsystem_art.gd`). The turtle records
  `min_y`; height is the full top-to-bottom bounding height, and the art lifts
  the lowest branch onto the planter.
- **Tests.** A downward branch counts in the bbox; the ghost is visibly taller
  than a bare cutting; and a matching cutting's stem cylinders map onto the
  ghost's one for one once the freed art is flushed.
- **README** notes the shared frame.

Full suite: 59 passed, 1 skipped, 3,574 checks.
### `c46762a` — The Vine Loom: the card holds still

The card's ghost was fitted from the taller or wider of itself and the cutting,
so it slid and rescaled on every edit; and queue_free left the old art in the
tree for a frame, drawing old and new stems together.

- **The card fixes the frame** (`lsystem_world.gd`). The ghost's bounding box
  supplies the scale and centre for both plants. The gold branches stay put
  while the cutting changes, and a matching cutting still lands on them exactly.
- **No double frame** (`lsystem_world.gd`, `vine_loom.gd`). Old plant art is
  removed from the tree before queue_free, so a fast edit never draws the old
  and new stems at once.
- **Tests.** The ghost's stems are unchanged while the cutting's angle changes,
  and the matched stems still overlay one for one.
- **README** says the card fixes the frame.

Full suite: 59 passed, 1 skipped, 3,575 checks.
### `7fc7767` — Review fixes for the Vine Loom

An independent review of the Loom changes found no blockers or high-severity
defects, two consumer-visible medium issues and several test/feedback gaps.

- **Shared board pieces** (`egg_board.gd`). The pea studbook and vine loom now
  sit side by side on room 07's tile instead of interpenetrating. The board test
  proves either win lights the tile, shows only its own piece and keeps the two
  apart.
- **Card bands** (`lsystem_model.gd`). The printed height and spread bands and
  the match test now round to the same tenth, so the card's numbers and PRESENT
  agree at the edges.
- **Feedback** (`lsystem.gd`). DEL on an empty cutting says so; edits during the
  closing beat say the loom is finishing; a failed present's "Not yet" clears
  once the cutting matches; the editor disables on the win.
- **Coverage.** Scene save/resume, the room trophy and its rebuild after another
  win, the shared board tile, and the empty-cut/status paths.
- **Cost.** Plant and ghost results are cached per state, the ghost art only
  rebuilds on a card change, and the art shares its meshes.

Full suite: 59 passed, 1 skipped, 3,588 checks.
### `d671e21` — The Vine Loom: an optional sandbox with six specimens

The loom no longer gates the exit. It opens six cards, fills its ledger after
three matches, and a NEW CARD button browses the rest.

- **Six specimens** (`lsystem_model.gd`). The Spire (tall), The Weeping (short and
  wide) and The Thicket (many-branched) join the Fan, Candelabra and Crown. NEW CARD
  cycles the card, ghost and heat without presenting.
- **Three fill the ledger.** A presented count tracks the ledger; the card stays on
  the last presented specimen when it closes. The room trophy and the travellers'
  board still remember the win.
- **Optional** (`exit_rules.gd`, `objectives.gd`). The exit requires eight wins;
  the front desk no longer points at the loom; its room and board piece remain.
- **Medium review findings** (`7fc7767`). The shared seventh-chamber pieces now sit
  side by side, and the card's printed bands agree with PRESENT.
- **Tests.** Six cards, the browser, the three-present ledger, the optional exit,
  and the existing overlay/heat/room coverage.

Full suite: 59 passed, 1 skipped, 3,611 checks.
### `4ad8c0e` — The Vine Loom and pea leaves: connected branches, proper foliage

The turtle now returns connected branch paths, and the art draws each branch as
one continuous tapered tube with a filled joint at every node. Leaves hang from
short petioles along the branches and at their tips; the card's ghost shares the
same gauge.

The pea garden's giant flat leaves were the old single leaf mesh scaled too far;
they are now small compound leaves, a terminal and two side leaflets on a
petiole.

- **Branch math** (`lsystem_model.gd`). Each `[` opens a child path starting on
  its parent's current stem point; the tests assert the shared joint, the depth,
  the root path and the tips.
- **Art** (`lsystem_art.gd`). Continuous stems with joint spheres, petioles,
  leaves along the paths, pods on some tips; the ghost uses the same stem gauge so
  a matching cutting overlays exactly.
- **Pea leaves** (`pea_garden.gd`). Compound, smaller, attached by a petiole.

Full suite: 59 passed, 1 skipped, 3,615 checks.
### `f0b8979` — Room 07: Brother Tansy and the eyes/spikes explanation

Room 07's monk is now **Brother Tansy**, a fictional keeper, not Gregor Mendel.

- The room NPC, his lines, both hall signs, the front-desk objective, the studbook
  HUD, the source comments and the tests use Brother Tansy.
- The pea ledger replaces the famous 315/101/787/277 counts with his own small
  counts and the chalk line "THE EYES WATCH THE RABBITS / THE SPIKES DISAGREE".
- His silly explanation appears in his room dialogue, the studbook HUD and the
  chalkboard: the peas grew eyes to keep an eye on the abbey's rabbits; the
  spikes are for the rabbits who swear they were only looking.

Full suite: 59 passed, 1 skipped, 3,615 checks.
