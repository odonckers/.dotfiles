-- >>> leaf >>>
-- Managed by `leaf rex install`; `leaf rex uninstall` removes it.
-- plugin: a55ea9689b312a41
dofile("/Users/odonckers/.config/rex/plugins/leaf/init.lua").setup({ bin = { "/Users/odonckers/.cargo/bin/leaf" } })
-- open: idle
-- <<< leaf <<<

-- Axel: open the floating launcher/inbox from anywhere in Rex.
-- Append to ~/.config/rex/init.lua and run `rex config reload`.
rex.action({
	name = "axel",
	title = "Axel: launcher / inbox",
	description = "Open Axel as a floating centered pane in the current window",
	category = "Agents",
	run = function(ctx)
		rex.session.new_layer({
			session_id = ctx.session_id,
			bounds = { 0.15, 0.10, 0.70, 0.80 },
			focus = true,
			layout = {
				block = {
					flavor = "com.superlogical.terminal.shell",
					label = "axel",
					options = { command = { "axel", "ui" }, exit = { on_completion = true } },
				},
			},
		})
	end,
})
rex.bind("ctrl+a>a", "axel")

-- Coder workspaces: Coder: Set Up / Start / Stop Workspace in the palette.
dofile(os.getenv("HOME") .. "/.config/rex/coder/init.lua").setup()

-- >>> axel: managed by `axel rex setup`; remove with `axel rex setup --remove`
require("axel")
-- <<< axel

-- rex.nvim
local home = os.getenv("HOME")
local prompt = loadfile(home .. "/.local/share/nvim/site/pack/core/opt/rex.nvim/rex/prompt.lua")
if prompt then
    prompt({ test = "Run Nearest Test", breakpoint = "Toggle Breakpoint" })
end
rex.set("resume.trust.nvim", {
    command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/rex") },
})
