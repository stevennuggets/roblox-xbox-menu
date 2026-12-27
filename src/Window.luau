--!strict
-- The window that the menu is in: on the screen, or on a board in VR. It opens and closes it with the shortcut, and gives
-- the menu the mouse, a finger, the laser and the gamepad alike.
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Board = require("./Board")
local Console = require("./Console")
local Cursor = require("./Cursor")
local Drawer = require("./Drawer")
local Files = require("./Files")
local Keyboard = require("./Keyboard")
local Pad = require("./Pad")

local Window = {}

export type Window = {
	Open: () -> (),
	Close: () -> (),
	Toggle: () -> (),
	IsOpen: () -> boolean,
	Destroy: () -> (),
}

local HEADER = 48
local RATIO = Console.Size.X / Console.Size.Y
local WIDE_IN_VR = 1000 -- pixels of Board.Pixels
local LEAST = 480
local NAVY, HOT = Color3.fromRGB(8, 28, 43), Color3.fromRGB(78, 84, 96)
local WHITE, MUTED, BLUE = Color3.new(1, 1, 1), Color3.fromRGB(184, 184, 184), Color3.fromRGB(50, 181, 255)
local LEVELS: { [string]: Color3 } = {
	Info = BLUE, Success = Color3.fromRGB(2, 183, 87), Warn = Color3.fromRGB(255, 170, 60), Error = Color3.fromRGB(216, 104, 104),
}
local TOAST = 4 -- seconds
local DOUBLE = 0.35 -- seconds between two presses that count as one
local PULL = 24 -- pixels; less was a click, as pulling the trigger shakes the laser
local SCROLL = 1200 -- pixels a second, with the right stick
local DRIFT = 0.2 -- a stick counts from here
local REST = 0.1 -- what Roblox's camera takes for no movement

-- Above whatever a game binds
local PRIORITY = 1e9
local STICKS = { Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2 }
local BUTTONS = {
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, -- only kept from the game
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
	Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2,
}
local TYPE_BUTTONS = table.move(BUTTONS, 1, #BUTTONS, 3, { Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2 } :: { Enum.KeyCode }) -- for the keyboard
local SINK, PASS = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function isGamepad(input: InputObject): boolean
	return string.find(input.UserInputType.Name, "^Gamepad") ~= nil
end
local function still(): boolean
	return GuiService.ReducedMotionEnabled
end
local function covers(object: GuiObject, point: Vector3): boolean
	local low = object.AbsolutePosition
	local high = low + object.AbsoluteSize
	return point.X >= low.X and point.X <= high.X and point.Y >= low.Y and point.Y <= high.Y
end
-- The innermost list there that has more to show in that direction
local function listAt(parent: Instance, point: Vector3, axis: Vector2): ScrollingFrame?
	local found: ScrollingFrame? = nil
	local way = if axis.X ~= 0 then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	for _, child in parent:GetChildren() do
		if not child:IsA("GuiObject") or not child.Visible then
			continue
		elseif not child:IsA("ScrollingFrame") then
			found = listAt(child, point, axis) or found
		elseif covers(child, point) then
			local more = child.ScrollingDirection == way and (child.AbsoluteCanvasSize - child.AbsoluteWindowSize):Dot(axis) > 0
			found = listAt(child, point, axis) or (if more then child else found)
		end
	end
	return found
end
local function scrollTo(list: ScrollingFrame, to: Vector2)
	local most = list.AbsoluteCanvasSize - list.AbsoluteWindowSize
	list.CanvasPosition = Vector2.new(math.clamp(to.X, 0, math.max(0, most.X)), math.clamp(to.Y, 0, math.max(0, most.Y)))
end
local function button(name: string, parent: Instance?): TextButton
	local new = Instance.new("TextButton")
	new.Name, new.Text, new.AutoButtonColor, new.Selectable, new.BorderSizePixel = name, "", false, false, 0
	new.Font, new.TextSize, new.TextColor3 = Enum.Font.SourceSans, 24, WHITE
	new.Parent = parent
	return new
end

-- new: makes what is in it. saved: where it was, and the shortcut
function Window.New(saved: Files.Saved, save: () -> (), new: (app: Console.App) -> Console.Console): Window
	local shared_ = if getgenv then getgenv() else _G :: any
	local last: (() -> ())? = shared_.XboxMenu
	if last then -- the script was run again
		last()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.ZIndexBehavior = "XboxMenu", false, 100, Enum.ZIndexBehavior.Sibling
	gui.Parent = if gethui then gethui() else CoreGui
	local root = Instance.new("Frame")
	root.Name, root.Size, root.BackgroundTransparency, root.Parent = "Root", UDim2.fromScale(1, 1), 1, gui
	local frame = button("Window", root) -- a button, so that a click on it doesn't reach the game
	frame.Visible, frame.BackgroundColor3 = false, NAVY
	local header = button("Header", frame)
	header.Size, header.BackgroundColor3 = UDim2.new(1, 0, 0, HEADER), NAVY
	header.Text, header.TextXAlignment = "    Roblox", Enum.TextXAlignment.Left
	local close = button("Close", header)
	close.Text, close.TextSize, close.TextColor3, close.BackgroundColor3 = "×", 32, MUTED, NAVY
	close.Position, close.Size = UDim2.new(1, -56, 0, 0), UDim2.fromOffset(56, HEADER)
	local corner = button("Corner", frame)
	corner.Position, corner.Size, corner.BackgroundTransparency, corner.ZIndex = UDim2.new(1, -20, 1, -20), UDim2.fromOffset(20, 20), 1, 20
	for _, size in { UDim2.fromOffset(14, 3), UDim2.fromOffset(3, 14) } do
		local line = Instance.new("Frame")
		line.AnchorPoint, line.Position, line.Size = Vector2.one, UDim2.new(1, -3, 1, -3), size
		line.BackgroundColor3, line.BorderSizePixel, line.Parent = MUTED, 0, corner
	end

	local open, started, destroyed = false, false, false
	local ui: Console.Console
	local board: Board.Board
	local pad: Pad.Pad
	local keyboard: Keyboard.Keyboard
	local drawer: Drawer.Drawer
	local connections: { RBXScriptConnection } = {}

	-- --- the mouse, a finger and the laser ---
	-- What ends each hover. Roblox may not tell that it left something that was hidden
	local hovers: { [() -> ()]: GuiObject } = {}
	local function onHover(object: GuiObject, paint: (hot: boolean) -> ())
		local function off()
			hovers[off] = nil
			paint(false)
		end
		object.MouseEnter:Connect(function()
			hovers[off] = object
			paint(true)
		end)
		object.MouseLeave:Connect(off)
	end
	type Drag = { input: InputObject, move: (position: Vector3) -> (), finish: (() -> ())? }
	local drag: Drag? = nil
	local function endDrag()
		local ended = drag
		if ended then
			drag = nil
			if ended.finish then
				ended.finish()
			end
		end
	end
	local function startDrag(input: InputObject, move: (position: Vector3) -> (), finish: (() -> ())?)
		endDrag()
		drag = { input = input, move = move, finish = finish }
	end
	local function drags(input: InputObject, mouse: Enum.UserInputType): boolean
		local from = if drag then drag.input else nil
		-- A finger keeps its InputObject; a mouse drag moves and ends as other objects
		return from ~= nil and (input == from or (from.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == mouse))
	end
	-- In VR there is no wheel, and Roblox only scrolls with a finger: hold the trigger, and the list follows the laser
	local pulledAt = 0
	local function startPull(input: InputObject)
		local from = board.At(input)
		local list: ScrollingFrame? = nil
		local axis, start = Vector2.yAxis, Vector2.zero
		startDrag(input, function(position)
			local by = Vector2.new(position.X - from.X, position.Y - from.Y)
			if not list and by.Magnitude >= PULL then
				axis = if math.abs(by.X) > math.abs(by.Y) then Vector2.xAxis else Vector2.yAxis
				list = listAt(frame, from, axis)
				if list then
					from, by, start = position, Vector2.zero, list.CanvasPosition
				end
			end
			if list then
				scrollTo(list, start - by * axis)
				pulledAt = os.clock() -- what is let go on must not count as clicked
			end
		end)
	end

	-- --- its place ---
	local function place()
		local wide = WIDE_IN_VR
		if board.Floats() then
			frame.AnchorPoint, frame.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		else
			local screen, spot = gui.AbsoluteSize, saved.spot
			local most = math.max(1, math.min(screen.X, (screen.Y - HEADER) * RATIO))
			wide = math.clamp(if spot then spot.width else most * 0.85, math.min(LEAST, most), most)
			local x = if spot then spot.x else (screen.X - wide) / 2
			local y = if spot then spot.y else (screen.Y - HEADER - wide / RATIO) / 2
			frame.AnchorPoint = Vector2.zero
			frame.Position = UDim2.fromOffset(math.clamp(x, 0, screen.X - wide), math.clamp(y, 0, screen.Y - HEADER))
		end
		frame.Size = UDim2.fromOffset(wide, wide / RATIO + HEADER)
		frame.Visible = open or board.Floats() -- there, its board closes with an animation
		corner.Visible = not board.Floats()
		ui.Fit(wide)
	end
	local function keepSpot(x: number, y: number, width: number)
		saved.spot = { x = x, y = y, width = width }
		place()
		save()
	end
	-- hand: with its grip. nil: the laser
	local function hold(input: InputObject, way: Board.Way, hand: Enum.UserCFrame?)
		startDrag(input, function() end, function()
			board.Hold(false)
		end)
		board.Hold(true, hand, way)
	end
	-- Moves a board. Pressed twice, it goes back
	local function holds(object: TextButton, way: Board.Way)
		local pressedAt = -math.huge
		object.InputBegan:Connect(function(input)
			if not isPress(input) or not board.Floats() then
				return
			elseif os.clock() - pressedAt < DOUBLE then
				pressedAt = -math.huge
				board.Reset(way)
			else
				pressedAt = os.clock()
				hold(input, way)
			end
		end)
	end
	local function newMover(parent: GuiObject?, way: Board.Way): TextButton
		local mover = button("Mover", parent)
		mover.AnchorPoint, mover.Size, mover.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.fromOffset(196, 36), 1
		local line, round = Instance.new("Frame"), Instance.new("UICorner")
		line.Name, line.AnchorPoint, line.Position = "Line", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		line.Size, line.BorderSizePixel, line.BackgroundColor3 = UDim2.fromOffset(160, 8), 0, MUTED
		round.CornerRadius, round.Parent, line.Parent = UDim.new(1, 0), line, mover
		onHover(mover, function(hot)
			line.BackgroundColor3 = if hot then BLUE else MUTED
		end)
		holds(mover, way)
		return mover
	end
	local mover = newMover(root, "board")
	mover.Position, mover.Visible = UDim2.new(0.5, 0, 0.5, (WIDE_IN_VR / RATIO + HEADER) / 2), false
	holds(header, "board")
	header.InputBegan:Connect(function(input)
		if isPress(input) and not board.Floats() then
			local from, at, width = input.Position, frame.Position, frame.Size.X.Offset
			startDrag(input, function(position)
				keepSpot(at.X.Offset + position.X - from.X, at.Y.Offset + position.Y - from.Y, width)
			end)
		end
	end)
	corner.InputBegan:Connect(function(input)
		if isPress(input) then
			local from, at, width = input.Position, frame.Position, frame.Size.X.Offset
			startDrag(input, function(position)
				keepSpot(at.X.Offset, at.Y.Offset, width + math.max(position.X - from.X, (position.Y - from.Y) * RATIO))
			end)
		end
	end)

	-- --- messages ---
	local toasts = Instance.new("Frame")
	toasts.Name, toasts.Position, toasts.Size, toasts.BackgroundTransparency = "Toasts", UDim2.new(0.5, -210, 0, HEADER + 8), UDim2.new(0, 420, 1, -HEADER - 16), 1
	toasts.ZIndex, toasts.Parent = 30, frame
	local rows = Instance.new("UIListLayout")
	rows.Padding, rows.VerticalAlignment, rows.Parent = UDim.new(0, 8), Enum.VerticalAlignment.Bottom, toasts
	-- seconds: 0 stays until it is pressed, or B on a gamepad
	local function toast(message: string, level: string?, seconds: number?)
		if destroyed then
			return
		end
		ui.Sound(if level == "Warn" then "Error" elseif level == nil or level == "Info" then "Message" else level)
		local one = button("Toast", toasts)
		one.Size, one.AutomaticSize, one.BackgroundColor3 = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y, NAVY
		one:SetAttribute("Stays", seconds == 0)
		local edge, space = Instance.new("UIStroke"), Instance.new("UIPadding")
		edge.Color, edge.Thickness, edge.ApplyStrokeMode, edge.Parent = LEVELS[level or "Info"] or BLUE, 2, Enum.ApplyStrokeMode.Border, one
		space.PaddingTop, space.PaddingBottom, space.PaddingLeft, space.PaddingRight = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 14), UDim.new(0, 14)
		space.Parent = one
		local words = Instance.new("TextLabel")
		words.Size, words.AutomaticSize, words.BackgroundTransparency = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y, 1
		words.Font, words.TextSize, words.TextColor3, words.TextWrapped = Enum.Font.SourceSans, 20, WHITE, true
		words.TextXAlignment, words.Text, words.Parent = Enum.TextXAlignment.Left, message, one
		one.Activated:Connect(function()
			one:Destroy()
		end)
		if seconds ~= 0 then
			task.delay(seconds or TOAST, one.Destroy, one)
		end
	end
	local function clearToasts(): boolean -- those that stay
		local any = false
		for _, one in toasts:GetChildren() do
			if one:GetAttribute("Stays") then
				one:Destroy()
				any = true
			end
		end
		return any
	end

	-- --- opening ---
	local holdCursor = Cursor.New()
	local navigation = true -- Roblox's own, for a gamepad
	local scroll, mouseAt = Vector3.zero, Vector3.zero -- the right stick; the mouse
	local onButton: (name: string, state: Enum.UserInputState, input: InputObject) -> Enum.ContextActionResult
	-- A stick that is pushed when the menu opens stays the game's until it is let go. Else the game would never hear of
	-- that, and keep walking.
	local rested: { [Enum.KeyCode]: boolean } = {}
	local function seeSticks()
		for _, key in STICKS do
			rested[key] = true
		end
		for _, id in UserInputService:GetConnectedGamepads() do
			for _, input in UserInputService:GetGamepadState(id) do
				if table.find(STICKS, input.KeyCode) and input.Position.Magnitude >= REST then
					rested[input.KeyCode] = false
				end
			end
		end
	end
	local function setOpen(on: boolean)
		if destroyed or on == open then
			return
		end
		if on and board.Floats() then
			drawer.Close() -- its board is at the same place
		end
		open = on
		holdCursor(on)
		if on then
			seeSticks()
			navigation = GuiService.GuiNavigationEnabled
			ContextActionService:BindActionAtPriority("XboxMenu", onButton, false, PRIORITY, table.unpack(BUTTONS))
			board.Front("board")
			if not started then
				started = true
				ui.Go("Home")
			end
		else
			endDrag()
			keyboard.Close()
			local typing = UserInputService:GetFocusedTextBox()
			if typing and typing:IsDescendantOf(frame) then
				typing:ReleaseFocus()
			end
			pad.Stop()
			scroll = Vector3.zero
			ContextActionService:UnbindAction("XboxMenu")
			GuiService.GuiNavigationEnabled = navigation
			for off in table.clone(hovers) do
				off()
			end
		end
		place()
	end
	close.Activated:Connect(function()
		setOpen(false)
	end)
	onHover(close, function(hot)
		close.BackgroundColor3, close.TextColor3 = if hot then HOT else NAVY, if hot then WHITE else MUTED
	end)

	-- --- the gamepad ---
	local covered: { [Instance]: GuiObject } = {}
	local gripped: Enum.KeyCode? = nil -- the grip that moves a board
	local function onStick(key: Enum.KeyCode, position: Vector3): boolean -- false: it is still the game's
		if board.Held() then
			board.Push(key, position)
		elseif not rested[key] then
			rested[key] = position.Magnitude < REST
			return false
		end
		return true
	end
	function onButton(_, state, input)
		local key, begin = input.KeyCode, state == Enum.UserInputState.Begin
		if table.find(STICKS, key) then
			if not onStick(key, input.Position) then
				return PASS
			elseif board.Held() then
				return SINK
			elseif key == Enum.KeyCode.Thumbstick2 then
				scroll = input.Position
				return SINK
			elseif Pad.WayOf(input.Position) then -- a resting stick still sends small changes
				pad.Start()
			end
			pad.Input(key, false, input.Position)
			return SINK
		elseif state == Enum.UserInputState.Change then -- how hard a grip is squeezed, also before it counts as pressed
			return if gripped == key then SINK else PASS
		elseif board.Floats() and (key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1) then
			if not begin and gripped == key then
				gripped = nil
				if drag and drag.input.KeyCode == key then
					endDrag()
				end
				return SINK
			end
			local hand = if key == Enum.KeyCode.ButtonL1 then Enum.UserCFrame.LeftHand else Enum.UserCFrame.RightHand
			local keys, menu = board.Aim("keys", hand), board.Aim("board", hand)
			local onKeys = keys ~= nil and keyboard.Covers(keys)
			if not begin or drag or not (onKeys or (menu and (covers(frame, menu) or covers(mover, menu)))) then
				return PASS -- the game's
			end
			gripped = key
			hold(input, if onKeys then "keys" else "board", hand)
			return SINK
		end
		if begin then
			pad.Start()
		end
		if string.find(key.Name, "^DPad") then
			pad.Input(key, begin, input.Position)
		elseif not begin then
			return SINK
		elseif key == Enum.KeyCode.ButtonA then
			pad.Press()
		elseif key == Enum.KeyCode.ButtonB then
			if not clearToasts() and not ui.Back() then
				setOpen(false)
			end
		elseif key == Enum.KeyCode.ButtonX or key == Enum.KeyCode.ButtonY then
			local hint = ui.Hint(key.Name)
			if hint then
				task.spawn(hint.run)
			end
		elseif key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1 then
			ui.Step(if key == Enum.KeyCode.ButtonL1 then -1 else 1)
		end
		return SINK
	end
	local function takeKeys(run: Keyboard.TypeKey?)
		for _, key in BUTTONS do -- let go of, for the menu: it doesn't hear of that any more
			if key == Enum.KeyCode.Thumbstick1 or string.find(key.Name, "^DPad") then
				pad.Input(key, false, Vector3.zero)
			end
		end
		scroll = Vector3.zero
		seeSticks()
		ContextActionService:UnbindAction("XboxMenu/Keys")
		if run then
			ContextActionService:BindActionAtPriority("XboxMenu/Keys", function(_, state, input: InputObject)
				if table.find(STICKS, input.KeyCode) then
					if not onStick(input.KeyCode, input.Position) then
						return PASS
					elseif board.Held() then
						return SINK
					end
				end
				return if run(input.KeyCode, state, input.Position) then SINK else PASS
			end, false, PRIORITY + 1, table.unpack(TYPE_BUTTONS))
		end
	end

	-- --- all of it together ---
	pad = Pad.New({
		root = frame,
		covers = covers,
		covered = covered,
		moved = function()
			ui.Sound("Hover")
			ui.Focused(pad.Focused())
		end,
		changed = function()
			ui.Focused(pad.Focused())
		end,
	})
	board = Board.New({
		gui = gui,
		root = root,
		open = function()
			return open
		end,
		typing = function()
			return keyboard.Active()
		end,
		window = function()
			return frame.AbsolutePosition, frame.AbsoluteSize
		end,
		covers = function(way, point)
			return if way == "keys" then keyboard.Covers(point) else covers(frame, point) or covers(mover, point)
		end,
		still = still,
		saved = saved,
		save = save,
		dragging = function()
			return drag ~= nil
		end,
		drag = function(to)
			if drag then
				drag.move(to)
			end
		end,
	})
	ui = new({
		press = function(object, run, adjust)
			local function press()
				ui.Sound("Click") -- run may play something else instead
				run()
			end
			object.Activated:Connect(function()
				if os.clock() - pulledAt > 0.25 then
					press()
				end
			end)
			pad.Add({ object = object, press = press, adjust = adjust })
		end,
		onHover = onHover,
		isPress = isPress,
		startDrag = startDrag,
		at = function(input)
			return board.At(input)
		end,
		focus = function(within)
			if pad.Active() then
				pad.Focus(within)
			end
		end,
		covered = covered,
		toast = toast,
		tween = function(object, info, goal)
			-- A zero-length tween still fires Completed
			local playing = TweenService:Create(object, if still() then TweenInfo.new(0) else info, goal)
			playing:Play()
			return playing
		end,
		still = still,
		shown = function()
			return open
		end,
	})
	ui.Content.Position, ui.Content.Parent = UDim2.fromOffset(0, HEADER), frame
	keyboard = Keyboard.New({
		shared = shared_,
		root = root,
		menu = frame,
		board = board,
		covers = covers,
		isPress = isPress,
		onHover = onHover,
		mover = newMover,
		take = takeKeys,
		play = function(effect)
			ui.Sound(effect)
		end,
	})
	local function float()
		board.Float()
		mover.Visible = board.Floats()
		place()
	end
	float()

	local function startPad()
		pad.Start(board.Floats()) -- in VR, most use the laser
		pad.Focus(ui.Content)
	end
	drawer = Drawer.New(shared_, function(page)
		drawer.Close()
		started = true
		ui.Go(page)
		setOpen(true)
		if string.find(UserInputService:GetLastInputType().Name, "^Gamepad") then
			startPad()
		end
	end)

	local down: { [Enum.KeyCode]: boolean } = {} -- Roblox may say that a VR controller's buttons are never down
	local function isShortcut(input: InputObject): boolean
		if not isGamepad(input) then
			-- A plain key also counts with Shift, Ctrl or Alt held, as games use those to sprint or crouch
			return saved.key == Console.ComboOf(input.KeyCode) or saved.key == input.KeyCode.Name
		end
		local buttons = string.split(saved.pad, "+")
		for _, name in buttons do
			local held = false
			for key in down do
				held = held or key.Name == name
			end
			if not held then
				return false
			end
		end
		return table.find(buttons, input.KeyCode.Name) ~= nil
	end
	local function on(signal: RBXScriptSignal, run: (...any) -> ())
		table.insert(connections, signal:Connect(run))
	end
	on(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		local gamepad, key = isGamepad(input), input.UserInputType == Enum.UserInputType.Keyboard
		if gamepad then
			down[input.KeyCode] = true
		else
			pad.Stop() -- the mouse, a finger or the keyboard took over
		end
		-- Games often use the gamepad's buttons themselves. A key that is processed is typed somewhere
		if (gamepad or (key and not processed)) and isShortcut(input) and not ui.Recording() then
			setOpen(not open)
			if open and gamepad then
				startPad()
			end
		elseif isPress(input) and open and board.Floats() and not drag and not keyboard.Over(input) and covers(frame, board.At(input)) then
			startPull(input) -- a slider that is pressed too takes over
		end
	end)
	on(UserInputService.InputChanged, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			mouseAt = input.Position
		end
		if drag and not board.Floats() and drags(input, Enum.UserInputType.MouseMovement) then
			drag.move(input.Position)
		end
	end)
	on(UserInputService.InputEnded, function(input: InputObject)
		down[input.KeyCode] = nil
		if drags(input, Enum.UserInputType.MouseButton1) then
			endDrag()
		end
	end)
	on(UserInputService.GamepadDisconnected, function()
		table.clear(down)
		pad.Stop() -- a direction that was held would go on
	end)
	on(UserInputService.WindowFocusReleased, function() -- let go in another program, a button sends nothing here
		table.clear(down)
	end)
	on(VRService:GetPropertyChangedSignal("VREnabled"), float)
	on(gui:GetPropertyChangedSignal("AbsoluteSize"), place)
	local slideAt: number? = nil -- when a slider goes on
	on(RunService.RenderStepped, function(seconds: number)
		if not open then
			return
		elseif board.Floats() and drawer.IsOpen() then -- opened after the menu, at the same place
			setOpen(false)
			return
		end
		-- Roblox's own navigation would move a second focus, in the game. Every frame, as some games turn it back on
		if GuiService.GuiNavigationEnabled then
			navigation = true
			GuiService.GuiNavigationEnabled = false
		end
		if GuiService.SelectedObject then
			GuiService.SelectedObject = nil
		end
		if scroll.Magnitude < DRIFT or drag then
			slideAt = nil
			return
		end
		-- The right stick moves the slider, or scrolls what the laser, the gamepad or the mouse is on. Over nothing that scrolls, it turns the avatar
		local axis = if math.abs(scroll.X) > math.abs(scroll.Y) then Vector2.xAxis else Vector2.yAxis
		local by = Vector2.new(scroll.X, -scroll.Y) * axis
		local focused = pad.Focused()
		local point: Vector3? = mouseAt
		if board.Floats() then
			point = board.Aim("board")
		elseif focused then
			local middle = focused.AbsolutePosition + focused.AbsoluteSize / 2
			point = Vector3.new(middle.X, middle.Y, 0)
		end
		local slide = if axis.X ~= 0 then pad.Slider(point) else nil
		if slide then
			if math.abs(by.X) < Pad.Deadzone then
				slideAt = nil
			elseif not slideAt or os.clock() >= slideAt then
				slideAt = os.clock() + (if slideAt then Pad.Repeat else Pad.Delay)
				slide(math.sign(by.X))
			end
			return
		end
		slideAt = nil
		local list = if point then listAt(frame, point, axis) else nil
		if list then
			scrollTo(list, list.CanvasPosition + by * by.Magnitude * SCROLL * seconds)
		elseif axis.X ~= 0 then
			ui.Turn(by.X * seconds * 3)
		end
	end)

	local function destroy()
		if destroyed then
			return
		end
		setOpen(false)
		destroyed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		drawer.Destroy()
		keyboard.Destroy()
		board.Destroy()
		ui.Destroy()
		gui:Destroy()
		if shared_.XboxMenu == destroy then
			shared_.XboxMenu = nil
		end
	end
	shared_.XboxMenu = destroy
	return {
		Open = function()
			setOpen(true)
		end,
		Close = function()
			setOpen(false)
		end,
		Toggle = function()
			setOpen(not open)
		end,
		IsOpen = function()
			return open
		end,
		Destroy = destroy,
	}
end

return Window
