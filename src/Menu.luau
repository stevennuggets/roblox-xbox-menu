--!strict
-- Roblox's main menu of the Xbox One, in a window of drawer-ui.
local Console = require("./Console")
local Files = require("./Files")
local Games = require("./Games")

local Menu = {}

Menu.Version = "1.1.0"

local FLAG = "xboxMenuShortcut"

-- Window: one of drawer-ui, 1.91 or newer. Returns the tab in its panel.
function Menu.AddTo(Window: any): any
	assert(type(Window) == "table" and Window.AddApp ~= nil, "XboxMenu: this needs a window of drawer-ui v1.91.0 or newer")
	local saved = Files.Load()
	local waiting, gone, started = false, false, false
	local function save()
		if not waiting then -- a slider changes it many times a second
			waiting = true
			task.delay(0.5, function()
				waiting = false
				Files.Save(saved)
			end)
		end
	end

	local ui: Console.Console
	local shown: () -> boolean
	local shortcut: any
	local function useShortcut()
		shortcut:Set(saved.key)
		pcall(Window.Set, Window, `{FLAG}.pad`, saved.pad) -- a window with Gamepad = false doesn't have it
	end
	local tab, open = (Window :: any):AddApp({
		Name = "Roblox",
		Icon = "🎮",
		Shape = Console.Size,
		New = function(app: Console.App)
			local context: any = table.clone(app :: any)
			shown = app.shown
			context.visited = saved.visited
			context.shortcut = function()
				return saved.key, saved.pad
			end
			context.setShortcut = function(key: string, pad: string)
				saved.key, saved.pad = key, pad
				useShortcut()
				save()
			end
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
			ui = Console.New(context)
			local hosted: any = table.clone(ui :: any)
			hosted.Start = function()
				if not started then -- else it is on the page the user picked in the panel
					ui.Go("Home")
				end
			end
			hosted.Destroy = function()
				gone = true
				ui.Destroy()
			end
			return hosted
		end,
	})
	tab:AddLabel("Roblox's main menu, in a window of its own: look for other games and join them, see what your friends play, and change your avatar.")
	for _, name in Console.Tabs do
		tab:AddButton({
			Name = if name == "Home" then "Open the main menu" elseif name == "Avatar" then "Avatar editor" else name,
			Callback = function()
				started = true
				ui.Go(if name == "Avatar" then "Editor" else name)
				open()
			end,
		})
	end
	shortcut = tab:AddKeybind({
		Name = "Open the main menu with",
		Flag = FLAG, -- only this way its gamepad buttons can be set
		Hidden = function()
			return true -- it is in the menu's own settings
		end,
		Callback = useShortcut, -- another profile of the window doesn't change it
		Pressed = function()
			if ui.Recording() then
				return
			elseif Window:IsOpen() and shown() then
				Window:Close()
			else
				Window:Open()
				open()
			end
		end,
	})
	useShortcut()
	task.spawn(function() -- for "Recently Played"
		local ok, found = pcall(Games.Details, game.GameId)
		if ok and not gone then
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
	return tab
end

return Menu
