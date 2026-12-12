# CLAUDE.md

## Project Overview

This is **praetor-scripts**, a collection of Lua automation scripts for the [Praetor](https://github.com/cyber-godzilla/praetor) game client for The Eternal City (TEC).

Scripts are loaded by Praetor from configurable directories. Each `.lua` file that returns a table with `reactions` and/or `on_start` is registered as a mode. Other `.lua` files are available via `require()`.

## Privacy and Git Identity

- Never commit machine-local absolute paths, local account names, the repository owner's name, or other identifying information. Use repository-relative paths and neutral placeholders in code, documentation, tests, fixtures, logs, and generated artifacts.
- Before staging or committing, inspect the staged content for local paths and identifying information. Do not force-add ignored local files as a workaround.
- Treat `private/` as a sealed boundary. A file within it may be referenced only by other files within `private/`; code, documentation, tests, tooling, and packaging outside it must not name, import, invoke, describe, or depend on an individual private file.
- Use only the `cyber-godzilla` identity for human or local Git authorship, committer and tagger metadata, co-author attribution, and cryptographic signing. GitHub-generated metadata created by the checked-in release automation may use GitHub's `noreply` identity.
- Before any operation that creates or rewrites commits or tags, verify the effective Git name, email, and signing identity. If any identity is missing, ambiguous, or does not belong to `cyber-godzilla`, stop without performing the operation; do not fall back to the machine's user or global Git identity.

## Public Documentation Scope

Keep public documentation focused on using the provided scripts in Praetor and
using this repository as a source for building scripts. Keep local analysis
reports, collected gameplay data, and log-import tools outside public changes.
Runtime tracking must work without a bundled historical dataset or importer.

## Script Structure

A mode file returns a table:

```lua
local M = {}

M.usage = '<item> [count]'   -- args only, no mode name; omit when the mode takes none
M.desc = 'One line, sentence case, no trailing period'
M.chains = true              -- only when completion suffixes are honored (see Mode Metadata)
M.hidden = false             -- true keeps it out of the command hint; it still runs

function M.on_start(args)
    -- Called when mode is activated via /mode <name> [args]
end

function M.on_stop()
    -- Called when mode is deactivated (optional)
end

M.reactions = {
    {
        match = 'pattern',           -- string/table; supports * and ? wildcards plus ^ and $ line anchors
        action = function(text) end, -- called when pattern matches game text
        condition = function() end,  -- optional: only fire if returns true
        delay = 500,                 -- optional: delay in ms before action
    },
}

return M
```

A library file is loaded via `require()`:

```lua
local S = {}
S.patterns = {'pattern1', 'pattern2'}
return S
```

## Lua API (provided by Praetor)

```lua
send(command [, delay_ms])           -- queue game command
set_mode(name [, {args}])           -- switch mode
notify(title, message)               -- desktop notification
log(message)
random_item(table)
time.now() / time.since(ms)
state.get(key) / state.set(key, val) -- per-mode state
state.persist(key)                   -- accumulated long-term data only
state.unpersist(key)                 -- delete a legacy persistent value
state.display(key, label)            -- declare state item for sidebar display
state.mode                           -- read-only: current mode name
variables.get(name)                  -- active character variable or nil
variables.set(name, value)           -- synchronously persist character variable
status.health / status.fatigue / status.encumbrance / status.satiation
metrics.track(key, label)            -- declare a metric for current session
metrics.inc(key) / metrics.dec(key)  -- increment/decrement a metric
metrics.set(key, value) / metrics.get(key)
set_timeout(fn, ms) / set_interval(fn, ms) / clear_timer(id)
```

## Macro Mode Architecture

All combat macros (macro, chain_macro, falx_macro, lizard_macro) share a common pattern:
- `[Success:]` handler uses `combat.handle_success(text, attack_fn)` which dispatches kills, KOs, knockdowns, and rotation in one place
- Knockdowns set a pending stand retry; if the first `stand` is rejected while stunned, the high-priority stun-recovery reaction retries it for up to 30 seconds
- Attack rotation only happens on player attack rolls (50+ patterns in `strings.attack_roll`), not stun/drag/ev successes
- Complete armor absorptions are accumulated by armor description in the persistent `armor_absorb` state map; multi-strike lines count every absorption
- Anti-idle recovery: if 5+ seconds since last command, next `[Success:]` triggers an attack
- Combat macros run indefinitely and have no completion point, so they do not chain (except `lizard_macro`, whose action loop is target-driven but which ends when fatigue runs out, chaining to `idle` by default)

## Shared Libraries

- **lib_strings.lua** — Pattern string tables shared across modes (unbusy, must_stand, etc.)
- **lib_combat.lua** — Shared combat functions: attack rotation, kill/KO handling, approach, absorption tracking
- **lib_chain_macro.lua** — Chain macro–specific patterns (chainblade windup)
- **lib_falx_macro.lua** — Falx macro–specific patterns (stun roll, stun, drag, eviscerate)
- **lib_lizard_macro.lua** — Lizard macro–specific patterns (aralex dead)
- **lib_courses.lua** — Obstacle course patterns
- **lib_learn_languages.lua** — Language lesson patterns (man/woman teacher)
- **lib_locksmithing.lua** — Locksmithing patterns (customer arrivals, greetings)
- **lib_locksmith_batch.lua** — Shared carry, toss, and floor-batch locksmithing state machine
- **lib_herbmap.lua** — Herbalism mapping: room key logic, data access, pattern tables, thresholds
- **lib_loot.lua** — Loot shorthand aliases for corpse types
- **lib_drag_paces.lua** — Drag-path patterns: arrival line and blocked-path failures
- **lib_wagon.lua** — Wagon sell-list aliases for vendors
- **lib_after.lua** — Completion handoffs: `after.parse(args)` strips an `after_mode:`, `after_do:`, or `after_ps:` suffix in `on_start`; `after.finish([fallback])` switches modes with arguments, sends a game command, or starts PraetorScript at completion. Legacy `after:<mode>` remains supported.
- **lib_route.lua** — Wagon-route legs: `route.mode(steps, on_done)` builds a whole mode from an ordered list of `pull wagon ...` / `open ...` commands, handling the differing advance timing of each (see Route Legs)
- **lib_walk.lua** — On-foot travel legs: `walk.mode(steps, on_done, meta)` sequences `walk to <place>` / `walk <spec>` commands and explicit-marker steps (`{cmd = 'u', match = 'You climb'}`) into a mode; single-pace moves use bare directions with an arrival match

## Mode Metadata (`usage` / `desc` / `chains` / `hidden`)

Every mode declares these optional fields directly after `local M = {}`, in that order. Praetor reads them at load time to drive the `/mode` command hint and `/list`; see README for the full notation table.

- **`usage`** — arguments only, no mode name. `<required>`, `[optional]`, `[flagword]`, `a|b|c`, `key:<value>`, `[repeatable...]`. Omit the field when the mode takes no arguments.
- **`desc`** — one line, sentence case, no trailing period. What it does, not how.
- **`chains`** — `true` only when `on_start` calls `after.parse(args)` *and* a completion point calls `after.finish()`. The client appends the generic `after_<mode|do|ps>:<mode|command|praetorscript>` suffix when set, so it must not be declared on a mode that parses handoffs but ignores them (combat macros have no completion point; a route leg whose callback hardcodes `set_mode` ignores them).
- **`hidden`** — `true` keeps the mode out of the command hint, for helpers that are real modes but noise while typing. Hint only: the mode stays loaded, the picker still lists it, and `/mode <name>` still runs it. Clearing `usage`/`desc` does *not* hide a mode — it just leaves a bare name in the hint.

Route legs pass the same table as `route.mode`'s optional third argument instead.

Keep them true: update the metadata in the same change that alters a mode's arguments. Nothing validates arguments against `usage` — these fields only describe.

## Route Legs (`lib_route`)

Long wagon hauls are built with `lib_route.lua` instead of hand-written reaction tables (`east_to_romulus` predates the library and remains hand-written). A leg file declares its command list and a completion callback, and `route.mode()` returns the mode table:

```lua
local route = require('lib_route')
local after = require('lib_after')

return route.mode(
    { 'pull wagon ne 3 e 8 n 5', 'open gate', 'pull wagon e 3 s 1' },
    function() after.finish('next_leg') end
)
```

Advance timing differs by command type and is handled inside the library: `open` advances on confirmation; a pull covering more than one room in a direction emits `You stop pulling` and advances on the following unbusy; an all-single-room pull emits no stop marker and advances by counting one unbusy per room.

Split a haul into one mode per leg — a run broken mid-haul then resumes by re-running that leg alone. Legs call `after.parse(args)` in `on_start`, so they honor completion handoffs like any other completing mode.

## Completion Handoffs

Any mode that runs to completion supports `after_mode:<mode> [args...]`, `after_do:<command...>`, and `after_ps:<script...>`. The first suffix token and everything after it are the handoff payload, so the suffix follows the current mode's arguments. `after_mode:` passes its remaining tokens to the next mode and therefore supports nested handoffs. `after_do:` sends one raw game command; `after_ps:` runs one expression through Praetor's typed-input parser. Legacy `after:<mode>` remains a one-token compatibility alias. Implement via `lib_after.lua`: call `after.parse(args)` at the top of `on_start`, then replace each successful-completion `set_mode('disable')` with `after.finish()` (or `after.finish('idle')` to use a different default). Argument-validation aborts keep bare `set_mode('disable')` so a failed run does not hand off.

## File Naming

- Mode files are named after their mode: `macro.lua` → `/mode macro`
- Library files use `lib_` prefix: `lib_strings.lua`, `lib_combat.lua`
- All files are in a flat directory structure
