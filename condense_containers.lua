--[[
Condense matching containers on the ground into as few containers as possible.

The first Location value in `match` output identifies the room. Containers in
other locations (for example, one carried by a character) are ignored.

/mode condense_containers sack
]]
local after = require('lib_after')

local M = {}

M.usage = '<item>'
M.desc = 'Condense room containers into as few containers as possible'
M.chains = true

local item
local indexes
local original_count
local destination
local source
local scanning
local saw_header
local first_location
local scan_timer
local awaiting_empty
local confirming_empty
local partial_empty

local function clear_scan_timer()
    if scan_timer then
        clear_timer(scan_timer)
        scan_timer = nil
    end
end

local function finish(remaining)
    notify('Completed', string.format(
        'condense_containers finished: %d %s containers before, %d now',
        original_count, item, remaining))
    after.finish()
end

local function fail(message)
    awaiting_empty = false
    notify('Cannot proceed', 'condense_containers stopped: ' .. message)
    set_mode('disable')
end

local function empty_next()
    if destination >= source then
        finish(source)
        return
    end

    awaiting_empty = true
    confirming_empty = false
    partial_empty = false
    send('empty ' .. indexes[source] .. ' ' .. item
        .. ' into ' .. indexes[destination] .. ' ' .. item)
end

local function source_emptied()
    awaiting_empty = false
    source = source - 1
    empty_next()
end

local function destination_filled()
    awaiting_empty = false
    destination = destination + 1
    empty_next()
end

local function confirm_empty()
    if confirming_empty then return end
    confirming_empty = true
    send('inhand')
end

local function finish_scan()
    if not scanning then return end
    scanning = false
    clear_scan_timer()

    original_count = #indexes
    destination = 1
    source = original_count

    if original_count <= 1 then
        finish(original_count)
        return
    end

    empty_next()
end

local function schedule_scan_finish(delay)
    clear_scan_timer()
    scan_timer = set_timeout(function()
        scan_timer = nil
        finish_scan()
    end, delay or 1000)
end

local function trim(value)
    return value:match('^%s*(.-)%s*$')
end

local function parse_match_row(text)
    local number, columns = text:match('^%s*(%d+)%.%s+(.+)$')
    if not number then return nil end

    -- Match uses two or more spaces to separate the Object and Location
    -- columns. Capture the latter without relying on a fixed terminal width.
    local _, location = columns:match('^(.-)%s%s+(.+)$')
    if not location then return nil end
    return tonumber(number), trim(location)
end

function M.on_start(args)
    args = after.parse(args)
    if #args == 0 then
        log('condense_containers requires an item')
        set_mode('disable')
        return
    end

    item = table.concat(args, ' ')
    indexes = {}
    original_count = 0
    destination = 1
    source = 0
    scanning = true
    saw_header = false
    first_location = nil
    awaiting_empty = false
    confirming_empty = false
    partial_empty = false

    -- This fallback also completes cleanly when `match` finds nothing.
    schedule_scan_finish(2000)
    send('match ' .. item)
end

M.reactions = {
    {
        match = '*',
        condition = function() return scanning end,
        action = function(text)
            if text:match('^%s*Object%s+Location%s*$') then
                saw_header = true
                schedule_scan_finish()
                return
            end
            if not saw_header then return end

            local number, location = parse_match_row(text)
            if not number then return end

            if not first_location then first_location = location end
            if location == first_location then
                indexes[#indexes + 1] = number
            end
            schedule_scan_finish()
        end,
    },
    {
        match = 'Not everything * was able to fit',
        condition = function() return awaiting_empty end,
        action = function()
            partial_empty = true
            confirm_empty()
        end,
    },
    {
        match = 'There is not enough room to put',
        condition = function() return awaiting_empty end,
        action = function()
            partial_empty = true
            confirm_empty()
        end,
    },
    {
        match = 'You empty',
        condition = function() return awaiting_empty end,
        action = confirm_empty,
    },
    {
        match = 'has nothing in it',
        condition = function() return awaiting_empty end,
        action = source_emptied,
    },
    {
        match = '^You are holding *',
        condition = function()
            return awaiting_empty and confirming_empty
        end,
        action = function()
            if partial_empty then
                destination_filled()
            else
                source_emptied()
            end
        end,
    },
    {
        match = {"You can't empty", "You don't see", "There aren't that many",
            'is closed', 'must be open', 'not a container',
            'Your hands must be empty', "You don't have enough free hands",
            'You do not have enough free hands'},
        condition = function() return awaiting_empty end,
        action = fail,
    },
}

function M.on_stop()
    scanning = false
    awaiting_empty = false
    clear_scan_timer()
end

return M
