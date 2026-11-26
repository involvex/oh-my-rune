--!strict
-- Calls the @involvex/oh-my-gui server plugin's DashboardRpc over HTTP.
-- POST /api/rpc/oh-my-gui/<method>?location[directory]=...

local rpc = {}

export type Entry = {
	ok: boolean,
	loading: boolean,
	error: string?,
	output: any?,
	attempt: number,
	fetchedAt: number,
}

export type Cache = {
	[string]: Entry,
}

local RPC_ID = "oh-my-gui"
local STALE_MS = 4000

local function key(method: string, sessionId: string): string
	return `{method}:{sessionId}`
end

local function pathFor(Server: ServerService, directory: string, method: string): string
	return `/api/rpc/{RPC_ID}/{method}?location%5Bdirectory%5D={Server:EncodeUri(directory)}`
end

local function parseOutput(res: ServerResponse): (any?, string?)
	if not res.ok then
		local msg = res.error
		if type(msg) ~= "string" or msg == "" then
			msg = `HTTP {res.status}`
		end
		return nil, msg
	end
	local json = res.json
	if type(json) ~= "table" then
		return nil, "empty response"
	end
	local output = (json :: any).output
	if output == nil and type((json :: any).data) == "table" then
		output = ((json :: any).data :: any).output
	end
	if output == nil then
		-- Some servers unwrap and return the method output as the body.
		if (json :: any).sessionID ~= nil or (json :: any).ok ~= nil or (json :: any).rows ~= nil then
			return json, nil
		end
		return nil, "missing output"
	end
	return output, nil
end

function rpc.empty(): Entry
	return {
		ok = false,
		loading = false,
		error = nil,
		output = nil,
		attempt = 0,
		fetchedAt = 0,
	}
end

function rpc.get(cache: Cache, method: string, sessionId: string): Entry
	local k = key(method, sessionId)
	local entry = cache[k]
	if entry == nil then
		return rpc.empty()
	end
	return entry
end

-- Starts a fetch when missing, stale, or forced. Safe to call from render (spawns work).
function rpc.ensure(
	cache: Cache,
	Server: ServerService,
	changed: Signal<()>,
	method: string,
	sessionId: string,
	directory: string,
	input: any,
	force: boolean?
): Entry
	if sessionId == "" or directory == "" then
		return rpc.empty()
	end
	local k = key(method, sessionId)
	local entry = cache[k]
	local now = os.clock() * 1000
	if entry and entry.loading then
		return entry
	end
	local fresh = entry and entry.ok and (now - entry.fetchedAt) < STALE_MS
	if fresh and not force then
		return entry :: Entry
	end

	local attempt = if entry then entry.attempt + 1 else 1
	local nextEntry: Entry = {
		ok = if entry then entry.ok else false,
		loading = true,
		error = if entry then entry.error else nil,
		output = if entry then entry.output else nil,
		attempt = attempt,
		fetchedAt = if entry then entry.fetchedAt else 0,
	}
	cache[k] = nextEntry
	-- Handlers (force refresh) need an immediate redraw; render-time fetches must not
	-- Fire mid-frame — the current paint already sees loading/output from nextEntry.
	if force then
		changed:Fire()
	end

	task.spawn(function()
		local res = Server:RequestAsync("POST", pathFor(Server, directory, method), { input = input })
			or ({ ok = false, status = 0, text = "", error = "no response" } :: any)
		local current = cache[k]
		if current == nil or current.attempt ~= attempt then
			return
		end
		local output, err = parseOutput(res)
		cache[k] = {
			ok = output ~= nil,
			loading = false,
			error = err,
			output = output,
			attempt = attempt,
			fetchedAt = os.clock() * 1000,
		}
		changed:Fire()
	end)

	return nextEntry
end

return rpc
