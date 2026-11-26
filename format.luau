--!strict

local format = {}

function format.int(n: number): string
	local v = math.floor(n + 0.5)
	local sign = if v < 0 then "-" else ""
	local s = tostring(math.abs(v))
	local out = {}
	local i = #s
	local group = 0
	while i > 0 do
		table.insert(out, 1, string.sub(s, i, i))
		group += 1
		if group == 3 and i > 1 then
			table.insert(out, 1, ",")
			group = 0
		end
		i -= 1
	end
	return sign .. table.concat(out)
end

-- Compact tokens: 123.1k, 1.2M (same idea as Oh My GUI formatTokens).
function format.tokens(n: number): string
	local v = math.abs(n)
	local sign = if n < 0 then "-" else ""
	if v < 1000 then
		return sign .. tostring(math.floor(v + 0.5))
	end
	if v < 1_000_000 then
		local k = v / 1000
		if k >= 100 then
			return sign .. string.format("%.0fk", k)
		end
		return sign .. string.format("%.1fk", k)
	end
	local m = v / 1_000_000
	if m >= 100 then
		return sign .. string.format("%.0fM", m)
	end
	return sign .. string.format("%.1fM", m)
end

function format.usd(n: number): string
	return string.format("$%.2f", n)
end

function format.pct(used: number, usable: number): string
	if usable <= 0 then
		return "—"
	end
	return string.format("%.0f%%", math.clamp(used / usable * 100, 0, 999))
end

function format.pctNumber(used: number, usable: number): number?
	if usable <= 0 then
		return nil
	end
	return math.clamp(used / usable * 100, 0, 999)
end

function format.dash(value: any): string
	if value == nil then
		return "—"
	end
	local s = tostring(value)
	if s == "" then
		return "—"
	end
	return s
end

function format.risk(pct: number?): string
	if pct == nil then
		return "unknown"
	end
	if pct >= 90 then
		return "high"
	end
	if pct >= 70 then
		return "medium"
	end
	return "low"
end

function format.riskColor(risk: string): Color
	if risk == "high" then
		return "status-danger"
	end
	if risk == "medium" then
		return "status-warning"
	end
	if risk == "low" then
		return "status-success"
	end
	return "text-weak"
end

function format.pctColor(pct: number?): Color
	return format.riskColor(format.risk(pct))
end

return format
