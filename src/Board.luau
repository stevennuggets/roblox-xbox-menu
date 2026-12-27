--!strict
-- In VR, the menu and its keyboard are on boards of their own that float in front of the player, and the laser works on
-- them like a mouse. Roblox puts every ScreenGui on one board, which the player can fold away with everything on it.
-- From VR.luau of roblox-drawer-ui, without what only its panel needs.
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")

local Board = {}

export type Way = "board" | "keys" -- the menu's, and the keyboard's. Files.Saved has their places by these names
export type Context = {
	gui: ScreenGui,
	root: Frame, -- what is in it, and goes to the menu's board
	open: () -> boolean,
	typing: () -> boolean, -- the keyboard is open
	window: () -> (Vector2, Vector2), -- where the menu is on its board, and how large, in pixels
	covers: (way: Way, at: Vector3) -> boolean, -- there is something at that point of that board. Else the laser goes on
	still: () -> boolean, -- without animations
	saved: any, -- by Way: position and orientation, from a player who looks straight at it
	save: () -> (),
	dragging: () -> boolean,
	drag: (to: Vector3) -> (),
}
export type Board = {
	Float: () -> (), -- the headset was put on or off
	Floats: () -> boolean,
	Keys: () -> Frame?, -- what the keyboard goes in
	Front: (way: Way) -> (), -- in front of where the player looks now
	Aim: (way: Way, hand: Enum.UserCFrame?) -> Vector3?, -- what the laser or that hand points at
	At: (input: InputObject) -> Vector3, -- where it is, as AbsolutePosition counts
	Hold: (on: boolean, hand: Enum.UserCFrame?, way: Way?) -> (), -- a hand moves it. nil: the one with the laser
	Held: () -> boolean,
	Push: (stick: Enum.KeyCode, by: Vector3) -> (), -- while it does
	Reset: (way: Way) -> (), -- its place
	Destroy: () -> (),
}

-- In studs, as the player's own size makes them. Roblox's own board is 2.66 x 2, at 2.5: this is just in front
local SIZE = Vector2.new(2.5, 1.875)
local PIXELS = Vector2.new(1024, 768)
Board.Pixels = PIXELS
local HOME = CFrame.new(0, 0, -2.3)
local KEYS_HOME = CFrame.new(0, -0.8, -1.7) * CFrame.Angles(math.rad(-25), 0, 0) -- below it and nearer, leaning back
local THICK = 0.05
local LAG, SMOOTH = 1.6, 8 -- it follows when it is that far from the middle of the view, about 40 degrees
local OPENS, CLOSES, AWAY = 0.45, 0.25, 0.35 -- seconds, and studs: it comes from that much farther away
local IN_FRONT = 0.9 -- how far away the keyboard is at most, compared with the menu behind it
local IN_FACE = 0.5 -- studs; it doesn't get nearer than that for it
-- Held by the laser it is as if on a stick: it turns with the hand. The sticks do the rest
local NEAR, FAR = 0.8, 6 -- studs from the hand
local REACH, LEAN = 2, math.rad(70) -- a second
local DRIFT = 0.2 -- a stick counts from here
local LEVEL = math.rad(10) -- turned to its side less than this, it is upright
local STEEP = 0.25 -- as the cosine: 75 degrees from the player. Its back shows nothing
local MOVED = 0.05 -- studs; less was a click

local HEAD = Enum.UserCFrame.Head

local function numbersOf(at: CFrame): { number }
	return { at.X, at.Y, at.Z, at:ToOrientation() }
end
local function placeOf(numbers: { number }): CFrame
	return CFrame.new(numbers[1], numbers[2], numbers[3]) * CFrame.fromOrientation(numbers[4], numbers[5], numbers[6])
end
local function facing(at: CFrame, eyes: Vector3): number
	return (at.Position - eyes).Unit:Dot(at.LookVector)
end

type Layer = {
	way: Way,
	home: CFrame, -- from the head
	shows: () -> boolean,
	root: Frame,
	surface: SurfaceGui,
	dot: Frame, -- Roblox's own doesn't follow the laser there
	part: Part?,
	rest: CFrame?, -- where it is, from where the headset's positions count from. It looks away from the player
	place: CFrame?, -- and as it is drawn: the keyboard may have to be in front of the menu
	stands: CFrame?, -- its part
	size: number,
	grown: number, -- 0 to 1: how far it is open
	following: boolean,
}

function Board.New(context: Context): Board
	local layers: { Layer } = {} -- the menu's, then the keyboard's. None without a headset
	local held: CFrame? = nil -- where a board is, from the hand that holds it
	local heldOn: Layer? = nil
	local heldBy = Enum.UserCFrame.RightHand
	local heldFrom = CFrame.identity
	local pushes: { [Enum.KeyCode]: Vector3 } = {}
	local pointer: Layer? = nil -- what the laser is on
	local pointed = Vector3.zero
	local following: RBXScriptConnection? = nil
	local step = `{context.gui.Name}/Board`

	local function layerOf(way: Way): Layer?
		return layers[if way == "board" then 1 else 2]
	end
	-- The head without how it is tilted
	local function upright(): CFrame
		local head = VRService:GetUserCFrame(HEAD)
		local _, turn = head:ToOrientation()
		return CFrame.new(head.Position) * CFrame.Angles(0, turn, 0)
	end
	-- Where a line meets a board, and how many times as long as "direction" it is until there
	local function meet(layer: Layer, start: Vector3, direction: Vector3): (Vector3?, number)
		local place = layer.place
		if place then
			local from, along = place:PointToObjectSpace(start), place:VectorToObjectSpace(direction)
			if from.Z > 0 and along.Z < 0 then -- else it points away
				local far = -from.Z / along.Z
				local hit = (from + along * far) / layer.size
				return Vector3.new((0.5 + hit.X / SIZE.X) * PIXELS.X, (0.5 - hit.Y / SIZE.Y) * PIXELS.Y, 0), far
			end
		end
		return nil, math.huge
	end
	-- Roblox tells positions on the screen, which there is none of here
	local function aim(layer: Layer, by: Enum.UserCFrame?): (Vector3?, number)
		local hand = VRService:GetUserCFrame(by or VRService.GuiInputUserCFrame)
		return meet(layer, hand.Position, hand.LookVector)
	end
	local function onKeys(): boolean -- the keyboard has the laser for itself, whatever is behind it
		local keys = layers[2]
		local at = if keys and keys.shows() then aim(keys) else nil
		return at ~= nil and context.covers("keys", at)
	end
	-- What is dragged stays on the board it is on
	local function point(): Vector3
		if not context.dragging() or not pointer then
			pointer = if onKeys() then layers[2] else layers[1]
		end
		if pointer then
			pointed = aim(pointer) or pointed
		end
		return pointed
	end
	-- How much nearer to the eyes the keyboard has to be, to be in front of the menu. As much smaller, it looks as before.
	-- Roblox draws the board last whose middle is the nearest, so that counts too.
	local function nearer(rest: CFrame, eyes: Vector3): number
		local menu, best = layers[1], math.huge
		local at, large = context.window()
		if menu.place and context.open() then
			for x = -1, 1 do
				for y = -1, 1 do
					local hit, far = meet(menu, eyes, rest * Vector3.new(x * 1.17, y * 0.43, 0) - eyes) -- the keyboard's corners
					if hit and hit.X >= at.X and hit.Y >= at.Y and hit.X <= at.X + large.X and hit.Y <= at.Y + large.Y then
						best = math.min(best, far, (menu.place.Position - eyes).Magnitude / (rest.Position - eyes).Magnitude)
					end
				end
			end
		end
		return math.clamp(best * IN_FRONT, math.min(1, IN_FACE / (rest.Position - eyes).Magnitude), 1)
	end

	-- Goes along with the laser. The left stick tilts and turns it, the right one moves it away, or tilts it to a side
	local function carry(from: CFrame, at: CFrame, eyes: Vector3, passed: number): CFrame
		local function pushed(stick: Enum.KeyCode): Vector3
			local push = pushes[stick] or Vector3.zero
			return if push.Magnitude < DRIFT then Vector3.zero else push * passed
		end
		local left, right = pushed(Enum.KeyCode.Thumbstick1), pushed(Enum.KeyCode.Thumbstick2)
		local sideways = math.abs(right.X) > math.abs(right.Y)
		local hand = VRService:GetUserCFrame(heldBy)
		local leaned = from * CFrame.Angles(-(left.Y + if sideways then right.X else 0) * LEAN, left.X * LEAN, 0)
		local faces = facing(hand * leaned, eyes)
		if faces > STEEP or faces > facing(hand * from, eyes) then
			from = leaned
		end
		local away = from.Position
		from = from.Rotation + away.Unit * math.clamp(away.Magnitude + if sideways then 0 else right.Y * REACH, NEAR, FAR)
		held = from
		local to = hand * from
		local up, turn, side = to:ToOrientation()
		if math.abs(side) < LEVEL then
			to = CFrame.new(to.Position) * CFrame.fromOrientation(up, turn, 0)
		end
		return at:Lerp(to, 1 - math.exp(-20 * passed)) -- a hand shakes
	end

	-- Where the headset's positions count from, in the game
	local function originOf(camera: Camera): CFrame
		if camera.HeadLocked then
			return camera.CFrame
		end
		local head = VRService:GetUserCFrame(HEAD) -- the game adds its movements itself
		return camera.CFrame * (head.Rotation + head.Position * camera.HeadScale):Inverse()
	end
	-- Roblox finds out what a click hits before the next frame is drawn. A game may have moved its camera until then, and
	-- the laser with it: then the boards go along, or the click would land next to the dot.
	local function follow()
		local camera = workspace.CurrentCamera
		for _, layer in if camera then layers else {} do
			if layer.part and layer.stands then
				layer.part.CFrame = originOf(camera) * layer.stands
			end
		end
	end

	local function draw(layer: Layer, camera: Camera, passed: number)
		local shows = layer.shows()
		if layer.way == "keys" or context.still() then
			layer.grown = if shows then 1 else 0
		else -- not by the clock: opening it can take longer than a frame, and that would skip most of it
			local by = math.min(passed, 1 / 30)
			layer.grown = math.clamp(layer.grown + (if shows then by / OPENS else -by / CLOSES), 0, 1)
		end
		layer.surface.Enabled = layer.grown > 0
		if layer.grown == 0 then
			if layer.part then
				layer.part:Destroy()
				layer.part = nil
			end
			return
		end
		local head = upright()
		local kept: { number }? = context.saved[layer.way]
		local home = head * (if kept then placeOf(kept) else layer.home)
		local at = layer.rest or home
		if held and layer == heldOn then
			at = carry(held, at, head.Position, passed)
		elseif shows and not kept then
			local off = (at.Position - home.Position).Magnitude
			layer.following = off > LAG or (layer.following and off > 0.05)
			if layer.following and not context.dragging() then
				at = at:Lerp(home, 1 - math.exp(-SMOOTH * passed))
			end
		end
		layer.rest = at
		if layer.way == "keys" then
			layer.size = nearer(at, head.Position)
			at = at.Rotation + head.Position + (at.Position - head.Position) * layer.size
		end
		layer.place = at

		local board = layer.part
		if not board or board.Parent ~= camera then -- the game may replace its camera, or clear it
			if board then
				board:Destroy()
			end
			local new = Instance.new("Part")
			new.Name = layer.surface.Name
			new.Anchored, new.CanCollide, new.CanTouch, new.CastShadow = true, false, false, false
			new.Transparency = 1
			new.Parent = camera
			layer.part, board, layer.surface.Adornee = new, new, new
		end
		assert(board)
		local part, scale = 1 - (1 - layer.grown) ^ 3, camera.HeadScale
		local drawn, large = at * CFrame.new(0, 0, -AWAY * (1 - part)), layer.size * math.max(part, 0.01) * scale
		board.Size = Vector3.new(SIZE.X * large, SIZE.Y * large, THICK)
		local stands = (drawn.Rotation + drawn.Position * scale) * CFrame.new(0, 0, -THICK / 2) * CFrame.Angles(0, math.pi, 0)
		layer.stands, board.CFrame = stands, originOf(camera) * stands
	end

	-- Roblox measures its laser at another time of the frame, when the camera can be somewhere else. Then it goes through
	-- the board, and its dot shows through from behind. far: where the board is, in studs
	local hiddenDot: SurfaceGui? = nil
	local function stopLaser(far: number?)
		pcall(function() -- not every executor may
			local laser = if far then CoreGui:FindFirstChild("LaserPointerParabola") :: any else nil
			if laser and laser.Range > far then
				laser.Range = far
			end
		end)
		pcall(function()
			local camera = workspace.CurrentCamera
			local parts = if camera and far then camera:FindFirstChild("VRCoreEffectParts") else nil
			local cursor = if parts then parts:FindFirstChild("Cursor") else nil
			local gui = if cursor then cursor:FindFirstChildOfClass("SurfaceGui") else nil
			if gui and gui.Enabled then
				gui.Enabled = false
				hiddenDot = gui
			elseif not far and hiddenDot then
				hiddenDot.Enabled = true
				hiddenDot = nil
			end
		end)
	end

	local function update(passed: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		for _, layer in layers do
			draw(layer, camera, passed)
		end
		local keysFirst, nearest = onKeys(), math.huge
		for _, layer in layers do
			local at, far = aim(layer)
			local on = at ~= nil and layer.shows() and (context.covers(layer.way, at) or (context.dragging() and layer == pointer))
			if layer.way == "board" and keysFirst then
				on = false
			end
			if layer.part then
				layer.part.CanQuery = on -- the laser goes by what a ray can find, and so may the game's weapons
			end
			layer.dot.Visible = on
			if on and at then
				layer.dot.Position = UDim2.fromOffset(at.X, at.Y)
				nearest = math.min(nearest, far)
			end
		end
		stopLaser(if nearest < math.huge then nearest * camera.HeadScale else nil)
		local before = pointed
		if point() ~= before and context.dragging() then -- always, so that a drag starts on the board it is on
			context.drag(pointed)
		end
	end

	local function newLayer(way: Way, root: Frame, home: CFrame, shows: () -> boolean): Layer
		local surface = Instance.new("SurfaceGui")
		surface.Name = `{context.gui.Name}_VR_{way}`
		surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = PIXELS
		surface.AlwaysOnTop = true
		surface.ToolPunchThroughDistance = 1000 -- a click on it doesn't also use the tool in the player's hand
		surface.Enabled = false
		surface.Parent = context.gui.Parent
		root.Parent = surface
		local dot, round, edge = Instance.new("Frame"), Instance.new("UICorner"), Instance.new("UIStroke")
		dot.Name, dot.Visible, dot.ZIndex, dot.BorderSizePixel = "Dot", false, 100, 0
		dot.AnchorPoint, dot.Size, dot.BackgroundColor3 = Vector2.new(0.5, 0.5), UDim2.fromOffset(12, 12), Color3.fromRGB(0, 220, 90)
		round.CornerRadius = UDim.new(1, 0)
		edge.Thickness, edge.Color = 1.5, Color3.new() -- seen on any color
		round.Parent, edge.Parent, dot.Parent = dot, dot, surface
		return {
			way = way, home = home, shows = shows, root = root, surface = surface, dot = dot, part = nil,
			rest = nil, place = nil, stands = nil, size = 1, grown = 0, following = false,
		}
	end
	local function float(on: boolean)
		if on == (#layers > 0) then
			return
		end
		if on then
			local keys = Instance.new("Frame")
			keys.Name, keys.Size, keys.BackgroundTransparency = "Root", UDim2.fromScale(1, 1), 1
			table.insert(layers, newLayer("board", context.root, HOME, context.open))
			table.insert(layers, newLayer("keys", keys, KEYS_HOME, context.typing))
			-- After everything that moves the camera, or it would shake, and after Roblox's laser
			RunService:BindToRenderStep(step, 5000, update)
			following = RunService.Heartbeat:Connect(follow)
		else
			RunService:UnbindFromRenderStep(step)
			if following then
				following:Disconnect()
			end
			stopLaser(nil)
			context.root.Parent = context.gui
			for _, layer in layers do
				layer.surface:Destroy()
				if layer.part then
					layer.part:Destroy()
				end
			end
			table.clear(layers)
			held, heldOn, pointer = nil, nil, nil
		end
	end

	return {
		Float = function()
			float(VRService.VREnabled)
		end,
		Floats = function()
			return #layers > 0
		end,
		Keys = function()
			local keys = layerOf("keys")
			return if keys then keys.root else nil
		end,
		Front = function(way)
			local layer = layerOf(way)
			if layer then
				layer.rest = nil
			end
		end,
		Aim = function(way, hand)
			local layer = layerOf(way)
			return if layer then (aim(layer, hand)) else nil
		end,
		At = function(input)
			return if #layers > 0 then point() else input.Position
		end,
		Hold = function(on, hand, way)
			local layer = if on then layerOf(way or "board") else heldOn
			local at = if layer then layer.rest else nil
			if not layer or not at then
				return
			elseif on then
				table.clear(pushes)
				heldBy = hand or VRService.GuiInputUserCFrame
				held, heldFrom, heldOn = VRService:GetUserCFrame(heldBy):ToObjectSpace(at), at, layer
				return
			end
			held, heldOn = nil, nil
			if (at.Position - heldFrom.Position).Magnitude > MOVED or at.LookVector:Dot(heldFrom.LookVector) < 0.999 then
				-- From a player who looks straight at it
				local head = VRService:GetUserCFrame(HEAD)
				local by, _, turn = at.Position - head.Position, head:ToOrientation()
				if Vector2.new(by.X, by.Z).Magnitude > 0.1 then -- else it is right above or below
					turn = math.atan2(-by.X, -by.Z)
				end
				context.saved[layer.way] = numbersOf((CFrame.new(head.Position) * CFrame.Angles(0, turn, 0)):ToObjectSpace(at))
				context.save()
			else
				layer.rest = heldFrom
			end
		end,
		Held = function()
			return held ~= nil
		end,
		Push = function(stick, by)
			pushes[stick] = by
		end,
		Reset = function(way)
			local layer = layerOf(way)
			context.saved[way] = nil
			if layer then
				layer.rest = nil
			end
			context.save()
		end,
		Destroy = function()
			float(false)
		end,
	}
end

return Board
