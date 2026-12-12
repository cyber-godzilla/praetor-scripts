local macro = require('macro')

local M = {
    usage = macro.usage,
    desc = 'Hoplite rotation with a wary stance reset at berserk',
    on_start = macro.on_start,
    on_stop = macro.on_stop,
    reactions = {
        {
            match = {'^You are already in berserk stance*$', '^You are already in a berserk stance*$'},
            action = function() send('wary') end,
        },
    },
}

for _, reaction in ipairs(macro.reactions) do
    table.insert(M.reactions, reaction)
end

return M
