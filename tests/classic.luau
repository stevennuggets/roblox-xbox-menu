-- Roblox's old UI in the game: top bar, leaderboard, settings and the round menu. lune run tests/classic
local h = require("./harness")
local task = require("@lune/task")
local serde = require("@lune/serde")
local env, root, bound, input, gui, services, is, click = h.env, h.root, h.bound, h.input, h.gui, h.services, h.is, h.click
local Enum, V3, Color3 = env.Enum, env.Vector3, env.Color3
local Key, State, Input = Enum.KeyCode, Enum.UserInputState, Enum.UserInputType
local SINK, PASS = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass

h.test(function()
	local function add(class, parent, props)
		local object = env.Instance.new(class)
		for key, value in props or {} do object[key] = value end
		object.Parent = parent
		return object
	end
	-- --- Roblox ---
	gui.ReducedMotionEnabled, gui.MenuIsOpen = true, false
	gui.ToggleFullscreen = function() end
	rawset(input, "LastInputTypeChanged", h.signal()) rawset(input, "MouseEnabled", true) rawset(input, "GamepadEnabled", true)
	local core = { PlayerList = true, Health = true, Chat = true, Backpack = true }
	local set, chatOn, blocked = {}, false, {}
	services.StarterGui = {
		GetCoreGuiEnabled = function(_, kind) return core[kind.Name] end,
		GetCore = function(_, name)
			if name == "ChatActive" then return chatOn elseif name == "GetBlockedUserIds" then return blocked elseif name == "ResetButtonCallback" then return true end
			error(name)
		end,
		SetCore = function(_, name, value) if name == "ChatActive" then chatOn = value else table.insert(set, `{name} {value.Name}`) end end,
	}
	local messages = h.signal()
	services.TextChatService.MessageReceived = messages
	local sent = {}
	local talk = { group = "", off = true } -- voice chat
	services.VoiceChatInternal = { GetGroupId = function() return talk.group end, IsPublishPaused = function() return talk.off end, PublishPause = function(_, off) talk.off = off end }
	services.VirtualInputManager = { SendKeyEvent = function(_, down, key) if down then table.insert(sent, key.Name) end end }
	local quality = { QualityLevel = 0, GetMaxQualityLevel = function() return 22 end }
	env.settings = function() return { Rendering = quality } end
	local choices = {
		MasterVolume = 0.6, MouseSensitivity = 1, MouseSensitivityThirdPerson = env.Vector2.new(0.06, 0.06), GamepadCameraSensitivity = 1, ControlMode = Enum.ControlMode.Classic, SavedQualityLevel = Enum.SavedQualitySetting.Automatic,
		ComputerCameraMovementMode = Enum.ComputerCameraMovementMode.Default, ComputerMovementMode = Enum.ComputerMovementMode.Default, InFullScreen = function() return true end,
	}
	env.UserSettings = function() return { GetService = function() return choices end } end
	env.Rect, env.BrickColor = require("@lune/roblox").Rect, require("@lune/roblox").BrickColor
	env.game.CreatorType, env.game.CreatorId = Enum.CreatorType.User, 2
	local left = 0
	env.game.Shutdown = function() left += 1 end
	local today, theirs = add("ScreenGui", add("Folder", root, { Name = "TopBarApp" }), { Name = "TopBarApp" }), add("ScreenGui", root, { Name = "PlayerList", Enabled = false })

	-- Roblox's chat of today
	local app = add("Frame", add("ScreenGui", root, { Name = "ExperienceChat" }), { Name = "appLayout", Position = env.UDim2.fromOffset(8, 4) })
	local corner = add("UICorner", app)
	local bubble = add("Frame", add("Frame", add("ScreenGui", app.Parent, { Name = "bubbleChat" }), { Name = "BubbleChatList" }), { Name = "Bubble1", Size = env.UDim2.fromOffset(100, 40) })
	local said = add("Frame", app, { Name = "TextMessage" })
	local tabs = add("Frame", app, { Name = "HorizontalBar" })
	local behind = add("Frame", tabs, { Name = "Background", BackgroundTransparency = 0.6 })
	local shut, open = add("ImageButton", tabs, { Name = "ChannelTab" }), add("ImageButton", tabs, { Name = "ChannelTab" })
	add("Frame", open, { Name = "Highlight" })
	local PREFIX = '<font color="#02b857">%s:</font>'
	local prefix = add("TextLabel", said, { Name = "PrefixText", Text = string.format(PREFIX, "Zed") })
	local typing = add("Frame", add("Frame", app, { Name = "chatInputRow" }), { Name = "TextBoxContainer", Size = env.UDim2.new(1, -8, 0, 0) })
	local function frame(name, offset)
		return add("Frame", app, { Name = name, Size = env.UDim2.new(1, 0, 1, offset) })
	end
	local mainPart, friendsPart, privatePart = frame("chatWindow", 0), frame("chatWindow", 63), frame("FriendsChatHeaderWindow", 8)
	local send = add("CanvasGroup", add("Frame", app, { Name = "friendsChatInput" }), { Name = "SendButtonContainer" })
	local search = add("Frame", friendsPart, { Name = "SearchField" })
	local smile = add("TextLabel", app, { FontFace = env.Font.new("rbxasset://BuilderIcons.json") })

	local red = { Name = "Red", TeamColor = env.BrickColor.new("Bright red") }
	local teams = {}
	services.Teams.GetTeams = function() return teams end
	local function player(id, name, scores)
		local folder = add("Folder", nil, { Name = "leaderstats" })
		for _, one in scores do
			local value = add(one[1], folder, { Name = one[2] })
			value.fake.Value = one[3]
			if one[4] then add("BoolValue", value, { Name = "IsPrimary" }) end
		end
		local character = add("Model")
		local new = { ClassName = "Player", Name = name, UserId = id, folder = folder, Character = character, FindFirstChild = function(_, what) return if what == "leaderstats" then folder else nil end,
			IsInGroup = function() return false end, IsA = function(_, class) return class == "Player" end }
		return new
	end
	local real = env.typeof
	env.typeof = function(value) return if type(value) == "table" and value.ClassName == "Player" then "Instance" else real(value) end
	local me = player(1, "Me", { { "IntValue", "Kills", 5 }, { "IntValue", "Cash", 1234567, true } })
	local owner, third = player(2, "Zed", { { "IntValue", "Kills", 9 }, { "IntValue", "Cash", 50, true } }), player(3, "amy", { { "IntValue", "Kills", 1 }, { "IntValue", "Cash", 50, true } })
	local body = { Health = 100, MaxHealth = 100 }
	me.Character = { FindFirstChildOfClass = function() return body end }
	me.OnTeleport, me.FriendStatusChanged, me.DisplayName = h.signal(), h.signal(), "Me"
	me.GetFriendStatus = function(_, who) return if who == owner then Enum.FriendStatus.Friend else Enum.FriendStatus.NotFriend end
	me.PlayerGui = { GetTopbarTransparency = function() return 0.5 end }
	me.DevEnableMouseLock, me.DevComputerCameraMode, me.DevComputerMovementMode = true, Enum.DevComputerCameraMovementMode.Classic, Enum.DevComputerMovementMode.UserChoice
	local here = { third, owner, me }
	services.Players.LocalPlayer, services.Players.GetPlayers = me, function() return table.clone(here) end

	-- --- what the test does ---
	h.files["DrawerUI/xbox/saved.json"] = serde.encode("json", { classic = "PC 2016", key = "Home", visited = {} })
	local source = env.game.HttpGet
	local start = env.loadstring(source())()
	env.game.HttpGet = function() error("offline") end
	local M = start.Start(true)
	local old = root:find("OldRobloxUI")
	local function press(name, code, state, position)
		local result = bound[`OldUi{name}`].fn("", state or State.Begin, { KeyCode = code, Position = position or V3.new(), UserInputType = Input.Keyboard, UserInputState = state or State.Begin })
		task.wait(0.05)
		return result
	end
	local function hub() return old:find("Shield") end
	local function look() h.beat:Fire(0.3) task.wait(0.02) end

	-- --- the bar ---
	is(`{today.Enabled} {theirs.Enabled} {M.IsOpen()}`, "false false false", "Roblox's own bar is gone, the Xbox menu stays closed")
	local bar = old:find("TopBar")
	is(`{bar.Size.Y.Offset} {bar.BackgroundTransparency} {bar:find("Username").Text}`, "36 0.5 Me", "the old bar")
	is(`{bar:find("Column1").Title.Text} {bar:find("Column1").Score.Text} {bar:find("Column2").Title.Text}`, "Cash 1,234,567 Kills", "my scores, the main one first")
	today.Enabled = true
	look()
	is(today.Enabled, false, "also if Roblox shows it again")
	body.Health = 50
	look()
	local fill = bar:find("Fill")
	is(`{fill.Size.X.Scale} {fill.BackgroundColor3 == Color3.fromRGB(250, 235, 0)}`, "0.5 true", "yellow at half")
	messages:Fire() messages:Fire()
	look()
	is(`{bar:find("Counter").Visible} {bar:find("Count").Text}`, "true 2", "new messages")
	click(bar:find("Chat"))
	is(`{chatOn} {bar:find("Counter").Visible}`, "true false", "read")
	is(`{app.Position.Y.Offset} {math.round(app.Size.X.Scale * 10)} {corner.CornerRadius.Offset} {prefix.Text}`, `-22 4 0 {string.format(PREFIX, "[Zed]")}`, "Roblox's chat has the old look")
	is(`{string.match(prefix.FontFace.Family, "%w+%.json")} {string.match(smile.FontFace.Family, "%w+%.json")}`, "SourceSansPro.json BuilderIcons.json", "the old font, but not for its icons")
	prefix.Text = string.format(PREFIX, "amy")
	task.wait(0.05)
	is(prefix.Text, string.format(PREFIX, "[amy]"), "also if Roblox writes something else")
	is(`{bubble.Size.X.Offset} {bubble.Size.Y.Offset}`, "90 34", "a bubble has the old padding")
	is(typing.Size.X.Offset, -3, "and the box one types in")
	is(`{mainPart.Size.Y.Offset} {friendsPart.Size.Y.Offset} {privatePart.Size.Y.Offset}`, "0 44 0", "all tabs end at the same height")
	is(`{send.Visible} {search.Size.Y.Offset}`, "false 28", "private chats and the search box look like the others")
	friendsPart.BackgroundTransparency = 1
	task.wait(0.05)
	is(search.BackgroundTransparency, 1, "the search box fades with its window")
	local function see(tab) return math.round(tab.BackgroundTransparency * 100) end
	is(`{see(shut)} {see(open)} {open.BackgroundColor3 == Color3.fromRGB(94, 101, 115)}`, "60 0 true", "the open tab is grey")
	behind.BackgroundTransparency = 1
	task.wait(0.05)
	is(`{see(shut)} {see(open)}`, "100 100", "the tabs fade with Roblox's background for them")
	local later = add("TextLabel", said, { Text = "hello: you" })
	app.DescendantAdded:Fire(later)
	is(`{later.Text} {string.match(later.FontFace.Family, "%w+%.json")}`, "hello: you SourceSansPro.json", "a new message, without a name")
	app.DescendantRemoving:Fire(later)
	app.DescendantAdded:Fire(add("Frame", nil)) -- gone before we hear of it
	core.Chat = false
	look()
	is(`{bar:find("Chat").Visible} {bar:find("Backpack").Position.X.Offset}`, "false 50", "the game has no chat: the next icon takes its place")
	core.Chat = true
	is(bar:find("Voice").Visible, false, "no voice chat, no microphone")
	talk.group = "1"
	look()
	is(`{bar:find("Voice").Visible} {string.match(bar:find("Voice"):find("Icon").Image, "[^/]+$")}`, "true Muted@3x.png", "with voice chat")
	click(bar:find("Voice"))
	is(`{talk.off} {string.match(bar:find("Voice"):find("Icon").Image, "[^/]+$")}`, "false Unmuted0@3x.png", "a click unmutes")
	click(bar:find("Voice"))
	is(talk.off, true, "and mutes")
	talk.group = ""

	-- --- the leaderboard ---
	local list = old:find("Leaderboard")
	local function order()
		local rows = {}
		for _, row in list:find("List"):GetChildren() do table.insert(rows, row) end
		table.sort(rows, function(a, b) return a.Position.Y.Offset < b.Position.Y.Offset end)
		for index, row in rows do rows[index] = row:find("PlayerName").Text end
		return table.concat(rows, " ")
	end
	is(`{list.Visible} {order()}`, "true Me amy Zed", "by the main score, then by name")
	is(`{list:find("Zed"):find("Badge").Image} | {list:find("Zed"):find("Social").Image}`, "rbxasset://textures/ui/icon_placeowner.png | rbxasset://textures/ui/icon_friends_16.png", "who made the game, and a friend")
	is(press("Main", Key.Tab), SINK, "Tab is ours")
	is(list.Visible, false, "it hides it")
	click(bar:find("Who"))
	is(list.Visible, true, "a click on the name shows it again")
	click(list:find("amy"):find("Back"))
	is(list:find("Popup"):find("Send Friend Request") ~= nil, true, "what one can do with a player")
	click(list:find("Send Friend Request"))
	is(`{table.concat(set, ", ")} {list:find("Popup")}`, "PromptSendFriendRequest amy nil", "Roblox asks")
	teams, me.Team, third.Team = { red }, red, red
	here = { third, owner, me }
	look()
	is(`{order()} {list:find("Red").Cash.Score.Text}`, "Red Me amy Neutral Zed 1,234,617", "in teams, with their sums")
	here = { me }
	look()
	is(order(), "Red Me", "who left is gone")
	here = { third, owner, me }

	-- --- the settings ---
	local Mouse = Enum.MouseBehavior
	input.MouseBehavior = Mouse.LockCenter -- first person
	is(press("Main", Key.Escape), SINK, "Escape opens the old menu")
	is(input.MouseBehavior, Mouse.Default, "in first person, the mouse is free in it")
	input.MouseBehavior = Mouse.LockCenter
	is(input.MouseBehavior, Mouse.Default, "also if the game locks it again")
	press("Main", Key.Escape)
	is(`{input.MouseBehavior.Name} {input.OverrideMouseIconBehavior.Name}`, "LockCenter None", "closed, it is locked again")
	input.MouseBehavior = Mouse.Default
	press("Main", Key.Escape)
	is(`{hub() ~= nil} {list.Visible} {bar.BackgroundTransparency}`, "true false 0", "the leaderboard hides, the bar is solid")
	is(hub():find("Bar"):find("Players"):find("Line").Visible, true, "at the players")
	press("HubKeys", Key.ButtonR1)
	local page = hub():find("View"):find("Settings")
	is(`{page.Visible} {page:find("Camera Mode"):find("Fixed").Text}`, "true Set by Developer", "the next tab")
	local volume = page:find("Volume"):find("Control")
	gui.SelectedCoreObject = volume
	local function arrow(code, began) (if began then input.InputBegan else input.InputEnded):Fire({ KeyCode = code, UserInputType = Input.Keyboard, Position = V3.new() }) end
	arrow(Key.Right, true) arrow(Key.Right, false)
	is(choices.MasterVolume, 0.7, "a step louder")
	arrow(Key.Right, true)
	task.wait(0.25)
	h.beat:Fire(0.01)
	arrow(Key.Right, false)
	is(choices.MasterVolume, 0.9, "held, it goes on")
	gui.SelectedCoreObject = page:find("Graphics Quality"):find("Control")
	arrow(Key.Right, true) arrow(Key.Right, false)
	is(choices.SavedQualityLevel, Enum.SavedQualitySetting.Automatic, "not while it is automatic")
	click(page:find("Graphics Mode"):find("Control"))
	arrow(Key.Right, true) arrow(Key.Right, false)
	is(`{choices.SavedQualityLevel} {quality.QualityLevel}`, "6 12", "by hand")
	gui.SelectedCoreObject = page:find("Mouse Sensitivity"):find("Control")
	arrow(Key.Right, true) arrow(Key.Right, false)
	is(`{math.round(choices.MouseSensitivity * 100)} {math.round(choices.MouseSensitivityFirstPerson.X * 100)}`, "48 48", "the mouse")
	arrow(Key.Right, true) arrow(Key.Right, false) arrow(Key.Left, true) arrow(Key.Left, false)
	arrow(Key.Left, true) arrow(Key.Left, false)
	is(math.round(choices.MouseSensitivity * 100), 6, "where it was, is what it was")
	gui.SelectedCoreObject = page:find("Gamepad Sensitivity"):find("Control")
	arrow(Key.Right, true) arrow(Key.Right, false)
	is(`{math.round(choices.GamepadCameraSensitivity * 100)} {math.round(choices.MouseSensitivity * 100)}`, "120 6", "and the gamepad")
	task.wait(0.6)
	local function kept() return math.round(serde.decode("json", h.files["DrawerUI/xbox/saved.json"]).gamepad * 100) end
	is(kept(), 120, "we remember that one")
	choices.GamepadCameraSensitivity = 3
	gui.MenuClosed:Fire()
	task.wait(0.6)
	is(kept(), 300, "also what is chosen in Roblox's own menu")
	press("HubKeys", Key.L)
	is(`{hub():find("Question").Text} {hub():find("Bar").Visible}`, "Are you sure you want to leave the game? false", "it asks first")
	click(hub():find("Don't Leave"))
	is(`{left} {page.Visible} {hub():find("Bar").Visible}`, "0 true true", "back to the page")
	press("HubKeys", Key.L)
	click(hub():find("Leave"):find("Question"):find("Leave"))
	is(left, 1, "it leaves")
	press("Main", Key.Escape)
	press("Main", Key.Escape)
	is(`{hub()} {bound.OldUiHubKeys} {list.Visible} {gui.SelectedCoreObject}`, "nil nil true nil", "closed, the keys are the game's again")
	press("Main", Key.Escape) press("HubKeys", Key.R)
	click(hub():find("Question"):find("Reset"))
	is(body.Health, 0, "it resets")

	-- --- Roblox's own menu ---
	input.held[Key.LeftShift] = true
	is(press("Main", Key.Escape), PASS, "Shift and Escape is for Roblox")
	input.held[Key.LeftShift] = nil
	gui.MenuIsOpen = true
	is(press("Main", Key.Escape), PASS, "so is Escape while its menu is open")
	gui.MenuIsOpen = false
	click(bar:find("Settings"))
	click(hub():find("Bar"):find("Report"))
	click(hub():find("Own"))
	task.wait(0.2)
	is(`{sent[#sent]} {hub()}`, "Escape nil", "the button of the report page")
	M.Open()
	is(press("Main", Key.Escape), SINK, "with the Xbox menu open")
	is(`{M.IsOpen()} {hub()}`, "false nil", "Escape closes only that one")
	M.Open()
	is(press("Main", Key.ButtonStart), SINK, "Start isn't for Roblox either")
	is(`{M.IsOpen()} {old:find("Radial") ~= nil}`, "false true", "it goes on to the round menu")
	press("RadialKeys", Key.ButtonB)

	-- --- the round menu ---
	press("Main", Key.ButtonStart)
	local wheel = old:find("Radial")
	press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(0, 1, 0))
	is(wheel:find("Settings"):find("Selected").Visible, true, "up")
	press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(0.9, -0.5, 0))
	is(wheel:find("Settings"):find("Selected").Visible, false, "nothing for the microphone without voice chat")
	press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(0, -1, 0))
	press("RadialKeys", Key.ButtonA)
	is(`{old:find("Radial")} {hub():find("Question").Text}`, "nil Are you sure you want to leave the game?", "down is leaving")
	press("HubKeys", Key.ButtonB)
	is(hub(), nil, "B goes back")
	-- --- its box in the settings of the Xbox menu ---
	M.Open()
	local pages = root:find("XboxMenu")
	click(pages:find("Settings"))
	local box = pages:find("Old Roblox UI")
	is(box.Parent:find("State").Text, "PC 2016", "which one it is")
	is(bound.OldUiMain ~= nil, true, "looking at the settings leaves Start, Escape and Tab ours")
	click(box)
	local page = pages:find("Classic")
	click(page:find("Xbox 2019"))
	is(bound.OldUiMain ~= nil, true, "choosing another one too")
	is(`{root:find("OldRobloxUI"):find("Username")} {page:find("Xbox 2019"):find("Dot").BackgroundColor3 == Color3.new(0, 0.9, 0)} {page:find("PC 2016"):find("Dot").BackgroundColor3 == Color3.new(1, 1, 1)}`, "nil true true", "the other one")
	local function healthy() look() return root:find("OldRobloxUI"):find("Health").Visible end
	core.Health = false
	is(`{page:find("Health"):find("State").Text} {healthy()}`, "Disabled false", "a game can hide the health bar")
	click(page:find("Health"))
	is(`{page:find("Health"):find("State").Text} {healthy()}`, "Enabled true", "unless the user always wants it")
	body.Health = 100 look() body.Health = 20 look()
	is(root:find("OldRobloxUI"):find("Hurt").Visible, false, "without the red screen, which the game hid too")
	click(page:find("PC 2016"))
	is(healthy(), true, "the same in the bar")
	task.wait(0.6)
	is(serde.decode("json", h.files["DrawerUI/xbox/saved.json"]).health, true, "it is remembered")
	click(page:find("Health"))
	is(healthy(), false, "and off again")
	-- what the game has behind the bar
	local playerGui = add("Folder", nil, { Name = "PlayerGui" })
	me.FindFirstChildOfClass = function() return playerGui end
	local function place(object, y, high) object.fake.AbsolutePosition, object.fake.AbsoluteSize = env.Vector2.new(0, y), env.Vector2.new(100, high) return object end
	place(root:find("OldRobloxUI"):find("TopBar"), -58, 36) -- as with today's inset
	root:find("OldRobloxUI"):find("Root").fake.AbsolutePosition = env.Vector2.new(0, -58)
	local hud = add("ScreenGui", playerGui)
	local holder = place(add("Frame", hud, { BackgroundTransparency = 1 }), -58, 700)
	add("UIScale", holder, { Scale = 0.5 })
	local function thing(parent, y, high, class) return place(add(class or "TextButton", parent, { Position = env.UDim2.new(0.5, 0, 0, 4) }), y, high) end
	local coins, under, high = thing(hud, -54, 40), thing(hud, 0, 40), thing(hud, -68, 40)
	local small, window, moving = thing(holder, -54, 40), thing(hud, -58, 600, "ImageLabel"), thing(hud, -50, 20)
	local inside, stubborn = thing(window, -54, 40), thing(hud, -54, 40)
	local row = place(add("Frame", hud, { BackgroundTransparency = 1 }), -58, 700)
	add("UIListLayout", row)
	local listed = thing(row, -58, 40)
	local function ys(...) local all = {} for _, one in { ... } do table.insert(all, one.Position.Y.Offset) end return table.concat(all, " ") end
	look() look()
	is(ys(coins), "4", "off at first: the game's UI stays")
	click(page:find("Lower"))
	look()
	moving.fake.AbsolutePosition = env.Vector2.new(0, -48)
	look()
	is(ys(coins, high, small), "40 50 76", "what is behind the bar moves below it, whatever its scale")
	is(ys(under, window, inside, moving, listed), "4 4 4 4 4", "the rest stays: what is below, windows, what moves, and lists")
	stubborn.Position = env.UDim2.new(0.5, 0, 0, 4) -- by the game, at once
	place(coins, -18, 40)
	look() look() look()
	is(ys(coins, stubborn), "40 4", "once, and it doesn't fight with the game")
	coins.Position = env.UDim2.new(0.5, 0, 0, 9) -- by the game, later
	place(coins, -49, 40)
	look() look() look()
	is(ys(coins), "45", "the game's new place counts")
	high.Position = env.UDim2.new(0.5, 0, 0, 200) place(high, 142, 40)
	click(page:find("Lower"))
	look()
	is(ys(coins, high, small), "9 200 4", "off: all is back, but for what the game has moved")
	click(page:find("Lower"))
	place(moving, 100, 20)
	look() look()
	is(ys(coins), "45", "on again")
	-- the corner of the Xbox
	click(page:find("Xbox 2019"))
	is(ys(coins), "9", "another version: back first")
	local function wide(object, x, y, across, high) object.fake.AbsolutePosition, object.fake.AbsoluteSize = env.Vector2.new(x, y), env.Vector2.new(across, high) return object end
	wide(root:find("OldRobloxUI"):find("TopBar"), 640, -48, 350, 90)
	root:find("OldRobloxUI"):find("Root").fake.AbsolutePosition = env.Vector2.new(0, -58)
	local function line(x) -- as wide as the screen, with one button in it
		local new = wide(add("Frame", hud, { BackgroundTransparency = 1, Position = env.UDim2.fromOffset(0, 4) }), 0, -54, 1000, 40)
		wide(add("TextButton", new), x, -54, 50, 40)
		return new
	end
	local leftLine, rightLine, score = line(10), line(700), wide(thing(hud, 0, 0), 800, -54, 100, 40)
	look() look()
	is(ys(coins, leftLine, rightLine, score), "9 4 104 104", "only what is behind the corner moves, below it")
	core.PlayerList, core.Health = false, false
	look()
	is(ys(rightLine, score), "4 4", "with nothing in the corner, all is back")
	is(root:find("OldRobloxUI"):find("TopBar").Size.Y.Offset, 0, "it is as high as what it shows")
	core.PlayerList, core.Health = true, false
	click(page:find("PC 2016"))
	-- the old mouse cursor
	local Hides = Enum.OverrideMouseIconBehavior
	local under, target = {}, nil
	rawset(input, "GetMouseLocation", function() return input.at end)
	rawset(input, "at", env.Vector2.new(50, 60))
	local asked
	root.fake.GetGuiObjectsAtPosition = function(_, x, y) asked = `{x} {y}` return under end
	playerGui.fake.GetGuiObjectsAtPosition = function() return {} end
	me.GetMouse = function() return { Target = target, Hit = { Position = V3.zero } } end
	me.DistanceFromCharacter = function() return 10 end
	local function drawn() h.frame:Fire(0.016) local all = root:find("OldCursor") return all and all:find("Arrow") end
	local function shows() local one = drawn() return `{one.Visible} {string.match(one.Image, "(%w+)%.png$")} {input.OverrideMouseIconBehavior.Name}` end
	is(drawn(), nil, "off at first")
	M.Close()
	click(page:find("Arrow"))
	is(shows(), "true ArrowFarCursor ForceHide", "the light arrow, instead of Roblox's")
	is(`{drawn().Position.X.Offset} {drawn().Position.Y.Offset} {asked}`, "50 60 50 2", "where the mouse is")
	under = { { Active = false }, { Active = true } }
	rawset(input, "at", env.Vector2.new(51, 60))
	is(shows(), "true ArrowCursor ForceHide", "black over a button")
	under = {}
	target = add("Part", add("Model", root))
	target.Parent.fake.FindFirstChildWhichIsA = function() return { MaxActivationDistance = 32 } end
	target.fake.FindFirstChildWhichIsA = function() return nil end
	rawset(input, "at", env.Vector2.new(52, 60))
	is(string.find(drawn().Image, "KeyboardMouse/ArrowCursor") ~= nil, true, "a hand over what one can click")
	target = nil
	rawset(input, "at", env.Vector2.new(53, 60))
	input.MouseIcon = "rbxassetid://1"
	is(string.sub(shows(), 1, 5) .. input.OverrideMouseIconBehavior.Name, "falseNone", "the game's own cursor stays")
	input.MouseIcon = ""
	input.MouseIconEnabled = false
	is(drawn().Visible, false, "a game can hide it")
	M.Open()
	is(drawn().Visible, true, "but not from the menu")
	M.Close()
	is(drawn().Visible, false, "and closed it is hidden again")
	input.MouseIconEnabled = true
	rawset(input, "last", Input.Gamepad1)
	is(`{drawn().Visible} {input.OverrideMouseIconBehavior.Name}`, "false None", "a gamepad has Roblox's own dot")
	input.OverrideMouseIconBehavior = Hides.ForceHide
	is(`{drawn().Visible} {input.OverrideMouseIconBehavior.Name}`, "false ForceHide", "unless Roblox hides that")
	input.OverrideMouseIconBehavior = Hides.None
	rawset(input, "last", Input.MouseMovement)
	is(shows(), "true ArrowFarCursor ForceHide", "and the mouse the old arrow again")
	click(page:find("Arrow"))
	is(`{drawn()} {input.OverrideMouseIconBehavior.Name}`, "nil None", "off: Roblox's own is back")
	-- turned on in the menu, which shows the cursor by force
	input.MouseIconEnabled = false
	M.Open() h.frame:Fire(0.016)
	is(input.OverrideMouseIconBehavior.Name, "ForceShow", "the menu shows it")
	click(page:find("Arrow"))
	is(drawn().Visible, true, "the old one")
	M.Close()
	is(drawn().Visible, false, "that doesn't stay")
	M.Open()
	click(page:find("Arrow"))
	M.Close()
	is(`{input.OverrideMouseIconBehavior.Name} {input.MouseIconEnabled}`, "None false", "all is as the game had it")
	input.MouseIconEnabled = true
	-- with a gamepad, the cursor is a dot in the middle: not in the menu, and there again after it
	local function pad(...)
		for _, code in { ... } do
			rawset(input, "last", Input.Gamepad1)
			input.InputBegan:Fire({ UserInputType = Input.Gamepad1, KeyCode = code, Position = V3.zero }, true)
			input.MouseIconEnabled = false -- as Murder Mystery 2 does on L1
			h.frame:Fire(0.016)
		end
		for _, code in { ... } do input.InputEnded:Fire({ UserInputType = Input.Gamepad1, KeyCode = code, Position = V3.zero }) end
	end
	local function dot() h.frame:Fire(0.016) return `{M.IsOpen()} {input.OverrideMouseIconBehavior.Name} {input.MouseIconEnabled}` end
	for _, with in { "without", "with" } do
		if with == "with" then click(page:find("Arrow")) end
		rawset(input, "last", Input.Gamepad1)
		input.MouseIconEnabled = true
		h.frame:Fire(0.016)
		pad(Key.ButtonL1, Key.ButtonR3)
		is(dot(), "true ForceHide true", `no dot in the menu, {with} the old cursor`)
		rawset(input, "last", Input.MouseMovement)
		h.frame:Fire(0.016)
		is(dot(), `true {if with == "with" then "ForceHide" else "ForceShow"} true`, "the mouse has a cursor in there")
		if with == "with" then is(drawn().Visible, true, "the old one") end
		rawset(input, "last", Input.Gamepad1)
		h.frame:Fire(0.016)
		is(dot(), "true ForceHide true", "and the gamepad none again")
		pad(Key.ButtonL1, Key.ButtonR3)
		is(dot(), "false None true", "closed with the shortcut, the dot is there again, though the game hides it after us")
		input.MouseIconEnabled = false
		is(dot(), "false None false", "from then on it is the game's")
		input.MouseIconEnabled = true
		h.frame:Fire(0.016)
		pad(Key.ButtonL1, Key.ButtonR3)
		M.Close()
		is(dot(), "false None true", "closed, the dot is there again")
	end
	click(page:find("Arrow"))
	rawset(input, "last", Input.MouseMovement)
	M.Open()
	-- today's options in the old settings
	for key, value in { FramerateCap = 144, HapticStrength = 1, ReducedMotion = false, VoiceChatVolume = 1, VRComfortSetting = Enum.VRComfortSetting.Normal, VignetteEnabled = false, VREnabled = true, HasEverUsedVR = false } do choices[key] = value end
	choices.GetDefaultFramerateCap = function() return 60 end
	local used = {}
	services.SoundService.fake.GetOutputDevices = function() return { "Speakers", "Speakers", "Headset" }, { "", "a", "b" }, 2 end
	services.SoundService.fake.SetOutputDevice = function(_, name, id) table.insert(used, `{name} {id}`) end
	choices.SavedQualityLevel = Enum.SavedQualitySetting.Automatic
	local function settingsOf(seen)
		press("Main", Key.Escape) -- closes the Xbox menu
		press("Main", Key.Escape) press("HubKeys", Key.ButtonR1)
		seen(root:find("OldRobloxUI"):find("View"):find("Settings"))
		press("Main", Key.Escape)
		M.Open()
	end
	settingsOf(function(at) is(`{at:find("Haptics")} {at:find("Fullscreen") ~= nil}`, "nil true", "only the old ones at first") end)
	click(page:find("Today"))
	is(page:find("Today"):find("State").Text, "Enabled", "today's are wanted")
	settingsOf(function(at)
		local function step(name, code) gui.SelectedCoreObject = at:find(name):find("Control") arrow(code, true) arrow(code, false) end
		is(`{at:find("Maximum Frame Rate"):find("Choice").Text} {at:find("Voice Chat Volume")} {at:find("VR Comfort")} {at:find("VR")} {at:find("Text Size")}`, "144 FPS nil nil nil nil", "without voice chat, VR, or what this Roblox doesn't know")
		step("Maximum Frame Rate", Key.Right)
		step("Haptics", Key.Right)
		step("Reduce Motion", Key.Right)
		is(`{choices.FramerateCap} {choices.HapticStrength} {choices.ReducedMotion}`, "160 0 true", "they change Roblox's settings")
		step("Output Device", Key.Right) step("Output Device", Key.Right)
		is(`{#used} {at:find("Output Device"):find("Choice").Text}`, "0 Default (Speakers)", "going past a device doesn't use it")
		task.wait(0.6)
		is(table.concat(used, ", "), "Speakers ", "only the one where it stops")
	end)
	click(page:find("Xbox 2019"))
	talk.group, h.vr.VREnabled = "1", true
	settingsOf(function(at)
		is(`{at:find("Fullscreen") ~= nil} {at:find("Voice Chat Volume") ~= nil} {at:find("VR Comfort"):find("Choice").Text} {at:find("Maximum Frame Rate")}`, "true true Normal nil", "the Xbox has them too, and VR its own")
		gui.SelectedCoreObject = at:find("Custom: Vignette"):find("Control")
		arrow(Key.Right, true) arrow(Key.Right, false)
		is(`{choices.VignetteEnabled} {choices.VignetteEnabledCustomOption}`, "false true", "read from one, written to the other, as Roblox does")
	end)
	talk.group, h.vr.VREnabled = "", false
	click(page:find("PC 2016"))
	core.Health = true
	click(page:find("Off"))
	is(`{root:find("OldRobloxUI")} {today.Enabled} {theirs.Enabled} {bound.OldUiMain}`, "nil true false nil", "all is as it was")
	click(pages:find("Back"))
	is(box.Parent:find("State").Text, "Off", "the settings say so too")
	click(box)
	click(pages:find("Classic"):find("Xbox 2019"))
	M.Destroy()
	is(`{root:find("OldRobloxUI")} {today.Enabled} {theirs.Enabled} {bound.OldUiMain}`, "nil true false nil", "all is as it was")
	is(`{app.Position.Y.Offset} {prefix.Text}`, `4 {string.format(PREFIX, "amy")}`, "the chat too")
	is(bubble.Size.X.Offset, 100, "and the bubbles")
	is(`{friendsPart.Size.Y.Offset} {send.Visible} {#search:GetChildren()}`, "63 true 0", "and the friends")

	-- --- the Xbox ---
	h.files["DrawerUI/xbox/saved.json"] = serde.encode("json", { classic = "Xbox 2019", key = "Home", gamepad = 1.2, visited = {} })
	choices.GamepadCameraSensitivity = 0.2 -- Roblox forgot it
	M = start.Start(true)
	old = root:find("OldRobloxUI")
	list = old:find("Leaderboard")
	is(choices.GamepadCameraSensitivity, 1.2, "the gamepad's sensitivity is back")
	is(`{old:find("StatName").Text} {old:find("StatValue").Text} {list.Visible} {old:find("Settings")}`, " Cash: 1234567 false nil", "its corner. No bar, and the list is closed")
	press("Main", Key.Tab)
	is(`{list.Visible} {list:FindFirstChild("Me"):find("Title").Text} {gui.SelectedCoreObject}`, "true Cash nil", "the list in the middle")
	press("Main", Key.Tab)
	local function openList()
		press("Main", Key.ButtonStart)
		press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(0.9, 0.5, 0))
		press("RadialKeys", Key.ButtonA)
	end
	talk.group = "1"
	press("Main", Key.ButtonStart)
	press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(0.9, -0.5, 0))
	is(old:find("Radial"):find("Microphone"):find("Title").Text, "Unmute Mic", "the round menu has the microphone")
	press("RadialKeys", Key.ButtonA)
	is(talk.off, false, "A unmutes")
	talk.off, chatOn = true, false
	press("Main", Key.ButtonStart)
	press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(-0.9, 0.5, 0))
	press("RadialKeys", Key.ButtonA)
	is(chatOn, true, "and the chat")
	-- typing with a gamepad
	local said = {}
	services.TextChatService.FindFirstChild = function(_, name)
		return if name == "TextChannels" then { FindFirstChild = function() return { SendAsync = function(_, text) table.insert(said, text) end } end } else nil
	end
	local function type_()
		press("Main", Key.ButtonStart)
		press("RadialKeys", Key.Thumbstick1, State.Change, V3.new(-0.9, 0.5, 0))
		press("RadialKeys", Key.ButtonA)
	end
	local function keys() local all = old:find("Keyboard") return all ~= nil and all.Visible end
	chatOn = false
	rawset(input, "last", Input.Gamepad1)
	type_()
	is(`{chatOn} {keys()}`, "true true", "the chat opens with the keyboard")
	press("Type", Key.ButtonA) press("Type", Key.DPadRight) press("Type", Key.DPadRight, State.End) press("Type", Key.ButtonA)
	press("Type", Key.ButtonR2)
	is(`{table.concat(said, ",")} {keys()} {chatOn} {bound.OldUiType}`, "gh false true nil", "the right trigger sends it, once, and the chat stays")
	type_() press("Type", Key.ButtonA) press("Type", Key.ButtonB)
	is(`{#said} {keys()} {chatOn}`, "1 false true", "B sends nothing")
	type_()
	is(string.sub(old:find("Keyboard"):find("Text").Text, 1, 15), "| Say something", "and what was typed is gone")
	press("Type", Key.ButtonB)
	is(chatOn, true, "it only closes the keyboard")
	local lit = 0
	local setCore = services.StarterGui.SetCore
	services.StarterGui.SetCore = function(self, name, value) if name == "ChatActive" and value then lit += 1 end setCore(self, name, value) end
	type_()
	is(lit, 1, "a chat that is on but has faded is lit up again")
	task.wait(2.1)
	look()
	is(lit, 2, "and stays so while one types")
	is(`{press("Type", Key.ButtonStart)} {keys()} {chatOn}`, `{SINK} false false`, "Start hides it, and isn't for Roblox")
	services.StarterGui.SetCore = setCore
	chatOn = true
	h.vr.VREnabled = true
	type_()
	is(`{chatOn} {keys()}`, "false false", "in VR it is only shown and hidden")
	h.vr.VREnabled = false
	rawset(input, "last", Input.MouseMovement)
	type_()
	is(`{chatOn} {keys()}`, "true false", "and with a mouse")
	openList()
	local function at() return gui.SelectedCoreObject and `{gui.SelectedCoreObject.Parent.Name} {gui.SelectedCoreObject.Name}` end
	is(`{at()} {bound.OldUiListFreeze ~= nil}`, "Me Back true", "with a gamepad, on the first player")
	gui.SelectedCoreObject = list:find("Zed"):find("Back")
	click(gui.SelectedCoreObject)
	is(at(), "Popup Unfriend Player", "A on a player shows what one can do")
	press("List", Key.ButtonB)
	is(`{at()} {list:find("Popup")} {list.Visible}`, "Zed Back nil true", "B goes back to the player")
	here = { third, me }
	list:find("Zed"):find("Back") gui.SelectedCoreObject = nil
	look()
	is(at(), "Me Back", "that one left: on the first again")
	click(list:find("amy"):find("Back"))
	click(list:find("Report Abuse"))
	is(`{sent[#sent]} {list.Visible} {at()} {bound.OldUiListFreeze}`, "Escape false nil nil", "that is in Roblox's own menu")
	task.wait(0.2)
	openList()
	press("List", Key.ButtonB)
	is(`{list.Visible} {bound.OldUiList}`, "false nil", "B closes it")
	press("Main", Key.Escape)
	is(`{hub():find("Bar"):find("Players")} {hub():find("Camera Mode").Size.Y.Offset} {hub():find("Invite") ~= nil}`, "nil 90 true", "larger, with fewer tabs")
	M.Destroy()
	is(h.beat:Count(), 0, "nothing stays")
end)
