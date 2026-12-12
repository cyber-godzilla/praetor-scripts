# Changelog

All notable changes to praetor-scripts are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/): major for
changes that break how existing modes are invoked, minor for new modes or
new arguments, patch for fixes.

## [Unreleased]

### Added

- `condense_containers` packs same-location room containers into the minimum
  number and reports the before-and-after count.
- All combat macros now persist complete armor-absorption counts by armor
  description, including every absorption in multi-strike results.

### Changed

- Bulk locksmithing is now four focused modes backed by one shared state
  machine: `unlock_all`, `unlock_toss`, `unlock_floor_pass`, and
  `unlock_floor_each`. Their mode-specific named arguments replace the former
  `locksmith` selector and its pre-filled container choices.

### Fixed

- Combat kill metrics now recognize every death-evidence form validated in the
  available game logs, merge the drop/disappearance/result lines emitted for a
  single death, and still count multiple identically-described or multi-target
  deaths separately. Log-confirmed nonterminal critical-hit prose is ignored.
- Combat modes now recover from NPC interposes by temporarily targeting the
  blocker with a distinguishing single-word selector (or an unindexed
  descriptive word rather than a generic role when descriptions are identical),
  then restoring the user's original macro target verbatim after one kill so
  normal targeting resolves the next opponent.
  Recovery also clears stale knockout and weapon-specific sequence state,
  debounces advance retries, and waits for confirmed approaches.
- No-target detection now limits `You can't ...` handling to attacks against a
  corpse and observed combat maneuvers against invalid object targets. This
  stops watchdog loops against dropped weapons and equipment without letting
  unrelated command failures suppress combat recovery.
- Macro metrics now count one action per confirmed player combat maneuver,
  count every critical-hit marker in multi-target results, and ignore enemy
  success rolls and unbusy events. Falx stun/drag results and another dual-axes
  attack description are included in that accounting.
- Combat macros debounce enemy movement so it wakes a stopped rotation only
  once, and ignore knockdowns that already return the player to their feet.
- A time-of-day response no longer pauses combat as though the target vanished.
- Falx eviscerate no longer advances the normal attack rotation, and another
  player's crushing-weapon knockout message no longer triggers falx ankle drag.
- Falx combat now recognizes standalone critical-hit stun notifications and
  enters the ankle-drag/eviscerate sequence.
- Combat rotation recognizes two additional dual-axes miss messages.

## [0.2.4] - 2026-10-11

### Fixed

- Combat macros recognize additional prone, distance, arrival, archery,
  brawling, cestus, and weapon-attack messages.
- Distance failures embedded in `[Success:]` lines now advance before normal
  success processing can swallow them.

## [0.2.3] - 2026-10-11

### Fixed

- Combat macros recognize spear thrusts through an opponent's heart as kills.

## [0.2.2] - 2026-10-11

### Fixed

- Combat macros recognize six additional player knockdown messages, including
  knockdowns embedded in `[Success:]` lines that otherwise win reaction
  dispatch.
- Combat macros remember recent knockdowns and prioritize retrying `stand` when
  stun ends, while clearing the retry after standing or changing modes.

## [0.2.1] - 2026-10-11

### Added

- Combat rotation recognizes attack results from spears, Pardelian one-handed
  swords, two-handed crushing weapons, falcata and falx, dual daggers, whips,
  Hoplite combat, and dual axes.

### Fixed

- Combat macros recognize three additional player knockdown messages and one
  additional kill message.

## [0.2.0] - 2026-10-09

### Added

- `unlock_all` processes chest, coffer, and trunk nouns individually; retries
  ordinary unlock failures; and rejects difficulty-100 locks or jams that hit
  their difficulty-dependent worsening limit. Source and reject references
  accept quote-grouped values, including indexed references such as `"2 sack"`;
  an unquoted single-word source remains valid as a positional argument.

### Fixed

- Combat macros clear no-target suppression when the player is no longer
  stunned, allowing the following unbusy event or watchdog to resume attacks.
- Combat macros restore the configured target posture when posture changes
  become available again.

## [0.1.3] - 2026-10-07

### Fixed

- Combat no-target responses are anchored to the start of the line so NPC
  dialogue containing phrases such as `You can't` cannot pause a running macro.

## [0.1.2] - 2026-10-06

### Added

- `lib_after` now supports `after_mode:<mode> [args...]`,
  `after_do:<command...>`, and `after_ps:<script...>` completion handoffs.
  The legacy `after:<mode>` spelling remains supported.
- Chaining mode hints now summarize those forms as
  `after_<mode|do|ps>:<mode|command|praetorscript>`.

### Removed

- Removed the unreliable experimental `priority_macro` mode.

### Changed

- `loot` now uses the rotating-stowage implementation previously exposed as
  `loot_stow`. The old `loot` implementation and the `loot_stow` mode name
  have been removed.

### Fixed

- Combat macros now pause after explicit no-target responses, avoid duplicate
  recovery attacks when watchdog and unbusy events overlap, and recognize
  wildcard kill strings consistently.
- `locksmith` now handles unlock/unjam success before generic success rolls,
  distinguishes missing lockpicks from exhausted container lists, and indexes
  in-place containers when opening or emptying them.
- `wire_to_picks` now runs its deferred failed-pick recovery command and
  recognizes the correctly spelled already-carrying-tongs response.
- `toss_sacks` waits for drag roundtime before trying to get the next item.
- `lizard_macro nokill` no longer sends `nokill` as a movement direction.
- `wagon` now rejects a non-alias invocation that omits its vendor.
- Combat macros now increment `Crits` for critical hits in player attack lines.

## [0.1.1] - 2026-09-13

### Added

- Release workflow: every push to `main` is tagged with the next patch
  version and published as a GitHub release with a zip of the tracked
  files. Minor and major versions are still tagged by hand; pushing such a
  tag publishes its release the same way.

- `lib_walk` — shared library for building on-foot travel modes from an
  ordered step list, the walking analog of `lib_route`.

- `loot` and `loot_stow` accept `from:<noun>` in any argument position to
  loot something other than corpses, e.g. `/mode loot bronze from:pile`.
  Omitted, both modes loot corpses as before.

## [0.1.0] - 2026-08-25

First versioned release, cut after a full repository audit.

### Added

- 26 modes: combat macros (`macro`, `chain_macro`, `falx_macro`,
  `lizard_macro`, `priority_macro`), locksmithing (`board`, `lock_job`,
  `locksmith`, `wire_to_picks`), herbalism (`herbmap`), training
  (`courses_three`, `courses_four`, `learn_languages`), utility (`loot`,
  `loot_stow`, `wagon`, `empty_containers`, `toss_sacks`, `drag_paces`,
  `remove_bandages`, `repeat`, `idle`, `disable`), and navigation routes.
- 14 shared libraries, including `lib_after` (mode chaining via `after:`)
  and `lib_route` (wagon-route leg builder).
- Mode metadata conventions (`usage`/`desc`/`chains`/`hidden`) driving the
  client's command hint and `/list`.
- Offline test harness for replaying game lines through mode reaction
  tables without the client.

### Fixed

- `wagon` crashed on `/mode wagon after:<mode>` with no other arguments;
  it now aborts cleanly without chaining.
- Documentation drift found by the audit: phantom absorption-tracking API,
  undocumented `locksmith`/`herbmap`/`priority_macro`, wrong `lock_job`
  and `priority_macro` usage strings, and `lizard_macro`'s chain trigger.
