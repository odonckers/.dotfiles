vim.g.tex_flavor = 'latex'
if vim.env.TEXEDIT_DIST then vim.g.vimtex_compiler_latexmk = { out_dir = 'dist' } end

if vim.env.TEXEDIT_INLINE == '1' then
    vim.g.vimtex_view_enabled = 0
    vim.api.nvim_create_autocmd('User', {
        pattern = 'VimtexEventCompileSuccess',
        callback = function()
            local pdf = vim.fn.eval("b:vimtex.compiler.get_file('pdf')")
            if pdf == '' then return end
            local block = vim.env.REX_BLOCK
            local result = vim.system({
                'rex',
                'split',
                '-s',
                block,
                '-b',
                block,
                '--focus=false',
                '--shell=none',
                '--',
                vim.fn.exepath('texpreview'),
                pdf,
                tostring(vim.fn.getpid()),
            }, { text = true }):wait()
            if result.code ~= 0 then vim.notify(result.stderr, vim.log.levels.ERROR) end
            return true
        end,
    })
elseif vim.fn.isdirectory('/Applications/Skim.app') == 1 then
    vim.g.vimtex_view_method = 'skim'
elseif vim.fn.executable('zathura') == 1 then
    vim.g.vimtex_view_method = 'zathura'
end
