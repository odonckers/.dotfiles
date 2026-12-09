-- coder for Rex: start Coder workspaces and connect Rex.app to them.
--
-- Load it from ~/.config/rex/init.lua:
--
--   dofile(os.getenv("HOME") .. "/.config/rex/coder/init.lua").setup()
--
-- The actions pick a workspace in the palette, then hand the slow part
-- (coder start can take minutes, and an action gets 30 seconds) to
-- workspace.sh beside this file. It runs in a floating pane you can watch,
-- or in the background with notifications when the session is on a remote
-- host, since a pane there would run on that host.

local M = {}

local SHELL = "com.superlogical.terminal.shell"
local HOME = os.getenv("HOME") or ""
local DIR = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or (HOME .. "/.config/rex/coder")
local SCRIPT = DIR .. "/workspace.sh"

local PATH = table.concat({
	HOME .. "/.local/bin",
	"/opt/homebrew/bin",
	"/usr/local/bin",
	HOME .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS",
	os.getenv("PATH") or "/usr/bin:/bin",
}, ":")

local function fail(message)
	error("coder: " .. message, 0)
end

local function workspaces()
	local result, err = rex.exec({ "coder", "list", "-o", "json" }, { env = { PATH = PATH }, timeout = 20 })
	if result == nil then fail("couldn't run coder (" .. tostring(err) .. ")") end
	if not result.ok then fail("coder list failed: " .. (result.stderr ~= "" and result.stderr or "no output")) end
	local list = rex.json.decode(result.stdout)
	if type(list) ~= "table" or #list == 0 then fail("you have no Coder workspaces") end
	return list
end

local function pick(title, filter)
	local items = {}
	for _, ws in ipairs(workspaces()) do
		local status = ws.latest_build and ws.latest_build.status or "unknown"
		if filter == nil or filter(status) then
			items[#items + 1] = {
				id = ws.name,
				title = ws.name,
				subtitle = status .. " · " .. (ws.template_name or ""),
			}
		end
	end
	if #items == 0 then fail("no workspace to " .. title:lower()) end
	if #items == 1 then return items[1].id end
	local choice, why = rex.ui.pick{ title = title, items = items }
	if choice == nil then
		if why == "cancelled" then return nil end
		fail("couldn't show the workspace picker (" .. tostring(why) .. ")")
	end
	return choice
end

-- The Rex.app client to connect: the one that asked, or else the connected app
-- (when the action came from the CLI, ctx.client_id is the CLI's own client).
local function app_client(ctx)
	local listed = rex.call("client.list")
	local fallback = ""
	for _, c in ipairs(type(listed) == "table" and listed.clients or {}) do
		if c.info and c.info.kind == "app" and c.connection_state == "connected" then
			if c.client_id == ctx.client_id then return c.client_id end
			if fallback == "" then fallback = c.client_id end
		end
	end
	return fallback
end

local function run(ctx, mode, ws)
	local argv = { "/usr/bin/env", "PATH=" .. PATH, "/bin/sh", SCRIPT, mode, ws, app_client(ctx) }
	if ctx.server == nil and ctx.session_id ~= nil then
		local _, err = rex.session.new_layer{
			session_id = ctx.session_id,
			bounds = { 0.2, 0.15, 0.6, 0.5 },
			focus = true,
			layout = {
				block = {
					flavor = SHELL,
					label = "Coder: " .. ws,
					options = { command = argv, exit = { on_completion = true } },
				},
			},
		}
		if err == nil then return end
	end
	local _, err = rex.exec.start(argv, { detach = true, stdout = false, stderr = false })
	if err ~= nil then fail("couldn't start workspace.sh (" .. tostring(err) .. ")") end
end

local function is(...)
	local wanted = {}
	for _, s in ipairs({ ... }) do wanted[s] = true end
	return function(status) return wanted[status] == true end
end

function M.setup(opts)
	opts = opts or {}

	rex.action{
		name = "coder_setup",
		title = "Coder: Set Up Workspace…",
		description = "Start a Coder workspace and its Rex server, then add it to Rex with Add Remote Host,"
			.. " its address on your clipboard. If Rex already has it, connect it.",
		category = "Coder",
		keywords = "coder workspace remote host add ssh setup connect",
		args = { workspace = "string?" },
		run = function(ctx, args)
			local ws = args.workspace or pick("Set Up Workspace")
			if ws then run(ctx, "setup", ws) end
		end,
	}

	rex.action{
		name = "coder_up",
		title = "Coder: Start Workspace…",
		description = "Start a Coder workspace and its Rex server, and reconnect Rex to it.",
		category = "Coder",
		keywords = "coder workspace start up wake resume reconnect",
		args = { workspace = "string?" },
		run = function(ctx, args)
			local ws = args.workspace or pick("Start Workspace")
			if ws then run(ctx, "up", ws) end
		end,
	}

	rex.action{
		name = "coder_stop",
		title = "Coder: Stop Workspace…",
		description = "Stop a running Coder workspace.",
		category = "Coder",
		keywords = "coder workspace stop shut down sleep",
		args = { workspace = "string?" },
		run = function(ctx, args)
			local ws = args.workspace or pick("Stop Workspace", is("running", "starting"))
			if ws then run(ctx, "stop", ws) end
		end,
	}

	for short, key in pairs(opts.keys or {}) do
		rex.bind(key, "coder_" .. short)
	end
end

return M
