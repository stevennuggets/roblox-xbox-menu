--!strict
-- A keyboard on the screen for a gamepad and VR, with the keys where Steam's has them. It opens for the menu's text boxes.
-- In VR, every pull of the trigger takes the cursor out of a text box, wherever it points at. So the text is kept here,
-- and at the end given to the box as if it had been typed in there. From Keyboard.luau of roblox-drawer-ui.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Board = require("./Board")
local Emoji = require("./Emoji")
local Pad = require("./Pad")

local Keyboard = {}

export type TypeKey = (button: Enum.KeyCode, state: Enum.UserInputState, position: Vector3) -> boolean
export type Context = {
	shared: any, -- one table for every script on this client
	recent: { string }, -- emoji, the last one first
	save: () -> (), -- after a change of that
	root: Frame, -- of the screen
	menu: GuiObject, -- it is for the text boxes in there
	board: Board.Board,
	covers: (object: GuiObject, point: Vector3) -> boolean,
	isPress: (input: InputObject) -> boolean,
	onHover: (object: GuiObject, paint: (hot: boolean) -> ()) -> (),
	mover: (parent: GuiObject, way: Board.Way) -> TextButton, -- a bar below it that moves its board
	take: (run: TypeKey?) -> (), -- the gamepad's buttons, until it is nil. That returns whether it was for the keyboard
	play: (effect: string) -> (),
}
export type Keyboard = {
	Active: () -> boolean,
	Covers: (point: Vector3) -> boolean, -- on its board, or on the screen
	Over: (input: InputObject) -> boolean,
	Close: () -> (),
	Destroy: () -> (),
}

local WIDE, HIGH, LINE, GAP = 960, 356, 44, 4 -- LINE: that with the text
local BACK, KEY, PLAIN, HOT, LIT = Color3.fromRGB(26, 57, 76), Color3.fromRGB(39, 69, 82), Color3.fromRGB(8, 28, 43), Color3.fromRGB(78, 84, 96), Color3.fromRGB(50, 181, 255)
local WHITE, MUTED, DARK = Color3.new(1, 1, 1), Color3.fromRGB(184, 184, 184), Color3.fromRGB(25, 25, 25)

-- width: in keys. upper: with Shift. does: what a key without a character is for. button: does it too, on a gamepad
-- emoji: what it is instead while there are emoji. group: of emoji, that it goes to
type Spec = { width: number, text: string, upper: string?, does: string?, button: string?, emoji: Spec?, group: number? }
type Key = {
	plain: Spec, -- without emoji
	spec: Spec, -- now
	button: TextButton,
	small: TextLabel,
	hint: TextLabel,
	ring: UIStroke, -- marks a tab for the gamepad, as its color marks the open one
	row: number,
	middle: number,
	place: number?, -- which one it is of the keys with an emoji
	hot: boolean,
}
-- 15 wide
local function row(first: { Spec }, lower: string, upper: string, last: { Spec }): { Spec }
	for at = 1, #lower do
		table.insert(first, { width = 1, text = string.sub(lower, at, at), upper = string.sub(upper, at, at) })
	end
	return table.move(last, 1, #last, #first + 1, first)
end
local ROWS: { { Spec } } = {
	row({}, "`1234567890-=", "~!@#$%^&*()_+", { { width = 2, text = "Backspace", does = "Back", button = "ButtonX" } }),
	row({ { width = 1.5, text = "Tab", does = "Tab" } }, "qwertyuiop[]", "QWERTYUIOP{}", { { width = 1.5, text = "\\", upper = "|" } }),
	row({ { width = 1.75, text = "Caps", does = "Caps", button = "ButtonL3" } }, "asdfghjkl;'", 'ASDFGHJKL:"', {
		{ width = 2.25, text = "Enter", does = "Enter", button = "ButtonR2" },
	}),
	row({ { width = 2.25, text = "Shift", does = "Shift", button = "ButtonL2" } }, "zxcvbnm,./", "ZXCVBNM<>?", {
		{ width = 2.75, text = "Shift", does = "Shift", button = "ButtonL2" },
	}),
	{
		{ width = 1.25, text = "😀", does = "Emoji" },
		{ width = 7.75, text = "", does = "Space", button = "ButtonY" },
		{ width = 1.25, text = "◀", does = "Left" },
		{ width = 1.25, text = "▶", does = "Right" },
		{ width = 1.75, text = "Paste", does = "Paste" },
		{ width = 1.75, text = "⌨▼", does = "Hide" },
	},
}
-- While there are emoji, the row above the space bar has a tab for each group, and first one for those typed last
ROWS[3][1].emoji = { width = 1.75, text = "Caps", does = "Caps" }
ROWS[4][1].emoji = { width = 2.25, text = "◀ Page", does = "Before", button = "ButtonL3" }
ROWS[4][12].emoji = { width = 2.75, text = "Page ▶", does = "After", button = "ButtonL2" }
for index, picture in { "🕒", "😀", "👋", "🐻", "🍕", "🚗", "🎈", "💡", "❤", "🏁" } do
	ROWS[4][index + 1].emoji = { width = 1, text = picture, does = "Group", group = index - 1 }
end

function Keyboard.New(context: Context): Keyboard
	local board = context.board
	local target: TextBox? = nil
	local settling = false -- the box gets the cursor for a moment, to be given the text
	local first, openedAt = "", 0
	local text, caret = "", 0 -- the cursor is after that many bytes
	local shift, held, caps, emoji = false, false, false, false -- shift: for one character; held: with the trigger
	local places = 0 -- how many keys have an emoji
	local pages: { { group: number, list: { string } } } = { { group = 0, list = {} } } -- group 0: those typed last
	local page = 2
	local whole: TextButton? = nil -- made the first time
	local line: TextLabel
	local mover: TextButton
	local rows: { { Key } } = {}
	local all: { Key } = {}
	local focus: Key? = nil -- with a gamepad
	local connections: { RBXScriptConnection } = {}
	local again: { run: () -> (), at: number }? = nil -- goes on while it is held
	local way: string? = nil
	-- While VR's trigger is held, the press can arrive again and again. Only the first one counts, until it is let go.
	local pressed, pulled = false, false -- on a key; the trigger as a button, which ends after the click does

	-- --- looks ---
	local function characterOf(key: Key): string
		local spec, up = key.spec, shift or held
		if emoji and key.place then
			return pages[page].list[key.place] or "" -- not every page is full
		elseif spec.upper and (if string.find(spec.text, "%a") then up ~= caps else up) then
			return spec.upper
		end
		return spec.text
	end
	local function paint()
		for _, key in all do
			local does = key.spec.does
			local lit = (does == "Shift" and (shift or held)) or (does == "Caps" and caps) or (does == "Emoji" and emoji)
			local open = key.spec.group == pages[page].group -- a tab
			local on = key == focus and not VRService.VREnabled -- there, it is what the laser is on
			if not does then
				key.button.Text = characterOf(key)
			end
			local full = open or (on and not key.spec.group)
			key.button.BackgroundColor3 = if full then LIT elseif key.hot then HOT elseif does then PLAIN else KEY
			key.button.TextColor3 = if full then DARK elseif lit then LIT else WHITE
			key.ring.Enabled = on and key.spec.group ~= nil
			key.small.Visible = not emoji
		end
	end
	local function paintHints()
		for _, key in all do
			local name = key.spec.button
			key.hint.Text = if name and not (board.Floats() and string.find(name, "2$")) then string.sub(name, 7) else "" -- those click there
		end
	end
	local function paintText()
		local box = target
		if box then
			line.Text = if text == ""
				then `| {box.PlaceholderText}`
				else (string.gsub(`{string.sub(text, 1, caret)}|{string.sub(text, caret + 1)}`, "%s", " "))
			line.TextColor3 = if text == "" then MUTED else WHITE
			-- A long one: its end
			line.TextXAlignment = if line.TextBounds.X > line.AbsoluteSize.X then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		end
	end

	-- --- typing ---
	local function write(new: string, to: number)
		text, caret = new, to
		local box = target
		if box then
			box.Text = new
			if box:IsFocused() then
				box.CursorPosition = to + 1
			end
		end
		paintText()
	end
	local function insert(what: string)
		write(string.sub(text, 1, caret) .. what .. string.sub(text, caret + 1), caret + #what)
	end
	-- By what one sees as one: a flag is several characters
	local function before(): number
		local from = 0
		for start in utf8.graphemes(text) do
			if start > caret then
				break
			end
			from = start - 1
		end
		return from
	end
	local function after(): number
		for _, last in utf8.graphemes(text) do
			if last > caret then
				return last
			end
		end
		return #text
	end

	-- enter: as the Enter key. done: the box already has its text
	local function close(enter: boolean, done: boolean?)
		local box, made = target, whole
		if not box or not made then
			return
		end
		target, again, way = nil, nil, nil
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		if context.shared.DrawerUITyping == "XboxMenu" then
			context.shared.DrawerUITyping = nil
		end
		context.take(nil)
		made.Visible, mover.Visible = false, false
		for _, key in all do
			key.hot = false -- Roblox may not tell that the laser left it
		end
		if done or not box.Parent then
			return
		elseif box:IsFocused() then
			box:ReleaseFocus(enter)
		elseif enter or text ~= first then
			local typed = text
			settling = true
			box:CaptureFocus()
			task.wait()
			box.Text = typed
			box:ReleaseFocus(enter)
			settling = false
		end
	end

	-- --- keys ---
	local function turnTo(to: number)
		page = (to - 1) % #pages + 1
		pages[1].list = table.clone(context.recent) -- only now, so that they don't move while one types them
	end
	local function showEmoji(on: boolean)
		emoji = on
		for _, key in all do
			local other = key.plain.emoji
			if other then
				key.spec = if on then other else key.plain
				key.button.Text = key.spec.text
			end
		end
		turnTo(page)
		paintHints()
	end
	local function typedEmoji(what: string)
		local recent = context.recent
		local at = table.find(recent, what)
		if at then
			table.remove(recent, at)
		end
		table.insert(recent, 1, what)
		recent[places + 1] = nil
		context.save()
	end
	local function press(key: Key)
		local does = key.spec.does
		context.play("Click")
		if not does then
			local what = characterOf(key)
			insert(what)
			shift = false
			if emoji and what ~= "" then
				typedEmoji(what)
			end
		elseif does == "Before" then
			turnTo(page - 1)
		elseif does == "After" then
			turnTo(page + 1)
		elseif does == "Group" then
			for index, one in pages do
				if one.group == key.spec.group then
					turnTo(index)
					break
				end
			end
		elseif does == "Back" then
			local from = before()
			write(string.sub(text, 1, from) .. string.sub(text, caret + 1), from)
		elseif does == "Space" then
			insert(" ")
		elseif does == "Tab" then
			insert("\t")
		elseif does == "Left" then
			write(text, before())
		elseif does == "Right" then
			write(text, after())
		elseif does == "Shift" then
			shift = not shift
		elseif does == "Caps" then
			caps = not caps
		elseif does == "Emoji" then
			showEmoji(not emoji)
			shift, held, again = false, false, nil -- the left trigger does something else now
		elseif does == "Paste" then
			if getclipboard then
				local ok, copied = pcall(getclipboard)
				if ok and type(copied) == "string" and utf8.len(copied) then
					insert(copied)
				end
			else -- few executors let scripts read what was copied. Without that, the key empties the text
				write("", 0)
			end
		else
			close(does == "Enter")
			return
		end
		paint()
	end
	local function hold(run: () -> ())
		again = { run = run, at = os.clock() + Pad.Delay }
		run()
	end
	local function pressDown(key: Key)
		local does = key.spec.does
		if does == "Back" or does == "Left" or does == "Right" or does == "Before" or does == "After" then
			hold(function()
				press(key)
			end)
		else
			press(key)
		end
	end
	local function keyFor(name: string): Key?
		for _, key in all do
			if key.spec.button == name then
				return key
			end
		end
		return nil
	end
	local function covers(point: Vector3?): boolean
		local made = whole
		return target ~= nil and made ~= nil and point ~= nil
			and (context.covers(made, point) or (mover.Visible and context.covers(mover, point)))
	end
	local function over(input: InputObject): boolean
		return covers(if board.Floats() then board.Aim("keys") else input.Position)
	end

	-- --- gamepad ---
	local function step(to: string)
		local from = focus
		if not from then
			return
		end
		if to == "Left" or to == "Right" then
			local keys = rows[from.row]
			local at = table.find(keys, from) :: number
			focus = keys[(at - 1 + (if to == "Right" then 1 else -1)) % #keys + 1]
		else
			local keys = rows[(from.row - 1 + (if to == "Down" then 1 else -1)) % #rows + 1]
			local best = keys[1]
			for _, key in keys do
				if math.abs(key.middle - from.middle) < math.abs(best.middle - from.middle) then
					best = key
				end
			end
			focus = best
		end
		context.play("Hover")
		paint()
	end
	local function head(to: string?)
		if to ~= way then
			way, again = to, nil
			if to then
				hold(function()
					step(to)
				end)
			end
		end
	end
	local function onPad(button: Enum.KeyCode, state: Enum.UserInputState, position: Vector3): boolean
		local name, begin, ended = button.Name, state == Enum.UserInputState.Begin, state == Enum.UserInputState.End
		if VRService.VREnabled then
			if name == "ButtonL2" or name == "ButtonR2" then
				if begin then
					pulled = true
				elseif ended then
					pressed, pulled = false, false
				end
				return covers(board.Aim("keys")) -- the laser clicks. The game's gun must not
			elseif name == "ButtonA" then
				local aimed: Key? = nil
				for _, key in all do
					aimed = if key.hot then key else aimed
				end
				if aimed and begin then
					pressDown(aimed)
				elseif ended then
					again = nil
				end
				return aimed ~= nil
			elseif name ~= "ButtonB" and not keyFor(name) then
				return false -- the sticks and the grips
			end
		end
		local toward = string.match(name, "^DPad(%a+)$")
		if button == Enum.KeyCode.Thumbstick1 then
			head(Pad.WayOf(position))
		elseif toward then
			if begin then
				head(toward)
			elseif ended and way == toward then
				head(nil)
			end
		elseif name == "ButtonL2" and not emoji then
			if begin or ended then
				held = begin
				paint()
			end
		elseif ended then
			again = nil
		elseif begin and name == "ButtonB" then
			close(false)
		elseif begin and (name == "ButtonL1" or name == "ButtonR1") then
			hold(function()
				write(text, if name == "ButtonL1" then before() else after())
			end)
		elseif begin then
			local key = if name == "ButtonA" then focus else keyFor(name)
			if key then
				pressDown(key)
			end
		end
		return true
	end

	-- --- opening ---
	local function build(): TextButton
		local function label(parent: Instance, name: string, size: number, at: UDim2, large: UDim2): TextLabel
			local new = Instance.new("TextLabel")
			new.Name, new.Position, new.Size, new.BackgroundTransparency = name, at, large, 1
			new.Font, new.TextSize, new.TextColor3, new.Text = Enum.Font.SourceSans, size, MUTED, ""
			new.Parent = parent
			return new
		end
		local function round(object: Instance, radius: number)
			local corner = Instance.new("UICorner")
			corner.CornerRadius, corner.Parent = UDim.new(0, radius), object
		end
		local made = Instance.new("TextButton") -- so that a click between the keys doesn't reach what is behind it
		made.Name, made.Text, made.AutoButtonColor, made.Selectable = "Keyboard", "", false, false
		made.Size, made.BackgroundColor3, made.BorderSizePixel, made.ZIndex = UDim2.new(1, -32, 0, HIGH), BACK, 0, 50
		round(made, 6)
		local most = Instance.new("UISizeConstraint")
		most.MaxSize, most.Parent = Vector2.new(WIDE, math.huge), made
		line = label(made, "Text", 24, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 0, LINE))
		line.ClipsDescendants = true
		for index, specs in ROWS do
			local keys: { Key }, x = {}, 0
			for _, spec in specs do
				local new = Instance.new("TextButton")
				new.Name, new.Text, new.AutoButtonColor, new.Selectable = spec.does or spec.text, spec.text, false, false
				new.Font, new.TextSize, new.BorderSizePixel = Enum.Font.SourceSans, if spec.does then 20 else 26, 0
				-- 4 pixels around all of the keys
				local from, part, down = x / 15, spec.width / 15, (index - 1) / 5
				new.Position = UDim2.new(from, 4 + GAP / 2 - from * 8, down, LINE + GAP / 2 - down * (LINE + 4))
				new.Size = UDim2.new(part, -GAP - part * 8, 1 / 5, -GAP - (LINE + 4) / 5)
				round(new, 4)
				local typesEmoji = not spec.does and not spec.emoji
				if typesEmoji then
					places += 1
				end
				local ring = Instance.new("UIStroke")
				ring.Color, ring.Thickness, ring.ApplyStrokeMode, ring.Enabled = WHITE, 2, Enum.ApplyStrokeMode.Border, false
				ring.Parent = new
				local letter = string.find(spec.text, "^%a$") ~= nil
				local key: Key = {
					plain = spec,
					spec = spec,
					button = new,
					small = label(new, "Small", 16, UDim2.fromOffset(6, 2), UDim2.fromOffset(16, 16)),
					hint = label(new, "Hint", 16, UDim2.new(0, 4, 0.5, -10), UDim2.fromOffset(24, 20)),
					ring = ring,
					row = index,
					middle = x + spec.width / 2,
					place = if typesEmoji then places else nil,
					hot = false,
				}
				key.small.Text = if letter then "" else spec.upper or ""
				x += spec.width
				if spec.does == "Paste" and not getclipboard then
					new.Text = "Clear"
				end
				context.onHover(new, function(hot)
					key.hot = hot
					paint()
				end)
				new.InputBegan:Connect(function(input)
					if target and context.isPress(input) and not pressed then
						pressed = true
						pressDown(key)
					end
				end)
				new.Parent = made
				table.insert(keys, key)
				table.insert(all, key)
			end
			table.insert(rows, keys)
		end
		for group, start in Emoji.Starts do
			local last = (Emoji.Starts[group + 1] or #Emoji.All + 1) - 1
			for from = start, last, places do
				table.insert(pages, { group = group, list = table.move(Emoji.All, from, math.min(from + places - 1, last), 1, {}) })
			end
		end
		mover = context.mover(made, "keys")
		mover.Position, mover.ZIndex = UDim2.new(0.5, 0, 0.5, HIGH / 2), 51
		whole = made
		return made
	end
	local function open(box: TextBox)
		-- With roblox-drawer-ui running too, its keyboard opens for this box as well. The first one gets it
		if context.shared.DrawerUITyping then
			return
		end
		context.shared.DrawerUITyping = "XboxMenu"
		target, openedAt = box, os.clock()
		shift, held, caps = false, false, false
		pressed, pulled = false, false
		text = box.Text
		first, caret = text, #text

		local made = whole or build()
		focus = rows[3][6] -- G, in the middle
		local own = board.Keys()
		made.Parent = own or context.root
		made.AnchorPoint = Vector2.new(0.5, if own then 0.5 else 1)
		made.Position = if own then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 1, -16)
		mover.Parent, mover.Visible = made.Parent, own ~= nil
		board.Front("keys")
		showEmoji(false)
		paint()
		paintText()
		made.Visible = true
		context.take(onPad)

		local function on(signal: RBXScriptSignal, run: (...any) -> ())
			table.insert(connections, signal:Connect(run))
		end
		on(RunService.RenderStepped, function()
			local repeats = again
			if not box.Parent then
				close(false, true)
			elseif repeats and os.clock() >= repeats.at then
				repeats.at = os.clock() + Pad.Repeat
				repeats.run()
			end
		end)
		on(UserInputService.InputEnded, function(input: InputObject)
			if context.isPress(input) then
				again, pressed = nil, pulled
			end
		end)
		on(UserInputService.InputBegan, function(input: InputObject)
			-- Elsewhere, so the box has lost the cursor by now, unless that was on the box
			if context.isPress(input) and not over(input) and not box:IsFocused() then
				close(false)
			end
		end)
		-- Also typed with a real keyboard
		local function sync()
			if box:IsFocused() then
				text = box.Text
				caret = if box.CursorPosition > 0 then math.min(#text, box.CursorPosition - 1) else #text
				paintText()
			end
		end
		on(box:GetPropertyChangedSignal("Text"), sync)
		on(box:GetPropertyChangedSignal("CursorPosition"), sync)
		on(box.FocusLost, function(enter: boolean, cause: InputObject?)
			local device = if cause then cause.UserInputType else nil
			-- By a click: InputBegan knows where. By nothing: a script did it, but not one that reacts to it opening
			if enter or device == Enum.UserInputType.Keyboard or (not device and os.clock() - openedAt > 0.3) then
				close(false, true)
			end
		end)
	end

	local focused = UserInputService.TextBoxFocused:Connect(function(box: TextBox)
		local pad = string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
		if not settling and not target and box:IsDescendantOf(context.menu) and (VRService.VREnabled or pad) then
			open(box)
		end
	end)

	return {
		Active = function()
			return target ~= nil
		end,
		Covers = covers,
		Over = over,
		Close = function()
			close(false)
		end,
		Destroy = function()
			close(false, true)
			focused:Disconnect()
		end,
	}
end

return Keyboard
