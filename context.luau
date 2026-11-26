--!strict
-- Context tab: usage header, breakdown, provider tokens, session health (Oh My GUI parity).

local ui = require("@opencode/ui")
local format = require("./format")
local rpc = require("./rpc")

local context = {}

-- Mirrors panel.Env without requiring panel (avoids a cycle).
export type Env = {
	I18n: I18nService,
	Server: ServerService,
	Sessions: SessionsService,
	Models: ModelsService,
	cache: rpc.Cache,
	changed: Signal<()>,
}

type Series = { key: string, label: string, color: Color }

local SERIES: { Series } = {
	{ key = "system", label = "System", color = "status-info" },
	{ key = "toolSchemas", label = "Tool schemas", color = "text-interactive" },
	{ key = "user", label = "User", color = "status-success" },
	{ key = "assistant", label = "Assistant", color = "status-info" },
	{ key = "reasoning", label = "Reasoning", color = ui.hex("#f472b6") },
	{ key = "toolArgs", label = "Tool args", color = "status-warning" },
	{ key = "toolOut", label = "Tool output", color = ui.hex("#fb923c") },
	{ key = "other", label = "Other", color = "text-weak" },
}

local MUTED: UiTextProps = { size = 11, color = "text-weak" }
local LABEL: UiTextProps = { size = 12, weight = "medium", color = "text-chrome" }
local STRONG: UiTextProps = { size = 13, weight = "semibold", color = "text-strong" }

local function card(children: { UiNode }): UiNode
	return ui.col({
		w = "full",
		pad = 10,
		gap = 8,
		radius = 8,
		fill = "surface-1",
		border = "border-weak",
	}, children)
end

local function track(fill: number, tone: Color, height: number?): UiNode
	local f = math.clamp(fill, 0, 1)
	local h = height or 8
	return ui.row({ w = "full", h = h, radius = 999, fill = "surface-3", clip = true }, {
		ui.box({ h = h, grow = f, fill = tone }),
		ui.spacer({ grow = 1 - f }),
	})
end

local function stackedTrack(row: any, used: number): UiNode
	local parts: { UiNode } = {}
	if used <= 0 then
		return ui.row({ w = "full", h = 6, radius = 999, fill = "surface-3" })
	end
	for _, cat in SERIES do
		local val = tonumber(row[cat.key]) or 0
		if val > 0 then
			table.insert(parts, ui.box({
				h = 6,
				grow = val / used,
				fill = cat.color,
				opacity = 0.85,
			}))
		end
	end
	if #parts == 0 then
		return ui.row({ w = "full", h = 6, radius = 999, fill = "surface-3" })
	end
	return ui.row({ w = "full", h = 6, radius = 999, fill = "surface-3", clip = true }, parts)
end

local function liveUsage(Sessions: SessionsService, Models: ModelsService, sessionId: string): {
	modelID: string,
	agent: string,
	source: string,
	used: number,
	usable: number,
	reserve: number,
	pct: number?,
	cost: number,
	risk: string,
	input: number,
	output: number,
	reasoning: number,
	cacheRead: number,
	cacheWrite: number,
}?
	local session = Sessions:Get(sessionId)
	if session == nil or session.usage == nil then
		return nil
	end
	local u = session.usage
	local used = u.input + u.output + u.reasoning + u.cacheRead + u.cacheWrite
	local usable = 0
	local providerId = session.usageProviderId or session.providerId
	local modelId = session.usageModelId or session.modelId
	if providerId and modelId then
		local info = Models:Get(providerId, modelId)
		usable = tonumber(info.contextLimit) or 0
	end
	local pct = format.pctNumber(used, usable)
	local reserve = if usable > 0 then math.floor(usable * 0.2 + 0.5) else 0
	return {
		modelID = modelId or "unknown model",
		agent = session.agent or "agent",
		source = "session",
		used = used,
		usable = usable,
		reserve = reserve,
		pct = pct,
		cost = session.cost or 0,
		risk = format.risk(pct),
		input = u.input,
		output = u.output,
		reasoning = u.reasoning,
		cacheRead = u.cacheRead,
		cacheWrite = u.cacheWrite,
	}
end

local function estimateHeader(row: any): {
	modelID: string,
	agent: string,
	source: string,
	used: number,
	usable: number,
	reserve: number,
	pct: number?,
	cost: number,
	risk: string,
}
	local used = tonumber(row.ctx) or 0
	local usable = tonumber(row.usable) or 0
	local pct = format.pctNumber(used, usable)
	return {
		modelID = tostring(row.modelID or "unknown model"),
		agent = tostring(row.agent or "agent"),
		source = tostring(row.source or "estimate"),
		used = used,
		usable = usable,
		reserve = tonumber(row.reserve) or 0,
		pct = pct,
		cost = 0,
		risk = format.risk(pct),
	}
end

local function usageCard(h: any): UiNode
	local pct = h.pct :: number?
	local tone = format.pctColor(pct)
	local pctLabel = if pct == nil then "n/a" else string.format("%.0f%%", pct)
	local left = if h.usable > 0
		then `{format.tokens(h.used)} / {format.tokens(h.usable)}`
		else `{format.tokens(h.used)} tokens · limit unknown`
	local rightParts = {}
	if h.usable > 0 then
		table.insert(rightParts, `reserve {format.tokens(h.reserve)}`)
	end
	if h.risk ~= "unknown" then
		table.insert(rightParts, h.risk)
	end
	local subtitle = `{h.agent} · {h.source}`
	if h.cost > 0 then
		subtitle = `{subtitle} · {format.usd(h.cost)}`
	end

	return card({
		ui.row({ w = "full", gap = 8, align = "center" }, {
			ui.col({ grow = 1, shrink = true, minW = 0, gap = 2 }, {
				ui.text(h.modelID, STRONG, { truncate = true }),
				ui.text(subtitle, MUTED, { truncate = true }),
			}),
			ui.col({ gap = 1, align = "end" }, {
				ui.text(pctLabel, { size = 14, weight = "semibold", color = tone }),
				ui.text("used", MUTED),
			}),
		}),
		track(if pct then pct / 100 else 0, tone, 8),
		ui.row({ w = "full", justify = "between" }, {
			ui.text(left, MUTED),
			ui.text(table.concat(rightParts, " · "), MUTED),
		}),
	})
end

local function breakdownCard(I18n: I18nService, row: any): UiNode
	local used = tonumber(row.ctx) or 0
	local rows: { UiNode } = {
		ui.row({ w = "full", justify = "between", align = "center" }, {
			ui.text(I18n:T("context.breakdown"), LABEL),
			ui.text(`{format.tokens(used)} total`, MUTED),
		}),
		stackedTrack(row, used),
	}
	for _, cat in SERIES do
		local val = tonumber(row[cat.key]) or 0
		local share = if used > 0 then math.clamp(val / used, 0, 1) else 0
		table.insert(
			rows,
			ui.row({
				w = "full",
				gap = 8,
				align = "center",
				opacity = if val == 0 then 0.4 else 1,
			}, {
				ui.text(cat.label, MUTED, { w = 84, noWrap = true }),
				ui.col({ grow = 1, shrink = true, minW = 0 }, {
					track(share, cat.color, 4),
				}),
				ui.text(format.tokens(val), MUTED, { w = 48, textAlign = "end" }),
			})
		)
	end
	return card(rows)
end

local function providerCard(I18n: I18nService, live: any): UiNode
	return card({
		ui.row({ w = "full", justify = "between", align = "center" }, {
			ui.text(I18n:T("context.provider"), LABEL),
			ui.text(format.usd(live.cost), MUTED),
		}),
		ui.row({ w = "full", gap = 10 }, {
			ui.col({ grow = 1, gap = 4 }, {
				ui.text(`Input: {format.tokens(live.input)}`, MUTED),
				ui.text(`Reasoning: {format.tokens(live.reasoning)}`, MUTED),
				ui.text(`Cache write: {format.tokens(live.cacheWrite)}`, MUTED),
			}),
			ui.col({ grow = 1, gap = 4 }, {
				ui.text(`Output: {format.tokens(live.output)}`, MUTED),
				ui.text(`Cache read: {format.tokens(live.cacheRead)}`, MUTED),
			}),
		}),
	})
end

local function healthCard(I18n: I18nService, h: any, fallbackRisk: string, hasTotal: boolean): { UiNode }
	local risk = tostring(h.compactionRisk or fallbackRisk or "unknown")
	local tone = format.riskColor(risk)
	local nodes: { UiNode } = {}
	local guidance = ""
	if risk == "high" then
		guidance = I18n:T("context.guidance.high")
	elseif risk == "medium" then
		guidance = I18n:T("context.guidance.medium")
	elseif not hasTotal and (tonumber(h.totalTokens) or 0) > 0 then
		guidance = I18n:T("context.guidance.unknownLimit")
	end
	if guidance ~= "" then
		table.insert(
			nodes,
			ui.col({
				w = "full",
				pad = 10,
				gap = 4,
				radius = 8,
				fill = "surface-1",
				border = tone,
			}, {
				ui.text(I18n:T("context.guidance"), { size = 12, weight = "semibold", color = tone }),
				ui.text(guidance, { size = 11, color = "text-chrome", wrap = true }),
			})
		)
	end
	local hookErr = tonumber(h.hookErrors) or 0
	local hooksLine = `Hooks: {format.int(tonumber(h.hookCount) or 0)}`
	if hookErr > 0 then
		hooksLine = `{hooksLine} · {hookErr} err`
	end
	table.insert(
		nodes,
		card({
			ui.row({ w = "full", justify = "between", align = "center" }, {
				ui.text(I18n:T("context.health"), LABEL),
				ui.text(`compaction: {risk}`, { size = 11, weight = "semibold", color = tone }),
			}),
			ui.row({ w = "full", gap = 10 }, {
				ui.col({ grow = 1, gap = 4 }, {
					ui.text(hooksLine, MUTED),
					ui.text(`Prompt est.: {format.tokens(tonumber(h.promptTokensEst) or 0)}`, MUTED),
				}),
				ui.col({ grow = 1, gap = 4 }, {
					ui.text(`Tool calls: {format.int(tonumber(h.toolCalls) or 0)}`, MUTED),
					ui.text(`Output est.: {format.tokens(tonumber(h.outputTokensEst) or 0)}`, MUTED),
				}),
			}),
			ui.text(
				`Last hook: {format.dash(h.lastHookAt)}`,
				MUTED
			),
		})
	)
	return nodes
end

function context.render(view: View, env: Env, sessionId: string, directory: string): UiNode
	local entry = rpc.ensure(env.cache, env.Server, env.changed, "context", sessionId, directory, {
		sessionID = sessionId,
	})
	local healthEntry = rpc.ensure(env.cache, env.Server, env.changed, "health", sessionId, directory, {
		sessionID = sessionId,
	})
	local live = liveUsage(env.Sessions, env.Models, sessionId)
	local rows = if type(entry.output) == "table" then (entry.output :: any).rows else nil
	local estimate = if type(rows) == "table" and #rows > 0 then rows[1] else nil
	local header = if live
		then {
			modelID = live.modelID,
			agent = live.agent,
			source = live.source,
			used = live.used,
			usable = live.usable,
			reserve = live.reserve,
			pct = live.pct,
			cost = live.cost,
			risk = live.risk,
		}
		elseif estimate then estimateHeader(estimate)
		else nil

	local statusText: string
	if live then
		statusText = env.I18n:T("context.live")
	elseif entry.ok and estimate then
		statusText = env.I18n:T("context.estimateOk")
	elseif entry.loading then
		statusText = env.I18n:T("loading")
	elseif entry.error then
		statusText = env.I18n:T("context.estimateFail")
	else
		statusText = env.I18n:T("context.estimateNone")
	end

	local body: { UiNode } = {
		ui.row({ w = "full", gap = 8, align = "center" }, {
			ui.text(statusText, MUTED, { grow = 1, shrink = true, wrap = true }),
			ui.button({
				key = "omg-context-refresh",
				text = if entry.loading or healthEntry.loading
					then env.I18n:T("context.refreshing")
					else env.I18n:T("context.refresh"),
				variant = "neutral",
				size = "small",
				disabled = entry.loading or healthEntry.loading,
				onPress = view:Handler(function()
					rpc.ensure(env.cache, env.Server, env.changed, "context", sessionId, directory, {
						sessionID = sessionId,
					}, true)
					rpc.ensure(env.cache, env.Server, env.changed, "health", sessionId, directory, {
						sessionID = sessionId,
					}, true)
				end),
			}),
		}),
	}

	if header then
		table.insert(body, usageCard(header))
	elseif entry.loading then
		table.insert(
			body,
			ui.row({ w = "full", gap = 8, py = 12, align = "center" }, {
				ui.loader({ size = 16 }),
				ui.text(env.I18n:T("loading"), MUTED),
			})
		)
	elseif not entry.ok then
		local message = if entry.error and entry.error ~= ""
			then env.I18n:T("error.generic", { message = entry.error })
			else env.I18n:T("error.rpc")
		table.insert(body, ui.text(message, { size = 12, color = "status-danger", wrap = true }))
	else
		table.insert(body, ui.text(env.I18n:T("empty.context"), MUTED))
	end

	if estimate then
		table.insert(body, breakdownCard(env.I18n, estimate))
	end

	if live then
		table.insert(body, providerCard(env.I18n, live))
	end

	if type(healthEntry.output) == "table" and type((healthEntry.output :: any).data) == "table" then
		local h = (healthEntry.output :: any).data
		local fallbackRisk = if header then header.risk else "unknown"
		local hasTotal = header ~= nil and header.usable > 0
		for _, node in healthCard(env.I18n, h, fallbackRisk, hasTotal) do
			table.insert(body, node)
		end
	end

	if estimate and estimate.updatedAt then
		local foot = if live then "usage + estimate" else "estimate"
		table.insert(
			body,
			ui.text(
				`{foot} · updated {format.dash(estimate.updatedAt)}`,
				{ size = 10, color = "text-weak" }
			)
		)
	end

	return ui.col({ w = "full", gap = 10, grow = 1, scrollY = true }, body)
end

return context
