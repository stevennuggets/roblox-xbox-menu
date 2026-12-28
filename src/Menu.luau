--!strict
-- Roblox's main menu of the Xbox One, by itself.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Arrow = require("./Arrow")
local Classic = require("./Classic")
local Console = require("./Console")
local Files = require("./Files")
local Games = require("./Games")
local Light = require("./Light")
local Loading = require("./Loading")
local Window = require("./Window")

local Menu = {}

Menu.Version = "2.15.0"

-- The executor runs it after a teleport to another game. nil if it can't
local queue = (queue_on_teleport or queueonteleport) :: ((code: string) -> ())?
local AGAIN = [[
local FILE = "DrawerUI/xbox/menu.lua" -- the last one, as the old loading screen can't wait for a download
pcall(function() loadstring(readfile(FILE))().Loading() end)
local code
repeat
	task.spawn(function() code = game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/dist/XboxMenu.lua") end)
	task.wait(3) -- right after a join, the first try can fail
until type(code) == "string" and game:IsLoaded()
pcall(writefile, FILE, code)
loadstring(code)().Start(true)]]

-- Shows the old loading screen that the user chose, if the game still loads
function Menu.Loading()
	Loading.Show(Files.Load().loading)
end

-- Shows the menu. Run again, it replaces the one that is there. Returns its window: Open, Close, Toggle, IsOpen, Destroy
-- quietly: stays closed until the shortcut is pressed, if there is one
function Menu.Start(quietly: boolean?): Window.Window
	local saved = Files.Load()
	local teleports: RBXScriptConnection? = nil
	local queued = false
	local run = queue
	if run then
		teleports = (Players.LocalPlayer :: Player).OnTeleport:Connect(function(state)
			-- Only now, and once: this fires several times, and what is queued can't be taken back
			if saved.auto and not queued and state ~= Enum.TeleportState.Failed then
				queued = true
				Files.Save(saved) -- what was changed just now, too
				run(AGAIN)
			end
		end)
	end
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
	-- Roblox writes its settings to the disk only when it closes normally, so this one got lost
	local settings_: any = (UserSettings() :: any):GetService("UserGameSettings")
	if saved.gamepad then
		settings_.GamepadCameraSensitivity = saved.gamepad
	end
	local changed = GuiService.MenuClosed:Connect(function() -- it can be changed in Roblox's own menu, too
		if saved.gamepad and saved.gamepad ~= settings_.GamepadCameraSensitivity then
			saved.gamepad = settings_.GamepadCameraSensitivity
			save()
		end
	end)
	local showArrow = Arrow.New()
	local oldLight = Light.New()
	local window: Window.Window
	local stopClassic: (() -> ())? = nil
	local function showClassic()
		local stop = stopClassic
		stopClassic = nil
		if stop then
			stop()
		end
		if saved.classic ~= "Off" and table.find(Classic.Modes, saved.classic) and Classic.Works() then
			stopClassic = Classic.Start(saved.classic, window, saved, save)
		end
	end
	window = Window.New(saved, save, function(app)
		local context: any = table.clone(app :: any)
		context.visited = saved.visited
		context.background = function()
			return saved.background
		end
		context.setBackground = function(name: string)
			saved.background = name
			save()
		end
		context.auto = function(): boolean?
			return if queue then saved.auto else nil
		end
		context.setAuto = function(on: boolean)
			saved.auto = on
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
		context.mute = function()
			return saved.mute
		end
		context.setMute = function(on: boolean)
			saved.mute = on
			save()
		end
		context.classic = function(): string?
			return if Classic.Works() then saved.classic else nil
		end
		context.setClassic = function(mode: string)
			saved.classic = mode
			save()
			showClassic()
		end
		context.health = function()
			return saved.health
		end
		context.setHealth = function(on: boolean)
			saved.health = on
			save()
		end
		context.today = function()
			return saved.today
		end
		context.setToday = function(on: boolean)
			saved.today = on
			save()
		end
		context.lower = function()
			return saved.lower
		end
		context.setLower = function(on: boolean)
			saved.lower = on
			save()
		end
		context.helper = function()
			return saved.helper
		end
		context.setHelper = function(mode)
			saved.helper = mode
			save()
		end
		context.loading = function()
			return saved.loading
		end
		context.setLoading = function(mode)
			saved.loading = mode
			save()
		end
		context.arrow = function()
			return saved.arrow
		end
		context.setArrow = function(on: boolean)
			saved.arrow = on
			save()
			showArrow(on)
		end
		context.light = function()
			return saved.light
		end
		context.setLight = function(on: boolean)
			saved.light = on
			save()
			oldLight(on)
		end
		context.shortcut = function()
			return saved.key, saved.pad
		end
		context.setShortcut = function(key: string, pad: string)
			saved.key, saved.pad = key, pad
			save()
		end
		local ui = Console.New(context)
		local destroy = ui.Destroy
		ui.Destroy = function()
			changed:Disconnect()
			if teleports then
				teleports:Disconnect()
			end
			local stop = stopClassic
			if stop then
				stop()
			end
			showArrow(false)
			oldLight(false)
			destroy()
		end
		return ui
	end)
	showClassic()
	showArrow(saved.arrow)
	oldLight(saved.light)
	if not quietly or (saved.key == "None" and saved.pad == "None") then
		window.Open()
	end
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
