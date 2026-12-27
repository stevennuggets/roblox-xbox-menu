--!strict
-- Makes the game quiet while the menu is open. Every sound of the game goes through a volume of ours meanwhile, and back
-- to where it went before. The volumes of the game stay as they are: its scripts change those themselves.
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")

local Hush = {}

export type Hush = {
	Set: (loud: number) -> (), -- the game, 0 to 1. At 1 it has all of its sounds back
	Destroy: () -> (),
}

-- ours: what is in it stays loud, and so does Roblox's own menu
function Hush.New(ours: Instance): Hush
	local ways: { [Instance]: any } = {} -- our volumes, by where the sound goes from there: a SoundGroup or a device
	local from: { [Instance]: Instance } = {} -- and the other way around. SoundService: it was in no group
	local wires: { [Instance]: boolean } = {} -- our own
	local taken: { [any]: Instance } = {} -- the game's, and the way each one takes now
	local loudness = 1
	local adding: RBXScriptConnection? = nil
	local changing: { [any]: RBXScriptConnection } = {}

	local function wayTo(target: Instance): Instance
		local way: any = ways[target]
		if not way then
			local device = target:IsA("AudioDeviceOutput")
			way = Instance.new(if device then "AudioFader" else "SoundGroup")
			way.Name, way.Volume = "XboxMenu", loudness
			ways[target], from[way] = way, target
			way.Parent = target -- a group in a group still has the volume and effects of that one
			if device then
				local wire = Instance.new("Wire")
				wires[wire] = true
				wire.SourceInstance, wire.TargetInstance, wire.Parent = way, target, way
			end
		end
		return way
	end
	local function take(object: any)
		if not adding or wires[object] or object:IsDescendantOf(CoreGui) or object:IsDescendantOf(ours) then
			return
		end
		local key = if object:IsA("Sound") then "SoundGroup" else "TargetInstance"
		if not changing[object] then -- some games set it again for every shot
			changing[object] = object:GetPropertyChangedSignal(key):Connect(function()
				take(object)
			end)
		end
		local target: Instance? = object[key]
		if target and from[target] then
			taken[object] = target -- a copy of a sound that is taken is in our group already
		elseif key == "SoundGroup" or (target and target:IsA("AudioDeviceOutput")) then
			local way = wayTo(target or SoundService)
			taken[object] = way
			object[key] = way
		end
	end
	local function give()
		if adding then
			adding:Disconnect()
			adding = nil
		end
		for _, connection in changing do
			connection:Disconnect()
		end
		for object, way in taken do
			local target: Instance? = from[way]
			if object:IsA("Wire") then
				if object.TargetInstance == way then -- else the game changed it meanwhile
					object.TargetInstance = target
				end
			elseif object.SoundGroup == way then
				object.SoundGroup = if target ~= SoundService then target else nil
			end
		end
		table.clear(changing)
		table.clear(taken)
		-- Our volumes stay, at 1: the game may have copies of its sounds put away that go through them
	end

	return {
		Set = function(loud)
			if loud == loudness then
				return
			end
			loudness = loud
			for _, way in ways do
				way.Volume = loud
			end
			if loud == 1 then
				give()
			elseif not adding then
				adding = game.DescendantAdded:Connect(function(object)
					if object:IsA("Sound") or object:IsA("Wire") then
						take(object)
					end
				end)
				for _, kind in { "Sound", "Wire" } do
					for _, object in game:QueryDescendants(kind) do
						take(object)
					end
				end
			end
		end,
		Destroy = function()
			give()
			for _, way in ways do
				way:Destroy()
			end
		end,
	}
end

return Hush
