--!strict
-- Moves the focus over what can be pressed in the menu, with a gamepad. Roblox's own navigation can't be used for this:
-- it only reaches PlayerGui. From Gamepad.luau of roblox-drawer-ui, without what only its panel needs.
local RunService = game:GetService("RunService")

local Pad = {}

Pad.Delay, Pad.Repeat = 0.4, 0.09 -- seconds; a held direction goes on after the first, and then this often
Pad.Deadzone = 0.5
local EDGE = 0.05 -- of a list: that much stays free beside what has the focus

type Item = {
	object: GuiObject,
	press: () -> (),
	adjust: ((by: number) -> ())?, -- changes its value by that many steps
}
export type Context = {
	root: GuiObject, -- it goes no further than that
	covers: (object: GuiObject, point: Vector3) -> boolean,
	covered: { [Instance]: GuiObject }, -- what is in there isn't found while that is visible
	moved: () -> (), -- the focus did
	changed: () -> (), -- the gamepad is used, or not any more
}
export type Pad = {
	Add: (item: Item) -> (),
	Active: () -> boolean,
	Start: (quietly: boolean?) -> (), -- quietly: shows no focus until the next button
	Stop: () -> (),
	Focus: (within: Instance) -> (),
	Focused: () -> GuiObject?,
	Press: () -> (),
	Slider: (point: Vector3?) -> ((by: number) -> ())?, -- what changes the one with the focus. Without a focus, the one there
	Input: (key: Enum.KeyCode, held: boolean, position: Vector3) -> (), -- the D-pad and the left stick
}

-- Which way a stick is pushed, or nil
function Pad.WayOf(position: Vector3): string?
	local x, y = position.X, position.Y
	if math.max(math.abs(x), math.abs(y)) < Pad.Deadzone then
		return nil
	elseif math.abs(x) > math.abs(y) then
		return if x > 0 then "Right" else "Left"
	end
	return if y > 0 then "Up" else "Down"
end

-- Scrolls the lists it is in, and those that these are in. A bit further, to show that there is more
local function reveal(object: GuiObject, root: GuiObject)
	local up = object.Parent
	while up and up ~= root do
		if up:IsA("ScrollingFrame") then
			local axis = if up.ScrollingDirection == Enum.ScrollingDirection.X then Vector2.xAxis else Vector2.yAxis
			local edge = up.AbsoluteSize:Dot(axis) * EDGE
			local low = (object.AbsolutePosition - up.AbsolutePosition):Dot(axis) - edge
			local past = low + (object.AbsoluteSize - up.AbsoluteSize):Dot(axis) + 2 * edge
			up.CanvasPosition += axis * (if low < 0 then low else math.max(past, 0))
		end
		up = up.Parent
	end
end

function Pad.New(context: Context): Pad
	local items: { Item } = {}
	local focus: Item? = nil
	local focusAt = 1
	local quiet = false
	local connection: RBXScriptConnection? = nil
	local stick: string? = nil
	local pad: { [string]: boolean } = {}
	local direction: string? = nil
	local nextAt = 0

	local function usable(item: Item): boolean
		local at: Instance? = item.object
		while at and at ~= context.root do
			local cover = context.covered[at]
			if not at:IsA("GuiObject") or not at.Visible or (cover and cover.Visible) then
				return false
			end
			at = at.Parent
		end
		return at ~= nil
	end
	local function setFocus(item: Item)
		focus = item
		focusAt = table.find(items, item) or 1
		reveal(item.object, context.root)
		if not quiet then
			context.moved()
		end
	end
	-- Shows the focus, if it wasn't there. Returns whether it did
	local function wake(): boolean
		local item = if quiet then focus else nil
		quiet = false
		if item then
			setFocus(item)
		end
		return item ~= nil
	end
	local function first(within: Instance?): Item?
		for _, item in items do
			if usable(item) and (not within or item.object:IsDescendantOf(within)) then
				return item
			end
		end
		return nil
	end
	-- What has the focus, or what took its place if it is gone: the closest one before it
	local function current(): Item?
		if not focus or usable(focus) then
			return focus
		end
		for index = table.find(items, focus) or math.min(focusAt, #items), 1, -1 do
			if usable(items[index]) then
				setFocus(items[index])
				return focus
			end
		end
		focus = first()
		return focus
	end

	local function move(way: string)
		local from = current()
		if not from then
			local start = first()
			if start then
				setFocus(start)
			end
			return
		end
		local vertical, forward = way == "Up" or way == "Down", way == "Down" or way == "Right"
		-- How far it goes along the direction, then across it
		local function extent(item: Item): (number, number, number, number)
			local low = item.object.AbsolutePosition
			local high = low + item.object.AbsoluteSize
			if vertical then
				return low.Y, high.Y, low.X, high.X
			end
			return low.X, high.X, low.Y, high.Y
		end
		local near, far, low, high = extent(from)
		local best: Item? = nil
		local bestScore = math.huge
		for _, item in items do
			if item == from or not usable(item) then
				continue
			end
			local itemNear, itemFar, itemLow, itemHigh = extent(item)
			local gap = if forward then itemNear - far else near - itemFar
			local aside = math.max(0, itemLow - high, low - itemHigh)
			local score = gap + 2 * aside -- being off to the side counts double
			if gap >= -2 and score < bestScore and (vertical or aside == 0) then
				best, bestScore = item, score
			end
		end
		if best then
			setFocus(best)
		end
	end

	local function step()
		local held: string? = stick
		for way, down in pad do
			if down then
				held = way
			end
		end
		if held ~= direction then
			direction = held
			if held then
				nextAt = os.clock() + Pad.Delay
				if not wake() then
					move(held)
				end
			end
		elseif held and os.clock() >= nextAt then
			nextAt = os.clock() + Pad.Repeat
			move(held)
		end
		current()
	end

	return {
		Add = function(item)
			table.insert(items, item)
			item.object.Destroying:Connect(function()
				local index = table.find(items, item)
				if index then
					table.remove(items, index)
				end
			end)
		end,
		Active = function()
			return connection ~= nil
		end,
		Start = function(quietly)
			if not connection then
				quiet = quietly == true
				connection = RunService.RenderStepped:Connect(step)
				context.changed()
			end
		end,
		Stop = function()
			if connection then
				connection:Disconnect()
				connection, focus, stick, direction, quiet = nil, nil, nil, nil, false
				table.clear(pad)
				context.changed()
			end
		end,
		Focus = function(within)
			local item = first(within)
			if item then
				setFocus(item)
			end
		end,
		Focused = function()
			local item = if quiet then nil else focus and current()
			return if item then item.object else nil
		end,
		Press = function()
			if wake() then
				return
			end
			local item = focus and current()
			if item then
				task.spawn(item.press)
			else
				local start = first()
				if start then
					setFocus(start)
				end
			end
		end,
		Slider = function(point)
			local item = if quiet then nil else focus and current()
			if item then
				return item.adjust
			end
			for _, other in items do
				if point and other.adjust and usable(other) and context.covers(other.object, point) then
					return other.adjust
				end
			end
			return nil
		end,
		Input = function(key, held, position)
			local way = string.match(key.Name, "^DPad(%a+)$")
			if way then
				pad[way] = held
			else
				stick = Pad.WayOf(position)
			end
		end,
	}
end

return Pad
