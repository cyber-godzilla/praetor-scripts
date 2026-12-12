-- Shared empty-command handling. A success line can precede a partial-fit
-- warning. INHAND provides an ordered response boundary before disposing of
-- the source, without depending on a timer or dropping untransferred contents.
local E = {}
local pending

function E.cancel() pending = nil end

function E.start(item, destination, handlers)
    pending = {handlers = handlers, confirming = false, partial = false}
    send('empty ' .. item .. ' into ' .. destination)
end

local function complete(kind, text)
    local handlers = pending.handlers
    pending = nil
    local handler = handlers[kind] or handlers.error
    if handler then handler(text) end
end

local function confirm()
    if pending.confirming then return end
    pending.confirming = true
    send('inhand')
end

local reactions = {
    {
        match = 'Not everything * was able to fit',
        condition = function() return pending ~= nil end,
        action = function()
            pending.partial = true
            confirm()
        end,
    },
    {
        match = 'There is not enough room to put',
        condition = function() return pending ~= nil end,
        action = function()
            pending.partial = true
            confirm()
        end,
    },
    {
        match = 'You empty',
        condition = function() return pending ~= nil end,
        action = confirm,
    },
    {
        match = 'has nothing in it',
        condition = function() return pending ~= nil end,
        action = function(text) complete('done', text) end,
    },
    {
        match = '^You are holding * in your right hand and * in your left hand.$',
        condition = function() return pending ~= nil and pending.confirming end,
        action = function(text) complete(pending.partial and 'full' or 'done', text) end,
    },
    {
        match = "You can't empty",
        condition = function() return pending ~= nil end,
        action = function(text)
            complete(text:find('You can only empty containers.', 1, true)
                and 'not_container' or 'error', text)
        end,
    },
    {
        match = {'Your hands must be empty', "You don't have enough free hands", 'You do not have enough free hands'},
        condition = function() return pending ~= nil end,
        action = function(text) complete('hands', text) end,
    },
    {
        match = {"You don't see", "There aren't that many", 'is closed', 'must be open', 'not a container'},
        condition = function() return pending ~= nil end,
        action = function(text) complete('error', text) end,
    },
}

function E.before(other)
    local combined = {}
    for _, reaction in ipairs(reactions) do combined[#combined + 1] = reaction end
    for _, reaction in ipairs(other) do combined[#combined + 1] = reaction end
    return combined
end

return E
