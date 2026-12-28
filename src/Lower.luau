--!strict
-- Moves what the game has behind the old top bar below it. An experiment: what is right under that doesn't make room.
local Players = game:GetService("Players")

local Lower = {}

export type Lower = {
	Update: (on: boolean) -> (), -- again and again: games make new things all the time
	Destroy: () -> (),
}

function Lower.New(bar: GuiObject, screen: ScreenGui): Lower
	-- kept: it was still there at the next look. If not, the game's script puts it back all the time, and it is left alone
	local moved: { [GuiObject]: { from: UDim2, to: UDim2, kept: boolean } } = {}
	local rested: { [GuiObject]: number } = {} -- where it was at the last look. What slides or follows somebody isn't touched

	local function restore()
		for object, one in moved do
			if object.Position == one.to then
				object.Position = one.from
			end
		end
		table.clear(moved)
		table.clear(rested)
	end
	local function look(home: Instance)
		for object, one in moved do
			if not object:IsDescendantOf(home) then
				moved[object] = nil
			elseif object.Position == one.to then
				one.kept = true
			elseif one.kept then
				moved[object] = nil -- the game has moved it since
			end
		end
		local top, high = bar.AbsolutePosition.Y, bar.AbsoluteSize.Y
		local tall = screen.AbsoluteSize.Y / 2
		local seen: { [GuiObject]: number } = {}
		local function walk(parent: Instance, scale: number)
			local children, laid = parent:GetChildren(), false
			for _, child in children do
				if child:IsA("UIScale") then
					scale *= child.Scale
				elseif child:IsA("UILayout") then
					laid = true -- shortcut: these have no position of their own, so they stay. Move their parent if games need it
				end
			end
			for _, child in children do
				if child:IsA("Folder") or (child:IsA("ScreenGui") and child.Enabled) then
					walk(child, scale)
				elseif child:IsA("GuiObject") and not moved[child] then
					local y, size = child.AbsolutePosition.Y, child.AbsoluteSize.Y
					if size > tall then
						if child:IsA("Frame") and child.BackgroundTransparency >= 1 then -- only holds others. Else a window, or what is behind all
							walk(child, scale)
						end
					elseif not laid and size > 0 and y < top + high and y + size > top then
						if rested[child] == y and scale > 0 then
							local from = child.Position
							child.Position = from + UDim2.fromOffset(0, math.ceil((high + math.max(0, top - y)) / scale))
							moved[child] = { from = from, to = child.Position, kept = false }
						else
							seen[child] = y
						end
					end
				end
			end
		end
		walk(home, 1)
		rested = seen
	end

	return {
		Update = function(on)
			if not on then
				restore()
				return
			end
			local home = (Players.LocalPlayer :: Player):FindFirstChildOfClass("PlayerGui")
			if home then
				look(home)
			end
		end,
		Destroy = restore,
	}
end

return Lower
