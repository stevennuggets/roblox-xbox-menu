--!strict
-- Roblox's main menu of the Xbox One, by itself.
local Console = require("./Console")
local Files = require("./Files")
local Games = require("./Games")
local Window = require("./Window")

local Menu = {}

Menu.Version = "2.1.0"

-- Shows the menu. Run again, it replaces the one that is there. Returns its window: Open, Close, Toggle, IsOpen, Destroy
function Menu.Start(): Window.Window
	local saved = Files.Load()
	local waiting = false
	local function save()
		if not waiting then -- a slider changes it many times a second
			waiting = true
			task.delay(0.5, function()
				waiting = false
				Files.Save(saved)
			end)
		end
	end
	local window = Window.New(saved, save, function(app)
		local context: any = table.clone(app :: any)
		context.visited = saved.visited
		context.moving = function()
			return not saved.still
		end
		context.setMoving = function(on: boolean)
			saved.still = not on
			save()
		end
		context.music = function()
			return saved.music
		end
		context.setMusic = function(percent: number)
			saved.music = percent
			save()
		end
		context.sounds = function()
			return saved.sounds
		end
		context.setSounds = function(percent: number)
			saved.sounds = percent
			save()
		end
		context.shortcut = function()
			return saved.key, saved.pad
		end
		context.setShortcut = function(key: string, pad: string)
			saved.key, saved.pad = key, pad
			save()
		end
		return Console.New(context)
	end)
	window.Open()
	task.spawn(function() -- for "Recently Played"
		local ok, found = pcall(Games.Details, game.GameId)
		if ok then
			local visited, now = saved.visited, found.game
			for index = #visited, 1, -1 do
				if visited[index].universe == now.universe or index >= 12 then
					table.remove(visited, index)
				end
			end
			table.insert(visited, 1, { universe = now.universe, place = now.place, name = now.name })
			save()
		end
	end)
	return window
end

return Menu
