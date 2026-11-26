--!strict
-- Side-panel body: tab strip + context / agents / hooks / info (and stubs for jobs / stats).

local ui = require("@opencode/ui")
-- Peers of this module use ./…; @self/… would look under panel/.
local format = require("./format")
local rpc = require("./rpc")
local context = require("./context")

local panel = {}

export type TabId = "context" | "agents" | "hooks" | "info" | "jobs" | "stats"

export type Prefs = {
	showContext: boolean,
	showAgents: boolean,
	showHooks: boolean,
	showInfo: boolean,
	showJobs: boolean,
	showStats: boolean,
	hooksLimit: number,
}

export type Env = {
	I18n: I18nService,
	Server: ServerService,
	Sessions: SessionsService,
	Models: ModelsService,
	cache: rpc.Cache,
	changed: Signal<()>,
	prefs: Prefs,
	activeTab: (sessionId: string) -> TabId,
	setActiveTab: (sessionId: string, tab: TabId) -> (),
}

local MUTED: UiTextProps = { size = 12, color = "text-weak" }
local STRONG: UiTextProps = { size = 13, weight = "semibold", color = "text-strong" }
local MONO: UiTextProps = { size = 12, mono = true, color = "text-chrome" }

local function metric(label: string, value: string): UiNode
	return ui.col({ grow = 1, gap = 3, minW = 0 }, {
		ui.text(label, MUTED),
		ui.text(value, STRONG, { truncate = true }),
	})
end

local function notice(text: string): UiNode
	return ui.text(text, { size = 13, color = "text-weak", wrap = true, py = 12 })
end

local function errorRow(I18n: I18nService, entry: rpc.Entry, onRetry: UiHandler): UiNode
	local message = if entry.error and entry.error ~= ""
		then I18n:T("error.generic", { message = entry.error })
		else I18n:T("error.rpc")
	return ui.col({ w = "full", gap = 8, py = 8 }, {
		ui.text(message, { size = 13, color = "status-danger", wrap = true }),
		ui.button({
			key = "omg-retry",
			text = I18n:T("refresh"),
			variant = "neutral",
			size = "small",
			onPress = onRetry,
		}),
	})
end

local function loadingRow(I18n: I18nService): UiNode
	return ui.row({ w = "full", gap = 8, py = 16, align = "center" }, {
		ui.loader({ size = 16 }),
		ui.text(I18n:T("loading"), MUTED),
	})
end

local function tabButton(
	view: View,
	env: Env,
	sessionId: string,
	id: TabId,
	label: string,
	active: TabId
): UiNode
	local selected = active == id
	return ui.row({
		key = `tab-{id}`,
		role = "button",
		label = label,
		h = 28,
		px = 10,
		radius = 6,
		align = "center",
		fill = if selected then "surface-2" else nil,
		hover = "surface-hover",
		press = "surface-press",
		onPress = view:Handler(function()
			env.setActiveTab(sessionId, id)
		end),
	}, {
		ui.text(label, {
			size = 12,
			weight = if selected then "semibold" else "regular",
			color = if selected then "text-strong" else "text-weak",
		}),
	})
end

local function visibleTabs(prefs: Prefs): { TabId }
	local tabs: { TabId } = {}
	if prefs.showContext then
		table.insert(tabs, "context")
	end
	if prefs.showAgents then
		table.insert(tabs, "agents")
	end
	if prefs.showHooks then
		table.insert(tabs, "hooks")
	end
	if prefs.showJobs then
		table.insert(tabs, "jobs")
	end
	if prefs.showStats then
		table.insert(tabs, "stats")
	end
	if prefs.showInfo then
		table.insert(tabs, "info")
	end
	return tabs
end

function panel.resolveTab(prefs: Prefs, requested: TabId): TabId
	local tabs = visibleTabs(prefs)
	if #tabs == 0 then
		return "context"
	end
	for _, id in tabs do
		if id == requested then
			return requested
		end
	end
	return tabs[1]
end

local function renderAgents(view: View, env: Env, sessionId: string, directory: string): UiNode
	local entry = rpc.ensure(env.cache, env.Server, env.changed, "agents", sessionId, directory, {
		sessionID = sessionId,
	})
	if entry.loading and entry.output == nil then
		return loadingRow(env.I18n)
	end
	if not entry.ok or type(entry.output) ~= "table" then
		return errorRow(env.I18n, entry, view:Handler(function()
			rpc.ensure(env.cache, env.Server, env.changed, "agents", sessionId, directory, {
				sessionID = sessionId,
			}, true)
		end))
	end
	local agents = (entry.output :: any).agents
	if type(agents) ~= "table" or #agents == 0 then
		return notice(env.I18n:T("empty.agents"))
	end
	local nodes: { UiNode } = {}
	for i, agent in agents do
		local tools = agent.tools
		local toolLabel = "—"
		if type(tools) == "table" and #tools > 0 then
			local names = {}
			for j, t in tools do
				if j > 4 then
					table.insert(names, "…")
					break
				end
				table.insert(names, tostring(t))
			end
			toolLabel = table.concat(names, ", ")
		end
		table.insert(
			nodes,
			ui.col({
				key = `agent-{i}-{tostring(agent.id)}`,
				w = "full",
				pad = 10,
				gap = 4,
				radius = 6,
				fill = "surface-1",
				border = "border-weak",
			}, {
				ui.row({ w = "full", gap = 8, align = "center" }, {
					ui.text(format.dash(agent.name or agent.id), STRONG, { truncate = true, shrink = true }),
					ui.spacer(),
					ui.text(
						if agent.active then env.I18n:T("label.active") else env.I18n:T("label.inactive"),
						MUTED
					),
				}),
				ui.text(format.dash(agent.description), MUTED, { wrap = true }),
				ui.row({ w = "full", gap = 12 }, {
					ui.text(`{env.I18n:T("label.mode")}: {format.dash(agent.mode)}`, MUTED),
					ui.text(`{env.I18n:T("label.model")}: {format.dash(agent.modelID)}`, MUTED),
				}),
				ui.text(`{env.I18n:T("label.tools")}: {toolLabel}`, MUTED, { wrap = true }),
			})
		)
	end
	return ui.col({ w = "full", gap = 8, grow = 1, scrollY = true }, nodes)
end

local function renderHooks(view: View, env: Env, sessionId: string, directory: string): UiNode
	local entry = rpc.ensure(env.cache, env.Server, env.changed, "hooks", sessionId, directory, {
		sessionID = sessionId,
		limit = env.prefs.hooksLimit,
	})
	if entry.loading and entry.output == nil then
		return loadingRow(env.I18n)
	end
	if not entry.ok or type(entry.output) ~= "table" then
		return errorRow(env.I18n, entry, view:Handler(function()
			rpc.ensure(env.cache, env.Server, env.changed, "hooks", sessionId, directory, {
				sessionID = sessionId,
				limit = env.prefs.hooksLimit,
			}, true)
		end))
	end
	local entries = (entry.output :: any).entries
	if type(entries) ~= "table" or #entries == 0 then
		return notice(env.I18n:T("empty.hooks"))
	end
	local nodes: { UiNode } = {}
	for i, hook in entries do
		if i > 40 then
			break
		end
		local status = tostring(hook.status or "")
		local tone: Color = if status == "error" or status == "fail" or status == "failed"
			then "status-danger"
			elseif status == "ok" or status == "success" or status == "done" then "status-success"
			else "text-weak"
		table.insert(
			nodes,
			ui.row({
				key = `hook-{i}-{tostring(hook.ts)}`,
				w = "full",
				gap = 8,
				px = 8,
				py = 6,
				align = "center",
				radius = 4,
				hover = "surface-hover",
			}, {
				ui.box({ w = 6, h = 6, radius = 3, fill = tone }),
				ui.col({ grow = 1, shrink = true, minW = 0, gap = 2 }, {
					ui.row({ w = "full", gap = 8 }, {
						ui.text(format.dash(hook.type), MONO, { noWrap = true }),
						ui.text(format.dash(hook.tool), MUTED, { truncate = true, shrink = true }),
					}),
					ui.text(format.dash(hook.summary), MUTED, { truncate = true }),
				}),
			})
		)
	end
	return ui.col({ w = "full", gap = 2, grow = 1, scrollY = true }, nodes)
end

local function renderInfo(view: View, env: Env, sessionId: string, directory: string): UiNode
	local overview = rpc.ensure(env.cache, env.Server, env.changed, "overview", sessionId, directory, {
		sessionID = sessionId,
	})
	local health = rpc.ensure(env.cache, env.Server, env.changed, "health", sessionId, directory, {
		sessionID = sessionId,
	})
	if (overview.loading or health.loading) and overview.output == nil and health.output == nil then
		return loadingRow(env.I18n)
	end
	if (not overview.ok and not overview.loading) and (not health.ok and not health.loading) then
		return errorRow(env.I18n, overview, view:Handler(function()
			rpc.ensure(env.cache, env.Server, env.changed, "overview", sessionId, directory, {
				sessionID = sessionId,
			}, true)
			rpc.ensure(env.cache, env.Server, env.changed, "health", sessionId, directory, {
				sessionID = sessionId,
			}, true)
		end))
	end

	local data = if type(overview.output) == "table" then (overview.output :: any).data else nil
	local h = if type(health.output) == "table" then (health.output :: any).data else nil
	local mcpLabel = "—"
	if type(data) == "table" and type(data.mcp) == "table" and #data.mcp > 0 then
		local names = {}
		for i, name in data.mcp do
			if i > 6 then
				table.insert(names, "…")
				break
			end
			table.insert(names, tostring(name))
		end
		mcpLabel = table.concat(names, ", ")
	end

	local cards: { UiNode } = {
		ui.col({ w = "full", pad = 12, gap = 8, radius = 6, fill = "surface-1", border = "border-weak" }, {
			ui.row({ w = "full", gap = 8 }, {
				metric(env.I18n:T("label.agent"), format.dash(if data then data.agent else nil)),
				metric(env.I18n:T("label.model"), format.dash(if data then data.modelID else nil)),
			}),
			metric(env.I18n:T("label.directory"), format.dash(if data then data.directory else directory)),
			metric(env.I18n:T("label.mcp"), mcpLabel),
		}),
	}
	if type(h) == "table" then
		local total = tonumber(h.totalTokens) or 0
		local usable = tonumber(h.usable) or 0
		table.insert(
			cards,
			ui.col({ w = "full", pad = 12, gap = 8, radius = 6, fill = "surface-1", border = "border-weak" }, {
				ui.row({ w = "full", gap = 8 }, {
					metric(env.I18n:T("label.tokens"), `{format.int(total)} ({format.pct(total, usable)})`),
					metric(env.I18n:T("label.hooks"), format.int(tonumber(h.hookCount) or 0)),
				}),
				ui.row({ w = "full", gap = 8 }, {
					metric(env.I18n:T("label.risk"), format.dash(h.compactionRisk)),
					metric(env.I18n:T("label.source"), format.dash(h.source)),
				}),
				ui.text(`{env.I18n:T("label.updated")}: {format.dash(h.updatedAt)}`, MUTED),
			})
		)
	end
	return ui.col({ w = "full", gap = 10, grow = 1, scrollY = true }, cards)
end

function panel.render(view: View, env: Env, props: PanelProps): UiNode
	local sid = props.sessionId
	local directory = props.directory
	if sid == "" then
		return ui.col({ w = "full", h = "full", pad = 16, fill = "bg-base" }, {
			notice(env.I18n:T("empty.session")),
		})
	end

	local tabs = visibleTabs(env.prefs)
	local active = panel.resolveTab(env.prefs, env.activeTab(sid))
	local tabButtons: { UiNode } = {}
	for _, id in tabs do
		local labelKey = `tab.{id}`
		table.insert(tabButtons, tabButton(view, env, sid, id, env.I18n:T(labelKey), active))
	end

	local body: UiNode
	if active == "context" then
		body = context.render(view, {
			I18n = env.I18n,
			Server = env.Server,
			Sessions = env.Sessions,
			Models = env.Models,
			cache = env.cache,
			changed = env.changed,
		}, sid, directory)
	elseif active == "agents" then
		body = renderAgents(view, env, sid, directory)
	elseif active == "hooks" then
		body = renderHooks(view, env, sid, directory)
	elseif active == "info" then
		body = renderInfo(view, env, sid, directory)
	elseif active == "jobs" then
		body = notice(env.I18n:T("empty.jobs"))
	else
		body = notice(env.I18n:T("empty.stats"))
	end

	return ui.col({ w = "full", h = "full", fill = "bg-base", pad = 12, gap = 10 }, {
		ui.row({ w = "full", gap = 4, wrap = true, align = "center" }, tabButtons),
		ui.col({ w = "full", grow = 1, minH = 0 }, { body }),
	})
end

return panel
