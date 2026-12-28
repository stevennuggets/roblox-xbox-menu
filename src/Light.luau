--!strict
-- Lighting from before 2019. As Roblox itself changed the games that still had it, when it took that out: voxel light, and the Retro colors.
local Lighting: any = game:GetService("Lighting")

local Light = {}

local OLD: { [string]: any } = { LightingStyle = Enum.LightingStyle.Soft, PrioritizeLightingQuality = false } -- together, these are voxel light

-- Returns what turns it on and off
function Light.New(): (on: boolean) -> ()
	local theirs: { [string]: any } = {} -- what the game wants
	local connections: { RBXScriptConnection } = {}
	local colors: Instance? = nil

	local function color()
		local before = colors
		local new: any = Instance.new("ColorGradingEffect")
		new.Name, new.TonemapperPreset = "XboxMenu", Enum.TonemapperPreset.Retro
		colors = new
		new.Parent = Lighting
		if before then
			before:Destroy()
		end
	end
	return function(on: boolean)
		if on == (colors ~= nil) then
			return
		elseif on then
			for key, old in OLD do
				local function hold()
					local now = Lighting[key]
					if now ~= old then
						theirs[key] = now
						Lighting[key] = old
					end
				end
				hold()
				table.insert(connections, (Lighting:GetPropertyChangedSignal(key):Connect(hold)))
			end
			color()
			table.insert(connections, (Lighting.ChildAdded:Connect(function(child: Instance)
				if child ~= colors and child.Name ~= "XboxMenu" and child:IsA("ColorGradingEffect") then
					color() -- only the last one counts
				end
			end)))
			table.insert(connections, (Lighting.ChildRemoved:Connect(function(child: Instance)
				if child == colors then -- some games empty Lighting for a new map
					color()
				end
			end)))
			return
		end
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		local last = colors
		colors = nil
		if last then
			last:Destroy()
		end
		for key, value in theirs do
			Lighting[key] = value
		end
		table.clear(theirs)
	end
end

return Light
