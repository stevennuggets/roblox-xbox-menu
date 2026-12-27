--!strict
-- The old round menu of a gamepad's Start button.
local UserInputService = game:GetService("UserInputService")

local Kit = require("./Kit")

local Radial = {}

-- Clockwise from the top. run: nil if there is none of that now. now: what to say and show instead, under textures/ui
export type Slice = { name: string, run: () -> (() -> ())?, now: (() -> (string, string))? }
export type Radial = { Open: () -> (), Close: () -> (), IsOpen: () -> boolean, Destroy: () -> () }

local SMALL, SMALL_AT = UDim2.fromOffset(102, 102), UDim2.new(0.5, -51, 0.5, -51)
local LARGE, LARGE_AT = UDim2.fromOffset(408, 408), UDim2.new(0.5, -204, 0.5, -204)
-- The picture of each slice, its icon and that one's place and size, and where the mouse counts
local LOOKS: { { any } } = {
	{ "Top", "Menu", UDim2.new(0.5, -26, 0, 18), UDim2.fromOffset(52, 41), UDim2.new(0.5, -75, 0, 0), UDim2.fromOffset(150, 100) },
	{ "TopRight", "PlayerList", UDim2.new(1, -90, 0, 90), UDim2.fromOffset(52, 52), UDim2.new(1, -110, 0, 50), UDim2.fromOffset(108, 150) },
	{ "BottomRight", "", UDim2.new(1, -112, 1, -169), UDim2.fromOffset(96, 96), UDim2.new(1, -120, 1, -200), UDim2.fromOffset(120, 150) },
	{ "Bottom", "Leave", UDim2.new(0.5, -20, 1, -62), UDim2.fromOffset(55, 46), UDim2.new(0.5, -75, 1, -100), UDim2.fromOffset(150, 100) },
	{ "BottomLeft", "Backpack", UDim2.new(0, 40, 1, -150), UDim2.fromOffset(44, 56), UDim2.fromOffset(0, 205), UDim2.fromOffset(110, 150) },
	{ "TopLeft", "Chat", UDim2.fromOffset(35, 100), UDim2.fromOffset(56, 53), UDim2.fromOffset(0, 50), UDim2.fromOffset(110, 150) },
}

-- Which slice the stick points at, nil in the middle
function Radial.At(stick: Vector3): number?
	if Vector2.new(stick.X, stick.Y).Magnitude <= 0.8 then
		return nil
	end
	return math.floor((math.deg(math.atan2(stick.X, stick.Y)) + 30) % 360 / 60) + 1
end

function Radial.New(root: Frame, xbox: boolean, slices: { Slice }): Radial
	local wheel: any = nil
	local parts: { any } = {}
	local runs: { () -> () } = {}
	local picked: number? = nil

	local function pick(index: number?)
		picked = if index and runs[index] then index else nil
		for at, part in parts do
			part.Selected.Visible, part.Label.Visible = at == picked, at == picked
		end
	end
	local function close()
		local old = wheel
		if not old then
			return
		end
		wheel = nil
		Kit.Unbind("RadialKeys")
		Kit.Unbind("RadialFreeze")
		for _, part in parts do
			part.Icon.Visible, part.Selected.Visible, part.Label.Visible = false, false, false
			Kit.Tween(part, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { ImageTransparency = 1 })
		end
		Kit.Tween(old, 0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, { Size = SMALL, Position = SMALL_AT }).Completed:Once(function()
			old:Destroy()
		end)
	end
	local function press()
		local run = if picked then runs[picked] else nil
		if run then
			close()
			run()
		end
	end
	local function open()
		if wheel then
			return
		end
		wheel = Kit.New("Frame", root, { Name = "Radial", Size = SMALL, Position = SMALL_AT, ZIndex = 8 })
		parts, runs = {}, {}
		for index, slice in slices do
			local look, run = LOOKS[index], slice.run()
			local title, icon = slice.name, `Settings/Radial/{look[2]}.png`
			if slice.now then
				title, icon = slice.now()
			end
			local part = Kit.New("ImageLabel", wheel, {
				Name = slice.name, Size = UDim2.fromScale(1, 1), Image = Kit.Picture(`Settings/Radial/{if run then "" else "Empty"}{look[1]}.png`), ImageTransparency = 1,
			})
			Kit.New("ImageLabel", part, { Name = "Selected", Size = UDim2.fromScale(1, 1), Image = Kit.Picture(`Settings/Radial/{look[1]}Selected.png`), Visible = false })
			Kit.New("ImageLabel", part, { Name = "Icon", Position = look[3], Size = look[4], Image = Kit.Picture(icon), ImageTransparency = if run then 0 else 1, ZIndex = 2 })
			local label = Kit.New("ImageLabel", part, {
				Name = "Label", Position = UDim2.new(0.5, -110, 0.5, -23), Size = UDim2.fromOffset(220, 54), Image = Kit.Picture("Settings/Radial/RadialLabel@2x.png"),
				ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(24, 4, 130, 42), Visible = false, ZIndex = 3,
			})
			Kit.New("TextLabel", label, { Name = "Title", Text = title, Position = UDim2.fromOffset(0, -2), Size = UDim2.fromScale(1, 1), Font = Kit.Bold, TextSize = 36 })
			local mouse = Kit.New("ImageButton", part, { Name = "Mouse", Position = look[5], Size = look[6], Selectable = false, ZIndex = 4 })
			mouse.MouseEnter:Connect(function()
				pick(index)
			end)
			mouse.MouseLeave:Connect(function()
				if picked == index then
					pick(nil)
				end
			end)
			mouse.Activated:Connect(function()
				pick(index)
				press()
			end)
			parts[index] = part
			if run then
				runs[index] = run
			end
			Kit.Tween(part, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { ImageTransparency = 0 })
		end
		local size = if xbox then 90 else 60
		local hint = Kit.New("ImageLabel", wheel, { Name = "Hint", Position = UDim2.new(1, 10, 1, 10), Size = UDim2.fromOffset(size, size), Image = Kit.Picture(`Settings/Help/BButtonDark{if xbox then "@2x" else ""}.png`) })
		Kit.New("TextLabel", hint, { Name = "Back", Text = "Back", Position = UDim2.new(1, 10, 0.5, -12), Size = UDim2.fromOffset(43, 24), Font = Kit.Bold, TextSize = if xbox then 36 else 24, TextXAlignment = Enum.TextXAlignment.Left })
		Kit.Tween(wheel, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = LARGE, Position = LARGE_AT })
		pick(nil)
		Kit.Bind("RadialFreeze", 1, { Enum.UserInputType.Gamepad1 }, function()
			return true
		end)
		Kit.Bind("RadialKeys", 2, { Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonStart, Enum.KeyCode.Thumbstick1 }, function(began, input)
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local at = Radial.At(input.Position)
				if at then -- let go, it stays where it was
					pick(at)
				end
			elseif began and input.KeyCode == Enum.KeyCode.ButtonA then
				press()
			elseif began then
				close()
			end
			return true
		end)
	end
	local clicks = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			close() -- next to it
		end
	end)
	return {
		Open = open,
		Close = close,
		IsOpen = function()
			return wheel ~= nil
		end,
		Destroy = function()
			clicks:Disconnect()
			close()
		end,
	}
end

return Radial
