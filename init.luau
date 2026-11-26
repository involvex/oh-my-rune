--!strict
-- Oh My Rune: Rune UI for the @involvex/oh-my-gui server plugin (DashboardRpc).

local plugin = require("@opencode/plugin")
local ui = require("@opencode/ui")
local panel = require("@self/panel")
local rpc = require("@self/rpc")
local themes = require("@self/themes")

local PANEL_ID = "main"

return plugin.defineWindow(function(ctx)
	local I18n = ctx:GetService("I18n")
	local Store = ctx:GetService("Store")
	local Layout = ctx:GetService("Layout")
	local Sessions = ctx:GetService("Sessions")
	local Models = ctx:GetService("Models")
	local Server = ctx:GetService("Server")
	local Theme = ctx:GetService("Theme")

	themes.register(ctx)

	local changed = ctx:CreateSignal()
	local cache: rpc.Cache = {}

	local showContext = Store:Value("show-context", true)
	local showAgents = Store:Value("show-agents", true)
	local showHooks = Store:Value("show-hooks", true)
	local showInfo = Store:Value("show-info", true)
	local showJobs = Store:Value("show-jobs", true)
	local showStats = Store:Value("show-stats", true)
	local autoOpen = Store:Value("auto-open", true)
	local hooksLimit = Store:Value("hooks-limit", 80)
	local activeTab = Store:SessionValue("active-tab", "context" :: any)

	local function prefs(): panel.Prefs
		local limit = tonumber(hooksLimit:Get()) or 80
		if limit < 10 then
			limit = 10
		elseif limit > 500 then
			limit = 500
		end
		return {
			showContext = showContext:Get() ~= false,
			showAgents = showAgents:Get() ~= false,
			showHooks = showHooks:Get() ~= false,
			showInfo = showInfo:Get() ~= false,
			showJobs = showJobs:Get() ~= false,
			showStats = showStats:Get() ~= false,
			hooksLimit = limit,
		}
	end

	local function readTab(sessionId: string): panel.TabId
		local raw = tostring(activeTab:Get(sessionId) or "context")
		if
			raw == "context"
			or raw == "agents"
			or raw == "hooks"
			or raw == "info"
			or raw == "jobs"
			or raw == "stats"
		then
			return raw :: panel.TabId
		end
		return "context"
	end

	local function setTab(sessionId: string, tab: panel.TabId)
		activeTab:Set(sessionId, tab)
		changed:Fire()
	end

	local function env(): panel.Env
		return {
			I18n = I18n,
			Server = Server,
			Sessions = Sessions,
			Models = Models,
			cache = cache,
			changed = changed,
			prefs = prefs(),
			activeTab = readTab,
			setActiveTab = setTab,
		}
	end

	local function bump()
		changed:Fire()
	end

	showContext.Changed:Connect(bump)
	showAgents.Changed:Connect(bump)
	showHooks.Changed:Connect(bump)
	showInfo.Changed:Connect(bump)
	showJobs.Changed:Connect(bump)
	showStats.Changed:Connect(bump)
	autoOpen.Changed:Connect(bump)
	hooksLimit.Changed:Connect(bump)
	Theme.Changed:Connect(bump)
	I18n.Changed:Connect(bump)
	Server.Connected:Connect(function()
		table.clear(cache)
		bump()
	end)

	-- Refresh dashboard data when the server emits session or RPC-related events.
	Server:OnEvent("session"):Connect(function()
		bump()
	end)
	Server:OnEvent("rpc.oh-my-gui"):Connect(function()
		table.clear(cache)
		bump()
	end)

	-- Auto-open the panel for newly opened session tabs.
	local seen: { [string]: boolean } = {}
	local seeded = false
	local function watchSessions()
		local open = Sessions:Open()
		if not seeded then
			for _, session in open do
				seen[session.id] = true
			end
			seeded = true
			return
		end
		local live: { [string]: boolean } = {}
		for _, session in open do
			live[session.id] = true
			if not seen[session.id] then
				seen[session.id] = true
				if autoOpen:Get() ~= false and Layout:PanelState(PANEL_ID, session.id) == "closed" then
					Layout:OpenPanel(PANEL_ID, { sessionId = session.id, background = true })
				end
			end
		end
		for id in seen do
			if not live[id] then
				seen[id] = nil
			end
		end
	end
	Sessions.Changed:Connect(function()
		watchSessions()
		bump()
	end)
	Sessions.RoutedChanged:Connect(function()
		bump()
	end)
	watchSessions()

	ctx:AddCommand({
		id = "toggle",
		title = I18n:T("command.toggle"),
		description = I18n:T("command.toggle.description"),
		keywords = "oh my gui rune panel agents context hooks info dashboard",
		section = "session",
		bind = "mod+shift+g",
		slash = { name = I18n:T("command.toggle.slash") },
		requiresSession = true,
		run = function()
			Layout:TogglePanel(PANEL_ID, { transition = "default" })
		end,
	})

	ctx:AddMenuItem({
		menu = "session.panel",
		id = PANEL_ID,
		title = I18n:T("menu.toggle"),
		description = I18n:T("menu.description"),
		icon = "window-analytics",
		keybind = "toggle",
		opened = function(sessionId: string)
			return Layout:PanelState(PANEL_ID, sessionId) ~= "closed"
		end,
		run = function()
			Layout:TogglePanel(PANEL_ID, { transition = "default" })
		end,
	})

	ctx:AddPanel({
		id = PANEL_ID,
		title = I18n:T("panel.title"),
		description = I18n:T("panel.description"),
		icon = "window-analytics",
		order = 40,
		wide = true,
		width = 380,
		fallback = true,
		mobile = { kind = "tab", title = I18n:T("panel.title"), order = 1, icon = "window-analytics" },
		render = function(view, props)
			local session = Sessions:Get(props.sessionId)
			local sessionVersion = if session then session.version else 0
			local version =
				`{props.sessionId}:{sessionVersion}:{changed:Version()}:{Theme:Current().id}:{I18n:Locale().id}`
			return view:Memo("oh-my-rune-panel", version, function()
				return panel.render(view, env(), props)
			end)
		end,
	})

	local function switchRow(
		view: View,
		id: string,
		titleKey: string,
		descriptionKey: string?,
		store: StoreValue<boolean>
	): UiNode
		local rowProps: UiSettingsRowProps = {
			id = id,
			title = I18n:T(titleKey),
		}
		if descriptionKey then
			rowProps.description = I18n:T(descriptionKey)
		end
		return ui.settingsRow(
			rowProps,
			ui.switch({
				key = `switch-{id}`,
				label = I18n:T(titleKey),
				checked = store:Get() ~= false,
				onChange = view:Handler(function(event)
					store:Set((event :: any).checked == true)
				end),
			})
		)
	end

	ctx:AddSettingsPage({
		id = "oh-my-rune",
		icon = "window-analytics",
		title = I18n:T("settings.title"),
		description = I18n:T("settings.description"),
		entries = {
			{
				id = "auto-open",
				title = I18n:T("settings.autoOpen"),
				description = I18n:T("settings.autoOpen.description"),
				keywords = "panel open session",
			},
			{ id = "show-context", title = I18n:T("settings.showContext"), keywords = "context tokens" },
			{ id = "show-agents", title = I18n:T("settings.showAgents"), keywords = "agents" },
			{ id = "show-hooks", title = I18n:T("settings.showHooks"), keywords = "hooks" },
			{ id = "show-info", title = I18n:T("settings.showInfo"), keywords = "info health" },
			{ id = "show-jobs", title = I18n:T("settings.showJobs"), keywords = "jobs" },
			{ id = "show-stats", title = I18n:T("settings.showStats"), keywords = "stats" },
		},
		render = function(view)
			return view:Memo("oh-my-rune-settings", `{changed:Version()}:{I18n:Locale().id}`, function()
				return ui.col({ key = "omg-settings", w = "full", gap = 16 }, {
					ui.text(I18n:T("settings.section.behavior"), {
						size = 12,
						weight = "medium",
						color = "text-weak",
					}),
					ui.settingsList({ key = "omg-behavior" }, {
						switchRow(view, "auto-open", "settings.autoOpen", "settings.autoOpen.description", autoOpen),
					}),
					ui.text(I18n:T("settings.section.tabs"), {
						size = 12,
						weight = "medium",
						color = "text-weak",
					}),
					ui.settingsList({ key = "omg-tabs" }, {
						switchRow(view, "show-context", "settings.showContext", nil, showContext),
						switchRow(view, "show-agents", "settings.showAgents", nil, showAgents),
						switchRow(view, "show-hooks", "settings.showHooks", nil, showHooks),
						switchRow(view, "show-jobs", "settings.showJobs", nil, showJobs),
						switchRow(view, "show-stats", "settings.showStats", nil, showStats),
						switchRow(view, "show-info", "settings.showInfo", nil, showInfo),
					}),
				})
			end)
		end,
	})
end)
