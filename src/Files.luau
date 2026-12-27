--!strict
-- What this menu has in the executor's workspace folder: Roblox's own pictures, worlds and sounds, if the user put
-- them there, and what it remembers. All of it works without them.
local HttpService = game:GetService("HttpService")

local Files = {}

Files.Folder = "DrawerUI/xbox" -- where it was as a part of drawer-ui, so nobody has to move it
local SAVED = `{Files.Folder}/saved.json`

export type Visited = { universe: number, place: number, name: string }
export type Saved = {
	still: boolean, -- no moving world behind it
	music: number, -- how loud, in percent
	sounds: number,
	key: string, -- the shortcut, as drawer-ui writes them: "Ctrl+M", or "None"
	pad: string, -- on a gamepad: "ButtonL1+ButtonR3"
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
	return {
		still = found.still == true, music = percent(found.music), sounds = percent(found.sounds), visited = visited,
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
