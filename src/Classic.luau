--!strict
-- Roblox's old UI in the game, instead of today's: the top bar, or what the Xbox had in its corner, and what these open.
local ContextActionService: any = game:GetService("ContextActionService")
local CoreGui = game:GetService("CoreGui")
local GuiService: any = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui: any = game:GetService("StarterGui")
local TextChatService: any = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Chat = require("./Chat")
local Hub = require("./Hub")
local Keyboard = require("./Keyboard")
local Kit = require("./Kit")
local Leaderboard = require("./Leaderboard")
local Lower = require("./Lower")
local Radial = require("./Radial")

local Classic = {}

Classic.Modes = { "Off", "PC 2016", "Xbox 2019" }
local ORDER = 6 -- below the Xbox menu
local TALL, COLUMN, NAME = 36, 75, 170 -- of the top bar
local OFTEN = 0.25 -- seconds between two looks at the scores
local WAKE = 2 -- seconds; Roblox's chat fades after 5, also while it is on
local DARK = Color3.fromRGB(31, 31, 31)
local MUTED, LOUD = "VoiceChat/MicLight/Muted@3x.png", "VoiceChat/MicLight/Unmuted0@3x.png"
local HURT = "rbxassetid://34854607"
local COLORS = { { 0.1, Color3.fromRGB(255, 28, 0) }, { 0.5, Color3.fromRGB(250, 235, 0) }, { 0.8, Color3.fromRGB(27, 252, 107) } } :: { { any } }
local TODAY = { { "TopBarApp", "TopBarApp" }, { "PlayerList" } } -- Roblox's own, in CoreGui

-- What the keyboard for the chat takes from the game. Start would open Roblox's own menu
local KEYS: { EnumItem } = {
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonStart, Enum.KeyCode.Thumbstick1,
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
}

export type Wishes = { health: boolean, today: boolean, lower: boolean, gamepad: number?, emoji: { string } } -- see Files.Saved. They can change at any time
export type Menu = { IsOpen: () -> boolean, Close: () -> () } -- the Xbox menu

-- If this executor lets us have Escape and Tab
function Classic.Works(): boolean
	return (pcall(function()
		ContextActionService:UnbindCoreAction("OldUiProbe") -- a name that nothing has: this also runs while ours are in use
	end))
end
-- The nearer a part of the bar's colors, the more of it
function Classic.ColorOf(health: number): Color3
	if health <= COLORS[1][1] then
		return COLORS[1][2]
	elseif health >= COLORS[3][1] then
		return COLORS[3][2]
	end
	local sum, weights = Vector3.zero, 0
	for _, one in COLORS do
		local color: Color3, away = one[2], health - one[1]
		if away == 0 then
			return color
		end
		sum += Vector3.new(color.R, color.G, color.B) / away ^ 2
		weights += 1 / away ^ 2
	end
	sum /= weights
	return Color3.new(sum.X, sum.Y, sum.Z)
end

-- mode: one of Classic.Modes, but not "Off". Returns what takes it all away again
function Classic.Start(mode: string, menu: Menu, wishes: Wishes, save: () -> ()): () -> ()
	local xbox = mode == "Xbox 2019"
	local me = Players.LocalPlayer :: Player
	local gui = Kit.New("ScreenGui", nil, { Name = "OldRobloxUI", ResetOnSpawn = false, DisplayOrder = ORDER, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	gui.Parent = if gethui then gethui() else CoreGui
	local root = Kit.New("Frame", gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
	local scale = Kit.New("UIScale", root, {})
	local below = if xbox then 0 else TALL
	local body = Kit.New("Frame", root, { Name = "Body", Position = UDim2.fromOffset(0, below), Size = UDim2.new(1, 0, 1, -below) }) -- all that isn't the bar
	local connections: { RBXScriptConnection } = {}
	local hidden: { [any]: boolean } = {} -- what of Roblox's was there
	local listed = not xbox -- whether the user wants the leaderboard
	local listening = false -- the gamepad is in it
	local passing = false -- the next Escape is for Roblox
	local unread, health = 0, nil :: number?
	local hub: Hub.Hub
	local list: Leaderboard.List
	local radial: Radial.Radial
	local refresh: () -> ()

	local function on(signal: any, run: (...any) -> ())
		table.insert(connections, (signal:Connect(run)))
	end
	local function core(name: string): boolean -- the game can switch parts off
		local ok, enabled = pcall(function()
			return StarterGui:GetCoreGuiEnabled((Enum.CoreGuiType :: any)[name])
		end)
		return not ok or enabled
	end
	local function send(key: Enum.KeyCode)
		pcall(function()
			local keys: any = game:GetService("VirtualInputManager" :: any)
			keys:SendKeyEvent(true, key, false, game)
			task.wait(0.05)
			keys:SendKeyEvent(false, key, false, game)
		end)
	end
	local function own()
		passing = true
		send(Enum.KeyCode.Escape)
		task.wait(0.1)
		passing = false
	end
	local function chatting(): boolean
		local ok, active = pcall(function()
			return StarterGui:GetCore("ChatActive")
		end)
		return ok and active == true
	end
	local function setChat(on: boolean) -- on also lights it up again if it has faded
		pcall(function()
			StarterGui:SetCore("ChatActive", on)
		end)
	end
	local function toggleChat()
		setChat(not chatting())
		refresh()
	end
	-- With a gamepad, one types in here, on the keyboard of the Xbox menu's search. It is off the screen: the keyboard shows the text
	local shared_: any = if getgenv then getgenv() else _G
	local box = Kit.New("TextBox", body, { Name = "Say", Position = UDim2.fromOffset(-100, -100), Size = UDim2.fromOffset(10, 10), Text = "", PlaceholderText = "Say something to everybody here. Start hides the chat", ClearTextOnFocus = false, Selectable = false })
	local wokenAt = 0
	local keyboard: Keyboard.Keyboard
	keyboard = Keyboard.New({
		shared = shared_,
		recent = wishes.emoji,
		save = save,
		root = body,
		menu = body, -- it has no other text box
		board = { -- never in VR, see typeChat
			Floats = function()
				return false
			end,
			Keys = function() end,
			Front = function() end,
		} :: any,
		covers = function(object, point)
			local at = Vector2.new(point.X, point.Y) - object.AbsolutePosition
			return at.X >= 0 and at.Y >= 0 and at.X <= object.AbsoluteSize.X and at.Y <= object.AbsoluteSize.Y
		end,
		isPress = function(input)
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end,
		onHover = function(object, paint)
			object.MouseEnter:Connect(function()
				paint(true)
			end)
			object.MouseLeave:Connect(function()
				paint(false)
			end)
		end,
		mover = function(parent)
			return Kit.New("TextButton", parent, { Name = "Mover", Visible = false })
		end,
		take = function(run)
			Kit.Unbind("Type")
			if run then
				Kit.Bind("Type", 3, KEYS, function(began, input)
					if began and input.KeyCode == Enum.KeyCode.ButtonStart then
						keyboard.Close()
						setChat(false)
						return true
					end
					return run(input.KeyCode, input.UserInputState, input.Position)
				end, true)
			end
		end,
		play = function() end,
	})
	-- The chat that everybody in the server sees, whatever tab is open
	local function channel(): any
		local ok, found = pcall(function(): any
			local all = TextChatService:FindFirstChild("TextChannels")
			local general = all and all:FindFirstChild("RBXGeneral")
			return general or TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration").TargetTextChannel
		end)
		return if ok then found else nil
	end
	box.FocusLost:Connect(function(enter: boolean)
		local text, to = box.Text, channel()
		if enter and to and string.find(text, "%S") then
			box.Text = "" -- once
			pcall(function()
				to:SendAsync(text)
			end)
		end
	end)
	local function typeChat()
		local pad = string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
		if not pad or VRService.VREnabled or shared_.DrawerUITyping or not channel() then
			toggleChat()
			return
		end
		setChat(true)
		wokenAt = os.clock()
		box.Text = ""
		box:CaptureFocus() -- opens the keyboard
	end
	-- Roblox's voice chat, nil if the user isn't in it
	local function voice(): any
		local ok, service = pcall(function()
			local internal: any = game:GetService("VoiceChatInternal" :: any)
			return if internal:GetGroupId() ~= "" then internal else nil
		end)
		return if ok then service else nil
	end
	local function muted(): boolean
		local ok, off = pcall(function()
			return voice():IsPublishPaused()
		end)
		return not ok or off
	end
	local function toggleVoice()
		pcall(function()
			voice():PublishPause(not muted())
		end)
		refresh()
	end
	local function toggleBackpack()
		send(Enum.KeyCode.Backquote)
		refresh()
	end
	local function listen(to: boolean)
		if to ~= listening then
			listening = to
			if to then
				Kit.Bind("ListFreeze", 1, { Enum.UserInputType.Gamepad1 }, function()
					return true
				end)
				Kit.Bind("List", 2, { Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonStart }, function(began)
					if began and not list.Back() then
						listed = false
						refresh()
					end
					return true
				end)
			else
				Kit.Unbind("List")
				Kit.Unbind("ListFreeze")
			end
		end
		list.Focus(to)
	end
	local function toggleList()
		listed = not listed
		refresh()
	end
	local function toggleHub()
		if hub.IsOpen() then
			hub.Close()
		else
			hub.Open()
		end
	end

	-- --- the bar, or the corner ---
	local bar = Kit.New("Frame", root, {
		Name = "TopBar", BackgroundColor3 = DARK, ZIndex = 10, Active = not xbox,
		Position = if xbox then UDim2.new(1, -360, 0, 10) else UDim2.new(), Size = if xbox then UDim2.fromOffset(350, 100) else UDim2.new(1, 0, 0, TALL),
	})
	local icons: { [string]: any } = {}
	local fill: any, holder: any, shade: any, counter: any, who: any, name: any, stats: any, stat: any
	if xbox then
		holder = Kit.New("Frame", bar, { Name = "Health", Position = UDim2.fromOffset(92, 0), Size = UDim2.new(1, -86, 0, 50), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 })
		fill = Kit.New("Frame", Kit.New("Frame", holder, { Name = "Inside", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }), { Name = "Fill", BackgroundTransparency = 0 })
		Kit.New("TextLabel", holder, { Name = "Text", Text = "Health", Position = UDim2.fromOffset(-100, 0), Size = UDim2.fromOffset(98, 50), TextSize = 36, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 })
		stat = Kit.New("Frame", bar, { Name = "Stat", Size = UDim2.new(1, 0, 0, 36) })
		for index, part in { "Name", "Value" } do
			Kit.New("TextLabel", stat, {
				Name = `Stat{part}`, Position = UDim2.fromScale((index - 1) / 2, 0), Size = UDim2.new(0.5, 0, 0, 36), TextSize = 36, ClipsDescendants = true,
				TextStrokeColor3 = Color3.fromRGB(104, 104, 104), TextStrokeTransparency = 0, TextXAlignment = if index == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			})
		end
	else
		shade = Kit.New("ImageLabel", bar, { Name = "Shadow", Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), Image = Kit.Picture("TopBar/dropshadow.png"), Visible = false })
		local function icon(id: string, picture: string, down: string, size: Vector2, up: number, run: () -> ())
			local new = Kit.New("ImageButton", bar, { Name = id, Size = UDim2.new(0, 50, 0, TALL), Selectable = false })
			local image = Kit.New("ImageLabel", new, { Name = "Icon", Position = UDim2.new(0.5, -size.X // 2, 0.5, up), Size = UDim2.fromOffset(size.X, size.Y) })
			new.Activated:Connect(run)
			icons[id] = { button = new, image = image, up = Kit.Picture(picture), down = Kit.Picture(down) }
		end
		icon("Settings", "Menu/Hamburger.png", "Menu/HamburgerDown.png", Vector2.new(32, 25), -12, toggleHub)
		icon("Chat", "Chat/Chat.png", "Chat/ChatDown.png", Vector2.new(28, 27), -13, toggleChat)
		icon("Backpack", "Backpack/Backpack.png", "Backpack/Backpack_Down.png", Vector2.new(22, 28), -14, toggleBackpack)
		icon("Voice", MUTED, LOUD, Vector2.new(48, 48), -24, toggleVoice)
		counter = Kit.New("ImageLabel", icons.Chat.image, { Name = "Counter", Position = UDim2.new(1, -12, 0, -4), Size = UDim2.fromOffset(18, 18), Image = Kit.Picture("Chat/MessageCounter.png"), Visible = false })
		Kit.New("TextLabel", counter, { Name = "Count", Position = UDim2.new(0.5, -7, 0.5, -7), Size = UDim2.fromOffset(13, 9), Font = Kit.Bold, TextSize = 14 })
		who = Kit.New("TextButton", bar, { Name = "Who", Size = UDim2.new(0, NAME, 1, 0), Selectable = false })
		name = Kit.New("TextLabel", who, { Name = "Username", Text = me.Name, Position = UDim2.fromOffset(7, 0), Font = Kit.Bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
		holder = Kit.New("Frame", who, { Name = "Health", Position = UDim2.new(0, 7, 1, -9), Size = UDim2.new(1, -14, 0, 3), BackgroundColor3 = Color3.fromRGB(228, 236, 246), BackgroundTransparency = 0 })
		fill = Kit.New("Frame", holder, { Name = "Fill", BackgroundTransparency = 0 })
		stats = Kit.New("TextButton", bar, { Name = "Stats", Selectable = false })
		who.Activated:Connect(toggleList)
		stats.Activated:Connect(toggleList)
	end
	local lower = Lower.New(bar, root)
	local overlay = Kit.New("ImageLabel", root, { Name = "Hurt", Image = HURT, Visible = false, ZIndex = -1 })
	local fading: Tween? = nil
	local function hurt()
		if fading then
			fading:Cancel()
		end
		overlay.Position, overlay.Size, overlay.Visible = UDim2.new(), UDim2.fromScale(1, 1), true
		local new = Kit.Tween(overlay, 10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromScale(-10, -10), Size = UDim2.fromScale(20, 20) })
		fading = new
		new.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				overlay.Visible = false
			end
		end)
	end
	local function showHealth()
		local human = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if not human then
			health = nil
			return
		end
		local now, most = human.Health, human.MaxHealth
		if now ~= health then
			local part = if most > 0 then math.clamp(now / most, 0, 1) else 0
			fill.Size, fill.BackgroundColor3 = UDim2.fromScale(part, 1), Classic.ColorOf(part)
			if health and health - now >= most * 0.05 and now ~= most and core("Health") then
				hurt()
			end
			health = now
		end
	end

	-- --- what it opens ---
	hub = Hub.New({
		root = body, xbox = xbox, own = own,
		today = function()
			return wishes.today
		end,
		talks = function()
			return voice() ~= nil
		end,
		keep = function(gamepad)
			wishes.gamepad = gamepad
			save()
		end,
		height = function()
			return body.AbsoluteSize.Y / scale.Scale
		end,
		changed = function()
			refresh()
		end,
	})
	list = Leaderboard.New(body, xbox, function(run)
		listed = listed and not xbox -- there it is in front of Roblox's questions
		listen(false)
		refresh()
		run()
	end, function()
		if xbox then -- its menu had no page for that
			own()
		else
			hub.Open("Report")
		end
	end)
	local chat = Chat.Start(below)
	local function slice(title: string, there: () -> boolean, run: () -> ()): Radial.Slice
		return { name = title, run = function()
			return if there() then run else nil
		end }
	end
	local function always()
		return true
	end
	radial = Radial.New(body, xbox, {
		slice("Settings", always, function()
			hub.Open()
		end),
		slice("Player List", function()
			return core("PlayerList")
		end, function()
			listed = true
			refresh()
			listen(true)
		end),
		{ -- here were the notifications: Roblox has no list of them in the game any more
			name = "Microphone",
			run = function()
				return if voice() then toggleVoice else nil
			end,
			now = function()
				return if muted() then "Unmute Mic" else "Mute Mic", if muted() then MUTED else LOUD
			end,
		},
		slice("Leave Game", always, function()
			hub.Open("Leave")
		end),
		slice("Backpack", function()
			return core("Backpack")
		end, toggleBackpack),
		slice("Chat", function()
			return core("Chat")
		end, typeChat),
	})

	function refresh()
		-- As large as on a TV
		scale.Scale = if xbox then math.max(gui.AbsoluteSize.Y / 1080, 0.1) else 1
		chat.Update()
		root.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
		body:SetAttribute("Scale", scale.Scale)
		local opened = hub.IsOpen()
		if menu.IsOpen() then
			hub.Close()
			radial.Close()
			keyboard.Close()
		elseif keyboard.Active() and os.clock() - wokenAt >= WAKE then
			wokenAt = os.clock()
			setChat(true)
		end
		local scores = core("PlayerList")
		local board = Leaderboard.Read()
		local seen = listed and scores and not opened
		if seen then
			list.Update(board)
		end
		list.Show(seen)
		if listening then
			listen(seen)
		end
		local mine: { [string]: any } = {}
		for _, group in board.groups do
			for _, entry in group.entries do
				if entry.player == me then
					mine = entry.values
				end
			end
		end
		holder.Visible = wishes.health or core("Health")
		if xbox then
			local first = board.stats[1]
			stat.Visible, stat.Position = first ~= nil and scores, UDim2.fromOffset(0, if holder.Visible then 54 else 0)
			if first then
				stat.StatName.Text, stat.StatValue.Text = ` {first}:`, if mine[first] == nil then "" else tostring(mine[first])
			end
			local high = if stat.Visible then stat.Position.Y.Offset + 36 elseif holder.Visible then 50 else 0
			bar.Size = UDim2.fromOffset(350, high)
			lower.Update(wishes.lower and high > 0)
			return
		end
		lower.Update(wishes.lower)
		local see = 0.5
		pcall(function()
			see = (me :: any).PlayerGui:GetTopbarTransparency()
		end)
		bar.BackgroundTransparency, shade.Visible = if opened then 0 else see, opened
		local active = chatting()
		if active then
			unread = 0
		end
		counter.Visible, counter.Count.Text = unread > 0, if unread < 100 then tostring(unread) else "!"
		local pack: any = CoreGui:FindFirstChild("RobloxGui")
		pack = pack and pack:FindFirstChild("Backpack")
		pack = pack and pack:FindFirstChild("Inventory")
		local x = 0
		for _, one in { { "Settings", true, opened }, { "Chat", core("Chat"), active }, { "Backpack", core("Backpack"), pack ~= nil and pack.Visible }, { "Voice", voice() ~= nil, not muted() } } :: { { any } } do
			local icon = icons[one[1]]
			icon.button.Visible, icon.button.Position = one[2], UDim2.fromOffset(x, 0)
			icon.image.Image = if one[3] then icon.down else icon.up
			x += if one[2] then 50 else 0
		end
		local count = if scores then #board.stats else 0
		local wide = count * (COLUMN + 2)
		stats.Position, stats.Size = UDim2.new(1, -wide, 0, 0), UDim2.new(0, wide, 1, 0)
		who.Position, who.Visible = UDim2.new(1, -wide - NAME, 0, 0), scores or holder.Visible
		name.Size = if holder.Visible then UDim2.new(1, -14, 0, 22) else UDim2.new(1, -14, 1, 0)
		name.TextYAlignment = if holder.Visible then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center
		for index = 1, 4 do
			local column = stats:FindFirstChild(`Column{index}`)
			if index > count then
				if column then
					column:Destroy()
				end
				continue
			end
			if not column then
				column = Kit.New("Frame", stats, { Name = `Column{index}`, Position = UDim2.fromOffset(2 + (COLUMN + 2) * (index - 1), 0), Size = UDim2.new(0, COLUMN, 1, 0) })
				Kit.New("TextLabel", column, { Name = "Title", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 10), TextSize = 14 })
				Kit.New("TextLabel", column, { Name = "Score", Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 10), TextSize = 14, Font = Kit.Bold })
			end
			local title = board.stats[index]
			column.Title.Text, column.Score.Text = title, if mine[title] == nil then "" else Leaderboard.Format(mine[title])
		end
	end

	-- --- Roblox's own, and the keys ---
	local function hide()
		for _, path in TODAY do
			local object: any = CoreGui
			for _, step in path do
				object = object and object:FindFirstChild(step)
			end
			if object and object:IsA("ScreenGui") and object.Enabled then -- also if Roblox shows it again
				hidden[object] = true
				object.Enabled = false
			end
		end
	end
	local taken = false
	Kit.Bind("Main", 0, { Enum.KeyCode.Escape, Enum.KeyCode.Tab, Enum.KeyCode.ButtonStart }, function(began, input)
		if not began then
			return taken
		end
		local key = input.KeyCode
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		taken = not passing and not GuiService.MenuIsOpen
		if not taken then
			return false
		elseif menu.IsOpen() then
			taken = key ~= Enum.KeyCode.Tab
			if taken then
				menu.Close()
			end
			if key == Enum.KeyCode.ButtonStart then
				radial.Open()
			end
		elseif key == Enum.KeyCode.Tab then
			taken = core("PlayerList")
			if taken then
				toggleList()
			end
		elseif key == Enum.KeyCode.Escape and shift then
			taken = false
		elseif hub.IsOpen() then
			hub.Back()
		elseif xbox and listed then
			toggleList()
		elseif key == Enum.KeyCode.Escape then
			radial.Close()
			hub.Open()
		else
			radial.Open()
		end
		return taken
	end)
	on(GuiService.MenuOpened, function()
		hub.Close()
		radial.Close()
		keyboard.Close()
		listen(false)
	end)
	pcall(function() -- not in games with the old chat
		on(TextChatService.MessageReceived, function()
			unread += 1
		end)
	end)
	local waited = 0
	on(RunService.Heartbeat, function(seconds: number)
		hide()
		showHealth()
		waited += seconds
		if waited >= OFTEN then
			waited = 0
			refresh()
		end
	end)
	hide()
	refresh()

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		Kit.Unbind("Main")
		listen(false)
		keyboard.Destroy()
		radial.Destroy()
		hub.Destroy()
		list.Destroy()
		chat.Destroy()
		lower.Destroy()
		gui:Destroy()
		for object in hidden do
			object.Enabled = true
		end
	end
end

return Classic
