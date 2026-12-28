--!strict
-- What this menu has in the executor's workspace folder: Roblox's own pictures, worlds and sounds, if the user put
-- them there, and what it remembers. All of it works without them.
local HttpService = game:GetService("HttpService")

local Files = {}

Files.Folder = "DrawerUI/xbox" -- from when it was a part of drawer-ui, so nobody has to move the files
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
	return {
		emoji = emoji,
		board = numbers(found.board, 6), keys = numbers(found.keys, 6),
		background = if type(found.background) == "string" then found.background elseif found.still == true then "Picture" else "Blurred", -- still: until v2.3.0
		auto = found.auto == true, music = percent(found.music), sounds = percent(found.sounds), mute = found.mute == true, classic = if type(found.classic) == "string" then found.classic else "Off", health = found.health == true, today = found.today == true, lower = found.lower == true, arrow = found.arrow == true, visited = visited,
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

return Files
