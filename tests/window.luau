-- The window by itself: on the screen, with a gamepad and in VR, and its keyboard. lune run tests/window
local h = require("./harness")
local task = require("@lune/task")
local serde = require("@lune/serde")
local env, root, bound, input, vr, gui, files = h.env, h.root, h.bound, h.input, h.vr, h.gui, h.files
local is, click = h.is, h.click
local Enum, V2, V3, CF = env.Enum, env.Vector2, env.Vector3, env.CFrame
local Key, State, Input = Enum.KeyCode, Enum.UserInputState, Enum.UserInputType

h.test(function()
	gui.ReducedMotionEnabled = true
	local menu = env.loadstring(env.game:HttpGet())()
	local words = {} -- what was searched for
	local source = env.game.HttpGet
	env.game.HttpGet = function(self, url)
		if not url then return source(self) end
		local word = string.match(url, "searchQuery=([^&]*)")
		if word then table.insert(words, word) end
		error("offline")
	end
	h.services.HttpService.UrlEncode = function(_, text) return text end
	local me = h.services.Players.LocalPlayer
	me.UserId, me.DisplayName, me.GetFriendsOnlineAsync = 1, "Tester", function() return {} end
	local W, frame
	local function start()
		W = menu.Start()
		task.wait(0.05)
		frame = nil
		for _, object in root:GetDescendants() do if object.Name == "Window" then frame = object end end
	end
	local function saved() task.wait(0.6) return serde.decode("json", files["DrawerUI/xbox/saved.json"]) end
	local MOUSE = Input.MouseButton1
	local function mouse(x, y) return { UserInputType = MOUSE, KeyCode = Key.None, Position = V3.new(x, y, 0) } end

	-- --- on the screen ---
	start()
	is(`{W.IsOpen()} {frame.Visible}`, "true true", "it opens as it is run")
	local first = frame
	start()
	is(`{#root:GetChildren()} {first == frame} {h.frame:Count() <= 2}`, "1 false true", "run again, it replaces the first")
	local layer, content = root:find("XboxMenu"), frame:find("Console")
	local function size(object) return `{object.Size.X.Offset} {object.Size.Y.Offset}` end
	is(`{layer.IgnoreGuiInset} {size(frame)} {size(content)}`, "true 1000 700 1000 700", "it fills the screen")
	is(math.round(content:find("Canvas"):FindFirstChildOfClass("UIScale").Scale * 1920), 1000, "all of a page fits, whatever the shape of the screen")
	is(`{layer.DisplayOrder} {bound.XboxMenu ~= nil}`, "7 true", "above Roblox's top bar")

	-- --- opening and closing ---
	local group = layer:find("Opening")
	local function look() return `{frame.Visible} {frame.Parent.Name} {math.round(group.GroupTransparency * 100)} {math.round(group:FindFirstChildOfClass("UIScale").Scale * 1000)}` end
	gui.ReducedMotionEnabled = false
	W.Close()
	is(look(), "true Opening 0 1000", "it closes from its full size")
	is(`{W.IsOpen()} {group.Interactable} {bound.XboxMenu}`, "false false nil", "nothing in it can be pressed any more")
	for _ = 1, 3 do h.frame:Fire(1 / 30) end
	is(look(), "true Opening 25 975", "a bit smaller and fainter")
	W.Open()
	h.frame:Fire(1 / 30)
	is(`{look()} {group.Interactable}`, "true Opening 13 987 true", "opened meanwhile, it goes on from there")
	W.Close()
	for _ = 1, 9 do h.frame:Fire(1 / 30) end
	is(look(), "false Opening 100 900", "then it is gone")
	W.Open()
	is(look(), "true Opening 100 900", "it opens from there")
	h.frame:Fire(5)
	is(look(), "true Opening 75 925", "a slow frame doesn't skip it")
	for _ = 1, 9 do h.frame:Fire(1 / 30) end
	is(look(), "true Root 0 1000", "all of it is there")
	gui.ReducedMotionEnabled = true

	-- --- it runs again in the next game ---
	local queue = {}
	env.queue_on_teleport = function(code) table.insert(queue, code) end
	menu = env.loadstring(source(env.game))()
	local teleport = h.services.Players.LocalPlayer.OnTeleport
	local States = Enum.TeleportState
	start()
	teleport:Fire(States.Started)
	is(#queue, 0, "not unless it is switched on")
	for _, object in frame:GetDescendants() do if object.Name == "Settings" and object.ClassName == "TextButton" then click(object) break end end
	local function box(name) for _, object in frame:find("Row"):GetDescendants() do if object.Name == name and object.ClassName == "TextButton" then return object end end return nil end
	click(box("Autoload"))
	is(box("Autoload").Parent:find("State").Text, "On", "a box in the settings")
	-- lighting from before 2019
	local Lighting, Style, Tone = h.services.Lighting, Enum.LightingStyle, Enum.TonemapperPreset
	Lighting.LightingStyle, Lighting.PrioritizeLightingQuality = Style.Realistic, true
	local theirs = env.Instance.new("ColorGradingEffect") theirs.Parent = Lighting
	local function light()
		task.wait(0.02)
		local all = Lighting:GetChildren()
		return `{Lighting.LightingStyle.Name} {Lighting.PrioritizeLightingQuality} {#all} {if #all > 0 then all[#all].TonemapperPreset.Name else "-"}`
	end
	is(light(), "Realistic true 1 Default", "off at first: the game's stays")
	click(box("Legacy Lighting"))
	is(light(), "Soft false 2 Retro", "the old light, and the last colors count")
	is(saved().light, true, "saved")
	start()
	is(light(), "Soft false 2 Retro", "run again, there is one of it")
	theirs.Parent = nil theirs.Parent = Lighting
	is(light(), "Soft false 2 Retro", "the game's new colors don't win")
	for _, child in Lighting:GetChildren() do child:Destroy() end
	is(light(), "Soft false 1 Retro", "a new map takes it away: it comes back")
	Lighting.PrioritizeLightingQuality = false
	Lighting.LightingStyle = Style.Realistic
	is(light(), "Soft false 1 Retro", "nor does its new light")
	W.Destroy()
	is(`{light()} {Lighting.ChildAdded:Count() + Lighting.ChildRemoved:Count()}`, "Realistic true 0 - 0", "without the menu, the game has its own back")
	start()
	is(light(), "Soft false 1 Retro", "it is remembered")
	for _, object in frame:GetDescendants() do if object.Name == "Settings" and object.ClassName == "TextButton" then click(object) break end end
	click(box("Legacy Lighting"))
	is(light(), "Realistic true 0 -", "off again")
	teleport:Fire(States.Failed)
	is(#queue, 0, "not if one stays here")
	teleport:Fire(States.Started) teleport:Fire(States.InProgress)
	is(`{#queue} {saved().auto}`, "1 true", "once, and it is remembered")
	start()
	is(`{teleport:Count()} {frame.Visible}`, "1 true", "run again, only the new one does it")
	local again = W
	env.game.IsLoaded = function() return true end
	local before = env.game.HttpGet
	env.game.HttpGet = function(self, url) return if string.find(url, "/main/dist/XboxMenu.lua", 1, true) then source(self) else before(self, url) end
	env.loadstring(queue[1])()
	task.wait(0.05)
	env.game.HttpGet = before
	for _, object in root:GetDescendants() do if object.Name == "Window" then frame = object end end
	is(`{#root:GetChildren()} {frame.Visible} {again.IsOpen()}`, "1 false false", "there it waits for the shortcut")
	is(files["DrawerUI/xbox/menu.lua"] == source(env.game), true, "kept for the next loading screen")
	env.queue_on_teleport = nil
	menu = env.loadstring(source(env.game))()
	start()
	is(teleport:Count(), 0, "not in an executor that can't")
	layer = root:find("XboxMenu")

	-- --- a gamepad ---
	local function send(state, code, position) -- as Roblox does: the one bound last first, then the event
		local event = { KeyCode = code, Position = position or V3.zero, UserInputType = Input.Gamepad1 }
		local result = "Pass"
		for _, name in { "XboxMenu/Keys", "XboxMenu" } do
			local action = bound[name]
			if result == "Pass" and action and table.find(action.keys, code) then result = action.fn("", state, event).Name end
		end
		if state == State.Begin then input.InputBegan:Fire(event, result == "Sink") elseif state == State.End then input.InputEnded:Fire(event) end
		h.frame:Fire(0.016)
		return result
	end
	local function tap(code)
		local result = send(State.Begin, code)
		send(State.End, code)
		task.wait(0.02)
		return result
	end
	is(gui.GuiNavigationEnabled, true, "Roblox's navigation, until a frame")
	is(tap(Key.ButtonA), "Sink", "the game doesn't get its buttons")
	is(gui.GuiNavigationEnabled, false, "nor moves a focus of its own")
	W.Close()
	gui.GuiNavigationEnabled = false -- a game that turns it on later
	W.Open()
	gui.GuiNavigationEnabled = true
	h.frame:Fire(0.016)
	W.Close()
	is(`{bound.XboxMenu} {gui.GuiNavigationEnabled} {tap(Key.ButtonA)}`, "nil true Pass", "closed, all of it is the game's again")
	W.Open()
	gui.MenuOpened:Fire()
	is(W.IsOpen(), false, "Roblox's own menu, which would be below it, closes it")
	input.stick = { { KeyCode = Key.Thumbstick1, Position = V3.new(0, 1, 0) } }
	send(State.Begin, Key.ButtonL1) send(State.Begin, Key.ButtonR3) send(State.End, Key.ButtonL1) send(State.End, Key.ButtonR3)
	is(W.IsOpen(), true, "L1 + R3 opens it")
	is(send(State.Change, Key.Thumbstick1, V3.new(0, 1, 0)), "Pass", "a stick that was pushed already goes on in the game")
	is(send(State.Change, Key.Thumbstick1, V3.zero), "Pass", "which hears that it is let go")
	is(send(State.Change, Key.Thumbstick1, V3.new(0, 0.1, 0)), "Sink", "then it is the menu's")
	input.stick = {}
	send(State.Change, Key.Thumbstick1, V3.zero)
	local list = frame:find("Rows")
	list.fake.AbsoluteCanvasSize = V2.new(900, 300)
	send(State.Change, Key.Thumbstick2, V3.new(1, 0, 0))
	input.InputChanged:Fire({ UserInputType = Input.MouseMovement, KeyCode = Key.None, Position = V3.new(150, 10, 0) })
	input.InputBegan:Fire(mouse(0, 0), true) -- the mouse took over, so it is what that is on
	h.frame:Fire(0.1)
	is(list.CanvasPosition.X > 50, true, "the right stick scrolls")
	send(State.Change, Key.Thumbstick2, V3.zero)

	-- --- the keyboard with a gamepad ---
	local function search() -- opens the field for it
		for _, object in frame:GetDescendants() do if object.Name == "Games" and object.ClassName == "TextButton" then click(object) end end
		for _, object in frame:GetDescendants() do if object.Name == "Search" and object.ClassName == "TextButton" then click(object) break end end
		return frame:find("Box")
	end
	local function keys()
		for _, object in root:GetDescendants() do if object.Name == "Keyboard" then return object end end
		return nil
	end
	local function shows() local all = keys() return all ~= nil and all.Visible end
	local function line() return keys():find("Text").Text end
	search()
	is(shows(), false, "with a mouse, one types on a real keyboard")
	input.InputBegan:Fire({ KeyCode = Key.ButtonB, Position = V3.zero, UserInputType = Input.Gamepad1 }, true)
	tap(Key.ButtonB)
	input.last = Input.Gamepad1
	local box = search()
	is(`{shows()} {line()}`, "true | Search for a game", "with a gamepad it opens")
	tap(Key.ButtonA)
	tap(Key.DPadRight)
	tap(Key.ButtonA)
	is(`{line()} {box.Text}`, "gh| gh", "the D-pad goes over the keys, A presses them")
	send(State.Begin, Key.ButtonL2) tap(Key.ButtonA) send(State.End, Key.ButtonL2)
	tap(Key.ButtonY) tap(Key.ButtonL1) tap(Key.ButtonX)
	is(line(), "gh| ", "Shift, space, to the left and Backspace")
	tap(Key.ButtonR2)
	is(`{shows()} {words[#words]}`, "false gh", "the right trigger is Enter: it searches")

	-- --- emoji ---
	tap(Key.ButtonB)
	search()
	local CLICKED = mouse(0, 0)
	local function key(name) return keys():find(name) end
	local function hit(name) key(name).InputBegan:Fire(CLICKED) input.InputEnded:Fire(CLICKED) end
	local LIT = env.Color3.fromRGB(50, 181, 255)
	local function open() -- the tabs that are filled
		local found = {}
		for letter in string.gmatch("zxcvbnm,./", ".") do if key(letter).BackgroundColor3 == LIT then table.insert(found, letter) end end
		return table.concat(found, " ")
	end
	hit("Emoji") hit("`")
	is(`{line()} {open()}`, "😀| x", "emoji, and the tab of their group is lit")
	hit("Back") hit("/")
	is(`{key("`").Text} {open()} {line()}`, "🏁 / | Search for a game", "a tab goes to its group, and types nothing")
	hit("c")
	is(`{key("`").Text} {open()}`, "👋 c", "another one")
	tap(Key.ButtonL3)
	is(`{key("`").Text ~= "😀"} {open()}`, "true x", "a page back is the last one of the group before")
	tap(Key.ButtonL2)
	is(`{key("`").Text} {open()}`, "👋 c", "and a page on")
	hit("`") hit("z")
	is(`{key("`").Text} {key("1").Text} {key("2").Text}{open()}`, "👋 😀 z", "the ones typed last, the newest first")
	hit("1")
	is(key("1").Text, "😀", "they stay in place while one types")
	is(table.concat(saved().emoji, " "), "😀 👋", "each once, and they are remembered")
	hit("Shift")
	is(`{open()} "{key("'").Text}"`, '/ ""', "before the first page is the last, which isn't full")
	local was = line()
	hit("'")
	is(line(), was, "a key without one writes nothing")
	tap(Key.DPadDown)
	local rings = 0
	for letter in string.gmatch("zxcvbnm,./", ".") do if key(letter):FindFirstChildOfClass("UIStroke").Enabled then rings += 1 end end
	is(`{rings} {open()}`, "1 /", "the gamepad's place on a tab has a ring")
	hit("Emoji")
	is(`{key("Shift").Text} {key("z").Text} {key("Shift"):find("Hint").Text}`, "Shift z L2", "letters again")
	tap(Key.ButtonB)
	tap(Key.ButtonB)
	search()
	tap(Key.ButtonB)
	is(`{shows()} {W.IsOpen()}`, "false true", "B closes only the keyboard")
	search()
	is(shows(), true, "and it opens again")
	W.Close()
	is(`{shows()} {bound["XboxMenu/Keys"]} {h.genv.DrawerUITyping}`, "false nil nil", "it goes with the menu")
	h.genv.DrawerUITyping = "drawer"
	W.Open()
	tap(Key.ButtonB)
	search()
	is(shows(), false, "with drawer-ui's open, there aren't two")
	h.genv.DrawerUITyping = nil
	W.Destroy()
	is(`{#root:GetChildren()} {h.frame:Count()} {input.InputBegan:Count()} {input.TextBoxFocused:Count()} {h.genv.XboxMenu}`, "0 0 0 0 nil", "nothing is left")

	-- --- VR ---
	input.last = MOUSE
	input.GetConnectedGamepads = function() return {} end -- some headsets: nothing counts as held
	vr.VREnabled = true
	vr.hands.Head, vr.hands.RightHand, vr.hands.LeftHand = CF.new(0, 5, 0), CF.new(0.3, 4.6, 0), CF.new(-0.3, 4.6, 0) * CF.Angles(0, math.pi, 0)
	local eyes = V3.new(0, 5, 0)
	local function frames(count) for _ = 1, count or 60 do h.frame:Fire(0.05) end end
	start()
	frames(2)
	local surface = root:find("XboxMenu_VR_board")
	local board = surface.Adornee
	is(`{surface.Enabled} {size(frame)}`, "true 1000 562", "on a board of its own")
	is(math.abs((board.Position - eyes).Magnitude - 2.3) < 0.1 and board.Position.Z < -2, true, "in front of the player")
	frame.fake.AbsolutePosition, frame.fake.AbsoluteSize = V2.new(12, 103), V2.new(1000, 562)
	local mover = surface:find("Mover")
	mover.fake.AbsolutePosition, mover.fake.AbsoluteSize = V2.new(414, 665), V2.new(196, 36)
	local function point(on, x, y, hand) -- that hand at that place on a board
		local to = on.CFrame * V3.new(-(x / 1024 - 0.5) * on.Size.X, (0.5 - y / 768) * on.Size.Y, 0)
		vr.hands[hand or "RightHand"] = CF.lookAt(V3.new(if hand == "LeftHand" then -0.3 else 0.3, 4.6, 0), to)
		h.frame:Fire(0.016)
	end
	point(board, 500, 400)
	local dot = surface:find("Dot")
	is(`{board.CanQuery} {dot.Visible} {math.round(dot.Position.X.Offset / 5) * 5} {math.round(dot.Position.Y.Offset / 5) * 5}`, "true true 500 400", "the laser stops at it, where the dot is")
	point(board, 500, 20)
	is(`{board.CanQuery} {dot.Visible}`, "false false", "next to it, it is the game's")
	-- hold the trigger to scroll
	list = frame:find("Rows")
	list.fake.AbsoluteCanvasSize, list.fake.AbsolutePosition, list.fake.AbsoluteSize = V2.new(900, 300), V2.new(300, 200), V2.new(700, 400)
	point(board, 700, 400)
	input.InputBegan:Fire(mouse(0, 0), true)
	h.frame:Fire(0.016)
	point(board, 600, 400) point(board, 500, 400)
	is(math.abs(list.CanvasPosition.X - 100) < 2, true, "a list follows the laser")
	input.InputEnded:Fire(mouse(0, 0))
	-- the bar below it
	local function away(a, b) return (a - b).Magnitude end
	local before = board.Position
	point(board, 500, 700)
	local function grab() mover.InputBegan:Fire(mouse(0, 0)) input.InputBegan:Fire(mouse(0, 0), true) h.frame:Fire(0.016) end
	local function drop() input.InputEnded:Fire(mouse(0, 0)) frames(2) task.wait(0.4) end
	grab()
	vr.hands.RightHand = vr.hands.RightHand * CF.Angles(0, math.rad(40), 0)
	frames()
	local there = board.Position
	is(away(there, before) > 0.7, true, "the bar moves it with the hand")
	send(State.Change, Key.Thumbstick2, V3.new(0, 1, 0))
	frames(20)
	send(State.Change, Key.Thumbstick2, V3.zero)
	is(away(board.Position, eyes) > away(there, eyes) + 0.5, true, "the stick moves it farther away")
	drop()
	there = board.Position
	vr.hands.Head = CF.new(0, 5, 0) * CF.Angles(0, math.rad(-100), 0)
	frames()
	is(away(board.Position, there) < 0.01, true, "it stays there, also when one looks away")
	vr.hands.Head = CF.new(0, 5, 0)
	is(#saved().board, 6, "and is remembered")
	W.Close() frames(2)
	is(`{surface.Enabled} {board.Parent}`, "false nil", "closed, it is gone")
	W.Open() frames(2)
	board = surface.Adornee
	is(math.abs(board.Position.X) < 0.05 and math.abs(away(board.Position, eyes) - away(there, eyes)) < 0.1, true, "the next time it is in front again, as far away")
	point(board, 500, 700)
	grab() input.InputEnded:Fire(mouse(0, 0)) grab() drop()
	is(away(board.Position, before) < 0.02, true, "pressed twice it is back where it was at first")
	vr.hands.Head = CF.new(0, 5, 0) * CF.Angles(0, math.rad(-100), 0)
	frames()
	is(board.Position.X > 2, true, "from there it follows when one looks away")
	vr.hands.Head = CF.new(0, 5, 0)
	frames()
	-- the grips
	point(board, 500, 400, "LeftHand")
	is(send(State.Begin, Key.ButtonR1), "Sink", "a grip on it holds it")
	vr.hands.RightHand = vr.hands.RightHand * CF.Angles(0, math.rad(20), 0)
	frames()
	is(send(State.End, Key.ButtonR1), "Sink", "until it is let go")
	is(away(board.Position, before) > 0.3, true, "it went with that hand")
	vr.hands.RightHand = CF.new(0.3, 4.6, 0) * CF.Angles(0, math.pi, 0)
	h.frame:Fire(0.016)
	is(`{send(State.Begin, Key.ButtonR1)} {send(State.End, Key.ButtonR1)}`, "Pass Pass", "next to it, the grips are the game's")

	-- --- the keyboard in VR ---
	point(board, 500, 700)
	grab() input.InputEnded:Fire(mouse(0, 0)) grab() drop()
	box = search()
	frames(2)
	local keySurface = root:find("XboxMenu_VR_keys")
	local keyBoard = keySurface.Adornee
	is(`{shows()} {keySurface.Enabled} {box:IsFocused()}`, "true true true", "on a board of its own")
	is(keyBoard.Position.Y < 5 and away(keyBoard.Position, eyes) < away(board.Position, eyes), true, "below, in front of the menu")
	keys().fake.AbsolutePosition, keys().fake.AbsoluteSize = V2.new(32, 206), V2.new(960, 356)
	point(keyBoard, 500, 400)
	is(`{keyBoard.CanQuery} {board.CanQuery}`, "true false", "the laser is only for it")
	local CLICK = mouse(0, 0)
	local function pull(name) -- the trigger first takes the cursor out of the box
		if box:IsFocused() then box:ReleaseFocus(false, CLICK) end
		if name then keys():find(name).InputBegan:Fire(CLICK) end
		input.InputBegan:Fire(CLICK, name ~= nil)
		local result = send(State.Begin, Key.ButtonR2)
		if name and keys().Visible then keys():find(name).InputBegan:Fire(CLICK) end -- it can come again while it is held
		input.InputEnded:Fire(CLICK)
		send(State.End, Key.ButtonR2)
		return result
	end
	is(`{pull("t")} {pull("y")} {line()}`, "Sink Sink ty|", "each pull types once, and the gun doesn't shoot")
	keys():find("u").MouseEnter:Fire()
	is(`{tap(Key.ButtonA)} {line()}`, "Sink tyu|", "A does too, on what the laser is on")
	keys():find("u").MouseLeave:Fire()
	pull("Enter")
	task.wait(0.1)
	is(`{shows()} {words[#words]}`, "false tyu", "Enter searches, though the box had lost the cursor")
	frames(1)
	is(keySurface.Enabled, false, "and it is gone")

	-- --- the headset is taken off ---
	vr.VREnabled = false
	vr.changed:Fire()
	is(`{root:find("XboxMenu_VR_board")} {frame.Visible} {frame.Size.X.Offset} {h.steps["XboxMenu/Board"]}`, "nil true 1000 nil", "it is on the screen again")
	W.Destroy()
	is(`{#root:GetChildren()} {h.frame:Count()} {#h.camera:GetChildren()}`, "0 0 0", "nothing is left")
end)
