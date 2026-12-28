--!strict
-- Roblox's old loading screens, in front of today's while a game loads. Like those, they go once the game is there, or
-- as it shows a loading screen of its own. The pictures are still the old ones.
local CoreGui = game:GetService("CoreGui")
local GuiService: any = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")

local Files = require("./Files")
local Kit = require("./Kit")

local Loading = {}

Loading.Modes = { "Off", "PC 2016", "Xbox 2019" }

local NAME = "OldLoadingScreen"
local GRAY = Color3.fromRGB(45, 45, 45)
local TURN = 2 -- seconds
local FADE = 1.8 -- how much of it goes in a second
local PATIENCE = 15 -- seconds. If this game is still there then, it stays
local HOLD = 0.6 -- seconds that it stays longer after the normal way, as our script can be late there
local FRAME = 1 / 30 -- the most that a frame counts at the end: a game that has just loaded stutters
local DOTS = 0.2 -- seconds between two of them

type Look = {
	turn: (time: number) -> (),
	name: (game: string, maker: string) -> (),
	fading: { any }, -- what fades out at the end, with the background
}
-- This place. Right after a join, Roblox may not know it yet
local function here(): number
	while game.PlaceId == 0 do
		task.wait()
	end
	return game.PlaceId
end

local function pc2016(back: any, _: number?): Look
	local texture: any = Kit.New("ImageLabel", back, {
		Name = "Texture", Size = UDim2.fromScale(1, 1),
		Image = "rbxasset://textures/loading/darkLoadingTexture.png", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(512, 512),
	})
	local corner = Kit.New("Frame", back, { Name = "Corner", Position = UDim2.new(1, -225, 1, -165), Size = UDim2.fromOffset(120, 120) })
	local circle: any = Kit.New("ImageLabel", corner, { Name = "Circle", Size = UDim2.fromScale(1, 1), Image = "rbxasset://textures/loading/loadingCircle.png" })
	local words = Kit.New("TextLabel", corner, { Name = "Words", Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -56, 1, 0), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Text = "Loading..." })
	local info = Kit.New("Frame", back, { Name = "Info", Position = UDim2.new(0, 100, 1, -150), Size = UDim2.new(0.4, 0, 0, 110) })
	local place = Kit.New("TextLabel", info, {
		Name = "Place", Size = UDim2.new(1, 0, 0, 80), TextScaled = true, TextWrapped = true, TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	local maker = Kit.New("TextLabel", info, {
		Name = "Maker", Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 30), TextScaled = true, TextWrapped = true, TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	})
	return {
		turn = function(time)
			circle.Rotation = time / TURN * 360 % 360
			-- shortcut: once the name was there, the original's went on with the number of bricks that loaded
			words.Text = "Loading" .. string.rep(".", (3 + time // DOTS) % 4)
		end,
		name = function(game_, by)
			place.Text, maker.Text = game_, `By {by}`
		end,
		fading = { texture, circle, place, maker },
	}
end

local function xbox2019(back: any, to: number?): Look
	local corner = Kit.New("Frame", back, { Name = "Corner", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.95, 0.95), Size = UDim2.fromScale(0.15, 0.15) })
	Kit.New("UIAspectRatioConstraint", corner, { AspectRatio = 1 })
	Kit.New("UISizeConstraint", corner, { MaxSize = Vector2.new(100, 100) })
	local tilt: any = Kit.New("ImageLabel", corner, { Name = "Tilt", Size = UDim2.fromScale(1, 1), Image = "rbxasset://textures/loading/robloxTilt.png" })
	local info = Kit.New("Frame", back, { Name = "Info", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.75, 1) })
	Kit.New("UIPadding", info, { PaddingBottom = UDim.new(0, 25) })
	Kit.New("UIAspectRatioConstraint", info, { AspectRatio = 3 / 2 })
	Kit.New("UIListLayout", info, { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	local picture: any = Kit.New("ImageLabel", info, { Name = "Picture", Size = UDim2.fromScale(1, 1), LayoutOrder = 1 })
	task.spawn(function()
		picture.Image = `rbxthumb://type=GameThumbnail&id={to or here()}&w=576&h=324`
	end)
	Kit.New("UIAspectRatioConstraint", picture, { AspectRatio = 576 / 324, AspectType = Enum.AspectType.ScaleWithParentSize })
	Kit.New("UISizeConstraint", picture, { MaxSize = Vector2.new(400, 400) })
	local place = Kit.New("TextLabel", info, { Name = "Place", Size = UDim2.new(1, 0, 0, 120), LayoutOrder = 2, TextScaled = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom })
	local line: any = Kit.New("Frame", info, { Name = "Line", Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 3 })
	Kit.New("UIListLayout", line, {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5),
	})
	local by = Kit.New("TextLabel", line, { Name = "By", Size = UDim2.fromOffset(36, 30), LayoutOrder = 1, TextSize = 36, Font = Enum.Font.SourceSansLight, Text = "By" })
	local mark: any = Kit.New("ImageLabel", line, { Name = "Mark", Size = UDim2.fromOffset(30, 30), LayoutOrder = 2, Image = Files.Asset("roblox.png") or "" })
	mark.Visible = mark.Image ~= ""
	local maker = Kit.New("TextLabel", line, { Name = "Maker", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3, TextSize = 36, Font = Enum.Font.SourceSansLight })
	return {
		turn = function(time) -- slowly, fast, slowly
			local at = time / TURN % 1 * 2
			tilt.Rotation = (if at < 1 then at ^ 3 / 2 else ((at - 2) ^ 3 + 2) / 2) * 360
		end,
		name = function(game_, by_)
			place.Text, maker.Text = game_, by_
		end,
		fading = { tilt, picture, place, by, mark, maker },
	}
end
local LOOKS: { [string]: (back: any, to: number?) -> Look } = { ["PC 2016"] = pc2016, ["Xbox 2019"] = xbox2019 }

-- Has Roblox taken its own away?
local function over(): boolean
	local ok, gone = pcall(function(): boolean
		return (ReplicatedFirst :: any):IsDefaultLoadingGuiRemoved()
	end)
	return if ok then gone else game:IsLoaded()
end

-- Is one there? Then nobody sees what is below
function Loading.Covers(): boolean
	return gethui():FindFirstChild(NAME) ~= nil
end

-- A copy for Roblox to take along: it shows that in the next game until our script runs there, also in somebody else's
-- game, whatever its docs say. Waits up to a second for the name of the game
function Loading.Copy(place: number): Instance?
	local screen = gethui():FindFirstChild(NAME)
	for _ = 1, 10 do
		if not screen or screen:GetAttribute("Named") then
			break
		end
		task.wait(0.1)
	end
	if not screen then
		return nil
	end
	local words = {}
	for _, name in { "Place", "Maker" } do
		words[name] = (screen:FindFirstChild(name, true) :: any).Text
	end
	Files.Leave(place, words)
	return screen:Clone()
end

-- mode: one of Loading.Modes. to: the place that one leaves this game for. Without it, it is for this game while that loads.
-- Returns what takes it away early, or nil if it doesn't show
function Loading.Show(mode: string, to: number?): (() -> ())?
	local look = LOOKS[mode]
	-- Roblox takes the copy from the game before away at once when this one is there, often before our script runs. So ours
	-- goes on from it, also then, and fades
	local arrived = if to then nil else Files.Arrive(game.PlaceId)
	if not look or VRService.VREnabled or (not to and not arrived and over()) or Loading.Covers() then
		return nil
	end
	local function done(time: number): boolean
		if to then
			return time > PATIENCE
		elseif arrived then -- with a copy, Roblox's own may count as gone from the start
			return game:IsLoaded()
		end
		return over()
	end
	local screen = Kit.New("ScreenGui", nil, { Name = NAME, IgnoreGuiInset = true, DisplayOrder = 2 ^ 31 - 1, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local back: any = Kit.New("Frame", screen, { Name = "Back", BackgroundTransparency = 0, BackgroundColor3 = GRAY, Size = UDim2.fromScale(1, 1), Active = true }) -- so that nothing below gets the mouse
	local shown = look(back, to)
	if arrived then
		for name, words in arrived do
			back:FindFirstChild(name, true).Text = words
		end
		local home = CoreGui:FindFirstChild("TeleportGui")
		local copy: any = if home then home:FindFirstChild(NAME) else nil
		if copy then
			copy.Enabled = false
		end
	end
	screen.Parent = gethui()
	task.spawn(function()
		local ok, found = pcall(function()
			return MarketplaceService:GetProductInfoAsync(to or here())
		end)
		if ok then
			shown.name(found.Name, found.Creator.Name)
			screen:SetAttribute("Named", true)
		end
	end)
	local time, gone, stopped, hold = 0, 0, false, if arrived then HOLD else 0
	local step: RBXScriptConnection
	step = RunService.RenderStepped:Connect(function(passed)
		time += passed
		shown.turn(time)
		if hold > 0 and done(time) then
			hold -= math.min(passed, FRAME)
		elseif gone > 0 or stopped or done(time) then
			gone += math.min(passed, FRAME) * FADE
			back.BackgroundTransparency = gone
			for _, one in shown.fading do
				if one:IsA("TextLabel") then
					one.TextTransparency = gone
					one.TextStrokeTransparency = math.max(one.TextStrokeTransparency, gone)
				else
					one.ImageTransparency = gone
				end
			end
		end
		-- Roblox's own message has to be seen, but not the one that Games.Join takes away
		local problem = GuiService:GetErrorMessage() ~= "" and not (to and GuiService:GetErrorType() == Enum.ConnectionError.TeleportErrors)
		if gone >= 1 or problem then
			step:Disconnect()
			screen:Destroy()
		end
	end)
	return function()
		stopped = true
	end
end

return Loading
