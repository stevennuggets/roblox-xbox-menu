--!strict
-- Roblox's old mouse cursor: a light arrow, black over buttons, and a hand over what one can click in the world.
-- Roblox puts its own hand over buttons whatever MouseIcon says, so its cursor is hidden and this draws one.
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Files = require("./Files")

local Arrow = {}

local FAR, NEAR = "rbxasset://textures/ArrowFarCursor.png", "rbxasset://textures/ArrowCursor.png" -- these are still the old ones
local HAND = "rbxasset://textures/Cursors/KeyboardMouse/ArrowCursor.png" -- today's, without the user's own copy of the old one
local SIZE, OLD_HAND = 64, 80 -- of the pictures. What they point at is in the middle
local OFTEN = 0.1 -- seconds between two looks at what is below a mouse that stands still
local HIDE, SHOW, NONE = Enum.OverrideMouseIconBehavior.ForceHide, Enum.OverrideMouseIconBehavior.ForceShow, Enum.OverrideMouseIconBehavior.None

Arrow.Hides = false -- Roblox's cursor, right now. For Cursor.luau, which uses the same property

-- Returns what turns it on and off
function Arrow.New(): (on: boolean) -> ()
	local input = UserInputService :: any
	local screen: ScreenGui? = nil
	local step: RBXScriptConnection? = nil
	local others: any = NONE -- what everybody else wants

	local function letGo()
		if Arrow.Hides then
			Arrow.Hides = false
			if input.OverrideMouseIconBehavior == HIDE then
				input.OverrideMouseIconBehavior = others
			end
		end
	end
	local function onButton(at: Vector2): boolean
		local home: any = (Players.LocalPlayer :: Player):FindFirstChildOfClass("PlayerGui")
		for _, place in { CoreGui :: any, home } do
			for _, object in place:GetGuiObjectsAtPosition(at.X, at.Y) do
				if object.Active then -- shortcut: buttons on parts aren't in here, so these get the light arrow
					return true
				end
			end
		end
		return false
	end
	local function onClickable(): boolean
		local mouse = (Players.LocalPlayer :: Player):GetMouse()
		local at: Instance? = mouse.Target
		while at and at ~= workspace do
			local found = at:FindFirstChildWhichIsA("ClickDetector")
			if found then
				return (Players.LocalPlayer :: Player):DistanceFromCharacter(mouse.Hit.Position) <= found.MaxActivationDistance
			end
			at = at.Parent
		end
		return false
	end

	local function stop()
		if step then
			step:Disconnect()
			step = nil
		end
		if screen then
			screen:Destroy()
			screen = nil
		end
		letGo()
	end
	return function(on)
		if not on then
			stop()
		elseif not step then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "OldCursor", false, 2 ^ 31 - 1, true
			pcall(function()
				(gui :: any).OnTopOfCoreBlur = true -- also in front of Roblox's own menu
			end)
			local picture = Instance.new("ImageLabel")
			picture.Name, picture.BackgroundTransparency, picture.Visible = "Arrow", 1, false
			picture.AnchorPoint, picture.Parent = Vector2.new(0.5, 0.5), gui
			gui.Parent = if gethui then gethui() else CoreGui
			screen = gui
			local own = Files.Asset("ui/DragCursor.png")
			local hand = own or HAND
			local image, was, lookedAt = FAR, Vector2.zero, -math.huge

			local function draw()
				local at = UserInputService:GetMouseLocation()
				if at ~= was or os.clock() - lookedAt >= OFTEN then
					was, lookedAt = at, os.clock()
					local inset = GuiService:GetGuiInset()
					image = if onButton(at - inset) then NEAR elseif onClickable() then hand else FAR
				end
				local now = input.OverrideMouseIconBehavior
				if now ~= HIDE then
					others = now
				end
				local kind = UserInputService:GetLastInputType()
				local mouse = kind ~= Enum.UserInputType.Touch and not string.find(kind.Name, "^Gamepad") -- a gamepad has a dot, which is the same cursor of Roblox
				if VRService.VREnabled or not mouse or (image ~= NEAR and UserInputService.MouseIcon ~= "") then -- the game has its own
					letGo()
					picture.Visible = false
					return
				elseif now == HIDE and not Arrow.Hides then -- Roblox hides it, for a gamepad
					picture.Visible = false
					return
				end
				input.OverrideMouseIconBehavior = HIDE
				Arrow.Hides = true
				picture.Visible = others == SHOW or UserInputService.MouseIconEnabled
				local size = if image == own then OLD_HAND else SIZE
				picture.Image, picture.Position, picture.Size = image, UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(size, size)
			end
			step = RunService.RenderStepped:Connect(function()
				if not pcall(draw) then -- this executor can't: Roblox's own stays
					pcall(letGo)
					picture.Visible = false
				end
			end)
		end
	end
end

return Arrow
