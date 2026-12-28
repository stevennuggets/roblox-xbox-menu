--!strict
-- What the parts of Roblox's old in-game UI share: objects, pictures, buttons and keys.
local ContextActionService: any = game:GetService("ContextActionService")
local GuiService: any = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Files = require("./Files")

local Kit = {}

Kit.Bold = Enum.Font.SourceSansBold
Kit.White = Color3.new(1, 1, 1)
local PRIORITY = 1e6 -- before Roblox's own keys

-- Without a background, and with white text, unless props say otherwise
function Kit.New(class: string, parent: Instance?, props: { [string]: any }): any
	local object: any = (Instance :: any).new(class)
	if object:IsA("GuiObject") then
		object.BackgroundTransparency, object.BorderSizePixel = 1, 0
	end
	if object:IsA("GuiButton") then
		object.AutoButtonColor = false
	end
	if object:IsA("TextLabel") or object:IsA("TextButton") then
		object.Text, object.Font, object.TextSize, object.TextColor3 = "", Enum.Font.SourceSans, 24, Kit.White
	end
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end
-- Roblox still has nearly all of the old pictures. For the few that it changed, the user's own copy comes first
function Kit.Picture(path: string): string
	return Files.Asset(`ui/{path}`) or `rbxasset://textures/ui/{path}`
end
function Kit.Tween(object: Instance, seconds: number, style: Enum.EasingStyle, direction: Enum.EasingDirection, goal: { [string]: any }): Tween
	local tween = TweenService:Create(object, TweenInfo.new(if GuiService.ReducedMotionEnabled then 0 else seconds, style, direction), goal)
	tween:Play()
	return tween
end

-- The gamepad's focus. Roblox moves it by itself
function Kit.Select(object: GuiObject?)
	GuiService.SelectedCoreObject = object
end
function Kit.Selected(): GuiObject?
	return GuiService.SelectedCoreObject
end
function Kit.Trap(object: any) -- it doesn't leave that
	object.SelectionGroup = true
	for _, side in { "Up", "Down", "Left", "Right" } do
		object[`SelectionBehavior{side}`] = Enum.SelectionBehavior.Stop
	end
end
local unseen: any = nil -- instead of Roblox's frame around the focus
function Kit.Plain(object: any)
	unseen = unseen or Kit.New("Frame", nil, {})
	object.SelectionImageObject = unseen
end

function Kit.Button(parent: Instance, name: string, text: string, size: UDim2, position: UDim2, big: boolean, run: () -> ()): any
	local new = Kit.New("ImageButton", parent, {
		Name = name, Size = size, Position = position,
		Image = Kit.Picture("Settings/MenuBarAssets/MenuButton.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(8, 6, 46, 44),
	})
	Kit.Plain(new)
	Kit.New("TextLabel", new, {
		Name = "Label", Text = text, Size = UDim2.new(1, 0, 1, -8), Font = Kit.Bold, TextSize = if big then 36 else 24, TextWrapped = true,
	})
	local function lit(on: boolean)
		new.Image = Kit.Picture(`Settings/MenuBarAssets/MenuButton{if on then "Selected" else ""}.png`)
	end
	for _, on in { new.MouseEnter, new.SelectionGained } do
		on:Connect(function()
			lit(true)
		end)
	end
	for _, off in { new.MouseLeave, new.SelectionLost } do
		off:Connect(function()
			lit(false)
		end)
	end
	new.Activated:Connect(run)
	return new
end

-- run says whether it takes the key. What it leaves goes on to Roblox and the game
function Kit.Bind(name: string, level: number, keys: { EnumItem }, run: (began: boolean, input: InputObject) -> boolean, always: boolean?)
	ContextActionService:BindCoreActionAtPriority(`OldUi{name}`, function(_, state: Enum.UserInputState, input: InputObject)
		local typing = not always and UserInputService:GetFocusedTextBox() ~= nil
		local taken = not typing and state ~= Enum.UserInputState.Cancel and run(state == Enum.UserInputState.Begin, input)
		return if taken then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end, false, PRIORITY + level, table.unpack(keys))
end
function Kit.Unbind(name: string)
	pcall(function()
		ContextActionService:UnbindCoreAction(`OldUi{name}`)
	end)
end

return Kit
