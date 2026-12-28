--!strict
-- Roblox's old menu in the game: settings, help, the players, leaving and resetting.
local CaptureService: any = game:GetService("CaptureService")
local GuiService: any = game:GetService("GuiService")
local LocalizationService: any = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local SoundService: any = game:GetService("SoundService")
local StarterGui: any = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Cursor = require("./Cursor")
local Files = require("./Files")
local Kit = require("./Kit")

local Hub = {}

local BLUE, GRAY = Color3.fromRGB(0, 162, 255), Color3.fromRGB(78, 84, 96)
local HIDDEN = UDim2.new(0, 0, -1, -36)
local STICK = 0.8 -- how far the stick has to go
local REPEAT = 0.2 -- seconds between the steps of a slider that goes on
local RATES = { -1, 60, 120, 144, 160, 165, 180, 200, 240 } -- frames a second. -1: Roblox's default
local SETTLE = 0.5 -- seconds until a device is used: one goes past others to get to it
local CAMERA = "{DefaultDeviceGuid}" -- the one that Windows says
local OWN = "This part of the old menu can't work any more. Roblox's own menu has it. You can always open that one with Shift + Escape."

export type Host = {
	root: Frame,
	xbox: boolean,
	height: () -> number, -- of the root, in the old menu's pixels
	own: () -> (), -- opens Roblox's own menu
	today: () -> boolean, -- whether the settings have the options of that one, too
	talks: () -> boolean, -- the user is in the game's voice chat
	keep: (gamepad: number) -> (), -- remembers that sensitivity
	changed: (open: boolean) -> (),
}
export type Hub = { Open: (page: string?) -> (), Close: () -> (), Back: () -> (), IsOpen: () -> boolean, Destroy: () -> () }

type Page = { frame: any, tall: number, first: GuiObject? }
type Tab = { name: string, icon: string, size: Vector2, x: number, wide: number, build: (page: Page) -> () }

-- What the keyboard does: each column of the help, from top to bottom
local HELP: { { { string } } } = {
	{ { "Character Movement" }, { "Move Forward", "W/Up Arrow" }, { "Move Backward", "S/Down Arrow" }, { "Move Left", "A/Left Arrow" }, { "Move Right", "D/Right Arrow" }, { "Jump", "Space" },
		{ "Camera Movement" }, { "Rotate", "Right Mouse Button" }, { "Zoom In/Out", "Mouse Wheel" }, { "Zoom In", "I" }, { "Zoom Out", "O" } },
	{ { "Accessories" }, { "Equip Tools", "1,2,3..." }, { "Unequip Tools", "1,2,3..." }, { "Drop Tool", "Backspace" }, { "Use Tool", "Left Mouse Button" }, { "Drop Hats", "+" },
		{ "Menu Items" }, { "ROBLOX Menu", "ESC" }, { "Backpack", "~" }, { "Playerlist", "TAB" }, { "Chat", "/" } },
	{ { "Misc" }, { "Screenshot", "Print Screen" }, { "Record Video", "F12" }, { "Dev Console", "F9" }, { "Mouselock", "Shift" }, { "Graphics Level", "F10" }, { "Fullscreen", "F11" } },
}
-- And the gamepad: where the words are beside its picture, on a PC and on the Xbox (scale and pixels across, scale down)
local PADS: { { any } } = {
	{ "Switch Tool", -0.01, 0, 0, 50, 0 }, { "Game Menu Toggle", -0.11, 0, 0, -38, 0.15 }, { "Move", -0.08, 0, 0, -80, 0.31 }, { "Menu Navigation", -0.125, 0, 0, -50, 0.46 },
	{ "Use Tool", 0.96, 0, 0.96, 0, 0 }, { "ROBLOX Menu", 0.9, 0, 0.96, 0, 0.15 }, { "Back", 1.01, 0, 0.96, 0, 0.31 }, { "Jump", 0.91, 0, 0.96, 0, 0.46 },
	{ "Rotate Camera", 0.91, 0, 1, 0, 0.62 }, { "Camera Zoom", 0.91, 0, 1, 0, 0.77 },
}

-- The mouse setting for a step of its slider, and back: 0 is 0.2, 4 is 1, 10 is 4
function Hub.MouseOf(step: number): number
	return 0.03 * step ^ 2 + 0.08 * step + 0.2
end
function Hub.StepOf(sensitivity: number): number
	return math.clamp(math.floor(2 / 3 * (math.sqrt(math.max(75 * sensitivity - 11, 4)) - 2) + 1e-4), 1, 10)
end
-- The engine's level for a step of the graphics slider
function Hub.LevelOf(step: number, most: number): number
	local level = if step <= 1 then 1 else math.floor((most - 1) * step / 10)
	return if level == 20 then 21 else level
end

local function gamepad(input: Enum.UserInputType): boolean
	return string.sub(input.Name, 1, 7) == "Gamepad"
end

function Hub.New(host: Host): Hub
	local xbox = host.xbox
	local BIG, BAR, WIDE = if xbox then 36 else 24, if xbox then 100 else 60, if xbox then 1200 else 800
	local me = Players.LocalPlayer :: Player
	local settings_: any = (UserSettings() :: any):GetService("UserGameSettings")
	local clip = Kit.New("Frame", host.root, { Name = "Hub", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 5 })
	local holdCursor = Cursor.New() -- in first person the mouse is locked
	local open, asking = false, false -- asking: whether to leave or reset
	local connections: { RBXScriptConnection } = {} -- while it is open
	local steps: { [GuiObject]: { step: (by: number) -> (), goesOn: boolean } } = {} -- what left and right change
	local held: { step: (by: number) -> (), by: number, at: number }? = nil
	local shield: any, bar: any, view: any, foot: any
	local pages: { [string]: Page } = {}
	local heads: { [string]: any } = {}
	local tabs: { Tab } = {}
	local current: string? = nil
	local before: string? = nil -- where Back goes from the question
	local close: () -> ()
	local self: Hub

	local function on(signal: any, run: (...any) -> ())
		table.insert(connections, (signal:Connect(run)))
	end

	-- --- rows of the settings ---
	local function row(page: Page, name: string, class: string?): any
		local tall = if xbox then 90 else 50
		local new = Kit.New(class or "Frame", page.frame, { Name = name, Position = UDim2.fromOffset(0, page.tall), Size = UDim2.new(1, 0, 0, tall) })
		Kit.New("TextLabel", new, { Name = "Label", Text = name, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, 200, 1, 0), Font = Kit.Bold, TextSize = BIG, TextXAlignment = Enum.TextXAlignment.Left })
		page.tall += tall
		return new
	end
	-- The part at the right that has the focus, with its arrows
	local function control(page: Page, line: any, goesOn: boolean, step: (by: number) -> (), lit: (on: boolean) -> ()): (any, any, any)
		local new = Kit.New("ImageButton", line, { Name = "Control", Position = UDim2.new(1, -502, 0.5, -25), Size = UDim2.fromOffset(502, 50) })
		Kit.Plain(new)
		new.NextSelectionLeft, new.NextSelectionRight = new, new
		steps[new] = { step = step, goesOn = goesOn }
		page.first = page.first or new
		line.MouseEnter:Connect(function()
			if new.Selectable then
				Kit.Select(new)
			end
		end)
		new.SelectionGained:Connect(function()
			line.BackgroundTransparency = 0.5
			lit(true)
		end)
		new.SelectionLost:Connect(function()
			line.BackgroundTransparency = 1
			lit(false)
		end)
		local function arrow(name: string, x: UDim, imageX: UDim, by: number): any
			local one = Kit.New("ImageButton", new, { Name = name, Position = UDim2.new(x, UDim.new(0.5, -25)), Size = UDim2.fromOffset(50, 50), Selectable = false, ZIndex = 2 })
			Kit.New("ImageLabel", one, { Name = "Image", Image = Kit.Picture(`Settings/Slider/{name}.png`), Position = UDim2.new(imageX, UDim.new(0.5, -15)), Size = UDim2.fromOffset(18, 30) })
			one.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and new.Selectable then
					step(by)
					held = if goesOn then { step = step, by = by, at = os.clock() + REPEAT } else nil
				end
			end)
			return one
		end
		return new, arrow("Left", UDim.new(), UDim.new(1, -24), -1), arrow("Right", UDim.new(1, -50), UDim.new(0, 6), 1)
	end
	local function selector(page: Page, name: string, choices: { string }, start: number, changed: (index: number) -> ()): any
		local line = row(page, name)
		local index = start
		local shown: any
		local new: any
		local function label(text: string, x: number, faint: number): any
			return Kit.New("TextLabel", new, { Name = "Choice", Text = text, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -120, 1, 0), TextSize = BIG, TextTransparency = faint, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local function step(by: number)
			index = (index + by - 1) % #choices + 1
			local old = shown
			old.Name = "Old"
			Kit.Tween(old, 0.135, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(-by * 180 + (if by > 0 then 95 else 0), 0), TextTransparency = 1 }).Completed:Once(function()
				old:Destroy()
			end)
			shown = label(choices[index], by * 180 + (if by < 0 then 95 else 0), 1)
			Kit.Tween(shown, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromOffset(60, 0), TextTransparency = 0 })
			changed(index)
		end
		new = control(page, line, false, step, function(lit)
			shown.TextTransparency = if lit then 0 else 0.5
		end)
		shown = label(choices[index], 60, 0.5)
		new.Activated:Connect(function()
			step(1)
		end)
		return new
	end
	-- Ten blocks. Returns its row, and what switches it on and off
	local function slider(page: Page, name: string, start: number, least: number, changed: (value: number) -> ()): (any, (on: boolean) -> ())
		local line = row(page, name, "CanvasGroup")
		local value = math.clamp(start, least, 10)
		local blocks: { any } = {}
		local enabled, focused = true, false
		local new: any, left: any, right: any
		local function show()
			left.Visible, right.Visible = value > least, value < 10
			for index, block in blocks do
				local lit = enabled and index <= value
				local faint = if focused then 0 else 0.36
				if index == 1 or index == 10 then
					block.Image = Kit.Picture(`Settings/Slider/{if lit then "Selected" else ""}Bar{if index == 1 then "Left" else "Right"}.png`)
					block.ImageTransparency = faint
				else
					block.BackgroundColor3, block.BackgroundTransparency = if lit then BLUE else GRAY, faint
				end
			end
		end
		local function set(to: number)
			to = math.clamp(to, least, 10)
			if enabled and to ~= value then
				value = to
				show()
				changed(value)
			end
		end
		new, left, right = control(page, line, true, function(by)
			set(value + by)
		end, function(lit)
			focused = lit
			show()
		end)
		for index = 1, 10 do
			local block = Kit.New("ImageButton", new, {
				Name = `Step{index}`, Position = UDim2.new(0, 58 + (index - 1) * 39, 0.5, -12), Size = UDim2.fromOffset(35, 24), Selectable = false,
				ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(3, 3, 32, 21),
			})
			blocks[index] = block
			block.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
					return
				end
				set(index)
				local moved: RBXScriptConnection, ended: RBXScriptConnection
				moved = UserInputService.InputChanged:Connect(function(now: InputObject)
					if now.UserInputType == Enum.UserInputType.MouseMovement then
						local across = (now.Position.X - blocks[1].AbsolutePosition.X) / math.max(blocks[2].AbsolutePosition.X - blocks[1].AbsolutePosition.X, 1)
						set(math.floor(across) + 1)
					end
				end)
				ended = UserInputService.InputEnded:Connect(function(now: InputObject)
					if now.UserInputType == Enum.UserInputType.MouseButton1 then
						moved:Disconnect()
						ended:Disconnect()
					end
				end)
				table.insert(connections, moved)
				table.insert(connections, ended)
			end)
		end
		show()
		return line, function(to: boolean)
			enabled, new.Selectable = to, to
			line.GroupTransparency = if to then 0 else 0.8
			show()
		end
	end

	-- --- the pages ---
	local function choicesOf(kind: any, names: { [string]: string }, now: any): ({ string }, { any }, number)
		local words: { string }, items: { any }, at = {}, kind:GetEnumItems(), 1
		for index, item in items do
			words[index] = names[item.Name] or item.Name
			if item == now then
				at = index
			end
		end
		return words, items, at
	end
	local function settingsPage(page: Page)
		local few = xbox and not host.today() -- it had less of them
		-- Or that the game doesn't let one choose
		local function choice(name: string, free: boolean, choices: { string }, start: number, changed: (index: number) -> ())
			local first = page.first
			local new = selector(page, name, choices, start, changed)
			if not free then
				new.Visible, new.Selectable = false, false
				page.first = first
				Kit.New("TextLabel", new.Parent, { Name = "Fixed", Text = "Set by Developer", Position = UDim2.new(1, -350, 0, 0), Size = UDim2.new(0, 200, 1, 0) })
			end
		end
		if UserInputService.MouseEnabled then
			choice("Shift Lock Switch", me.DevEnableMouseLock, { "On", "Off" }, if settings_.ControlMode == Enum.ControlMode.MouseLockSwitch then 1 else 2, function(index)
				settings_.ControlMode = if index == 1 then Enum.ControlMode.MouseLockSwitch else Enum.ControlMode.Classic
			end)
		end
		local cameras, camera, cameraAt = choicesOf(Enum.ComputerCameraMovementMode, { Default = "Default (Classic)" }, settings_.ComputerCameraMovementMode)
		choice("Camera Mode", me.DevComputerCameraMode == Enum.DevComputerCameraMovementMode.UserChoice, cameras, cameraAt, function(index)
			settings_.ComputerCameraMovementMode = camera[index]
		end)
		if not few then
			local moves, move, moveAt = choicesOf(Enum.ComputerMovementMode, { Default = "Default (Keyboard)", KeyboardMouse = "Keyboard + Mouse", ClickToMove = "Click to Move" }, settings_.ComputerMovementMode)
			choice("Movement Mode", me.DevComputerMovementMode == Enum.DevComputerMovementMode.UserChoice, moves, moveAt, function(index)
				settings_.ComputerMovementMode = move[index]
			end)
		end
		if UserInputService.MouseEnabled then
			local was: number = settings_.MouseSensitivity
			pcall(function() -- the mouse goes by these two by now
				was = settings_.MouseSensitivityThirdPerson.X
			end)
			local start = Hub.StepOf(was)
			slider(page, "Mouse Sensitivity", start, 1, function(step)
				local to = if step == start then was else Hub.MouseOf(step) -- today's menu allows less than the least of this one
				settings_.MouseSensitivity = to
				pcall(function()
					settings_.MouseSensitivityFirstPerson, settings_.MouseSensitivityThirdPerson = Vector2.new(to, to), Vector2.new(to, to)
				end)
			end)
		end
		if UserInputService.GamepadEnabled then -- the old menu had none, as it couldn't be changed. 0.2 is what everybody starts with, and the least
			slider(page, "Gamepad Sensitivity", math.round(settings_.GamepadCameraSensitivity / 0.2), 1, function(step)
				settings_.GamepadCameraSensitivity = step * 0.2
				host.keep(step * 0.2)
			end)
		end
		local sound = Kit.New("Sound", shield, {
			Name = "Volume", SoundId = Files.Asset(if xbox then "ui/metalstone2.mp3" else "ui/uuhhh.mp3") or `rbxasset://sounds/{if xbox then "volume_slider" else "oof"}.ogg`,
		})
		slider(page, "Volume", math.floor(settings_.MasterVolume * 10 + 1e-4), 0, function(value)
			sound.Volume = value / 10
			sound:Play()
			settings_.MasterVolume = value / 10
		end)
		if few then
			return
		end
		selector(page, "Fullscreen", { "On", "Off" }, if settings_:InFullScreen() then 1 else 2, function()
			GuiService:ToggleFullscreen()
		end)
		local rendering: any = (settings() :: any).Rendering
		local saved = settings_.SavedQualityLevel
		local automatic = saved == Enum.SavedQualitySetting.Automatic
		local quality = if automatic then 5 else saved.Value
		local enable: (on: boolean) -> ()
		local function apply()
			settings_.SavedQualityLevel = quality
			rendering.QualityLevel = Hub.LevelOf(quality, rendering:GetMaxQualityLevel())
		end
		selector(page, "Graphics Mode", { "Automatic", "Manual" }, if automatic then 1 else 2, function(index)
			enable(index == 2)
			if index == 2 then
				apply()
			else
				settings_.SavedQualityLevel, rendering.QualityLevel = Enum.SavedQualitySetting.Automatic, Enum.QualityLevel.Automatic
			end
		end)
		local _, switch = slider(page, "Graphics Quality", quality, 1, function(value)
			quality = value
			apply()
		end)
		enable = switch
		enable(not automatic)
	end
	local function playersPage(page: Page)
		local list = Players:GetPlayers()
		table.sort(list, function(a: Player, b: Player): boolean
			return a.Name < b.Name
		end)
		page.tall = 20
		for _, player in list do
			local line = Kit.New("ImageLabel", page.frame, {
				Name = player.Name, Position = UDim2.fromOffset(0, page.tall), Size = UDim2.new(1, 0, 0, 60),
				Image = Kit.Picture("dialog_white.png"), ImageTransparency = 0.85, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(10, 10, 10, 10),
			})
			page.tall += 80
			line.MouseEnter:Connect(function()
				line.ImageTransparency = 0.65
			end)
			line.MouseLeave:Connect(function()
				line.ImageTransparency = 0.85
			end)
			Kit.New("ImageLabel", line, { Name = "Icon", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(36, 36), Image = `rbxthumb://type=Avatar&id={math.max(1, player.UserId)}&w=100&h=100` })
			Kit.New("TextLabel", line, { Name = "PlayerName", Text = player.Name, Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -270, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
			if player ~= me then
				local place, size = UDim2.new(1, -198, 0, 7), UDim2.fromOffset(182, 46)
				local ok, status = pcall(function()
					return (me :: any):GetFriendStatus(player)
				end)
				local text = if not ok then nil elseif status == Enum.FriendStatus.Friend then "Friend" elseif status == Enum.FriendStatus.FriendRequestSent then "Request Sent" else nil
				if text then
					Kit.New("TextLabel", line, { Name = "Status", Text = text, Position = place, Size = size })
				else
					local add = Kit.Button(line, "Add Friend", "Add Friend", size, place, false, function()
						if gamepad(UserInputService:GetLastInputType()) then
							close() -- the question needs the stick
						end
						pcall(function()
							StarterGui:SetCore("PromptSendFriendRequest", player) -- Roblox asks first
						end)
					end)
					page.first = page.first or add
				end
			end
		end
		page.tall -= 5
	end
	local function titled(page: Page, y: number, title: string, about: string)
		Kit.New("TextLabel", page.frame, { Name = "Title", Text = title, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, 0, 0, 36), Font = Kit.Bold, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Left })
		Kit.New("TextLabel", page.frame, {
			Name = "About", Text = about, Position = UDim2.fromOffset(10, y + 36), Size = UDim2.new(1, -20, 0, 70), TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local function ownButton(page: Page, y: number): any
		return Kit.Button(page.frame, "Own", "Open Roblox's Menu", UDim2.fromOffset(300, 44), UDim2.fromOffset(410, y), false, function()
			close()
			host.own()
		end)
	end
	-- What Roblox's menu of today has on top of the old settings, as far as a script can change it. What this Roblox doesn't know has no row
	local function todayPage(page: Page)
		local enums: any = Enum
		local vr = VRService.VREnabled
		local function try(read: () -> any): any
			local ok, value = pcall(read)
			return if ok then value else nil
		end
		local function now(key: string): any
			return try(function()
				return settings_[key]
			end)
		end
		local function pick(name: string, words: { string }, values: { any }, value: any, set: (value: any) -> ())
			selector(page, name, words, table.find(values, value) or 1, function(index)
				set(values[index])
			end)
		end
		local function onOff(name: string, key: string, on: any, off: any, words: { string }?, write: string?)
			local value = now(key)
			if value ~= nil then
				pick(name, words or { "On", "Off" }, { on, off }, if value == off then off else on, function(to)
					settings_[write or key] = to
				end)
			end
		end
		local function oneOf(name: string, key: string, kind: string, names: { [string]: string })
			local value = now(key)
			if value ~= nil then
				local words, items = choicesOf(enums[kind], names, value)
				pick(name, words, items, value, function(to)
					settings_[key] = to
				end)
			end
		end
		local function part(name: string, key: string, whole: number) -- of 10 blocks
			local value = now(key)
			if value ~= nil then
				slider(page, name, math.round(value / whole * 10), 0, function(to)
					settings_[key] = to / 10 * whole
				end)
			end
		end
		local function device(name: string, words: { string }, ids: { string }, id: string?, use: (id: string) -> ())
			local last: string? = nil
			if #words > 0 and #words == #ids then
				pick(name, words, ids, id, function(to)
					last = to
					task.delay(SETTLE, function()
						if last == to then
							use(to)
						end
					end)
				end)
			end
		end
		local function sound(name: string, kind: string)
			pcall(function()
				local names, ids, at = SoundService[`Get{kind}Devices`](SoundService)
				local words = table.clone(names)
				if ids[1] == "" then
					words[1] = `Default ({names[1]})`
				end
				device(name, words, ids, ids[at], function(id)
					SoundService[`Set{kind}Device`](SoundService, names[table.find(ids, id) :: number], id)
				end)
			end)
		end

		if host.talks() then
			part("Voice Chat Volume", "VoiceChatVolume", 2)
			sound("Input Device", "Input")
		end
		sound("Output Device", "Output")

		local translated = try(function()
			return LocalizationService:GetIsLoadingInternalTranslations()
		end)
		if translated ~= nil then
			pick("Automatic Translations", { "On", "Off" }, { true, false }, translated, function(to)
				LocalizationService:IsLoadingInternalTranslationsSettingChanged(to)
			end)
		end
		onOff("Chat Translation", "ChatTranslationEnabled", true, false)
		onOff("View Untranslated Chat", "ChatTranslationToggleEnabled", true, false)

		local scales = try(function()
			return GuiService:GetUIScaleOptions()
		end)
		if scales then
			local words, values = { "Automatic" }, { 0 }
			for index, value in scales.values do
				if scales.enabled[index] then
					table.insert(words, `{value}%`)
					table.insert(values, value)
				end
			end
			if #values > 1 then -- not in a small window
				pick("UI Scale", words, values, scales.savedHundredths, function(to)
					GuiService:SetUIScaleMultiplier(to)
				end)
			end
		end
		oneOf("Text Size", "PreferredTextSize", "PreferredTextSize", { Medium = "Default" })
		part("Background Transparency", "PreferredTransparency", 1)
		onOff("Performance Stats", "PerformanceStatsVisible", true, false)
		onOff("MicroProfiler", "OnScreenProfilerEnabled", true, false)
		onOff("Haptics", "HapticStrength", 1, 0)
		onOff("Reduce Motion", "ReducedMotion", true, false)
		if vr then
			oneOf("VR Comfort", "VRComfortSetting", "VRComfortSetting", {})
			-- These three count while that is "Custom". As in Roblox's menu, the options themselves are only written
			onOff("Custom: Vignette", "VignetteEnabled", true, false, nil, "VignetteEnabledCustomOption")
			onOff("Custom: Stepped Turning", "VRSmoothRotationEnabled", false, true, nil, "VRSmoothRotationEnabledCustomOption")
			onOff("Custom: Fixed Camera", "VRThirdPersonFollowCamEnabled", false, true, nil, "VRThirdPersonFollowCamEnabledCustomOption")
			oneOf("VR Safety Bubble", "VRSafetyBubbleMode", "VRSafetyBubbleMode", { NoOne = "No One", OnlyFriends = "Only Friends" })
		elseif now("FramerateCap") ~= nil then -- VR has no limit
			local words: { string } = {}
			for index, rate in RATES do
				words[index] = `{rate} FPS`
			end
			words[1] = `Default ({settings_:GetDefaultFramerateCap()} FPS)`
			pick("Maximum Frame Rate", words, RATES, now("FramerateCap"), function(to)
				settings_.FramerateCap = to
			end)
		end
		if vr or now("HasEverUsedVR") then
			local on = now("VREnabled")
			pick("VR", { if on then "On" else "On (restart pending)", if on then "Off (restart pending)" else "Off" }, { true, false }, on, function(to)
				settings_.VREnabled = to
			end)
		end

		if not vr and now("IsUsingCameraYInverted") then
			onOff("Camera Inverted", "CameraYInverted", true, false)
		end
		pcall(function()
			local words, ids = { "System Default" }, { CAMERA }
			for id, word in (game :: any):GetService("VideoCaptureService"):GetCameraDevices() do
				table.insert(words, word)
				table.insert(ids, id)
			end
			if #ids > 1 then
				device("Video Camera", words, ids, now("DefaultCameraID"), function(id)
					settings_.DefaultCameraID = id
				end)
			end
		end)
		if UserInputService.KeyboardEnabled then
			onOff("UI Navigation Toggle", "UiNavigationKeyBindEnabled", true, false)
		end
		onOff("People's Names", "PlayerNamesEnabled", true, false, { "Show", "Hide" })
		local function press(name: string, text: string, run: () -> ())
			local new = Kit.Button(row(page, name), "Press", text, UDim2.fromOffset(300, 44), UDim2.new(1, -401, 0.5, -22), false, function()
				close()
				run()
			end)
			page.first = page.first or new
		end
		press("Developer Console", "Open", function()
			pcall(function()
				StarterGui:SetCore("DevConsoleVisible", true)
			end)
		end)
		press("All Other Options", "Open Roblox's Menu", host.own)
	end
	local function reportPage(page: Page)
		titled(page, 20, "Report", OWN)
		page.first = ownButton(page, 126)
		page.tall = 180
	end
	local function recordPage(page: Page)
		titled(page, 20, "Screenshot", "By clicking the 'Take Screenshot' button, the menu will close and take a screenshot.")
		page.first = Kit.Button(page.frame, "Take Screenshot", "Take Screenshot", UDim2.fromOffset(300, 44), UDim2.fromOffset(410, 126), false, function()
			close()
			task.wait(0.6) -- it has moved out by then
			pcall(function()
				CaptureService:CaptureScreenshot(function(picture)
					CaptureService:PromptSaveCapturesToGallery({ picture }, function() end)
				end)
			end)
		end)
		titled(page, 200, "Video", OWN)
		ownButton(page, 306)
		page.tall = 400
	end
	local function helpPage(page: Page)
		local keys = Kit.New("Frame", page.frame, { Name = "Keys", Size = UDim2.fromScale(1, 1) })
		for column, lines in HELP do
			local y = 0
			for index, line in lines do
				local x, wide = (column - 1) / 3, 1 / 3
				if #line == 1 then -- a title
					y += if index > 1 then 50 else 0
					Kit.New("TextLabel", keys, { Name = line[1], Text = line[1], Position = UDim2.new(x, (column - 1) * 4 + 9, 0, y), Size = UDim2.new(wide, -13, 0, 30), Font = Kit.Bold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					y += 30
				else
					local box = Kit.New("Frame", keys, { Name = line[1], Position = UDim2.new(x, (column - 1) * 4, 0, y), Size = UDim2.new(wide, -4, 0, 42), BackgroundTransparency = 0.65 })
					Kit.New("TextLabel", box, { Name = "Action", Text = line[1], Position = UDim2.fromOffset(9, 0), Size = UDim2.new(0.4, -9, 1, 0), Font = Kit.Bold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					Kit.New("TextLabel", box, { Name = "Key", Text = line[2], Position = UDim2.new(0.5, -4, 0, 0), Size = UDim2.new(0.6, 0, 1, 0), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					y += 44
				end
			end
		end
		local size = if xbox then Vector2.new(1334, 570) else Vector2.new(650, 239)
		local pad = Kit.New("ImageLabel", page.frame, {
			Name = "Gamepad", Image = Kit.Picture(`Settings/Help/{if xbox then "XboxController" else "GenericController"}.png`), ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.new(0.5, -size.X / 2 - (if xbox then 50 else 0), 0, 50), Size = UDim2.fromOffset(size.X, size.Y),
		})
		for _, one in PADS do
			Kit.New("TextLabel", pad, {
				Name = one[1], Text = one[1], Position = if xbox then UDim2.new(one[4], one[5], one[6], -18) else UDim2.new(one[2], one[3], one[6], -12),
				Size = UDim2.fromOffset(170, BIG), Font = Kit.Bold, TextSize = BIG, TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		local function which()
			local last = UserInputService:GetLastInputType()
			pad.Visible = gamepad(last) or (xbox and last == Enum.UserInputType.None)
			keys.Visible = not pad.Visible
		end
		which()
		on(UserInputService.LastInputTypeChanged, which)
		page.tall = 570 + (if xbox then 100 else 0)
	end
	-- Whether to leave or to reset
	local function question(text: string, yes: string, no: string, run: () -> ()): (page: Page) -> ()
		return function(page)
			local size = if xbox then UDim2.fromOffset(300, 80) else UDim2.fromOffset(200, 50)
			local label = Kit.New("TextLabel", page.frame, {
				Name = "Question", Text = text, Position = UDim2.fromOffset(0, if xbox then 100 else 0), Size = UDim2.new(1, 0, 0, 200), Font = Kit.Bold, TextSize = if xbox then 48 else 36, TextWrapped = true,
			})
			page.first = Kit.Button(label, yes, yes, size, UDim2.new(0.5, -size.X.Offset - 20, 1, -30), xbox, run)
			Kit.Button(label, no, no, size, UDim2.new(0.5, 20, 1, -30), xbox, function()
				self.Back()
			end)
			page.tall = 400
		end
	end
	local function leave()
		local ok = pcall(function()
			(game :: any):Shutdown()
		end)
		if not ok then
			me:Kick("You left the game.")
		end
	end
	local function reset()
		close()
		local allowed: any = true
		pcall(function()
			allowed = StarterGui:GetCore("ResetButtonCallback")
		end)
		if typeof(allowed) == "Instance" then
			(allowed :: any):Fire() -- the game does it in its own way
		elseif allowed ~= false then
			local body = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if body then
				body.Health = 0
			end
		end
	end
	local QUESTIONS: { [string]: (page: Page) -> () } = {
		Leave = question("Are you sure you want to leave the game?", "Leave", "Don't Leave", leave),
		Reset = question("Are you sure you want to reset your character?", "Reset", "Don't Reset", reset),
	}
	local big = if xbox then "@2x" else ""
	tabs = {
		{ name = "Players", icon = "PlayersTabIcon", size = Vector2.new(44, 37), x = 15, wide = 150, build = playersPage },
		{ name = "Settings", icon = `GameSettingsTab{big}`, size = if xbox then Vector2.new(90, 90) else Vector2.new(45, 45), x = if xbox then 0 else 15, wide = if xbox then 280 else 169, build = function(page)
			settingsPage(page)
			if host.today() then
				todayPage(page)
			end
		end },
		{ name = "Report", icon = "ReportAbuseTab", size = Vector2.new(36, 43), x = 20, wide = 150, build = reportPage },
		{ name = "Help", icon = `HelpTab{big}`, size = if xbox then Vector2.new(90, 90) else Vector2.new(44, 44), x = if xbox then 0 else 10, wide = if xbox then 210 else 130, build = helpPage },
		{ name = "Record", icon = "RecordTab", size = Vector2.new(41, 40), x = 5, wide = 130, build = recordPage },
	}
	if xbox then -- it had only these
		tabs = { tabs[2], tabs[4] }
	end

	-- --- moving around in it ---
	local function pageOf(name: string): Page
		local made: Page? = pages[name]
		if made then
			return made
		end
		local build: any = QUESTIONS[name]
		for _, tab in tabs do
			if tab.name == name then
				build = tab.build
			end
		end
		local new: Page = { frame = Kit.New("Frame", view, { Name = name, Size = UDim2.fromScale(1, 1) }), tall = 0, first = nil }
		pages[name] = new
		build(new)
		new.frame.Size = UDim2.new(1, 0, 0, new.tall)
		return new
	end
	local function show(name: string, direction: number?)
		local old = if current then pages[current] else nil
		if current == name then
			return
		end
		local page = pageOf(name)
		current = name
		asking = QUESTIONS[name] ~= nil
		bar.Visible, foot.Visible = not asking, not asking
		for other, head in heads do
			local faint = if other == name then 0 else 0.5
			head.Line.Visible, head.Icon.ImageTransparency, head.Icon.Title.TextTransparency = other == name, faint, faint
		end
		view.CanvasPosition, view.CanvasSize = Vector2.zero, UDim2.fromOffset(0, page.tall)
		view.ClipsDescendants = name ~= "Help" or page.tall > view.Size.Y.Offset -- the words around the gamepad are wider than the page
		page.frame.Visible = true
		if old and direction then
			page.frame.Position = UDim2.fromScale(direction, 0)
			Kit.Tween(page.frame, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.new() })
			local gone = old.frame
			Kit.Tween(gone, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromScale(-direction, 0) }).Completed:Once(function()
				if current and pages[current] and pages[current].frame ~= gone then
					gone.Visible = false
				end
			end)
		else
			page.frame.Position = UDim2.new()
			if old then
				old.frame.Visible = false
			end
		end
		held = nil
		Kit.Select(page.first)
	end
	local function placeOf(name: string?): number
		for index, tab in tabs do
			if tab.name == name then
				return index
			end
		end
		return 0
	end
	local function turn(by: number)
		if not asking then
			show(tabs[(placeOf(current) + by - 1) % #tabs + 1].name, by)
		end
	end
	local function ask(name: string)
		before = current
		show(name)
	end
	close = function()
		if not open then
			return
		end
		open, held, current, before = false, nil, nil, nil
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		table.clear(pages)
		table.clear(steps)
		table.clear(heads)
		Kit.Unbind("HubKeys")
		Kit.Unbind("HubFreeze")
		Kit.Select(nil)
		pcall(function()
			(UserInputService :: any).OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.None
		end)
		holdCursor(false)
		local old = shield
		Kit.Tween(old, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = HIDDEN }).Completed:Once(function()
			old:Destroy()
		end)
		host.changed(false)
	end

	local function footButton(name: string, text: string, x: number, pads: string, key: string, run: () -> ()): ()
		local new = Kit.Button(foot, name, text, if xbox then UDim2.fromOffset(320, 120) else UDim2.fromOffset(260, 70), UDim2.new(0.5, x, 0.5, -25), xbox, run)
		new.ImageTransparency = if xbox then 1 else 0
		new.Selectable = false
		new.Label.Size, new.Label.Position = UDim2.fromScale(1, 1), UDim2.fromOffset(if xbox then 60 else 10, -4)
		local hint = Kit.New("ImageLabel", new, { Name = "Hint" })
		local function say()
			local last = UserInputService:GetLastInputType()
			if gamepad(last) or (xbox and last ~= Enum.UserInputType.Keyboard) or key == "" then
				hint.Image = Kit.Picture(`Settings/Help/{pads}Light{big}.png`)
				hint.Size, hint.Position = if xbox then UDim2.fromOffset(90, 90) else UDim2.fromOffset(60, 60), if xbox then UDim2.new(0, 10, 0.5, -45) else UDim2.fromOffset(10, 5)
			else
				hint.Image, hint.Size, hint.Position = Kit.Picture(`Settings/Help/{key}.png`), UDim2.fromOffset(48, 48), UDim2.fromOffset(10, 8)
			end
		end
		say()
		on(UserInputService.LastInputTypeChanged, say)
	end
	local function invite()
		pcall(function()
			SocialService:PromptGameInvite(me)
		end)
	end
	local function place()
		local tall = host.height()
		local most = if xbox then 800 else 600
		local edge = tall * (if xbox then 0.07 else 0.05)
		local room = tall - 2 * edge - 2 * BAR
		local size = math.clamp(room, 150, most)
		local fills = size == room -- then the bars are at the edges
		bar.Position = if fills then UDim2.new(0.5, -WIDE / 2, 0, edge) else UDim2.new(0.5, -WIDE / 2, 0.5, -size / 2 - BAR)
		foot.Position = if fills then UDim2.new(0.5, -WIDE / 2, 1, -edge - BAR) else UDim2.new(0.5, -WIDE / 2, 0.5, size / 2)
		view.Position, view.Size = UDim2.new(0.5, -WIDE / 2, 0.5, -size / 2), UDim2.fromOffset(WIDE, size)
	end
	local function build()
		shield = Kit.New("Frame", clip, { Name = "Shield", Position = HIDDEN, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(41, 41, 41), BackgroundTransparency = 0.2, Active = true })
		Kit.Trap(shield)
		view = Kit.New("ScrollingFrame", shield, { Name = "View", ClipsDescendants = true, Selectable = false, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 12 })
		bar = Kit.New("ImageLabel", shield, { Name = "Bar", Size = UDim2.fromOffset(WIDE, BAR), Image = Kit.Picture("Settings/MenuBarAssets/MenuBackground.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(4, 4, 6, 6) })
		foot = Kit.New("Frame", shield, { Name = "Foot", Size = UDim2.fromOffset(WIDE, BAR) })
		for index, tab in tabs do
			local head = Kit.New("TextButton", bar, { Name = tab.name, Position = UDim2.new((index - 0.5) / #tabs, -tab.wide / 2, 0, 0), Size = UDim2.new(0, tab.wide, 1, 0), Selectable = false })
			local picture = Kit.New("ImageLabel", head, {
				Name = "Icon", Position = UDim2.new(0, tab.x, 0.5, if xbox then -43 else -tab.size.Y // 2), Size = UDim2.fromOffset(tab.size.X, tab.size.Y),
				Image = Kit.Picture(`Settings/MenuBarIcons/{tab.icon}.png`), ScaleType = Enum.ScaleType.Fit,
			})
			Kit.New("TextLabel", picture, { Name = "Title", Text = tab.name, Position = UDim2.fromScale(1.2, 0), Size = UDim2.fromScale(1.05, 1), Font = Kit.Bold, TextSize = if xbox then 48 else 24, TextXAlignment = Enum.TextXAlignment.Left })
			Kit.New("ImageLabel", head, { Name = "Line", Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 6), Image = Kit.Picture("Settings/MenuBarAssets/MenuSelection.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(3, 1, 4, 5) })
			heads[tab.name] = head
			head.Activated:Connect(function()
				show(tab.name, if index > placeOf(current) then 1 else -1)
			end)
		end
		footButton("ResetCharacter", if xbox then "Reset Character" else "    Reset Character", if xbox then -550 else -400, "YButton", "ResetIcon", function()
			ask("Reset")
		end)
		if xbox then
			footButton("Invite", "Send Game Invites", -160, "XButton", "", invite)
		else
			footButton("LeaveGame", "Leave Game", -130, "XButton", "LeaveIcon", function()
				ask("Leave")
			end)
		end
		footButton("Resume", "Resume Game", if xbox then 200 else 140, "BButton", "EscapeIcon", close)
		place()
		on(host.root:GetPropertyChangedSignal("AbsoluteSize"), place)
	end

	local function input(object: InputObject, began: boolean)
		local focus = Kit.Selected()
		local at = if focus then steps[focus] else nil
		local by = 0
		local key = object.KeyCode
		if key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.Left or key == Enum.KeyCode.A then
			by = -1
		elseif key == Enum.KeyCode.DPadRight or key == Enum.KeyCode.Right or key == Enum.KeyCode.D then
			by = 1
		elseif key == Enum.KeyCode.Thumbstick1 then
			by = if math.abs(object.Position.X) > STICK then math.sign(object.Position.X) else 0
			if by ~= 0 and held and held.by == by then
				return -- still there
			end
		else
			return
		end
		held = nil
		if began and by ~= 0 and at then
			at.step(by)
			held = { step = at.step, by = by, at = if at.goesOn then os.clock() + REPEAT else math.huge }
		end
	end
	local function openAt(page: string?)
		if open then
			return
		end
		open = true
		build()
		show(page or tabs[1].name)
		Kit.Tween(shield, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut, { Position = UDim2.new() })
		-- The game gets none of these meanwhile
		Kit.Bind("HubFreeze", 1, {
			Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump,
			Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.UserInputType.Gamepad1,
		} :: { any }, function()
			return true
		end)
		local KEYS: { [string]: () -> () } = {
			ButtonL1 = function() turn(-1) end, ButtonR1 = function() turn(1) end,
			Tab = function() turn(if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then -1 else 1) end,
			PageUp = function() view.CanvasPosition -= Vector2.new(0, 100) end, PageDown = function() view.CanvasPosition += Vector2.new(0, 100) end,
			R = function() ask("Reset") end, ButtonY = function() ask("Reset") end,
			L = function() if not xbox then ask("Leave") end end, ButtonX = function() if xbox then invite() else ask("Leave") end end,
			ButtonStart = close, ButtonB = close,
		}
		local codes: { any } = {}
		for name in KEYS do
			table.insert(codes, (Enum.KeyCode :: any)[name])
		end
		Kit.Bind("HubKeys", 2, codes, function(began, key)
			if began and asking then
				if key.KeyCode == Enum.KeyCode.ButtonB then
					self.Back()
				end
			elseif began then
				KEYS[key.KeyCode.Name]()
			end
			return true
		end)
		on(UserInputService.InputBegan, function(object: InputObject)
			input(object, true)
		end)
		on(UserInputService.InputChanged, function(object: InputObject)
			if object.KeyCode == Enum.KeyCode.Thumbstick1 then
				input(object, true)
			end
		end)
		on(UserInputService.InputEnded, function(object: InputObject)
			if object.UserInputType == Enum.UserInputType.MouseButton1 then
				held = nil
			end
			input(object, false)
		end)
		on(RunService.Heartbeat, function()
			if held and os.clock() >= held.at then
				held.at = os.clock() + REPEAT
				held.step(held.by)
			end
		end)
		local function mouse()
			pcall(function()
				(UserInputService :: any).OverrideMouseIconBehavior = if gamepad(UserInputService:GetLastInputType()) then Enum.OverrideMouseIconBehavior.ForceHide else Enum.OverrideMouseIconBehavior.ForceShow
			end)
		end
		mouse()
		holdCursor(true)
		on(UserInputService.LastInputTypeChanged, mouse)
		host.changed(true)
	end

	self = {
		Open = openAt,
		Close = close,
		Back = function() -- from the question to the page, else out of it
			if asking and before then
				show(before)
			else
				close()
			end
		end,
		IsOpen = function()
			return open
		end,
		Destroy = function()
			close()
			clip:Destroy()
		end,
	}
	return self
end

return Hub
