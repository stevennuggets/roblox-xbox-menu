--!strict
-- Shows and frees the mouse while the menu is open, also in games that hide it or lock it to the middle. With a gamepad
-- it hides the cursor instead: that is a dot in the middle then.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Arrow = require("./Arrow")

local Cursor = {}

type Rule = { of: any?, property: string, blocks: (value: any) -> boolean, free: any }
local RULES: { Rule } = {
	{
		property = "MouseIconEnabled",
		blocks = function(value)
			return value == false
		end,
		free = true,
	},
	{
		property = "MouseIcon", -- a crosshair, or an empty picture
		blocks = function(value)
			return value ~= ""
		end,
		free = "",
	},
	{
		property = "MouseBehavior", -- not LockCurrentPosition: that is the camera turning with the right button
		blocks = function(value)
			return value == Enum.MouseBehavior.LockCenter
		end,
		free = Enum.MouseBehavior.Default,
	},
	{
		of = VRService,
		property = "LaserPointer", -- what one points with in VR
		blocks = function(value)
			return value == Enum.VRLaserPointerMode.Disabled
		end,
		free = Enum.VRLaserPointerMode.Pointer,
	},
}

local HIDE, SHOW, NONE = Enum.OverrideMouseIconBehavior.ForceHide, Enum.OverrideMouseIconBehavior.ForceShow, Enum.OverrideMouseIconBehavior.None

-- shown: the game showed it before, whatever it says now. Some hide it on the press of a button that opens the menu
function Cursor.New(): (hold: boolean, shown: boolean?) -> ()
	local input = UserInputService :: any
	local connections: { RBXScriptConnection } = {}
	local games: { [string]: any } = {} -- what the game last set, to give back
	local mine: any = nil -- what this has set OverrideMouseIconBehavior to
	local wasShown = false

	-- Whatever the game sets. Only executors may use this one
	local function override()
		if Arrow.Hides then
			return -- it draws its own, and gives this back for a gamepad
		end
		local pad = not VRService.VREnabled and string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
		local now, want = input.OverrideMouseIconBehavior, if pad then HIDE else SHOW
		if now ~= want and (now == NONE or (mine and (now == mine or now == SHOW))) then -- else Roblox hides it
			input.OverrideMouseIconBehavior = want
			mine = want
		end
	end
	return function(hold, shown)
		if hold == (#connections > 0) then
			return
		end
		if hold then
			wasShown = shown == true
			local function free(rule: Rule)
				local object = rule.of or input
				local value = object[rule.property]
				if rule.blocks(value) then
					if not (wasShown and rule.property == "MouseIconEnabled") then
						games[rule.property] = value
					end
					object[rule.property] = rule.free
				end
			end
			-- Many games set these again every frame, and MouseIconEnabled doesn't tell when it changes
			local function freeAll()
				for _, rule in RULES do
					pcall(free, rule) -- fails for what this script may not use
				end
				pcall(override)
			end
			table.insert(connections, RunService.RenderStepped:Connect(freeAll))
			table.insert(connections, UserInputService:GetPropertyChangedSignal("MouseBehavior"):Connect(freeAll))
			freeAll()
		else
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
			for _, rule in RULES do
				local object, value = rule.of or input, games[rule.property]
				if value ~= nil and object[rule.property] == rule.free then -- else it was changed since
					object[rule.property] = value
				end
			end
			table.clear(games)
			if wasShown then
				input.MouseIconEnabled = true
				RunService.RenderStepped:Once(function() -- the game may hear of the button that closes the menu after us, and hide it again
					if #connections == 0 then
						input.MouseIconEnabled = true
					end
				end)
			end
			if mine and (Arrow.Hides or input.OverrideMouseIconBehavior == mine) then -- the arrow has to hear of it, too
				input.OverrideMouseIconBehavior = NONE
			end
			mine = nil
		end
	end
end

return Cursor
