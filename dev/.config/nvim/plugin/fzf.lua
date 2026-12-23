require('fzf-lua').setup({
    'default',
    winopts = {
        backdrop = 100,
    },
    previewers = {
        builtin = {
            syntax_limit_b = 1024 * 100, -- 100KB
        },
    },
    oldfiles = { include_current_session = true },
    grep = {
        rg_glob = true, -- enable glob parsing
        glob_flag = '--iglob', -- case insensitive globs
        glob_separator = '%s%-%-', -- query separator pattern (lua): ' --'
    },
})

local rex = require('rex')
local function map(key, name, description)
    local run = function() rex.pick(name) end
    if not rex.pick or not rex.is_available() then
        run = '<cmd>FzfLua ' .. (name == 'grep' and 'live_grep' or name) .. '<cr>'
    end
    vim.keymap.set('n', key, run, { desc = description, silent = true })
end

map('<leader><leader>', 'files', 'Find files')
map('<leader>/', 'grep', 'Search project')
map('<leader>?', 'live_grep', 'Live grep with preview')
map('<leader>`', 'marks', 'Jump to mark')
map('<leader>e', 'oldfiles', 'Recent files')
map('<leader>r', 'resume', 'Resume picker')
map('<leader>bb', 'buffers', 'Switch buffer')

if rex.pick and rex.is_available() then
    map('grr', 'references', 'LSP references')
    map('gO', 'symbols', 'Document symbols')
    map('<leader>ws', 'workspace_symbols', 'Workspace symbols')
    map('<leader>dl', 'diagnostics', 'Project diagnostics')
end
