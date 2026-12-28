--!strict
-- What this menu has in the executor's workspace folder: Roblox's own pictures, worlds and sounds, if the user put
-- them there, and what it remembers. All of it works without them.
local HttpService = game:GetService("HttpService")

local Files = {}

Files.Folder = "DrawerUI/xbox" -- from when it was a part of drawer-ui, so nobody has to move the files
-- When roblox-launch-helper starts a game
Files.HelperModes = { "Never", "If Refused", "Always" }
local SAVED = `{Files.Folder}/saved.json`

export type Visited = { universe: number, place: number, name: string }
export type Saved = {
	background: string, -- one of BACKGROUNDS in Console.luau
	auto: boolean, -- it runs again in the next game
	music: number, -- how loud, in percent
	sounds: number,
	mute: boolean, -- the game makes no sound while the menu is open
	classic: string, -- Roblox's old UI in the game: one of Classic.Modes
	health: boolean, -- its health bar is there too if the game hides that
	today: boolean, -- its settings have the options of Roblox's menu of today, too
	lower: boolean, -- what the game has behind its top bar or corner moves down
	arrow: boolean, -- the old mouse cursor
	light: boolean, -- lighting from before 2019
	loading: string, -- the loading screen: one of Loading.Modes
	helper: string, -- one of Files.HelperModes
	gamepad: number?, -- its "Gamepad Sensitivity"
	key: string, -- the shortcut: "Ctrl+M", or "None"
	pad: string, -- on a gamepad: "ButtonL1+ButtonR3"
	board: { number }?, -- in VR, see Board.luau
	keys: { number }?, -- its keyboard
	emoji: { string }, -- the ones typed last on the keyboards, the newest first
	visited: { Visited }, -- the games this ran in, the last one first
}

-- What Roblox can load that file by, or nil if it isn't there
function Files.Asset(name: string): string?
	local ok, asset = pcall(function(): string?
		local path = `{Files.Folder}/{name}`
		return if isfile(path) then getcustomasset(path) else nil
	end)
	return if ok then asset else nil
end
function Files.Has(name: string): boolean
	local ok, there = pcall(function()
		return getcustomasset ~= nil and isfile(`{Files.Folder}/{name}`)
	end)
	return ok and there
end

local function percent(raw: any): number
	return if type(raw) == "number" and raw >= 0 and raw <= 100 then raw else 50
end
-- A list with that many numbers, or nil
local function numbers(raw: any, count: number): { number }?
	if type(raw) ~= "table" or #raw ~= count then
		return nil
	end
	for _, one in raw do
		if type(one) ~= "number" then
			return nil
		end
	end
	return raw
end
function Files.Load(): Saved
	local ok, raw = pcall(function(): any
		return HttpService:JSONDecode(readfile(SAVED))
	end)
	local found: any = if ok and type(raw) == "table" then raw else {}
	local visited: { Visited } = {}
	for _, one in if type(found.visited) == "table" then found.visited else {} do
		if type(one) == "table" and type(one.universe) == "number" and type(one.place) == "number" and type(one.name) == "string" then
			table.insert(visited, { universe = one.universe, place = one.place, name = one.name })
		end
	end
	local emoji: { string } = {}
	for _, one in if type(found.emoji) == "table" then found.emoji else {} do
		if type(one) == "string" and utf8.len(one) then
			table.insert(emoji, one)
		end
	end
	return { -- helper: a boolean in v2.12.0
		emoji = emoji,
		board = numbers(found.board, 6), keys = numbers(found.keys, 6),
		background = if type(found.background) == "string" then found.background elseif found.still == true then "Picture" else "Blurred", -- still: until v2.3.0
		auto = found.auto == true, music = percent(found.music), sounds = percent(found.sounds), mute = found.mute == true, classic = if type(found.classic) == "string" then found.classic else "Off", health = found.health == true, today = found.today == true, lower = found.lower == true, arrow = found.arrow == true, light = found.light == true, loading = if type(found.loading) == "string" then found.loading else "Off", helper = if found.helper == false then "Never" elseif table.find(Files.HelperModes, found.helper) then found.helper else "If Refused", visited = visited,
		gamepad = if type(found.gamepad) == "number" then math.clamp(found.gamepad, 0.2, 4) else nil, -- what Roblox's own menu allows
		key = if type(found.key) == "string" then found.key else "Home",
		pad = if type(found.pad) == "string" then found.pad else "ButtonL1+ButtonR3",
	}
end
-- Without file functions it is forgotten when the game closes
function Files.Save(saved: Saved)
	pcall(function()
		for _, path in { "DrawerUI", Files.Folder } do -- not every executor makes the outer one too
			if not isfolder(path) then
				makefolder(path)
			end
		end
		writefile(SAVED, HttpService:JSONEncode(saved))
	end)
end

-- What the next game has to know about the loading screen that it goes on with: the words on it, by their names
local ARRIVING = `{Files.Folder}/arriving.json`
function Files.Leave(place: number, words: { [string]: string })
	pcall(function()
		writefile(ARRIVING, HttpService:JSONEncode({ place = place, time = os.time(), words = words }))
	end)
end
-- Only once, and only right after that. nil: one came some other way
function Files.Arrive(place: number): { [string]: string }?
	local ok, found = pcall(function(): any
		local raw = readfile(ARRIVING)
		delfile(ARRIVING)
		return HttpService:JSONDecode(raw)
	end)
	return if ok and found.place == place and os.time() - found.time < 30 then found.words else nil
end

-- What happened with joining games, the oldest first. The helper writes into it too
local LOG = `{Files.Folder}/launch-log.txt`
local LINES = 50
function Files.ReadLog(): { string }
	local ok, lines = pcall(function(): { string }
		local all = {}
		for line in string.gmatch(if isfile(LOG) then readfile(LOG) else "", "[^\r\n]+") do
			table.insert(all, (string.gsub(line, "[^\32-\126]", "?"))) -- Roblox shows its logo for some others
		end
		return all
	end)
	return if ok then lines else {}
end
function Files.Log(what: string)
	local lines = Files.ReadLog()
	table.insert(lines, `{os.date("%m-%d %H:%M:%S")} {string.gsub(what, "%s+", " ")}`)
	pcall(writefile, LOG, table.concat(lines, "\n", math.max(1, #lines - LINES + 1)) .. "\n")
end
function Files.ClearLog()
	pcall(writefile, LOG, "")
end

-- Gives the program roblox-launch-helper, outside of the game, a request. It deletes the file as it takes it.
-- false: it doesn't run
local function request(words: string): boolean
	local path = `{Files.Folder}/launch.txt`
	local ok, taken = pcall(function(): boolean
		writefile(path, words)
		for _ = 1, 15 do
			task.wait(0.1)
			if not isfile(path) then
				return true
			end
		end
		delfile(path)
		return false
	end)
	return ok and taken
end
-- Asks it to start another game
function Files.Launch(place: number, server: string?): boolean
	return request(string.format("%d", place) .. (if server then ` {server}` else ""))
end
-- Does it run? It takes this too, but does nothing, as it isn't a game
function Files.HelperRuns(): boolean
	return request("check")
end

return Files
