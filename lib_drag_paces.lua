--[[
Patterns for the drag_paces mode.

Lit rooms report an arrival. Dark rooms replace that line with a visibility
message, which counts only after the game announces a drag to another room.

`blocked` lists the failures worth reacting to immediately; drag_paces also
runs a timeout, so a failure that is not named here still stalls the run
rather than looping. Add lines here to shorten the wait, not to make the
mode notice at all.
]]
local S = {}

S.arrived = {'You arrive'}
S.dragging = {'^You drag * to *, to the *.$', '^You drag * through *.$'}
S.dark = '^It is too dark to see anything.$'

S.blocked = {
    "You can't go that way",
    'There is no exit',
    'You must be standing',
    "You don't see",
    'too deep',    -- the water is too deep to drag through
    'too steep',   -- the slope is too steep to drag up
}

return S
