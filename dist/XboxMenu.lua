-- Generated from src/ by build.mjs, don't edit
local Files = (function()
-- What this menu has in the executor's workspace folder: Roblox's own pictures, worlds and sounds, if the user put
-- them there, and what it remembers. All of it works without them.
local HttpService = game:GetService("HttpService")

local Files = {}

Files.Folder = "DrawerUI/xbox" -- from when it was a part of drawer-ui, so nobody has to move the files
-- When roblox-launch-helper starts a game
Files.HelperModes = { "Never", "If Refused", "Always" }
local SAVED = `{Files.Folder}/saved.json`

type Visited = { universe: number, place: number, name: string }
type Saved = {
	background: string, -- one of BACKGROUNDS in Console.luau
	auto: boolean, -- it runs again in the next game
	music: number, -- how loud, in percent
	sounds: number,
	mute: boolean, -- the game makes no sound while the menu is open
	classic: string, -- Roblox's old UI in the game: one of Classic.Modes
	health: boolean, -- its health bar is there too if the game hides that
	today: boolean, -- its settings have the options of Roblox's menu of today, too
	lower: boolean, -- what the game has behind its top bar or corner moves down
	arrow: boolean, -- the old mouse cursor
	light: boolean, -- lighting from before 2019
	loading: string, -- the loading screen: one of Loading.Modes
	helper: string, -- one of Files.HelperModes
	gamepad: number?, -- its "Gamepad Sensitivity"
	key: string, -- the shortcut: "Ctrl+M", or "None"
	pad: string, -- on a gamepad: "ButtonL1+ButtonR3"
	board: { number }?, -- in VR, see Board.luau
	keys: { number }?, -- its keyboard
	emoji: { string }, -- the ones typed last on the keyboards, the newest first
	visited: { Visited }, -- the games this ran in, the last one first
}

-- What Roblox can load that file by, or nil if it isn't there
function Files.Asset(name: string): string?
	local ok, asset = pcall(function(): string?
		local path = `{Files.Folder}/{name}`
		return if isfile(path) then getcustomasset(path) else nil
	end)
	return if ok then asset else nil
end
function Files.Has(name: string): boolean
	local ok, there = pcall(function()
		return getcustomasset ~= nil and isfile(`{Files.Folder}/{name}`)
	end)
	return ok and there
end

local function percent(raw: any): number
	return if type(raw) == "number" and raw >= 0 and raw <= 100 then raw else 50
end
-- A list with that many numbers, or nil
local function numbers(raw: any, count: number): { number }?
	if type(raw) ~= "table" or #raw ~= count then
		return nil
	end
	for _, one in raw do
		if type(one) ~= "number" then
			return nil
		end
	end
	return raw
end
function Files.Load(): Saved
	local ok, raw = pcall(function(): any
		return HttpService:JSONDecode(readfile(SAVED))
	end)
	local found: any = if ok and type(raw) == "table" then raw else {}
	local visited: { Visited } = {}
	for _, one in if type(found.visited) == "table" then found.visited else {} do
		if type(one) == "table" and type(one.universe) == "number" and type(one.place) == "number" and type(one.name) == "string" then
			table.insert(visited, { universe = one.universe, place = one.place, name = one.name })
		end
	end
	local emoji: { string } = {}
	for _, one in if type(found.emoji) == "table" then found.emoji else {} do
		if type(one) == "string" and utf8.len(one) then
			table.insert(emoji, one)
		end
	end
	return { -- helper: a boolean in v2.12.0
		emoji = emoji,
		board = numbers(found.board, 6), keys = numbers(found.keys, 6),
		background = if type(found.background) == "string" then found.background elseif found.still == true then "Picture" else "Blurred", -- still: until v2.3.0
		auto = found.auto == true, music = percent(found.music), sounds = percent(found.sounds), mute = found.mute == true, classic = if type(found.classic) == "string" then found.classic else "Off", health = found.health == true, today = found.today == true, lower = found.lower == true, arrow = found.arrow == true, light = found.light == true, loading = if type(found.loading) == "string" then found.loading else "Off", helper = if found.helper == false then "Never" elseif table.find(Files.HelperModes, found.helper) then found.helper else "If Refused", visited = visited,
		gamepad = if type(found.gamepad) == "number" then math.clamp(found.gamepad, 0.2, 4) else nil, -- what Roblox's own menu allows
		key = if type(found.key) == "string" then found.key else "Home",
		pad = if type(found.pad) == "string" then found.pad else "ButtonL1+ButtonR3",
	}
end
-- Without file functions it is forgotten when the game closes
function Files.Save(saved: Saved)
	pcall(function()
		for _, path in { "DrawerUI", Files.Folder } do -- not every executor makes the outer one too
			if not isfolder(path) then
				makefolder(path)
			end
		end
		writefile(SAVED, HttpService:JSONEncode(saved))
	end)
end

-- What the next game has to know about the loading screen that it goes on with: the words on it, by their names
local ARRIVING = `{Files.Folder}/arriving.json`
function Files.Leave(place: number, words: { [string]: string })
	pcall(function()
		writefile(ARRIVING, HttpService:JSONEncode({ place = place, time = os.time(), words = words }))
	end)
end
-- Only once, and only right after that. nil: one came some other way
function Files.Arrive(place: number): { [string]: string }?
	local ok, found = pcall(function(): any
		local raw = readfile(ARRIVING)
		delfile(ARRIVING)
		return HttpService:JSONDecode(raw)
	end)
	return if ok and found.place == place and os.time() - found.time < 30 then found.words else nil
end

-- What happened with joining games, the oldest first. The helper writes into it too
local LOG = `{Files.Folder}/launch-log.txt`
local LINES = 50
function Files.ReadLog(): { string }
	local ok, lines = pcall(function(): { string }
		local all = {}
		for line in string.gmatch(if isfile(LOG) then readfile(LOG) else "", "[^\r\n]+") do
			table.insert(all, (string.gsub(line, "[^\32-\126]", "?"))) -- Roblox shows its logo for some others
		end
		return all
	end)
	return if ok then lines else {}
end
function Files.Log(what: string)
	local lines = Files.ReadLog()
	table.insert(lines, `{os.date("%m-%d %H:%M:%S")} {string.gsub(what, "%s+", " ")}`)
	pcall(writefile, LOG, table.concat(lines, "\n", math.max(1, #lines - LINES + 1)) .. "\n")
end
function Files.ClearLog()
	pcall(writefile, LOG, "")
end

-- Gives the program roblox-launch-helper, outside of the game, a request. It deletes the file as it takes it.
-- false: it doesn't run
local function request(words: string): boolean
	local path = `{Files.Folder}/launch.txt`
	local ok, taken = pcall(function(): boolean
		writefile(path, words)
		for _ = 1, 15 do
			task.wait(0.1)
			if not isfile(path) then
				return true
			end
		end
		delfile(path)
		return false
	end)
	return ok and taken
end
-- Asks it to start another game
function Files.Launch(place: number, server: string?): boolean
	return request(string.format("%d", place) .. (if server then ` {server}` else ""))
end
-- Does it run? It takes this too, but does nothing, as it isn't a game
function Files.HelperRuns(): boolean
	return request("check")
end

return Files
end)()

local Arrow = (function()
-- Roblox's old mouse cursor: a light arrow, black over buttons, and a hand over what one can click in the world.
-- Roblox puts its own hand over buttons whatever MouseIcon says, so its cursor is hidden and this draws one.
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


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
end)()

local Light = (function()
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
end)()

local Kit = (function()
-- What the parts of Roblox's old in-game UI share: objects, pictures, buttons and keys.
local ContextActionService: any = game:GetService("ContextActionService")
local GuiService: any = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")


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
end)()

local Loading = (function()
-- Roblox's old loading screens, in front of today's while a game loads. Like those, they go once the game is there, or
-- as it shows a loading screen of its own. The pictures are still the old ones.
local CoreGui = game:GetService("CoreGui")
local GuiService: any = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")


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
end)()

local Games = (function()
-- Roblox's lists of games and the player's friends, for Console.luau, and joining them.
-- All of it but Join waits for an answer, and errors with a text for the user.
local GuiService: any = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local TeleportService = game:GetService("TeleportService")


local Games = {}

-- universe: what Roblox counts as the game. place: the one that is joined.
type Game = { universe: number, place: number, name: string, playing: number?, liked: number? } -- liked: percent
type Row = { name: string, games: { Game } }
type Details = {
	game: Game,
	about: string,
	by: string,
	visits: number,
	favorites: number,
	most: number, -- players on a server
	pictures: { string },
	up: number, -- votes
	down: number,
	created: string, -- days
	updated: string,
}
type Badge = { id: number, name: string, owned: boolean }
-- place, server: where they play, if they let others follow
-- user: the name that can't be changed as often
type Friend = { id: number, name: string, user: string, status: string, online: boolean, place: number?, server: string? }

Games.Failed = "Could not connect to ROBLOX. Please try again later."
local KEPT = 300 -- seconds, for the lists

local function get(url: string): any
	local ok, answer = pcall(function()
		return HttpService:JSONDecode((game :: any):HttpGet(url))
	end)
	if not ok or type(answer) ~= "table" then
		error(Games.Failed, 0)
	end
	return answer
end

local function likedOf(up: any, down: any): number?
	if type(up) ~= "number" or type(down) ~= "number" or up + down == 0 then
		return nil
	end
	return math.floor(up / (up + down) * 100 + 0.5)
end
local function gamesIn(list: any): { Game }
	local games: { Game } = {}
	for _, raw in if type(list) == "table" then list else {} do
		if type(raw) == "table" and type(raw.universeId) == "number" and type(raw.rootPlaceId) == "number" then
			table.insert(games, {
				universe = raw.universeId,
				place = raw.rootPlaceId,
				name = tostring(raw.name),
				playing = tonumber(raw.playerCount),
				liked = likedOf(raw.totalUpVotes, raw.totalDownVotes),
			})
		end
	end
	return games
end

local rows: { Row }, readAt = {}, -math.huge
function Games.Rows(): { Row }
	if os.clock() - readAt > KEPT then
		local new: { Row } = {}
		local answer = get("https://apis.roblox.com/explore-api/v1/get-sorts?sessionId=1&device=computer&country=all")
		for _, sort in if type(answer.sorts) == "table" then answer.sorts else {} do
			local games = gamesIn(sort.games)
			if #games > 0 then
				table.insert(new, { name = tostring(sort.sortDisplayName), games = games })
			end
		end
		rows, readAt = new, os.clock()
	end
	return rows
end

function Games.Search(text: string): { Game }
	local found: { Game } = {}
	local answer = get(`https://apis.roblox.com/search-api/omni-search?searchQuery={HttpService:UrlEncode(text)}&sessionId=1&pageType=all`)
	for _, group in if type(answer.searchResults) == "table" then answer.searchResults else {} do
		if group.contentGroupType == "Game" then
			local games = gamesIn(group.contents)
			table.move(games, 1, #games, #found + 1, found)
		end
	end
	return found
end

-- Only what others may see of them, too
function Games.Favorites(): { Game }
	local found: { Game } = {}
	local answer = get(`https://games.roblox.com/v2/users/{(Players.LocalPlayer :: Player).UserId}/favorite/games?limit=50`)
	for _, raw in if type(answer.data) == "table" then answer.data else {} do
		local place = if type(raw.rootPlace) == "table" then raw.rootPlace.id else nil
		if type(raw.id) == "number" and type(place) == "number" then
			table.insert(found, { universe = raw.id, place = place, name = tostring(raw.name) })
		end
	end
	return found
end

function Games.UniverseOf(place: number): number
	local universe = get(`https://apis.roblox.com/universes/v1/places/{place}/universe`).universeId
	if type(universe) ~= "number" then
		error(Games.Failed, 0)
	end
	return universe
end

-- "2022-03-08T08:32:52.703Z": "3/8/2022"
local function dayOf(raw: any): string
	local year, month, day = string.match(tostring(raw), "^(%d+)-(%d+)-(%d+)")
	return if year then `{tonumber(month)}/{tonumber(day)}/{year}` else "?"
end

function Games.Details(universe: number): Details
	local answer = get(`https://games.roblox.com/v1/games?universeIds={universe}`)
	local raw = if type(answer.data) == "table" then answer.data[1] else nil
	if type(raw) ~= "table" or type(raw.rootPlaceId) ~= "number" then
		error(Games.Failed, 0)
	end
	-- The rest is only decoration: without it, the page still works
	local liked: number? = nil
	local up, down = 0, 0
	pcall(function()
		local votes = get(`https://games.roblox.com/v1/games/votes?universeIds={universe}`).data[1]
		liked = likedOf(votes.upVotes, votes.downVotes)
		up, down = tonumber(votes.upVotes) or 0, tonumber(votes.downVotes) or 0
	end)
	local pictures = {}
	pcall(function()
		for _, picture in get(`https://games.roblox.com/v2/games/{universe}/media`).data do
			if type(picture.imageId) == "number" then
				table.insert(pictures, `rbxassetid://{picture.imageId}`)
			end
		end
	end)
	return {
		game = { universe = universe, place = raw.rootPlaceId, name = tostring(raw.name), playing = tonumber(raw.playing), liked = liked },
		about = if type(raw.description) == "string" then raw.description else "",
		by = if type(raw.creator) == "table" then tostring(raw.creator.name) else "",
		visits = tonumber(raw.visits) or 0,
		favorites = tonumber(raw.favoritedCount) or 0,
		most = tonumber(raw.maxPlayers) or 0,
		pictures = pictures,
		up = up,
		down = down,
		created = dayOf(raw.created),
		updated = dayOf(raw.updated),
	}
end

-- The first four of a game, and how many of its first ten there are
function Games.Badges(universe: number): ({ Badge }, number)
	local badges: { Badge } = {}
	local list = get(`https://badges.roblox.com/v1/universes/{universe}/badges?limit=10&sortOrder=Asc`).data
	local ids = {}
	for index = 1, math.min(4, #list) do
		local raw = list[index]
		table.insert(badges, { id = raw.id, name = tostring(raw.displayName or raw.name), owned = false })
		table.insert(ids, raw.id)
	end
	if #ids > 0 then
		pcall(function() -- without an answer, none looks owned
			local me = (Players.LocalPlayer :: Player).UserId
			for _, got in get(`https://badges.roblox.com/v1/users/{me}/badges/awarded-dates?badgeIds={table.concat(ids, ",")}`).data do
				for _, badge in badges do
					badge.owned = badge.owned or badge.id == got.badgeId
				end
			end
		end)
	end
	return badges, #list
end

-- All of them: first those who play something, then the others who are online. online: only these
function Games.Friends(online: boolean?): { Friend }
	local me = Players.LocalPlayer :: Player
	local ok, list = pcall(function()
		return me:GetFriendsOnlineAsync(200)
	end)
	if not ok then
		error(Games.Failed, 0)
	end
	local friends: { Friend } = {}
	local known: { [number]: boolean } = {}
	for _, raw: any in list do
		local place = tonumber(raw.PlaceId)
		known[raw.VisitorId] = true
		table.insert(friends, {
			id = raw.VisitorId,
			name = if raw.DisplayName and raw.DisplayName ~= "" then raw.DisplayName else tostring(raw.UserName),
			user = tostring(raw.UserName),
			status = if raw.LastLocation and raw.LastLocation ~= "" then raw.LastLocation else "Online",
			online = true,
			place = place,
			server = if place and type(raw.GameId) == "string" then raw.GameId else nil,
		})
	end
	pcall(function() -- without an answer, those who are online are better than nothing
		if online then
			return
		end
		local pages = Players:GetFriendsAsync(me.UserId)
		while true do
			for _, raw: any in pages:GetCurrentPage() do
				if not known[raw.Id] then
					known[raw.Id] = true
					local name = if raw.DisplayName and raw.DisplayName ~= "" then raw.DisplayName else tostring(raw.Username)
					table.insert(friends, { id = raw.Id, name = name, user = tostring(raw.Username), status = "Offline", online = false })
				end
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	table.sort(friends, function(a, b)
		if (a.place ~= nil) ~= (b.place ~= nil) then
			return a.place ~= nil
		elseif a.online ~= b.online then
			return a.online
		end
		return string.lower(a.name) < string.lower(b.name)
	end)
	return friends
end

-- Set by the window: Roblox draws its questions below the menu, so that steps aside for them
Games.Aside = (nil :: any) :: ((on: boolean) -> ())?
-- question: shows one of Roblox's, and waits for the answer
function Games.Ask<T>(question: () -> T): T
	local aside = Games.Aside
	if aside then
		aside(true)
	end
	local ok, answer = pcall(question)
	if aside then
		aside(false)
	end
	if not ok then
		error(answer, 0)
	end
	return answer
end

-- Roblox asks for a like or a dislike of the game this runs in. There is no way to rate another one.
-- Returns whether the player did it
function Games.Rate(): boolean
	local result = Games.Ask(function()
		return (SocialService :: any):PromptRateExperienceAsync().Name
	end)
	if result == "NotAllowed" or result == "Failed" then
		error("Roblox doesn't let you rate this game now", 0)
	end
	return result == "Completed"
end

-- size: 150, 256 or 512
function Games.Icon(universe: number, size: number): string
	return `rbxthumb://type=GameIcon&id={universe}&w={size}&h={size}`
end
function Games.Face(user: number): string
	return `rbxthumb://type=AvatarHeadShot&id={user}&w=150&h=150`
end

-- 1234567: "1,234,567"
function Games.Long(number: number): string
	local text, changed = string.format("%d", number), 1
	while changed > 0 do
		text, changed = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end
-- 1234567: "1.2M"
function Games.Short(number: number): string
	for _, step in { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } :: { { any } } do
		if number >= step[1] then
			local text = string.format("%.1f", math.floor(number / step[1] * 10) / 10)
			return string.gsub(text, "%.0$", "") .. step[2]
		end
	end
	return tostring(number)
end

-- Starting it from outside doesn't help against these
local GONE = { Enum.TeleportResult.GameNotFound, Enum.TeleportResult.GameEnded, Enum.TeleportResult.GameFull, Enum.TeleportResult.Flooded, Enum.TeleportResult.IsTeleporting }
Games.Joining = false -- with Roblox's own way. Its message about a refusal counts as its menu, see Window.luau
-- Takes that message away, as its OK does: the menu says why on a screen of its own. Others, as of a lost connection, stay
local function hush()
	pcall(function()
		if GuiService:GetErrorType() == Enum.ConnectionError.TeleportErrors then
			GuiService:ClearError()
		end
	end)
end
-- Leaves this game for another. failed: it stays here, and why. helper: one of Files.HelperModes. outside: the helper starts it
function Games.Join(place: number, server: string?, failed: (why: string) -> (), helper: string, outside: () -> ())
	Files.Log(`Joining {string.format("%d", place)}{if server then ", a friend's server" else ""}`)
	local function ask(): boolean
		local taken = Files.Launch(place, server)
		if taken then
			outside()
		else
			Files.Log("The helper didn't answer")
		end
		return taken
	end
	if helper == "Always" then
		task.spawn(function() -- it waits for the answer
			if not ask() then
				failed("The launch helper didn't answer. Either it isn't running, or it has just started a game.")
			end
		end)
		return
	end
	Games.Joining = true
	local quiet = GuiService.ErrorMessageChanged:Connect(hush)
	local function ended()
		hush()
		task.delay(1, function() -- the message can come after the refusal
			quiet:Disconnect()
			Games.Joining = false
		end)
	end
	task.delay(30, ended) -- without any answer
	local me = Players.LocalPlayer :: Player
	local connection: RBXScriptConnection
	connection = TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		if player == me then
			connection:Disconnect()
			ended()
			Files.Log(`Refused: {message}`)
			if helper == "Never" or table.find(GONE, result) or not ask() then
				failed(message)
			end
		end
	end)
	task.spawn(function() -- the copy can take a moment
		local ok, problem = pcall(function()
			local screen: any = Loading.Copy(place)
			if server then
				TeleportService:TeleportToPlaceInstance(place, server, me, "", nil, screen)
			else
				TeleportService:Teleport(place, me, nil, screen)
			end
		end)
		if not ok then
			connection:Disconnect()
			ended()
			Files.Log(`Refused: {problem}`)
			failed(tostring(problem))
		end
	end)
end

return Games
end)()

local Avatar = (function()
-- What the player's avatar wears, for the editor in Console.luau. Nothing is saved before Roblox has asked the player.
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")


local Avatar = {}

type Item = { id: number, name: string, kind: string } -- kind: of Enum.AvatarAssetType
-- kinds: what is in the inventory. special: something else to pick from
-- look: how high the camera looks, and from how far
type Look = { high: number, far: number }
type Page = { name: string, kinds: { string }?, special: string?, look: Look? }
type Category = { name: string, icon: string, pages: { Page } }

-- In a HumanoidDescription, by kind. The other kinds are accessories.
local PROPERTIES: { [string]: string } = {
	Shirt = "Shirt", Pants = "Pants", TShirt = "GraphicTShirt", Face = "Face", Head = "Head", DynamicHead = "Head",
	Torso = "Torso", LeftArm = "LeftArm", RightArm = "RightArm", LeftLeg = "LeftLeg", RightLeg = "RightLeg",
	IdleAnimation = "IdleAnimation", WalkAnimation = "WalkAnimation", RunAnimation = "RunAnimation", JumpAnimation = "JumpAnimation",
	FallAnimation = "FallAnimation", ClimbAnimation = "ClimbAnimation", SwimAnimation = "SwimAnimation",
}
-- Clothes that fit any body
local LAYERED = {
	"TShirtAccessory", "ShirtAccessory", "SweaterAccessory", "JacketAccessory", "PantsAccessory", "ShortsAccessory",
	"DressSkirtAccessory", "LeftShoeAccessory", "RightShoeAccessory",
}
local HATS = 3 -- at most

local HAIR, FACE, NECK, CHEST = { high = 4.5, far = 7.5 }, { high = 4.5, far = 4.5 }, { high = 3.9, far = 6.5 }, { high = 3.2, far = 7.5 }
local HIP, LEGS = { high = 2.2, far = 6.5 }, { high = 1.6, far = 7.5 }
local LOOKS: { [string]: Look } = {
	Hats = HAIR, Hair = HAIR, Face = FACE, Faces = FACE, Heads = FACE, Neck = NECK, Shoulder = NECK, Waist = HIP,
	Front = CHEST, Back = CHEST, Shirts = CHEST, Jackets = CHEST, ["T-Shirts"] = CHEST, Torsos = CHEST, ["Left Arms"] = CHEST, ["Right Arms"] = CHEST,
	Pants = LEGS, Shoes = LEGS, ["Left Legs"] = LEGS, ["Right Legs"] = LEGS,
}
local function page(name: string, ...: string): Page
	return { name = name, kinds = { ... }, look = LOOKS[name] }
end
Avatar.Categories = {
	{ name = "Recent", icon = "recent", pages = {
		page("Recent", "Hat", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShoulderAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory",
			"Shirt", "Pants", "TShirt", "Face", "DynamicHead", table.unpack(LAYERED)),
	} },
	{ name = "Clothing", icon = "clothing", pages = {
		page("Hats", "Hat"),
		page("Hair", "HairAccessory"),
		page("Face", "FaceAccessory"),
		page("Neck", "NeckAccessory"),
		page("Shoulder", "ShoulderAccessory"),
		page("Front", "FrontAccessory"),
		page("Back", "BackAccessory"),
		page("Waist", "WaistAccessory"),
		page("Shirts", "Shirt", "TShirtAccessory", "ShirtAccessory"),
		page("Jackets", "JacketAccessory", "SweaterAccessory"),
		page("T-Shirts", "TShirt"),
		page("Pants", "Pants", "PantsAccessory", "ShortsAccessory", "DressSkirtAccessory"),
		page("Shoes", "LeftShoeAccessory", "RightShoeAccessory"),
	} },
	{ name = "Body", icon = "body", pages = {
		{ name = "Skin Tone", special = "Skin" },
		{ name = "Scale", special = "Scale" },
		page("Faces", "Face"),
		page("Heads", "Head", "DynamicHead"),
		page("Torsos", "Torso"),
		page("Left Arms", "LeftArm"),
		page("Right Arms", "RightArm"),
		page("Left Legs", "LeftLeg"),
		page("Right Legs", "RightLeg"),
	} },
	{ name = "Animation", icon = "animation", pages = {
		page("Idle", "IdleAnimation"),
		page("Walk", "WalkAnimation"),
		page("Run", "RunAnimation"),
		page("Jump", "JumpAnimation"),
		page("Fall", "FallAnimation"),
		page("Climb", "ClimbAnimation"),
		page("Swim", "SwimAnimation"),
	} },
	{ name = "Outfits", icon = "costume", pages = { { name = "Outfits", special = "Outfits" } } },
} :: { Category }

Avatar.Scales = { -- key: in Roblox's rules. The limits are for when those can't be read
	{ name = "Height", key = "Height", property = "HeightScale", min = 0.9, max = 1.05 },
	{ name = "Width", key = "Width", property = "WidthScale", min = 0.7, max = 1 },
	{ name = "Head", key = "Head", property = "HeadScale", min = 0.95, max = 1 },
	{ name = "Proportions", key = "Proportion", property = "ProportionScale", min = 0, max = 1 },
	{ name = "Body Type", key = "BodyType", property = "BodyTypeScale", min = 0, max = 1 },
}

function Avatar.Wears(description: HumanoidDescription, item: Item): boolean
	local property = PROPERTIES[item.kind]
	if property then
		return (description :: any)[property] == item.id
	end
	for _, accessory: any in description:GetAccessories(true) do
		if accessory.AssetId == item.id then
			return true
		end
	end
	return false
end

-- Puts it on, instead of what doesn't go with it, or takes it off
function Avatar.Toggle(description: HumanoidDescription, item: Item)
	local worn = Avatar.Wears(description, item)
	local property = PROPERTIES[item.kind]
	if property then
		(description :: any)[property] = if worn then 0 else item.id
		return
	end
	local kind = AvatarEditorService:GetAccessoryType((Enum.AvatarAssetType :: any)[item.kind])
	local list: { any } = {}
	local same, top = 0, 0
	for _, accessory: any in description:GetAccessories(true) do
		if accessory.AssetId ~= item.id then
			table.insert(list, accessory)
			same += if accessory.AccessoryType == kind then 1 else 0
			top = math.max(top, accessory.Order or 0)
		end
	end
	if not worn then
		local most = if item.kind == "Hat" then HATS else 1
		for index = 1, #list do
			if same >= most and list[index].AccessoryType == kind then -- the one it has the longest
				table.remove(list, index)
				break
			end
		end
		local layered = table.find(LAYERED, item.kind) ~= nil
		table.insert(list, { AssetId = item.id, AccessoryType = kind, IsLayered = layered, Order = if layered then top + 1 else nil })
	end
	description:SetAccessories(list, true)
end

function Avatar.Skin(description: HumanoidDescription, color: Color3)
	for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
		(description :: any)[`{part}Color`] = color
	end
end
function Avatar.Scale(description: HumanoidDescription, property: string, value: number)
	(description :: any)[property] = value
	if property == "WidthScale" then
		description.DepthScale = 1 - (1 - value) / 2 -- as Roblox's own editor does
	end
end

-- --- these wait for an answer ---
function Avatar.Load(): HumanoidDescription
	return Players:GetHumanoidDescriptionFromUserIdAsync((Players.LocalPlayer :: Player).UserId)
end

-- R6 or R15. It is saved with the rest, so a wrong one would change the avatar: this errors instead of guessing
function Avatar.Rig(): Enum.HumanoidRigType
	local user = (Players.LocalPlayer :: Player).UserId
	local answer = HttpService:JSONDecode((game :: any):HttpGet(`https://avatar.roblox.com/v1/users/{user}/avatar`))
	return if answer.playerAvatarType == "R6" then Enum.HumanoidRigType.R6
		elseif answer.playerAvatarType == "R15" then Enum.HumanoidRigType.R15
		else error("Roblox didn't say if it is R6 or R15", 0)
end

local rules: any = nil
-- The colors to pick from, and the limits of a scale by its key
function Avatar.Rules(): any
	rules = rules or AvatarEditorService:GetAvatarRulesAsync()
	return rules
end

-- Roblox asks the player first. Returns whether it was done
local function ask(completed: any, prompt: () -> ()): boolean
	return Games.Ask(function()
		local asker = coroutine.running()
		local connection = completed:Once(function(result: Enum.AvatarPromptResult)
			task.spawn(asker, result == Enum.AvatarPromptResult.Success)
		end)
		local ok, problem = pcall(prompt)
		if not ok then
			connection:Disconnect()
			error(problem, 0)
		end
		return (coroutine.yield() :: any) :: boolean
	end)
end

-- Whether that game is one of the player's favorites. Roblox keeps them with those for avatar items. place: its first one
function Avatar.Favorite(place: number): boolean
	return AvatarEditorService:GetFavoriteAsync(place, Enum.AvatarItemType.Asset)
end
function Avatar.SetFavorite(place: number, on: boolean): boolean
	return ask(AvatarEditorService.PromptSetFavoriteCompleted, function()
		AvatarEditorService:PromptSetFavorite(place, Enum.AvatarItemType.Asset, on)
	end)
end

-- Some executors may read the inventory right away, else the player is asked
local function allowed<T>(read: () -> T): T
	local ok, result = pcall(read)
	if ok then
		return result
	end
	ask(AvatarEditorService.PromptAllowInventoryReadAccessCompleted, function()
		AvatarEditorService:PromptAllowInventoryReadAccess()
	end)
	return read() -- after a no, that errors
end

-- more: reads the next ones, nil if there are none
type List = { items: { Item }, more: (() -> List)? }
local function listOf(pages: any): List
	local items: { Item } = {}
	for _, raw in pages:GetCurrentPage() do
		table.insert(items, { id = raw.AssetId or raw.Id, name = raw.Name, kind = raw.AssetType or "Outfit" })
	end
	return {
		items = items,
		more = if pages.IsFinished then nil else function()
			pages:AdvanceToNextPageAsync()
			return listOf(pages)
		end,
	}
end
function Avatar.Inventory(kinds: { string }): List
	local types = {}
	for _, kind in kinds do
		table.insert(types, (Enum.AvatarAssetType :: any)[kind])
	end
	return allowed(function()
		return listOf(AvatarEditorService:GetInventoryAsync(types))
	end)
end
function Avatar.Outfits(): List
	return allowed(function()
		return listOf(AvatarEditorService:GetOutfitsAsync(Enum.OutfitSource.Created, Enum.OutfitType.Avatar))
	end)
end
-- The same as anybody may see them: Roblox doesn't ask the player
function Avatar.Closet(): { Item }
	local items: { Item } = {}
	local answer = HttpService:JSONDecode((game :: any):HttpGet(`https://avatar.roblox.com/v2/avatar/users/{(Players.LocalPlayer :: Player).UserId}/outfits?page=1&itemsPerPage=50&isEditable=true`))
	for _, raw in answer.data do
		table.insert(items, { id = raw.id, name = tostring(raw.name), kind = "Outfit" })
	end
	return items
end
function Avatar.Outfit(id: number): HumanoidDescription
	return Players:GetHumanoidDescriptionFromOutfitIdAsync(id)
end

function Avatar.Model(description: HumanoidDescription, rig: Enum.HumanoidRigType): Model
	return Players:CreateHumanoidModelFromDescriptionAsync(description, rig)
end

function Avatar.Save(description: HumanoidDescription, rig: Enum.HumanoidRigType): boolean
	return ask(AvatarEditorService.PromptSaveAvatarCompleted, function()
		AvatarEditorService:PromptSaveAvatar(description, rig)
	end)
end
function Avatar.SaveOutfit(description: HumanoidDescription, rig: Enum.HumanoidRigType): boolean
	return ask(AvatarEditorService.PromptCreateOutfitCompleted, function()
		(AvatarEditorService :: any):PromptCreateOutfit(description, rig)
	end)
end

return Avatar
end)()

local Scenery = (function()
-- The moving worlds behind Roblox's old main menu, and the room of its avatar editor, for Console.luau.
-- They belong to Roblox and aren't part of this menu: it shows them if they are in Files.Folder.
-- What moves in a world, and the camera's ways through it, are attributes in its file.
local RunService = game:GetService("RunService")


local Scenery = {}

local WORLDS = { "City", "Space", "Volcano" }
local STAY = 60 -- seconds in each of them
local FIRST, FADE = 4, 1.7 -- seconds from the night: the first time, and between them
local FAR = 1000 -- studs to the sky
-- Roblox showed the worlds in one blue, and faded to a darker one. Their files are grey
local BLUE, NIGHT = Color3.fromRGB(30, 64, 90), Color3.fromRGB(16, 34, 48)

type World = { Frame: Frame, Destroy: () -> () }

-- A copy of that scene, or nil. Waits for the file.
function Scenery.Load(name: string): Model?
	local ok, found = pcall(function(): any
		local asset = Files.Asset(`{name}.rbxm`)
		if not asset then
			return nil
		end
		if getobjects then
			return getobjects(asset)[1]
		end
		local place: any = game
		return place:GetObjects(asset)[1]
	end)
	local model: any = found
	return if ok and model and model:IsA("Model") then model else nil
end
function Scenery.Has(name: string): boolean
	return Files.Has(`{name}.rbxm`)
end

local function view(parent: Instance, ambient: Color3, light: Color3): (ViewportFrame, Camera)
	local frame = Instance.new("ViewportFrame")
	frame.Size, frame.BackgroundTransparency, frame.BorderSizePixel = UDim2.fromScale(1, 1), 1, 0
	frame.Ambient, frame.LightColor, frame.LightDirection = ambient, light, Vector3.new(-0.5, -1, -0.35)
	frame.ImageColor3 = BLUE
	local camera = Instance.new("Camera")
	camera.FieldOfView = 70
	camera.VRTiltAndRollEnabled = true -- else it can't look up or down in VR
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent
	return frame, camera
end

-- Roblox draws no sky in a ViewportFrame. The pictures fit together in this order: turning right, Ft Lf Bk Rt
local SKY = {
	{ "Ft", -Vector3.zAxis, Vector3.yAxis }, { "Lf", Vector3.xAxis, Vector3.yAxis },
	{ "Bk", Vector3.zAxis, Vector3.yAxis }, { "Rt", -Vector3.xAxis, Vector3.yAxis },
	{ "Up", Vector3.yAxis, Vector3.xAxis }, { "Dn", -Vector3.yAxis, -Vector3.xAxis },
} :: { { any } }
local function sky(model: Model, parent: Instance)
	for _, side in SKY do
		local wall = Instance.new("Part")
		wall.Anchored, wall.Color = true, Color3.new()
		wall.Size = Vector3.new(FAR * 2, FAR * 2, 1)
		wall.CFrame = CFrame.lookAt(side[2] * FAR, Vector3.zero, side[3])
		local picture = Instance.new("Decal")
		picture.Face = Enum.NormalId.Front
		picture.Texture = Files.Asset(`{model:GetAttribute(`Sky{side[1]}`)}.jpg`) or ""
		picture.Parent = wall
		wall.Parent = parent
	end
end

-- Roblox draws no terrain in a ViewportFrame either: it is in files of its own, as meshes
local function terrain(model: Model)
	for _, mesh in model:GetDescendants() do
		local part = mesh.Parent :: Instance
		local shape, ground = part:GetAttribute("Mesh"), part:GetAttribute("Ground")
		if shape and mesh:IsA("SpecialMesh") then
			mesh.MeshId = Files.Asset(`{shape}.mesh`) or ""
			mesh.TextureId = if ground then Files.Asset(`ground-{ground}.png`) or "" else ""
		end
	end
end

-- Everything in it that has a motion: at(seconds) puts it where it is then
local function motions(model: Model): { (at: number) -> () }
	local list: { (at: number) -> () } = {}
	for _, object: any in model:GetDescendants() do
		local half, slide, spin = object:GetAttribute("BlinkHalf"), object:GetAttribute("Slide"), object:GetAttribute("Spin")
		if half then
			local rest, by = object.Transparency, object:GetAttribute("BlinkBy")
			local period, start = object:GetAttribute("BlinkPeriod"), object:GetAttribute("BlinkAt")
			table.insert(list, function(at)
				local part = (at - start) % period / half
				object.Transparency = math.min(1, rest + by * math.max(0, if part < 1 then part else 2 - part))
			end)
		elseif slide then
			-- It is on its way for a part of the time, then waits at the end
			local rest, every = object:GetPivot(), object:GetAttribute("SlideTime")
			local start, long = object:GetAttribute("SlideAt") or 0, object:GetAttribute("SlideFor") or every
			table.insert(list, function(at)
				object:PivotTo(rest + slide * math.min(1, (at - start) % every / long))
			end)
		elseif spin then
			local middle = object:GetAttribute("SpinAt") :: CFrame
			local bob = object:GetAttribute("Bob") or Vector3.zero -- how far up and down, how fast, and from where
			local rest = middle:Inverse() * object:GetPivot()
			table.insert(list, function(at)
				object:PivotTo(middle * CFrame.Angles(spin.X * at, spin.Y * at, spin.Z * at) * CFrame.new(0, bob.X * math.sin(bob.Y * at + bob.Z), 0) * rest)
			end)
		end
	end
	return list
end

type Place = { frame: Frame, look: (at: CFrame) -> (), motions: { (at: number) -> () }, way: { CFrame } }

-- One smooth way past all of them, from the first to the last. part: 0 to 1
local function along(way: { CFrame }, part: number): CFrame
	local points = table.clone(way)
	for last = #points - 1, 1, -1 do
		for index = 1, last do
			points[index] = points[index]:Lerp(points[index + 1], part)
		end
	end
	return points[1]
end

-- shown: it only moves then. still: for those who want no motion
function Scenery.World(shown: () -> boolean, still: () -> boolean): World
	local whole = Instance.new("Frame")
	whole.Name, whole.Size, whole.BackgroundTransparency = "World", UDim2.fromScale(1, 1), 1
	local black = Instance.new("Frame")
	black.Name, black.Size, black.ZIndex = "Black", UDim2.fromScale(1, 1), 2
	black.BackgroundColor3, black.BorderSizePixel = NIGHT, 0
	black.Parent = whole

	local places: { Place } = {}
	local at, now = 0, 1 -- seconds, in all and in which place
	local connection: RBXScriptConnection? = nil
	local gone = false
	local function draw()
		local place = places[now]
		if not place then
			return
		end
		for _, other in places do
			other.frame.Visible = other == place
		end
		local part = at % STAY
		place.look(along(place.way, part / STAY))
		local light = math.min(part / (if at < STAY then FIRST else FADE), (STAY - part) / FADE, 1)
		black.BackgroundTransparency = if still() then 1 else light * light * (3 - 2 * light)
	end
	task.spawn(function()
		for _, name in WORLDS do
			local model = Scenery.Load(name)
			if gone then
				return
			elseif not model then
				continue
			end
			local frame = Instance.new("Frame")
			frame.Name, frame.Size, frame.BackgroundTransparency, frame.Visible = name, UDim2.fromScale(1, 1), 1, false
			local behind, behindCamera = view(frame, Color3.new(1, 1, 1), Color3.new())
			sky(model, behind)
			terrain(model)
			local ambient = model:GetAttribute("Ambient") :: Color3
			local front, camera = view(frame, ambient:Lerp(Color3.new(1, 1, 1), 0.35), Color3.fromRGB(235, 225, 210))
			front.ZIndex = 2
			local way = {}
			while model:GetAttribute(`From{#way / 2 + 1}`) do
				local index = #way / 2 + 1
				table.insert(way, model:GetAttribute(`From{index}`) :: CFrame)
				table.insert(way, model:GetAttribute(`To{index}`) :: CFrame)
			end
			table.insert(places, {
				frame = frame,
				look = function(place)
					camera.CFrame, behindCamera.CFrame = place, place.Rotation
				end,
				motions = motions(model),
				way = way,
			})
			model.Parent = front
			frame.Parent = whole
			draw()
		end
		if #places == 0 then
			whole.Visible = false
			return
		end
		connection = RunService.RenderStepped:Connect(function(seconds)
			if not shown() or not whole.Visible or still() then
				return
			end
			local before = at // STAY
			at += seconds
			if at // STAY ~= before then
				now = now % #places + 1
			end
			for _, move in places[now].motions do
				move(at)
			end
			draw()
		end)
	end)
	return {
		Frame = whole,
		Destroy = function()
			gone = true
			if connection then
				connection:Disconnect()
			end
			whole:Destroy()
		end,
	}
end

-- The same worlds as a recording that is blurred already: Roblox can't blur a ViewportFrame. (Its UIBlur could, but
-- only works in Studio yet.) blur-1.jpg and so on have small pictures in rows, RATE for each second, and it fades from
-- each one to the next.
local ACROSS, DOWN, RATE = 4, 7, 10
local SMALL = Vector2.new(256, 144)
local PICTURES = #WORLDS * STAY * RATE
function Scenery.Film(shown: () -> boolean, still: () -> boolean): World
	local whole = Instance.new("Frame")
	whole.Name, whole.Size, whole.BackgroundTransparency = "Film", UDim2.fromScale(1, 1), 1
	local function layer(name: string, z: number): ImageLabel
		local label = Instance.new("ImageLabel")
		label.Name, label.Size, label.ZIndex = name, UDim2.fromScale(1, 1), z
		label.BackgroundTransparency, label.BorderSizePixel, label.ScaleType = 1, 0, Enum.ScaleType.Crop
		label.ImageRectSize = SMALL - Vector2.new(2, 2) -- without the edge, where the one next to it shines through
		label.Parent = whole
		return label
	end
	-- Coming is behind the others: Roblox only loads what it draws, and the next file has to be there in time
	local coming, below, above = layer("Coming", 1), layer("Below", 2), layer("Above", 3)
	local black = Instance.new("Frame")
	black.Name, black.Size, black.ZIndex = "Black", UDim2.fromScale(1, 1), 4
	black.BackgroundColor3, black.BorderSizePixel = NIGHT, 0
	black.Parent = whole
	local files: { [number]: string } = {}
	local function put(label: ImageLabel, picture: number)
		local index = picture % PICTURES
		local file = index // (ACROSS * DOWN) + 1
		files[file] = files[file] or Files.Asset(`blur-{file}.jpg`) or ""
		label.Image = files[file]
		label.ImageRectOffset = Vector2.new(index % ACROSS, index // ACROSS % DOWN) * SMALL + Vector2.one
	end
	local at, light = 0, 0 -- seconds; 0 to 1: how far it came out of the night
	local function draw()
		local picture = at * RATE // 1
		put(below, picture)
		put(above, picture + 1)
		put(coming, picture + ACROSS * DOWN)
		above.ImageTransparency = 1 - (at * RATE - picture)
		black.BackgroundTransparency = if still() then 1 else light * light * (3 - 2 * light)
	end
	draw()
	local connection = RunService.RenderStepped:Connect(function(seconds)
		if shown() and whole.Visible and not still() and (light > 0 or below.IsLoaded) then
			at += seconds
			light = math.min(1, light + seconds / FIRST)
			draw()
		end
	end)
	return {
		Frame = whole,
		Destroy = function()
			connection:Disconnect()
			whole:Destroy()
		end,
	}
end

return Scenery
end)()

local Hush = (function()
-- Makes the game quiet while the menu is open. Every sound of the game goes through a volume of ours meanwhile, and back
-- to where it went before. The volumes of the game stay as they are: its scripts change those themselves.
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")

local Hush = {}

type Hush = {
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
end)()

local Chat = (function()
-- The chat and its bubbles with the look of 2016, when it got tabs. It is Roblox's own chat of today with other fonts, colors and sizes: a script can't read or
-- send what is in its tabs "Global" and "Friends", and Roblox still filters all of it.
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local TextChatService: any = game:GetService("TextChatService")

local Chat = {}

local TAB, MARGIN, INNER = 34, 7, 5 -- height of the tabs, and what is around the box one types in and its text
local BOX = 18 + 2 * INNER -- height of that one
local BAR = BOX + 2 * MARGIN
local SEE = 0.6 -- how transparent it all is
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local PLAIN, BOLD = Font.fromEnum(Enum.Font.SourceSans), Font.fromEnum(Enum.Font.SourceSansBold)
local CONFIGS = {
	ChatWindowConfiguration = {
		BackgroundColor3 = BLACK, BackgroundTransparency = SEE, FontFace = BOLD, TextSize = 18, TextColor3 = WHITE, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.75,
	},
	ChatInputBarConfiguration = {
		BackgroundColor3 = WHITE, BackgroundTransparency = SEE, FontFace = BOLD, TextSize = 18, TextColor3 = BLACK, PlaceholderColor3 = BLACK, TextStrokeTransparency = 1,
	},
	ChannelTabsConfiguration = {
		BackgroundTransparency = SEE, FontFace = PLAIN, TextSize = 18, TextColor3 = WHITE, SelectedTabTextColor3 = WHITE, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.75,
	},
	BubbleChatConfiguration = {
		BackgroundColor3 = WHITE, BackgroundTransparency = 0, FontFace = PLAIN, TextSize = 24, TextColor3 = Color3.fromRGB(27, 42, 53), BubblesSpacing = 14, TailVisible = true,
		MinimizeDistance = 65, MaxDistance = 100,
	},
} :: { [string]: { [string]: any } }
local BUBBLES = { -- the same for what is in the bubbles
	["ChatBubbleFrame/UICorner"] = { CornerRadius = UDim.new(0, 4) },
	["ChatBubbleFrame/Padding"] = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) },
	Caret = { Size = UDim2.fromOffset(30, 14) },
} :: { [string]: { [string]: any } }
local FIT = UDim2.fromOffset(-10, -6) -- Roblox makes a bubble 31 wider and 16 higher than its text: that leaves the old space around it
-- By the names of Roblox's objects, some with that of what they are in. Between the parts one sees the game
local LOOKS = {
	["appLayout/layout"] = { Padding = UDim.new(0, 2) },
	channelBar = { Size = UDim2.new(1, 0, 0, TAB - 2) },
	["HorizontalBar/Background"] = { Size = UDim2.new() }, -- each tab has its own
	TopCorner = { Visible = false }, BottomBorder = { Visible = false }, Divider = { Visible = false },
	topBorder = { Visible = false }, topPadding = { Visible = false }, bottomBorder = { Visible = false },
	Highlight = { BackgroundColor3 = Color3.fromRGB(0, 162, 255), Position = UDim2.new(0, 2, 1, -4), Size = UDim2.new(1, -4, 0, 4) },
	contentFrame = { Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 1, -6) },
	DotMenu = { Visible = false },
	["chatInputRow/UIPadding"] = { PaddingLeft = UDim.new(0, MARGIN), PaddingRight = UDim.new(0, MARGIN), PaddingBottom = UDim.new(0, MARGIN) },
	["chatInputBar/UIPadding"] = { PaddingTop = UDim.new(0, MARGIN), PaddingBottom = UDim.new() },
	-- "Friends": a list with a search box, and the private chats
	FriendsChatHeaderWindow = { Size = UDim2.fromScale(1, 1) },
	["friendsChatInput/padding"] = { PaddingLeft = UDim.new(0, MARGIN), PaddingRight = UDim.new(0, MARGIN), PaddingTop = UDim.new(0, MARGIN), PaddingBottom = UDim.new(0, MARGIN) },
	["InputGroup/Padding"] = { PaddingRight = UDim.new() },
	SearchContainer = { Size = UDim2.new(1, 0, 0, BAR) }, ListArea = { Size = UDim2.new(1, 0, 1, -BAR) },
	SearchField = { BackgroundColor3 = WHITE, Position = UDim2.new(), Size = UDim2.new(1, 0, 0, BOX) },
	["SearchField/Stroke"] = { Enabled = false }, SearchIcon = { TextColor3 = BLACK },
	FriendsChatConversationListSearchBox = { TextColor3 = BLACK, PlaceholderColor3 = BLACK, TextSize = 18 },
	InputGroup = { BackgroundColor3 = WHITE }, ["InputGroup/SizeConstraint"] = { MinSize = Vector2.new(0, BOX) },
} :: { [string]: { [string]: any } }
local INSIDE = { PaddingLeft = UDim.new(0, INNER), PaddingRight = UDim.new(0, INNER), PaddingTop = UDim.new(0, INNER), PaddingBottom = UDim.new(0, INNER) }
LOOKS["TextContainer/Padding"] = INSIDE
LOOKS["TextContainer/UIPadding"] = table.clone(INSIDE)
LOOKS["TextContainer/UIPadding"].PaddingLeft = UDim.new() -- this one has a gap there already

type Kept = { was: any, mine: any, plain: boolean, busy: boolean, put: () -> (), connection: RBXScriptConnection? } -- plain: it was never set
type Chat = { Update: () -> (), Destroy: () -> () }

-- The old "[Name]:" in what Roblox writes in front of a message
function Chat.Bracket(text: string): string
	return (string.gsub(text, '(<font color="#%x+">)([^<%[]+):(</font>)', "%1[%2]:%3", 1))
end

-- top: where the screen begins below our own bar
function Chat.Start(top: number): Chat
	local kept: { [any]: { [string]: Kept } } = {}
	local watching: { RBXScriptConnection } = {}
	local current: any = nil
	local square: Instance? = nil

	-- Holds a property at what make says, also when Roblox sets it again
	local function keep(object: any, key: string, make: (any) -> any)
		local props = kept[object] or {}
		kept[object] = props
		if props[key] then
			return
		end
		local one = { was = object[key], mine = nil, plain = not object:IsPropertyModified(key), busy = false, put = function() end, connection = nil } :: Kept
		props[key] = one
		one.put = function()
			one.busy = true
			object[key] = make(one.was)
			one.mine = object[key]
			one.busy = false
		end
		one.connection = object:GetPropertyChangedSignal(key):Connect(function()
			if not one.busy and object[key] ~= one.mine then
				one.was, one.plain = object[key], false
				one.put()
			end
		end)
		one.put()
	end
	local function look(object: any, looks: { [string]: any })
		for key, value in looks do
			keep(object, key, function()
				return value
			end)
		end
	end
	local function restore(object: any)
		for key, one in kept[object] or {} do
			if one.connection then
				one.connection:Disconnect()
			end
			if one.plain then
				object:ResetPropertyToDefault(key)
			else
				object[key] = one.was
			end
		end
		kept[object] = nil
	end
	-- The open tab is grey and bold. All of them fade with the background that Roblox has for them
	local function isOpen(tab: any): boolean
		return tab:FindFirstChild("Highlight") ~= nil
	end
	local function paint()
		for object in kept do
			if object.Name == "ChannelTab" or object.Parent and object.Parent.Name == "ChannelTab" then
				for _, one in kept[object] do
					one.put()
				end
			end
		end
	end
	local function dressTab(tab: any)
		local behind = tab:FindFirstAncestor("HorizontalBar"):FindFirstChild("Background")
		look(tab, { AutoButtonColor = false, Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 0, TAB - 2) })
		keep(tab, "BackgroundColor3", function()
			return if isOpen(tab) then Color3.fromRGB(94, 101, 115) else BLACK
		end)
		keep(tab, "BackgroundTransparency", function()
			local now = behind.BackgroundTransparency
			return if isOpen(tab) then math.clamp((now - SEE) / (1 - SEE), 0, 1) else now
		end)
	end
	-- The search box has to fade with the window it is in
	local function fade(object: any, key: string, make: (number) -> number)
		local window = object:FindFirstAncestor("chatWindow")
		keep(object, key, function()
			return make(window.BackgroundTransparency)
		end)
		table.insert(watching, (window:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
			if kept[object] then
				kept[object][key].put()
			end
		end)))
	end
	local function dress(object: any)
		local parent = object.Parent
		if not parent then
			return -- gone before we heard of it
		end
		for _, name in { object.Name, `{parent.Name}/{object.Name}` } do
			if LOOKS[name] then
				look(object, LOOKS[name])
			end
		end
		local row = object:FindFirstAncestor("chatInputRow")
		if object.Name == "ChannelTab" then
			dressTab(object)
		elseif object.Name == "Highlight" then
			paint()
		elseif object.Name == "Background" and parent.Name == "HorizontalBar" then
			table.insert(watching, (object:GetPropertyChangedSignal("BackgroundTransparency"):Connect(paint)))
		elseif object.Name == "InputGroup" then
			keep(object, "BackgroundTransparency", function(now)
				return math.max(now, SEE)
			end)
		elseif row and object.Name == "TextBoxContainer" then
			keep(object, "Size", function(now)
				return now + UDim2.fromOffset(5, 0) -- the text begins 10 into the box: 5 is the old gap
			end)
		elseif object.Name == "SendButtonContainer" then
			look(object, { Visible = false }) -- Enter sends
		elseif object.Name == "TextContainer" and object:FindFirstAncestor("friendsChatInput") then
			look(object, { Size = UDim2.fromScale(1, 0) }) -- that button had its place
		elseif object.Name == "chatWindow" then
			keep(object, "Size", function(now) -- the friends have no bar below: as high as the others with theirs
				return if now.Y.Offset > 0 then UDim2.new(1, 0, 1, BAR + 2) else now
			end)
		elseif object.Name == "SearchField" then
			local corner = Instance.new("UICorner") -- its round one is from a style sheet
			corner.CornerRadius = UDim.new()
			corner.Parent = object
			square = corner
			fade(object, "BackgroundTransparency", function(now)
				return math.max(now, SEE)
			end)
		elseif object.Name == "SearchIcon" or object.Name == "FriendsChatConversationListSearchBox" then
			fade(object, "TextTransparency", function(now)
				return math.max((now - SEE) / (1 - SEE), 0.5)
			end)
		elseif row and row:FindFirstChildWhichIsA("TextBox", true) and object.Name == "presetFlyOutWrapper" then
			look(object, { Visible = false }) -- who can't type only has these
		elseif row and row:FindFirstChildWhichIsA("TextBox", true) and object.Name == "fillArea" then
			look(object, { Size = UDim2.fromScale(1, 0) })
		end
		if object:IsA("UICorner") and not string.find(parent.Name, "Dot$") then
			look(object, { CornerRadius = UDim.new() })
		elseif object:IsA("UISizeConstraint") and string.lower(object.Name) == "uisizeconstraint" then
			look(object, { MaxSize = Vector2.new(math.huge, math.huge) })
		elseif object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
			local typed = object:FindFirstAncestor("InputGroup") ~= nil
			if not string.find(object.FontFace.Family, "Icons") then
				keep(object, "FontFace", function()
					return if parent.Name == "ChannelTab" and not isOpen(parent) then PLAIN else BOLD
				end)
			end
			if typed then
				look(object, { TextColor3 = BLACK })
			end
			if object:IsA("TextBox") and typed then
				look(object, { PlaceholderColor3 = BLACK })
				keep(object, "TextTransparency", function(now)
					return math.max(now, 0.5)
				end)
			elseif object:FindFirstAncestor("TextMessage") then
				keep(object, "Text", Chat.Bracket)
			end
		end
	end
	local function dressBubble(object: any)
		local parent = object.Parent
		if not parent then
			return
		end
		look(object, BUBBLES[object.Name] or BUBBLES[`{parent.Name}/{object.Name}`] or {})
		if parent.Name == "BubbleChatList" and object:IsA("Frame") then
			keep(object, "Size", function(now)
				return now + FIT
			end)
		end
	end
	local function watch(root: any, run: (any) -> ())
		for _, object in root:GetDescendants() do
			run(object)
		end
		table.insert(watching, (root.DescendantAdded:Connect(run)))
		table.insert(watching, (root.DescendantRemoving:Connect(function(object)
			restore(object)
			if object.Name == "Highlight" then
				task.defer(paint) -- once it is gone
			end
		end)))
	end
	local function leave()
		for _, connection in watching do
			connection:Disconnect()
		end
		table.clear(watching)
		if square then
			square:Destroy()
		end
		for object in table.clone(kept) do
			restore(object)
		end
	end

	return {
		Update = function() -- Roblox makes it late, and can make a new one
			local gui: any = CoreGui:FindFirstChild("ExperienceChat")
			local app = gui and gui:FindFirstChild("appLayout")
			if app == current then
				return
			end
			leave()
			current = app
			if not app then
				return
			end
			for class, looks in CONFIGS do
				local config = TextChatService:FindFirstChildOfClass(class)
				if config then
					look(config, looks)
				end
			end
			keep(app, "Position", function()
				return UDim2.fromOffset(0, top - GuiService:GetGuiInset().Y)
			end)
			keep(app, "Size", function() -- a phone, a tablet, a computer
				local wide = gui.AbsoluteSize.X
				local size = if wide <= 640 then Vector2.new(0.5, 0.5) elseif wide <= 1024 then Vector2.new(0.4, 0.3) else Vector2.new(0.3, 0.25)
				return UDim2.new(size.X, 0, size.Y, -2)
			end)
			watch(app, dress)
			local bubbles = gui:FindFirstChild("bubbleChat")
			if bubbles then
				watch(bubbles, dressBubble)
			end
		end,
		Destroy = leave,
	}
end

return Chat
end)()

local Leaderboard = (function()
-- The old list of the players with their scores: at the right on a PC, in the middle on the Xbox.
local Players = game:GetService("Players")
local StarterGui: any = game:GetService("StarterGui")
local Teams = game:GetService("Teams")
local UserInputService = game:GetService("UserInputService")


local Leaderboard = {}

local DARK = Color3.fromRGB(31, 31, 31)
local TEXT, STROKE = Color3.new(1, 1, 243 / 255), Color3.fromRGB(34, 34, 34)
local CHOSEN = Color3.new(0, 1, 1)
local MOST = 4 -- scores
local ADMINS = 1200769 -- Roblox's group for its staff

type Stat = { name: string, primary: boolean, priority: number, order: number }
type Entry = { player: Player, values: { [string]: any } }
type Group = { team: Team?, entries: { Entry }, sums: { [string]: number } }
type Board = { stats: { string }, groups: { Group } }

local function valueOf(object: any): any
	if object:IsA("StringValue") or object:IsA("IntValue") or object:IsA("NumberValue") then
		local value = object.Value
		return if value == value then value else nil -- NaN can't be sorted
	elseif object:IsA("BoolValue") then
		return if object.Value then 1 else 0
	elseif object:IsA("IntConstrainedValue") or object:IsA("DoubleConstrainedValue") then
		return object.ConstrainedValue
	end
	return nil
end
-- "1234567" is "1,234,567". Cut off after 12 characters, where thin ones count half
function Leaderboard.Format(value: any): string
	local text = tostring(value)
	local minus, whole, rest = string.match(text, "^(%-?)(%d+)(%.?%d*)$")
	if whole then
		local grouped = string.gsub(string.reverse((string.gsub(string.reverse(whole), "%d%d%d", "%0,"))), "^,", "")
		text = `{minus}{grouped}{rest}`
	end
	local thin = #string.gsub(text, "[^%[iIl%.,']", "")
	return if #text - thin // 2 <= 12 then text else `{string.sub(text, 1, 9)}...`
end
-- Who is here, with which scores, in the order of the list. In teams if the game has some
function Leaderboard.Read(): Board
	local found: { [string]: Stat } = {}
	local stats: { Stat } = {}
	local entries: { Entry } = {}
	for _, player in Players:GetPlayers() do
		local entry = { player = player, values = {} }
		table.insert(entries, entry)
		local scores = player:FindFirstChild("leaderstats")
		for _, object in if scores then scores:GetChildren() else {} do
			local value = valueOf(object)
			if value ~= nil then
				local stat = found[object.Name]
				if not stat and #stats < MOST then
					local priority = object:FindFirstChild("Priority")
					local new: Stat = {
						name = object.Name, order = #stats, primary = object:FindFirstChild("IsPrimary") ~= nil,
						priority = if priority and priority:IsA("NumberValue") then priority.Value else 0,
					}
					found[object.Name], stat = new, new
					table.insert(stats, new)
				end
				if stat then
					entry.values[object.Name] = value
				end
			end
		end
	end
	table.sort(stats, function(a: Stat, b: Stat): boolean
		if a.primary ~= b.primary then
			return a.primary
		end
		return if a.priority ~= b.priority then a.priority < b.priority else a.order < b.order
	end)
	local first = if stats[1] then stats[1].name else ""
	table.sort(entries, function(a: Entry, b: Entry): boolean
		local x: any, y: any = a.values[first], b.values[first]
		if x == y then
			return string.upper(a.player.Name) < string.upper(b.player.Name)
		elseif x == nil or y == nil then
			return y == nil
		elseif type(x) ~= type(y) then
			return type(x) == "number"
		end
		return x > y
	end)
	local groups: { Group } = {}
	local of: { [Team]: Group } = {}
	for _, team in Teams:GetTeams() do
		of[team] = { team = team, entries = {}, sums = {} }
		table.insert(groups, of[team])
	end
	local neutral: Group = { team = nil, entries = {}, sums = {} }
	for _, entry in entries do
		local team = entry.player.Team
		local group = team and of[team] or neutral
		table.insert(group.entries, entry)
		for name, value in entry.values do
			if type(value) == "number" then
				group.sums[name] = (group.sums[name] or 0) + value
			end
		end
	end
	if #neutral.entries > 0 then
		table.insert(groups, neutral)
	end
	local names: { string } = {}
	for _, stat in stats do
		table.insert(names, stat.name)
	end
	return { stats = names, groups = groups }
end

local function isPlayer(key: any): boolean
	return typeof(key) == "Instance" and (key :: any):IsA("Player")
end

type Row = { frame: any, name: any, back: any, cells: { [string]: any } }
type List = { Update: (board: Board) -> (), Show: (on: boolean) -> (), Focus: (on: boolean) -> (), Back: () -> boolean, Destroy: () -> () }

-- act: runs what was chosen for a player, once nothing of this has the gamepad any more. report: what "Report Abuse" does
function Leaderboard.New(root: Frame, xbox: boolean, act: (run: () -> ()) -> (), report: () -> ()): List
	local WIDE, SCORE = if xbox then 350 else 170, if xbox then 250 else 75
	local TALL, TEAM = if xbox then 80 else 24, if xbox then 32 else 18
	local GAP, PAD, SIZE = if xbox then 5 else 2, if xbox then 10 else 0, if xbox then 32 else 14
	local HEAD = if xbox then TALL + GAP else 0 -- on the Xbox, one's own row stays at the top
	local BACK, SEEN = if xbox then Color3.fromRGB(60, 60, 60) else DARK, if xbox then 0.25 else 0.5
	local ICON = if xbox then 64 else 16
	local POPUP, ENTRY = if xbox then 350 else 150, if xbox then 60 else 24 -- the Xbox had none: this one is ours
	local me = Players.LocalPlayer :: Player

	local box = Kit.New("Frame", root, { Name = "Leaderboard", Visible = false })
	Kit.Trap(box)
	local list = Kit.New("ScrollingFrame", box, {
		Name = "List", Position = UDim2.fromOffset(0, HEAD), CanvasSize = UDim2.new(), Selectable = false, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y,
		TopImage = Kit.Picture("scroll-top.png"), MidImage = Kit.Picture("scroll-middle.png"), BottomImage = Kit.Picture("scroll-bottom.png"),
	})
	local popups = Kit.New("Frame", box, { Name = "Popups", Position = UDim2.fromOffset(-POPUP - GAP, 0), Size = UDim2.new(0, POPUP, 1.5, 0), ClipsDescendants = true })
	local rows: { [any]: Row } = {} -- by player, team, "Neutral" or "Top"
	local friends: { [Player]: Enum.FriendStatus } = {}
	local connections: { RBXScriptConnection } = {}
	local destroyed = false
	local focused = false -- the gamepad is in it
	local chosen: Player? = nil
	local popup: any = nil

	local function shadow(parent: Instance)
		if xbox then
			Kit.New("ImageLabel", parent, {
				Name = "Shadow", Position = UDim2.fromOffset(-5, 0), Size = UDim2.new(1, 10, 1, 5), ZIndex = -1,
				Image = Kit.Picture("PlayerList/TileShadowMissingTop.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(6, 6, 9, 9),
			})
		end
	end
	local function words(parent: Instance, props: { [string]: any }): any
		local new = Kit.New("TextLabel", parent, props)
		new.TextSize, new.TextColor3 = SIZE, TEXT
		new.TextStrokeColor3, new.TextStrokeTransparency = STROKE, if xbox then 1 else 0.75
		return new
	end
	local function icon(parent: Instance, name: string, x: number): any
		return Kit.New("ImageLabel", parent, { Name = name, Position = UDim2.new(0.01, x, 0.5, -ICON / 2), Size = UDim2.fromOffset(ICON, ICON) })
	end

	local function deselect()
		local was, row = popup, if chosen then rows[chosen] else nil
		chosen, popup = nil, nil
		if focused and row then
			Kit.Select(row.back)
		end
		list.ScrollingEnabled = true
		if was then
			Kit.Tween(was, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, { Position = UDim2.new(1, 1, 0, was.Position.Y.Offset) }).Completed:Once(function()
				was:Destroy()
			end)
		end
	end
	local function paint()
		for key, row in rows do
			if isPlayer(key) then
				local color = if key == chosen then CHOSEN else BACK
				row.back.BackgroundColor3 = color
				for _, cell in row.cells do
					cell.BackgroundColor3 = color
				end
			end
		end
	end
	-- Roblox asks before it does any of these
	local function prompt(name: string, player: Player)
		pcall(function()
			StarterGui:SetCore(name, player)
		end)
	end
	local function choose(player: Player)
		local again = chosen == player
		deselect()
		if player ~= me and not again then
			chosen = player
			list.ScrollingEnabled = false
			local blocked = false
			pcall(function()
				blocked = table.find(StarterGui:GetCore("GetBlockedUserIds"), player.UserId) ~= nil
			end)
			local status = friends[player]
			local entries: { { string | (() -> ()) } } = {}
			if not blocked and status == Enum.FriendStatus.Friend then
				table.insert(entries, { "Unfriend Player", function()
					prompt("PromptUnfriend", player)
				end })
			elseif not blocked then
				local text = if status == Enum.FriendStatus.FriendRequestReceived then "Accept Friend Request" else "Send Friend Request"
				table.insert(entries, { text, function()
					prompt("PromptSendFriendRequest", player)
				end })
			end
			table.insert(entries, { if blocked then "Unblock Player" else "Block Player", function()
				prompt(if blocked then "PromptUnblockPlayer" else "PromptBlockPlayer", player)
			end })
			table.insert(entries, { "Report Abuse", report })
			local y = rows[player].frame.Position.Y.Offset - list.CanvasPosition.Y + HEAD
			local tall = #entries * (ENTRY + GAP) - GAP
			if xbox then
				y = math.max(math.min(y, HEAD + list.Size.Y.Offset - tall), 0)
			end
			popup = Kit.New("Frame", popups, { Name = "Popup", Position = UDim2.new(1, 1, 0, y), Size = UDim2.new(1, 0, 0, tall) })
			Kit.Trap(popup)
			for index, entry in entries do
				local new = Kit.New("TextButton", popup, {
					Name = entry[1], Text = entry[1], Position = UDim2.fromOffset(0, (index - 1) * (ENTRY + GAP)), Size = UDim2.new(1, 0, 0, ENTRY), AutoButtonColor = true,
					BackgroundColor3 = BACK, BackgroundTransparency = SEEN, TextSize = SIZE, TextColor3 = TEXT, TextStrokeColor3 = STROKE, TextStrokeTransparency = if xbox then 1 else 0.75,
				})
				new.Activated:Connect(function()
					deselect()
					paint()
					act(entry[2] :: () -> ())
				end)
				if focused and index == 1 then
					Kit.Select(new)
				end
			end
			Kit.Tween(popup, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, { Position = UDim2.fromOffset(0, y) })
		end
		paint()
	end

	local function showFriend(player: Player)
		local row, status = rows[player], friends[player]
		if not row or xbox then
			return
		end
		local name = if status == Enum.FriendStatus.Friend then "icon_friends_16.png"
			elseif status == Enum.FriendStatus.FriendRequestSent then "icon_friendrequestsent_16.png"
			elseif status == Enum.FriendStatus.FriendRequestReceived then "icon_friendrequestrecieved-16.png"
			else nil
		local label = row.back:FindFirstChild("Social") or icon(row.back, "Social", 19)
		label.Visible, label.Image = name ~= nil, if name then Kit.Picture(name) else ""
		local x = if name then 37 else 19
		row.name.Position, row.name.Size = UDim2.new(0.01, x, 0, 0), UDim2.new(-0.01, WIDE - x, 1, 0)
	end
	local function newRow(key: any, title: string, tall: number, color: Color3, top: boolean): Row
		local frame = Kit.New("Frame", if top then box else list, { Name = title, Size = UDim2.new(1, -PAD * 2, 0, tall) })
		local back = Kit.New("TextButton", frame, { Name = "Back", Size = UDim2.new(0, WIDE, 1, 0), BackgroundColor3 = color, BackgroundTransparency = if top then 0 else SEEN, Selectable = not top and isPlayer(key) })
		shadow(back)
		local x = 1
		local player: Player? = if top then me elseif isPlayer(key) then key else nil
		if player then
			local who = player
			local badge = icon(back, "Badge", x)
			back.Activated:Connect(function()
				choose(who)
			end)
			x += ICON + 2
			if xbox then
				badge.Image = `rbxthumb://type=Avatar&id={who.UserId}&w=100&h=100`
			end
			task.defer(function() -- these ask Roblox's servers. Once the row is there
				local mark = ""
				pcall(function()
					local group = game.CreatorType == Enum.CreatorType.Group
					if (group and (who :: any):GetRankInGroup(game.CreatorId) == 255) or (not group and who.UserId == game.CreatorId) then
						mark = Kit.Picture("icon_placeowner.png")
					end
					if (who :: any):IsInGroup(ADMINS) then
						mark = Kit.Picture("icon_admin-16.png")
					end
				end)
				if not xbox then
					badge.Image = mark
				end
				local ok, status = pcall(function()
					return (me :: any):GetFriendStatus(who)
				end)
				if ok and who ~= me and not friends[who] then
					friends[who] = status
					showFriend(who)
				end
			end)
		end
		local name = words(back, {
			Name = "PlayerName", Text = title, Position = UDim2.new(0.01, x, 0, 0), Size = UDim2.new(-0.01, WIDE - x, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true, Font = if top then Kit.Bold else Enum.Font.SourceSans,
		})
		local row: Row = { frame = frame, name = name, back = back, cells = {} }
		rows[key] = row
		return row
	end

	local self = {}
	function self.Update(board: Board)
		if destroyed then
			return
		end
		local used: { [any]: boolean } = {}
		local across = WIDE + #board.stats * (SCORE + GAP)
		-- Its place, and its scores
		local function set(key: any, title: string, tall: number, color: Color3, y: number, values: { [string]: any }, kind: string)
			used[key] = true
			local row = rows[key] or newRow(key, title, tall, color, kind == "top")
			row.frame.Position = UDim2.fromOffset(PAD, y)
			if kind == "team" then
				row.name.Text, row.back.BackgroundColor3 = title, color
			end
			for name, cell in row.cells do
				if not table.find(board.stats, name) then
					cell:Destroy()
					row.cells[name] = nil
				end
			end
			for index, name in board.stats do
				local cell = row.cells[name]
				if not cell then
					cell = Kit.New("Frame", row.frame, { Name = name, BackgroundTransparency = if kind == "top" then 0 else SEEN })
					shadow(cell)
					local top = kind == "top"
					words(cell, {
						Name = "Score", Font = if kind == "player" then Enum.Font.SourceSans else Kit.Bold,
						Position = UDim2.fromScale(0, if top then 0.5 else 0), Size = UDim2.fromScale(1, if top then 0.5 else 1),
					})
					if top then
						words(cell, { Name = "Title", Text = name, Size = UDim2.fromScale(1, 0.5), ClipsDescendants = true })
					end
					row.cells[name] = cell
				end
				cell.BackgroundColor3 = if key == chosen then CHOSEN else color
				cell.Position, cell.Size = UDim2.fromOffset(WIDE + GAP + (index - 1) * (SCORE + GAP), 0), UDim2.new(0, SCORE, 1, 0)
				cell.Score.Text = if values[name] == nil then "" else Leaderboard.Format(values[name])
			end
		end
		local y = 0
		local teams = #board.groups > 1 or (board.groups[1] and board.groups[1].team ~= nil)
		for _, group in board.groups do
			if teams then
				local team = group.team
				set(team or "Neutral", if team then team.Name else "Neutral", TEAM, if team then team.TeamColor.Color else BrickColor.new("White").Color, y, group.sums, "team")
				y += TEAM + GAP
			end
			for _, entry in group.entries do
				set(entry.player, entry.player.Name, TALL, BACK, y, entry.values, "player")
				y += TALL + GAP
				if xbox and entry.player == me then
					set("Top", me.Name, TALL, Color3.fromRGB(25, 25, 25), 0, entry.values, "top")
				end
			end
		end
		for key, row in rows do
			if not used[key] then
				if key == chosen then
					deselect()
				end
				friends[key] = nil
				row.frame:Destroy()
				rows[key] = nil
			end
		end
		if xbox then
			across += PAD * 2
			box.Position, box.Size = UDim2.new(0.5, -across / 2, 0, 110), UDim2.new(0, across, 0.8, 0)
		else
			box.Position, box.Size = UDim2.new(1, -across, 0, 2), UDim2.new(0, across, 0.5, 0)
		end
		list.CanvasSize = UDim2.fromOffset(0, y)
		-- As tall as what is in it, but not more than the box
		list.Size = UDim2.new(1, 0, 0, math.min(y, (root.AbsoluteSize.Y / (root:GetAttribute("Scale") :: number)) * (if xbox then 0.8 else 0.5) - HEAD))
	end
	function self.Show(on: boolean)
		if box.Visible == on then
			return
		end
		box.Visible = on
		if not on then
			self.Focus(false)
			deselect()
			paint()
		end
	end
	function self.Focus(on: boolean)
		local at = Kit.Selected()
		local inside = at ~= nil and at:IsDescendantOf(box)
		focused = on
		if on and not inside then -- also when who had it has left
			local first: any = nil
			for key, row in rows do
				if isPlayer(key) and (not first or row.frame.Position.Y.Offset < first.frame.Position.Y.Offset) then
					first = row
				end
			end
			Kit.Select(if first then first.back else nil)
		elseif not on and inside then
			Kit.Select(nil)
		end
	end
	function self.Back(): boolean -- from the popup
		local was = chosen ~= nil
		deselect()
		paint()
		return was
	end
	function self.Destroy()
		destroyed = true
		self.Show(false)
		for _, connection in connections do
			connection:Disconnect()
		end
		box:Destroy()
	end

	pcall(function()
		local changed: any = (me :: any).FriendStatusChanged
		table.insert(connections, (changed:Connect(function(player: Player, status: Enum.FriendStatus)
			friends[player] = status
			showFriend(player)
		end)))
	end)
	table.insert(connections, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and chosen and input.UserInputType == Enum.UserInputType.MouseButton1 then
			deselect()
			paint()
		end
	end))
	return self
end

return Leaderboard
end)()

local Lower = (function()
-- Moves what the game has behind the old top bar, or the Xbox's corner, below it. An experiment: what is right under that doesn't make room.
local Players = game:GetService("Players")

local Lower = {}

type Lower = {
	Update: (on: boolean) -> (), -- again and again: games make new things all the time
	Destroy: () -> (),
}

-- whole: as large as the screen
function Lower.New(bar: GuiObject, whole: GuiObject): Lower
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
		local low = bar.AbsolutePosition
		local high = low + bar.AbsoluteSize
		local top, tall = whole.AbsolutePosition.Y, whole.AbsoluteSize.Y / 2
		-- A frame that only holds others can be as wide as the screen, with nothing in it there
		local function behind(object: GuiObject): boolean
			local from = object.AbsolutePosition
			local to = from + object.AbsoluteSize
			if from.X >= high.X or to.X <= low.X or from.Y >= high.Y or to.Y <= low.Y then
				return false
			elseif not object:IsA("Frame") or object.BackgroundTransparency < 1 then
				return true
			end
			for _, child in object:GetChildren() do
				if child:IsA("GuiObject") and child.Visible and behind(child) then
					return true
				end
			end
			return false
		end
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
					local y = child.AbsolutePosition.Y
					if child.AbsoluteSize.Y > tall then
						if child:IsA("Frame") and child.BackgroundTransparency >= 1 then -- only holds others. Else a window, or what is behind all
							walk(child, scale)
						end
					elseif not laid and behind(child) then
						if rested[child] == y and scale > 0 then
							local from = child.Position
							child.Position = from + UDim2.fromOffset(0, math.ceil((high.Y - math.min(top, y)) / scale))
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
end)()

local Cursor = (function()
-- Shows and frees the mouse while the menu is open, also in games that hide it or lock it to the middle. With a gamepad
-- it hides the cursor instead: that is a dot in the middle then.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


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
end)()

local Hub = (function()
-- Roblox's old menu in the game: settings, help, the players, leaving and resetting.
local CaptureService: any = game:GetService("CaptureService")
local GuiService: any = game:GetService("GuiService")
local LocalizationService: any = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local SoundService: any = game:GetService("SoundService")
local StarterGui: any = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


local Hub = {}

local BLUE, GRAY = Color3.fromRGB(0, 162, 255), Color3.fromRGB(78, 84, 96)
local HIDDEN = UDim2.new(0, 0, -1, -36)
local STICK = 0.8 -- how far the stick has to go
local REPEAT = 0.2 -- seconds between the steps of a slider that goes on
local RATES = { -1, 60, 120, 144, 160, 165, 180, 200, 240 } -- frames a second. -1: Roblox's default
local SETTLE = 0.5 -- seconds until a device is used: one goes past others to get to it
local CAMERA = "{DefaultDeviceGuid}" -- the one that Windows says
local OWN = "This part of the old menu can't work any more. Roblox's own menu has it. You can always open that one with Shift + Escape."

type Host = {
	root: Frame,
	xbox: boolean,
	height: () -> number, -- of the root, in the old menu's pixels
	own: () -> (), -- opens Roblox's own menu
	today: () -> boolean, -- whether the settings have the options of that one, too
	talks: () -> boolean, -- the user is in the game's voice chat
	keep: (gamepad: number) -> (), -- remembers that sensitivity
	changed: (open: boolean) -> (),
}
type Hub = { Open: (page: string?) -> (), Close: () -> (), Back: () -> (), IsOpen: () -> boolean, Destroy: () -> () }

type Page = { frame: any, tall: number, first: GuiObject? }
type Tab = { name: string, icon: string, size: Vector2, x: number, wide: number, build: (page: Page) -> () }

-- What the keyboard does: each column of the help, from top to bottom
local HELP: { { { string } } } = {
	{ { "Character Movement" }, { "Move Forward", "W/Up Arrow" }, { "Move Backward", "S/Down Arrow" }, { "Move Left", "A/Left Arrow" }, { "Move Right", "D/Right Arrow" }, { "Jump", "Space" },
		{ "Camera Movement" }, { "Rotate", "Right Mouse Button" }, { "Zoom In/Out", "Mouse Wheel" }, { "Zoom In", "I" }, { "Zoom Out", "O" } },
	{ { "Accessories" }, { "Equip Tools", "1,2,3..." }, { "Unequip Tools", "1,2,3..." }, { "Drop Tool", "Backspace" }, { "Use Tool", "Left Mouse Button" }, { "Drop Hats", "+" },
		{ "Menu Items" }, { "ROBLOX Menu", "ESC" }, { "Backpack", "~" }, { "Playerlist", "TAB" }, { "Chat", "/" } },
	{ { "Misc" }, { "Screenshot", "Print Screen" }, { "Record Video", "F12" }, { "Dev Console", "F9" }, { "Mouselock", "Shift" }, { "Graphics Level", "F10" }, { "Fullscreen", "F11" } },
}
-- And the gamepad: where the words are beside its picture, on a PC and on the Xbox (scale and pixels across, scale down)
local PADS: { { any } } = {
	{ "Switch Tool", -0.01, 0, 0, 50, 0 }, { "Game Menu Toggle", -0.11, 0, 0, -38, 0.15 }, { "Move", -0.08, 0, 0, -80, 0.31 }, { "Menu Navigation", -0.125, 0, 0, -50, 0.46 },
	{ "Use Tool", 0.96, 0, 0.96, 0, 0 }, { "ROBLOX Menu", 0.9, 0, 0.96, 0, 0.15 }, { "Back", 1.01, 0, 0.96, 0, 0.31 }, { "Jump", 0.91, 0, 0.96, 0, 0.46 },
	{ "Rotate Camera", 0.91, 0, 1, 0, 0.62 }, { "Camera Zoom", 0.91, 0, 1, 0, 0.77 },
}

-- The mouse setting for a step of its slider, and back: 0 is 0.2, 4 is 1, 10 is 4
function Hub.MouseOf(step: number): number
	return 0.03 * step ^ 2 + 0.08 * step + 0.2
end
function Hub.StepOf(sensitivity: number): number
	return math.clamp(math.floor(2 / 3 * (math.sqrt(math.max(75 * sensitivity - 11, 4)) - 2) + 1e-4), 1, 10)
end
-- The engine's level for a step of the graphics slider
function Hub.LevelOf(step: number, most: number): number
	local level = if step <= 1 then 1 else math.floor((most - 1) * step / 10)
	return if level == 20 then 21 else level
end

local function gamepad(input: Enum.UserInputType): boolean
	return string.sub(input.Name, 1, 7) == "Gamepad"
end

function Hub.New(host: Host): Hub
	local xbox = host.xbox
	local BIG, BAR, WIDE = if xbox then 36 else 24, if xbox then 100 else 60, if xbox then 1200 else 800
	local me = Players.LocalPlayer :: Player
	local settings_: any = (UserSettings() :: any):GetService("UserGameSettings")
	local clip = Kit.New("Frame", host.root, { Name = "Hub", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 5 })
	local holdCursor = Cursor.New() -- in first person the mouse is locked
	local open, asking = false, false -- asking: whether to leave or reset
	local connections: { RBXScriptConnection } = {} -- while it is open
	local steps: { [GuiObject]: { step: (by: number) -> (), goesOn: boolean } } = {} -- what left and right change
	local held: { step: (by: number) -> (), by: number, at: number }? = nil
	local shield: any, bar: any, view: any, foot: any
	local pages: { [string]: Page } = {}
	local heads: { [string]: any } = {}
	local tabs: { Tab } = {}
	local current: string? = nil
	local before: string? = nil -- where Back goes from the question
	local close: () -> ()
	local self: Hub

	local function on(signal: any, run: (...any) -> ())
		table.insert(connections, (signal:Connect(run)))
	end

	-- --- rows of the settings ---
	local function row(page: Page, name: string, class: string?): any
		local tall = if xbox then 90 else 50
		local new = Kit.New(class or "Frame", page.frame, { Name = name, Position = UDim2.fromOffset(0, page.tall), Size = UDim2.new(1, 0, 0, tall) })
		Kit.New("TextLabel", new, { Name = "Label", Text = name, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, 200, 1, 0), Font = Kit.Bold, TextSize = BIG, TextXAlignment = Enum.TextXAlignment.Left })
		page.tall += tall
		return new
	end
	-- The part at the right that has the focus, with its arrows
	local function control(page: Page, line: any, goesOn: boolean, step: (by: number) -> (), lit: (on: boolean) -> ()): (any, any, any)
		local new = Kit.New("ImageButton", line, { Name = "Control", Position = UDim2.new(1, -502, 0.5, -25), Size = UDim2.fromOffset(502, 50) })
		Kit.Plain(new)
		new.NextSelectionLeft, new.NextSelectionRight = new, new
		steps[new] = { step = step, goesOn = goesOn }
		page.first = page.first or new
		line.MouseEnter:Connect(function()
			if new.Selectable then
				Kit.Select(new)
			end
		end)
		new.SelectionGained:Connect(function()
			line.BackgroundTransparency = 0.5
			lit(true)
		end)
		new.SelectionLost:Connect(function()
			line.BackgroundTransparency = 1
			lit(false)
		end)
		local function arrow(name: string, x: UDim, imageX: UDim, by: number): any
			local one = Kit.New("ImageButton", new, { Name = name, Position = UDim2.new(x, UDim.new(0.5, -25)), Size = UDim2.fromOffset(50, 50), Selectable = false, ZIndex = 2 })
			Kit.New("ImageLabel", one, { Name = "Image", Image = Kit.Picture(`Settings/Slider/{name}.png`), Position = UDim2.new(imageX, UDim.new(0.5, -15)), Size = UDim2.fromOffset(18, 30) })
			one.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 and new.Selectable then
					step(by)
					held = if goesOn then { step = step, by = by, at = os.clock() + REPEAT } else nil
				end
			end)
			return one
		end
		return new, arrow("Left", UDim.new(), UDim.new(1, -24), -1), arrow("Right", UDim.new(1, -50), UDim.new(0, 6), 1)
	end
	local function selector(page: Page, name: string, choices: { string }, start: number, changed: (index: number) -> ()): any
		local line = row(page, name)
		local index = start
		local shown: any
		local new: any
		local function label(text: string, x: number, faint: number): any
			return Kit.New("TextLabel", new, { Name = "Choice", Text = text, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -120, 1, 0), TextSize = BIG, TextTransparency = faint, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local function step(by: number)
			index = (index + by - 1) % #choices + 1
			local old = shown
			old.Name = "Old"
			Kit.Tween(old, 0.135, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(-by * 180 + (if by > 0 then 95 else 0), 0), TextTransparency = 1 }).Completed:Once(function()
				old:Destroy()
			end)
			shown = label(choices[index], by * 180 + (if by < 0 then 95 else 0), 1)
			Kit.Tween(shown, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromOffset(60, 0), TextTransparency = 0 })
			changed(index)
		end
		new = control(page, line, false, step, function(lit)
			shown.TextTransparency = if lit then 0 else 0.5
		end)
		shown = label(choices[index], 60, 0.5)
		new.Activated:Connect(function()
			step(1)
		end)
		return new
	end
	-- Ten blocks. Returns its row, and what switches it on and off
	local function slider(page: Page, name: string, start: number, least: number, changed: (value: number) -> ()): (any, (on: boolean) -> ())
		local line = row(page, name, "CanvasGroup")
		local value = math.clamp(start, least, 10)
		local blocks: { any } = {}
		local enabled, focused = true, false
		local new: any, left: any, right: any
		local function show()
			left.Visible, right.Visible = value > least, value < 10
			for index, block in blocks do
				local lit = enabled and index <= value
				local faint = if focused then 0 else 0.36
				if index == 1 or index == 10 then
					block.Image = Kit.Picture(`Settings/Slider/{if lit then "Selected" else ""}Bar{if index == 1 then "Left" else "Right"}.png`)
					block.ImageTransparency = faint
				else
					block.BackgroundColor3, block.BackgroundTransparency = if lit then BLUE else GRAY, faint
				end
			end
		end
		local function set(to: number)
			to = math.clamp(to, least, 10)
			if enabled and to ~= value then
				value = to
				show()
				changed(value)
			end
		end
		new, left, right = control(page, line, true, function(by)
			set(value + by)
		end, function(lit)
			focused = lit
			show()
		end)
		for index = 1, 10 do
			local block = Kit.New("ImageButton", new, {
				Name = `Step{index}`, Position = UDim2.new(0, 58 + (index - 1) * 39, 0.5, -12), Size = UDim2.fromOffset(35, 24), Selectable = false,
				ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(3, 3, 32, 21),
			})
			blocks[index] = block
			block.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
					return
				end
				set(index)
				local moved: RBXScriptConnection, ended: RBXScriptConnection
				moved = UserInputService.InputChanged:Connect(function(now: InputObject)
					if now.UserInputType == Enum.UserInputType.MouseMovement then
						local across = (now.Position.X - blocks[1].AbsolutePosition.X) / math.max(blocks[2].AbsolutePosition.X - blocks[1].AbsolutePosition.X, 1)
						set(math.floor(across) + 1)
					end
				end)
				ended = UserInputService.InputEnded:Connect(function(now: InputObject)
					if now.UserInputType == Enum.UserInputType.MouseButton1 then
						moved:Disconnect()
						ended:Disconnect()
					end
				end)
				table.insert(connections, moved)
				table.insert(connections, ended)
			end)
		end
		show()
		return line, function(to: boolean)
			enabled, new.Selectable = to, to
			line.GroupTransparency = if to then 0 else 0.8
			show()
		end
	end

	-- --- the pages ---
	local function choicesOf(kind: any, names: { [string]: string }, now: any): ({ string }, { any }, number)
		local words: { string }, items: { any }, at = {}, kind:GetEnumItems(), 1
		for index, item in items do
			words[index] = names[item.Name] or item.Name
			if item == now then
				at = index
			end
		end
		return words, items, at
	end
	local function settingsPage(page: Page)
		local few = xbox and not host.today() -- it had less of them
		-- Or that the game doesn't let one choose
		local function choice(name: string, free: boolean, choices: { string }, start: number, changed: (index: number) -> ())
			local first = page.first
			local new = selector(page, name, choices, start, changed)
			if not free then
				new.Visible, new.Selectable = false, false
				page.first = first
				Kit.New("TextLabel", new.Parent, { Name = "Fixed", Text = "Set by Developer", Position = UDim2.new(1, -350, 0, 0), Size = UDim2.new(0, 200, 1, 0) })
			end
		end
		if UserInputService.MouseEnabled then
			choice("Shift Lock Switch", me.DevEnableMouseLock, { "On", "Off" }, if settings_.ControlMode == Enum.ControlMode.MouseLockSwitch then 1 else 2, function(index)
				settings_.ControlMode = if index == 1 then Enum.ControlMode.MouseLockSwitch else Enum.ControlMode.Classic
			end)
		end
		local cameras, camera, cameraAt = choicesOf(Enum.ComputerCameraMovementMode, { Default = "Default (Classic)" }, settings_.ComputerCameraMovementMode)
		choice("Camera Mode", me.DevComputerCameraMode == Enum.DevComputerCameraMovementMode.UserChoice, cameras, cameraAt, function(index)
			settings_.ComputerCameraMovementMode = camera[index]
		end)
		if not few then
			local moves, move, moveAt = choicesOf(Enum.ComputerMovementMode, { Default = "Default (Keyboard)", KeyboardMouse = "Keyboard + Mouse", ClickToMove = "Click to Move" }, settings_.ComputerMovementMode)
			choice("Movement Mode", me.DevComputerMovementMode == Enum.DevComputerMovementMode.UserChoice, moves, moveAt, function(index)
				settings_.ComputerMovementMode = move[index]
			end)
		end
		if UserInputService.MouseEnabled then
			local was: number = settings_.MouseSensitivity
			pcall(function() -- the mouse goes by these two by now
				was = settings_.MouseSensitivityThirdPerson.X
			end)
			local start = Hub.StepOf(was)
			slider(page, "Mouse Sensitivity", start, 1, function(step)
				local to = if step == start then was else Hub.MouseOf(step) -- today's menu allows less than the least of this one
				settings_.MouseSensitivity = to
				pcall(function()
					settings_.MouseSensitivityFirstPerson, settings_.MouseSensitivityThirdPerson = Vector2.new(to, to), Vector2.new(to, to)
				end)
			end)
		end
		if UserInputService.GamepadEnabled then -- the old menu had none, as it couldn't be changed. 0.2 is what everybody starts with, and the least
			slider(page, "Gamepad Sensitivity", math.round(settings_.GamepadCameraSensitivity / 0.2), 1, function(step)
				settings_.GamepadCameraSensitivity = step * 0.2
				host.keep(step * 0.2)
			end)
		end
		local sound = Kit.New("Sound", shield, {
			Name = "Volume", SoundId = Files.Asset(if xbox then "ui/metalstone2.mp3" else "ui/uuhhh.mp3") or `rbxasset://sounds/{if xbox then "volume_slider" else "oof"}.ogg`,
		})
		slider(page, "Volume", math.floor(settings_.MasterVolume * 10 + 1e-4), 0, function(value)
			sound.Volume = value / 10
			sound:Play()
			settings_.MasterVolume = value / 10
		end)
		if few then
			return
		end
		selector(page, "Fullscreen", { "On", "Off" }, if settings_:InFullScreen() then 1 else 2, function()
			GuiService:ToggleFullscreen()
		end)
		local rendering: any = (settings() :: any).Rendering
		local saved = settings_.SavedQualityLevel
		local automatic = saved == Enum.SavedQualitySetting.Automatic
		local quality = if automatic then 5 else saved.Value
		local enable: (on: boolean) -> ()
		local function apply()
			settings_.SavedQualityLevel = quality
			rendering.QualityLevel = Hub.LevelOf(quality, rendering:GetMaxQualityLevel())
		end
		selector(page, "Graphics Mode", { "Automatic", "Manual" }, if automatic then 1 else 2, function(index)
			enable(index == 2)
			if index == 2 then
				apply()
			else
				settings_.SavedQualityLevel, rendering.QualityLevel = Enum.SavedQualitySetting.Automatic, Enum.QualityLevel.Automatic
			end
		end)
		local _, switch = slider(page, "Graphics Quality", quality, 1, function(value)
			quality = value
			apply()
		end)
		enable = switch
		enable(not automatic)
	end
	local function playersPage(page: Page)
		local list = Players:GetPlayers()
		table.sort(list, function(a: Player, b: Player): boolean
			return a.Name < b.Name
		end)
		page.tall = 20
		for _, player in list do
			local line = Kit.New("ImageLabel", page.frame, {
				Name = player.Name, Position = UDim2.fromOffset(0, page.tall), Size = UDim2.new(1, 0, 0, 60),
				Image = Kit.Picture("dialog_white.png"), ImageTransparency = 0.85, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(10, 10, 10, 10),
			})
			page.tall += 80
			line.MouseEnter:Connect(function()
				line.ImageTransparency = 0.65
			end)
			line.MouseLeave:Connect(function()
				line.ImageTransparency = 0.85
			end)
			Kit.New("ImageLabel", line, { Name = "Icon", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(36, 36), Image = `rbxthumb://type=Avatar&id={math.max(1, player.UserId)}&w=100&h=100` })
			Kit.New("TextLabel", line, { Name = "PlayerName", Text = player.Name, Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -270, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
			if player ~= me then
				local place, size = UDim2.new(1, -198, 0, 7), UDim2.fromOffset(182, 46)
				local ok, status = pcall(function()
					return (me :: any):GetFriendStatus(player)
				end)
				local text = if not ok then nil elseif status == Enum.FriendStatus.Friend then "Friend" elseif status == Enum.FriendStatus.FriendRequestSent then "Request Sent" else nil
				if text then
					Kit.New("TextLabel", line, { Name = "Status", Text = text, Position = place, Size = size })
				else
					local add = Kit.Button(line, "Add Friend", "Add Friend", size, place, false, function()
						if gamepad(UserInputService:GetLastInputType()) then
							close() -- the question needs the stick
						end
						pcall(function()
							StarterGui:SetCore("PromptSendFriendRequest", player) -- Roblox asks first
						end)
					end)
					page.first = page.first or add
				end
			end
		end
		page.tall -= 5
	end
	local function titled(page: Page, y: number, title: string, about: string)
		Kit.New("TextLabel", page.frame, { Name = "Title", Text = title, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, 0, 0, 36), Font = Kit.Bold, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Left })
		Kit.New("TextLabel", page.frame, {
			Name = "About", Text = about, Position = UDim2.fromOffset(10, y + 36), Size = UDim2.new(1, -20, 0, 70), TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local function ownButton(page: Page, y: number): any
		return Kit.Button(page.frame, "Own", "Open Roblox's Menu", UDim2.fromOffset(300, 44), UDim2.fromOffset(410, y), false, function()
			close()
			host.own()
		end)
	end
	-- What Roblox's menu of today has on top of the old settings, as far as a script can change it. What this Roblox doesn't know has no row
	local function todayPage(page: Page)
		local enums: any = Enum
		local vr = VRService.VREnabled
		local function try(read: () -> any): any
			local ok, value = pcall(read)
			return if ok then value else nil
		end
		local function now(key: string): any
			return try(function()
				return settings_[key]
			end)
		end
		local function pick(name: string, words: { string }, values: { any }, value: any, set: (value: any) -> ())
			selector(page, name, words, table.find(values, value) or 1, function(index)
				set(values[index])
			end)
		end
		local function onOff(name: string, key: string, on: any, off: any, words: { string }?, write: string?)
			local value = now(key)
			if value ~= nil then
				pick(name, words or { "On", "Off" }, { on, off }, if value == off then off else on, function(to)
					settings_[write or key] = to
				end)
			end
		end
		local function oneOf(name: string, key: string, kind: string, names: { [string]: string })
			local value = now(key)
			if value ~= nil then
				local words, items = choicesOf(enums[kind], names, value)
				pick(name, words, items, value, function(to)
					settings_[key] = to
				end)
			end
		end
		local function part(name: string, key: string, whole: number) -- of 10 blocks
			local value = now(key)
			if value ~= nil then
				slider(page, name, math.round(value / whole * 10), 0, function(to)
					settings_[key] = to / 10 * whole
				end)
			end
		end
		local function device(name: string, words: { string }, ids: { string }, id: string?, use: (id: string) -> ())
			local last: string? = nil
			if #words > 0 and #words == #ids then
				pick(name, words, ids, id, function(to)
					last = to
					task.delay(SETTLE, function()
						if last == to then
							use(to)
						end
					end)
				end)
			end
		end
		local function sound(name: string, kind: string)
			pcall(function()
				local names, ids, at = SoundService[`Get{kind}Devices`](SoundService)
				local words = table.clone(names)
				if ids[1] == "" then
					words[1] = `Default ({names[1]})`
				end
				device(name, words, ids, ids[at], function(id)
					SoundService[`Set{kind}Device`](SoundService, names[table.find(ids, id) :: number], id)
				end)
			end)
		end

		if host.talks() then
			part("Voice Chat Volume", "VoiceChatVolume", 2)
			sound("Input Device", "Input")
		end
		sound("Output Device", "Output")

		local translated = try(function()
			return LocalizationService:GetIsLoadingInternalTranslations()
		end)
		if translated ~= nil then
			pick("Automatic Translations", { "On", "Off" }, { true, false }, translated, function(to)
				LocalizationService:IsLoadingInternalTranslationsSettingChanged(to)
			end)
		end
		onOff("Chat Translation", "ChatTranslationEnabled", true, false)
		onOff("View Untranslated Chat", "ChatTranslationToggleEnabled", true, false)

		local scales = try(function()
			return GuiService:GetUIScaleOptions()
		end)
		if scales then
			local words, values = { "Automatic" }, { 0 }
			for index, value in scales.values do
				if scales.enabled[index] then
					table.insert(words, `{value}%`)
					table.insert(values, value)
				end
			end
			if #values > 1 then -- not in a small window
				pick("UI Scale", words, values, scales.savedHundredths, function(to)
					GuiService:SetUIScaleMultiplier(to)
				end)
			end
		end
		oneOf("Text Size", "PreferredTextSize", "PreferredTextSize", { Medium = "Default" })
		part("Background Transparency", "PreferredTransparency", 1)
		onOff("Performance Stats", "PerformanceStatsVisible", true, false)
		onOff("MicroProfiler", "OnScreenProfilerEnabled", true, false)
		onOff("Haptics", "HapticStrength", 1, 0)
		onOff("Reduce Motion", "ReducedMotion", true, false)
		if vr then
			oneOf("VR Comfort", "VRComfortSetting", "VRComfortSetting", {})
			-- These three count while that is "Custom". As in Roblox's menu, the options themselves are only written
			onOff("Custom: Vignette", "VignetteEnabled", true, false, nil, "VignetteEnabledCustomOption")
			onOff("Custom: Stepped Turning", "VRSmoothRotationEnabled", false, true, nil, "VRSmoothRotationEnabledCustomOption")
			onOff("Custom: Fixed Camera", "VRThirdPersonFollowCamEnabled", false, true, nil, "VRThirdPersonFollowCamEnabledCustomOption")
			oneOf("VR Safety Bubble", "VRSafetyBubbleMode", "VRSafetyBubbleMode", { NoOne = "No One", OnlyFriends = "Only Friends" })
		elseif now("FramerateCap") ~= nil then -- VR has no limit
			local words: { string } = {}
			for index, rate in RATES do
				words[index] = `{rate} FPS`
			end
			words[1] = `Default ({settings_:GetDefaultFramerateCap()} FPS)`
			pick("Maximum Frame Rate", words, RATES, now("FramerateCap"), function(to)
				settings_.FramerateCap = to
			end)
		end
		if vr or now("HasEverUsedVR") then
			local on = now("VREnabled")
			pick("VR", { if on then "On" else "On (restart pending)", if on then "Off (restart pending)" else "Off" }, { true, false }, on, function(to)
				settings_.VREnabled = to
			end)
		end

		if not vr and now("IsUsingCameraYInverted") then
			onOff("Camera Inverted", "CameraYInverted", true, false)
		end
		pcall(function()
			local words, ids = { "System Default" }, { CAMERA }
			for id, word in (game :: any):GetService("VideoCaptureService"):GetCameraDevices() do
				table.insert(words, word)
				table.insert(ids, id)
			end
			if #ids > 1 then
				device("Video Camera", words, ids, now("DefaultCameraID"), function(id)
					settings_.DefaultCameraID = id
				end)
			end
		end)
		if UserInputService.KeyboardEnabled then
			onOff("UI Navigation Toggle", "UiNavigationKeyBindEnabled", true, false)
		end
		onOff("People's Names", "PlayerNamesEnabled", true, false, { "Show", "Hide" })
		local function press(name: string, text: string, run: () -> ())
			local new = Kit.Button(row(page, name), "Press", text, UDim2.fromOffset(300, 44), UDim2.new(1, -401, 0.5, -22), false, function()
				close()
				run()
			end)
			page.first = page.first or new
		end
		press("Developer Console", "Open", function()
			pcall(function()
				StarterGui:SetCore("DevConsoleVisible", true)
			end)
		end)
		press("All Other Options", "Open Roblox's Menu", host.own)
	end
	local function reportPage(page: Page)
		titled(page, 20, "Report", OWN)
		page.first = ownButton(page, 126)
		page.tall = 180
	end
	local function recordPage(page: Page)
		titled(page, 20, "Screenshot", "By clicking the 'Take Screenshot' button, the menu will close and take a screenshot.")
		page.first = Kit.Button(page.frame, "Take Screenshot", "Take Screenshot", UDim2.fromOffset(300, 44), UDim2.fromOffset(410, 126), false, function()
			close()
			task.wait(0.6) -- it has moved out by then
			pcall(function()
				CaptureService:CaptureScreenshot(function(picture)
					CaptureService:PromptSaveCapturesToGallery({ picture }, function() end)
				end)
			end)
		end)
		titled(page, 200, "Video", OWN)
		ownButton(page, 306)
		page.tall = 400
	end
	local function helpPage(page: Page)
		local keys = Kit.New("Frame", page.frame, { Name = "Keys", Size = UDim2.fromScale(1, 1) })
		for column, lines in HELP do
			local y = 0
			for index, line in lines do
				local x, wide = (column - 1) / 3, 1 / 3
				if #line == 1 then -- a title
					y += if index > 1 then 50 else 0
					Kit.New("TextLabel", keys, { Name = line[1], Text = line[1], Position = UDim2.new(x, (column - 1) * 4 + 9, 0, y), Size = UDim2.new(wide, -13, 0, 30), Font = Kit.Bold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					y += 30
				else
					local box = Kit.New("Frame", keys, { Name = line[1], Position = UDim2.new(x, (column - 1) * 4, 0, y), Size = UDim2.new(wide, -4, 0, 42), BackgroundTransparency = 0.65 })
					Kit.New("TextLabel", box, { Name = "Action", Text = line[1], Position = UDim2.fromOffset(9, 0), Size = UDim2.new(0.4, -9, 1, 0), Font = Kit.Bold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					Kit.New("TextLabel", box, { Name = "Key", Text = line[2], Position = UDim2.new(0.5, -4, 0, 0), Size = UDim2.new(0.6, 0, 1, 0), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
					y += 44
				end
			end
		end
		local size = if xbox then Vector2.new(1334, 570) else Vector2.new(650, 239)
		local pad = Kit.New("ImageLabel", page.frame, {
			Name = "Gamepad", Image = Kit.Picture(`Settings/Help/{if xbox then "XboxController" else "GenericController"}.png`), ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.new(0.5, -size.X / 2 - (if xbox then 50 else 0), 0, 50), Size = UDim2.fromOffset(size.X, size.Y),
		})
		for _, one in PADS do
			Kit.New("TextLabel", pad, {
				Name = one[1], Text = one[1], Position = if xbox then UDim2.new(one[4], one[5], one[6], -18) else UDim2.new(one[2], one[3], one[6], -12),
				Size = UDim2.fromOffset(170, BIG), Font = Kit.Bold, TextSize = BIG, TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		local function which()
			local last = UserInputService:GetLastInputType()
			pad.Visible = gamepad(last) or (xbox and last == Enum.UserInputType.None)
			keys.Visible = not pad.Visible
		end
		which()
		on(UserInputService.LastInputTypeChanged, which)
		page.tall = 570 + (if xbox then 100 else 0)
	end
	-- Whether to leave or to reset
	local function question(text: string, yes: string, no: string, run: () -> ()): (page: Page) -> ()
		return function(page)
			local size = if xbox then UDim2.fromOffset(300, 80) else UDim2.fromOffset(200, 50)
			local label = Kit.New("TextLabel", page.frame, {
				Name = "Question", Text = text, Position = UDim2.fromOffset(0, if xbox then 100 else 0), Size = UDim2.new(1, 0, 0, 200), Font = Kit.Bold, TextSize = if xbox then 48 else 36, TextWrapped = true,
			})
			page.first = Kit.Button(label, yes, yes, size, UDim2.new(0.5, -size.X.Offset - 20, 1, -30), xbox, run)
			Kit.Button(label, no, no, size, UDim2.new(0.5, 20, 1, -30), xbox, function()
				self.Back()
			end)
			page.tall = 400
		end
	end
	local function leave()
		local ok = pcall(function()
			(game :: any):Shutdown()
		end)
		if not ok then
			me:Kick("You left the game.")
		end
	end
	local function reset()
		close()
		local allowed: any = true
		pcall(function()
			allowed = StarterGui:GetCore("ResetButtonCallback")
		end)
		if typeof(allowed) == "Instance" then
			(allowed :: any):Fire() -- the game does it in its own way
		elseif allowed ~= false then
			local body = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if body then
				body.Health = 0
			end
		end
	end
	local QUESTIONS: { [string]: (page: Page) -> () } = {
		Leave = question("Are you sure you want to leave the game?", "Leave", "Don't Leave", leave),
		Reset = question("Are you sure you want to reset your character?", "Reset", "Don't Reset", reset),
	}
	local big = if xbox then "@2x" else ""
	tabs = {
		{ name = "Players", icon = "PlayersTabIcon", size = Vector2.new(44, 37), x = 15, wide = 150, build = playersPage },
		{ name = "Settings", icon = `GameSettingsTab{big}`, size = if xbox then Vector2.new(90, 90) else Vector2.new(45, 45), x = if xbox then 0 else 15, wide = if xbox then 280 else 169, build = function(page)
			settingsPage(page)
			if host.today() then
				todayPage(page)
			end
		end },
		{ name = "Report", icon = "ReportAbuseTab", size = Vector2.new(36, 43), x = 20, wide = 150, build = reportPage },
		{ name = "Help", icon = `HelpTab{big}`, size = if xbox then Vector2.new(90, 90) else Vector2.new(44, 44), x = if xbox then 0 else 10, wide = if xbox then 210 else 130, build = helpPage },
		{ name = "Record", icon = "RecordTab", size = Vector2.new(41, 40), x = 5, wide = 130, build = recordPage },
	}
	if xbox then -- it had only these
		tabs = { tabs[2], tabs[4] }
	end

	-- --- moving around in it ---
	local function pageOf(name: string): Page
		local made: Page? = pages[name]
		if made then
			return made
		end
		local build: any = QUESTIONS[name]
		for _, tab in tabs do
			if tab.name == name then
				build = tab.build
			end
		end
		local new: Page = { frame = Kit.New("Frame", view, { Name = name, Size = UDim2.fromScale(1, 1) }), tall = 0, first = nil }
		pages[name] = new
		build(new)
		new.frame.Size = UDim2.new(1, 0, 0, new.tall)
		return new
	end
	local function show(name: string, direction: number?)
		local old = if current then pages[current] else nil
		if current == name then
			return
		end
		local page = pageOf(name)
		current = name
		asking = QUESTIONS[name] ~= nil
		bar.Visible, foot.Visible = not asking, not asking
		for other, head in heads do
			local faint = if other == name then 0 else 0.5
			head.Line.Visible, head.Icon.ImageTransparency, head.Icon.Title.TextTransparency = other == name, faint, faint
		end
		view.CanvasPosition, view.CanvasSize = Vector2.zero, UDim2.fromOffset(0, page.tall)
		view.ClipsDescendants = name ~= "Help" or page.tall > view.Size.Y.Offset -- the words around the gamepad are wider than the page
		page.frame.Visible = true
		if old and direction then
			page.frame.Position = UDim2.fromScale(direction, 0)
			Kit.Tween(page.frame, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.new() })
			local gone = old.frame
			Kit.Tween(gone, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromScale(-direction, 0) }).Completed:Once(function()
				if current and pages[current] and pages[current].frame ~= gone then
					gone.Visible = false
				end
			end)
		else
			page.frame.Position = UDim2.new()
			if old then
				old.frame.Visible = false
			end
		end
		held = nil
		Kit.Select(page.first)
	end
	local function placeOf(name: string?): number
		for index, tab in tabs do
			if tab.name == name then
				return index
			end
		end
		return 0
	end
	local function turn(by: number)
		if not asking then
			show(tabs[(placeOf(current) + by - 1) % #tabs + 1].name, by)
		end
	end
	local function ask(name: string)
		before = current
		show(name)
	end
	close = function()
		if not open then
			return
		end
		open, held, current, before = false, nil, nil, nil
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		table.clear(pages)
		table.clear(steps)
		table.clear(heads)
		Kit.Unbind("HubKeys")
		Kit.Unbind("HubFreeze")
		Kit.Select(nil)
		holdCursor(false)
		local old = shield
		Kit.Tween(old, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = HIDDEN }).Completed:Once(function()
			old:Destroy()
		end)
		host.changed(false)
	end

	local function footButton(name: string, text: string, x: number, pads: string, key: string, run: () -> ()): ()
		local new = Kit.Button(foot, name, text, if xbox then UDim2.fromOffset(320, 120) else UDim2.fromOffset(260, 70), UDim2.new(0.5, x, 0.5, -25), xbox, run)
		new.ImageTransparency = if xbox then 1 else 0
		new.Selectable = false
		new.Label.Size, new.Label.Position = UDim2.fromScale(1, 1), UDim2.fromOffset(if xbox then 60 else 10, -4)
		local hint = Kit.New("ImageLabel", new, { Name = "Hint" })
		local function say()
			local last = UserInputService:GetLastInputType()
			if gamepad(last) or (xbox and last ~= Enum.UserInputType.Keyboard) or key == "" then
				hint.Image = Kit.Picture(`Settings/Help/{pads}Light{big}.png`)
				hint.Size, hint.Position = if xbox then UDim2.fromOffset(90, 90) else UDim2.fromOffset(60, 60), if xbox then UDim2.new(0, 10, 0.5, -45) else UDim2.fromOffset(10, 5)
			else
				hint.Image, hint.Size, hint.Position = Kit.Picture(`Settings/Help/{key}.png`), UDim2.fromOffset(48, 48), UDim2.fromOffset(10, 8)
			end
		end
		say()
		on(UserInputService.LastInputTypeChanged, say)
	end
	local function invite()
		pcall(function()
			SocialService:PromptGameInvite(me)
		end)
	end
	local function place()
		local tall = host.height()
		local most = if xbox then 800 else 600
		local edge = tall * (if xbox then 0.07 else 0.05)
		local room = tall - 2 * edge - 2 * BAR
		local size = math.clamp(room, 150, most)
		local fills = size == room -- then the bars are at the edges
		bar.Position = if fills then UDim2.new(0.5, -WIDE / 2, 0, edge) else UDim2.new(0.5, -WIDE / 2, 0.5, -size / 2 - BAR)
		foot.Position = if fills then UDim2.new(0.5, -WIDE / 2, 1, -edge - BAR) else UDim2.new(0.5, -WIDE / 2, 0.5, size / 2)
		view.Position, view.Size = UDim2.new(0.5, -WIDE / 2, 0.5, -size / 2), UDim2.fromOffset(WIDE, size)
	end
	local function build()
		shield = Kit.New("Frame", clip, { Name = "Shield", Position = HIDDEN, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(41, 41, 41), BackgroundTransparency = 0.2, Active = true })
		Kit.Trap(shield)
		view = Kit.New("ScrollingFrame", shield, { Name = "View", ClipsDescendants = true, Selectable = false, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 12 })
		bar = Kit.New("ImageLabel", shield, { Name = "Bar", Size = UDim2.fromOffset(WIDE, BAR), Image = Kit.Picture("Settings/MenuBarAssets/MenuBackground.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(4, 4, 6, 6) })
		foot = Kit.New("Frame", shield, { Name = "Foot", Size = UDim2.fromOffset(WIDE, BAR) })
		for index, tab in tabs do
			local head = Kit.New("TextButton", bar, { Name = tab.name, Position = UDim2.new((index - 0.5) / #tabs, -tab.wide / 2, 0, 0), Size = UDim2.new(0, tab.wide, 1, 0), Selectable = false })
			local picture = Kit.New("ImageLabel", head, {
				Name = "Icon", Position = UDim2.new(0, tab.x, 0.5, if xbox then -43 else -tab.size.Y // 2), Size = UDim2.fromOffset(tab.size.X, tab.size.Y),
				Image = Kit.Picture(`Settings/MenuBarIcons/{tab.icon}.png`), ScaleType = Enum.ScaleType.Fit,
			})
			Kit.New("TextLabel", picture, { Name = "Title", Text = tab.name, Position = UDim2.fromScale(1.2, 0), Size = UDim2.fromScale(1.05, 1), Font = Kit.Bold, TextSize = if xbox then 48 else 24, TextXAlignment = Enum.TextXAlignment.Left })
			Kit.New("ImageLabel", head, { Name = "Line", Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 6), Image = Kit.Picture("Settings/MenuBarAssets/MenuSelection.png"), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(3, 1, 4, 5) })
			heads[tab.name] = head
			head.Activated:Connect(function()
				show(tab.name, if index > placeOf(current) then 1 else -1)
			end)
		end
		footButton("ResetCharacter", if xbox then "Reset Character" else "    Reset Character", if xbox then -550 else -400, "YButton", "ResetIcon", function()
			ask("Reset")
		end)
		if xbox then
			footButton("Invite", "Send Game Invites", -160, "XButton", "", invite)
		else
			footButton("LeaveGame", "Leave Game", -130, "XButton", "LeaveIcon", function()
				ask("Leave")
			end)
		end
		footButton("Resume", "Resume Game", if xbox then 200 else 140, "BButton", "EscapeIcon", close)
		place()
		on(host.root:GetPropertyChangedSignal("AbsoluteSize"), place)
	end

	local function input(object: InputObject, began: boolean)
		local focus = Kit.Selected()
		local at = if focus then steps[focus] else nil
		local by = 0
		local key = object.KeyCode
		if key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.Left or key == Enum.KeyCode.A then
			by = -1
		elseif key == Enum.KeyCode.DPadRight or key == Enum.KeyCode.Right or key == Enum.KeyCode.D then
			by = 1
		elseif key == Enum.KeyCode.Thumbstick1 then
			by = if math.abs(object.Position.X) > STICK then math.sign(object.Position.X) else 0
			if by ~= 0 and held and held.by == by then
				return -- still there
			end
		else
			return
		end
		held = nil
		if began and by ~= 0 and at then
			at.step(by)
			held = { step = at.step, by = by, at = if at.goesOn then os.clock() + REPEAT else math.huge }
		end
	end
	local function openAt(page: string?)
		if open then
			return
		end
		open = true
		build()
		show(page or tabs[1].name)
		Kit.Tween(shield, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut, { Position = UDim2.new() })
		-- The game gets none of these meanwhile
		Kit.Bind("HubFreeze", 1, {
			Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump,
			Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.UserInputType.Gamepad1,
		} :: { any }, function()
			return true
		end)
		local KEYS: { [string]: () -> () } = {
			ButtonL1 = function() turn(-1) end, ButtonR1 = function() turn(1) end,
			Tab = function() turn(if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then -1 else 1) end,
			PageUp = function() view.CanvasPosition -= Vector2.new(0, 100) end, PageDown = function() view.CanvasPosition += Vector2.new(0, 100) end,
			R = function() ask("Reset") end, ButtonY = function() ask("Reset") end,
			L = function() if not xbox then ask("Leave") end end, ButtonX = function() if xbox then invite() else ask("Leave") end end,
			ButtonStart = close, ButtonB = close,
		}
		local codes: { any } = {}
		for name in KEYS do
			table.insert(codes, (Enum.KeyCode :: any)[name])
		end
		Kit.Bind("HubKeys", 2, codes, function(began, key)
			if began and asking then
				if key.KeyCode == Enum.KeyCode.ButtonB then
					self.Back()
				end
			elseif began then
				KEYS[key.KeyCode.Name]()
			end
			return true
		end)
		on(UserInputService.InputBegan, function(object: InputObject)
			input(object, true)
		end)
		on(UserInputService.InputChanged, function(object: InputObject)
			if object.KeyCode == Enum.KeyCode.Thumbstick1 then
				input(object, true)
			end
		end)
		on(UserInputService.InputEnded, function(object: InputObject)
			if object.UserInputType == Enum.UserInputType.MouseButton1 then
				held = nil
			end
			input(object, false)
		end)
		on(RunService.Heartbeat, function()
			if held and os.clock() >= held.at then
				held.at = os.clock() + REPEAT
				held.step(held.by)
			end
		end)
		holdCursor(true)
		host.changed(true)
	end

	self = {
		Open = openAt,
		Close = close,
		Back = function() -- from the question to the page, else out of it
			if asking and before then
				show(before)
			else
				close()
			end
		end,
		IsOpen = function()
			return open
		end,
		Destroy = function()
			close()
			clip:Destroy()
		end,
	}
	return self
end

return Hub
end)()

local Radial = (function()
-- The old round menu of a gamepad's Start button.
local UserInputService = game:GetService("UserInputService")


local Radial = {}

-- Clockwise from the top. run: nil if there is none of that now. now: what to say and show instead, under textures/ui
type Slice = { name: string, run: () -> (() -> ())?, now: (() -> (string, string))? }
type Radial = { Open: () -> (), Close: () -> (), IsOpen: () -> boolean, Destroy: () -> () }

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
end)()

local Board = (function()
-- In VR, the menu and its keyboard are on boards of their own that float in front of the player, and the laser works on
-- them like a mouse. Roblox puts every ScreenGui on one board, which the player can fold away with everything on it.
-- From VR.luau of roblox-drawer-ui, without what only its panel needs.
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")

local Board = {}

type Way = "board" | "keys" -- the menu's, and the keyboard's. Files.Saved has their places by these names
type Context = {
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
type Board = {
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
Board.Opens, Board.Closes = 0.25, 0.2 -- seconds. Window.luau draws the animation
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
			layer.grown = math.clamp(layer.grown + (if shows then by / Board.Opens else -by / Board.Closes), 0, 1)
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
		local scale = camera.HeadScale
		local large = layer.size * scale
		board.Size = Vector3.new(SIZE.X * large, SIZE.Y * large, THICK)
		local stands = (at.Rotation + at.Position * scale) * CFrame.new(0, 0, -THICK / 2) * CFrame.Angles(0, math.pi, 0)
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
end)()

local Pad = (function()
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
type Context = {
	root: GuiObject, -- it goes no further than that
	covers: (object: GuiObject, point: Vector3) -> boolean,
	covered: { [Instance]: GuiObject }, -- what is in there isn't found while that is visible
	moved: () -> (), -- the focus did
	changed: () -> (), -- the gamepad is used, or not any more
}
type Pad = {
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
end)()

local Emoji = (function()
-- Every emoji that Roblox's font has, for the keyboard on the screen, in Unicode's order and groups. Without skin tones.
-- Made from Unicode's emoji-test.txt and the TwemojiMozilla.ttf of a Roblox install: the ones after Emoji 12 aren't in there.
local GROUPS = {
	"😀 😃 😄 😁 😆 😅 🤣 😂 🙂 🙃 😉 😊 😇 🥰 😍 🤩 😘 😗 ☺️ 😚 😙 😋 😛 😜 🤪 😝 🤑 🤗 🤭 🤫 🤔 🤐 🤨 😐 😑 😶 😏 😒 🙄 😬 🤥 😌 😔 😪 🤤 😴 😷 🤒 🤕 🤢 🤮 🤧 🥵 🥶 🥴 😵 🤯 🤠 🥳 😎 🤓 🧐 😕 😟 🙁 ☹️ 😮 😯 😲 😳 🥺 😦 😧 😨 😰 😥 😢 😭 😱 😖 😣 😞 😓 😩 😫 🥱 😤 😡 😠 🤬 😈 👿 💀 ☠️ 💩 🤡 👹 👺 👻 👽 👾 🤖 😺 😸 😹 😻 😼 😽 🙀 😿 😾 🙈 🙉 🙊 💌 💘 💝 💖 💗 💓 💞 💕 💟 ❣️ 💔 ❤️ 🧡 💛 💚 💙 💜 🤎 🖤 🤍 💋 💯 💢 💥 💫 💦 💨 🕳️ 💬 👁️‍🗨️ 🗨️ 🗯️ 💭 💤", -- Smileys & Emotion
	"👋 🤚 🖐️ ✋ 🖖 👌 🤏 ✌️ 🤞 🤟 🤘 🤙 👈 👉 👆 🖕 👇 ☝️ 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 👐 🤲 🤝 🙏 ✍️ 💅 🤳 💪 🦾 🦿 🦵 🦶 👂 🦻 👃 🧠 🦷 🦴 👀 👁️ 👅 👄 👶 🧒 👦 👧 🧑 👱 👨 🧔 👨‍🦰 👨‍🦱 👨‍🦳 👨‍🦲 👩 👩‍🦰 🧑‍🦰 👩‍🦱 🧑‍🦱 👩‍🦳 🧑‍🦳 👩‍🦲 🧑‍🦲 👱‍♀️ 👱‍♂️ 🧓 👴 👵 🙍 🙍‍♂️ 🙍‍♀️ 🙎 🙎‍♂️ 🙎‍♀️ 🙅 🙅‍♂️ 🙅‍♀️ 🙆 🙆‍♂️ 🙆‍♀️ 💁 💁‍♂️ 💁‍♀️ 🙋 🙋‍♂️ 🙋‍♀️ 🧏 🧏‍♂️ 🧏‍♀️ 🙇 🙇‍♂️ 🙇‍♀️ 🤦 🤦‍♂️ 🤦‍♀️ 🤷 🤷‍♂️ 🤷‍♀️ 🧑‍⚕️ 👨‍⚕️ 👩‍⚕️ 🧑‍🎓 👨‍🎓 👩‍🎓 🧑‍🏫 👨‍🏫 👩‍🏫 🧑‍⚖️ 👨‍⚖️ 👩‍⚖️ 🧑‍🌾 👨‍🌾 👩‍🌾 🧑‍🍳 👨‍🍳 👩‍🍳 🧑‍🔧 👨‍🔧 👩‍🔧 🧑‍🏭 👨‍🏭 👩‍🏭 🧑‍💼 👨‍💼 👩‍💼 🧑‍🔬 👨‍🔬 👩‍🔬 🧑‍💻 👨‍💻 👩‍💻 🧑‍🎤 👨‍🎤 👩‍🎤 🧑‍🎨 👨‍🎨 👩‍🎨 🧑‍✈️ 👨‍✈️ 👩‍✈️ 🧑‍🚀 👨‍🚀 👩‍🚀 🧑‍🚒 👨‍🚒 👩‍🚒 👮 👮‍♂️ 👮‍♀️ 🕵️ 🕵️‍♂️ 🕵️‍♀️ 💂 💂‍♂️ 💂‍♀️ 👷 👷‍♂️ 👷‍♀️ 🤴 👸 👳 👳‍♂️ 👳‍♀️ 👲 🧕 🤵 🤵‍♂️ 🤵‍♀️ 👰 🤰 🤱 👼 🎅 🤶 🦸 🦸‍♂️ 🦸‍♀️ 🦹 🦹‍♂️ 🦹‍♀️ 🧙 🧙‍♂️ 🧙‍♀️ 🧚 🧚‍♂️ 🧚‍♀️ 🧛 🧛‍♂️ 🧛‍♀️ 🧜 🧜‍♂️ 🧜‍♀️ 🧝 🧝‍♂️ 🧝‍♀️ 🧞 🧞‍♂️ 🧞‍♀️ 🧟 🧟‍♂️ 🧟‍♀️ 💆 💆‍♂️ 💆‍♀️ 💇 💇‍♂️ 💇‍♀️ 🚶 🚶‍♂️ 🚶‍♀️ 🧍 🧍‍♂️ 🧍‍♀️ 🧎 🧎‍♂️ 🧎‍♀️ 🧑‍🦯 👨‍🦯 👩‍🦯 🧑‍🦼 👨‍🦼 👩‍🦼 🧑‍🦽 👨‍🦽 👩‍🦽 🏃 🏃‍♂️ 🏃‍♀️ 💃 🕺 🕴️ 👯 👯‍♂️ 👯‍♀️ 🧖 🧖‍♂️ 🧖‍♀️ 🧗 🧗‍♂️ 🧗‍♀️ 🤺 🏇 ⛷️ 🏂 🏌️ 🏌️‍♂️ 🏌️‍♀️ 🏄 🏄‍♂️ 🏄‍♀️ 🚣 🚣‍♂️ 🚣‍♀️ 🏊 🏊‍♂️ 🏊‍♀️ ⛹️ ⛹️‍♂️ ⛹️‍♀️ 🏋️ 🏋️‍♂️ 🏋️‍♀️ 🚴 🚴‍♂️ 🚴‍♀️ 🚵 🚵‍♂️ 🚵‍♀️ 🤸 🤸‍♂️ 🤸‍♀️ 🤼 🤼‍♂️ 🤼‍♀️ 🤽 🤽‍♂️ 🤽‍♀️ 🤾 🤾‍♂️ 🤾‍♀️ 🤹 🤹‍♂️ 🤹‍♀️ 🧘 🧘‍♂️ 🧘‍♀️ 🛀 🛌 🧑‍🤝‍🧑 👭 👫 👬 💏 👩‍❤️‍💋‍👨 👨‍❤️‍💋‍👨 👩‍❤️‍💋‍👩 💑 👩‍❤️‍👨 👨‍❤️‍👨 👩‍❤️‍👩 👨‍👩‍👦 👨‍👩‍👧 👨‍👩‍👧‍👦 👨‍👩‍👦‍👦 👨‍👩‍👧‍👧 👨‍👨‍👦 👨‍👨‍👧 👨‍👨‍👧‍👦 👨‍👨‍👦‍👦 👨‍👨‍👧‍👧 👩‍👩‍👦 👩‍👩‍👧 👩‍👩‍👧‍👦 👩‍👩‍👦‍👦 👩‍👩‍👧‍👧 👨‍👦 👨‍👦‍👦 👨‍👧 👨‍👧‍👦 👨‍👧‍👧 👩‍👦 👩‍👦‍👦 👩‍👧 👩‍👧‍👦 👩‍👧‍👧 🗣️ 👤 👥 👪 👣", -- People & Body
	"🐵 🐒 🦍 🦧 🐶 🐕 🦮 🐕‍🦺 🐩 🐺 🦊 🦝 🐱 🐈 🦁 🐯 🐅 🐆 🐴 🐎 🦄 🦓 🦌 🐮 🐂 🐃 🐄 🐷 🐖 🐗 🐽 🐏 🐑 🐐 🐪 🐫 🦙 🦒 🐘 🦏 🦛 🐭 🐁 🐀 🐹 🐰 🐇 🐿️ 🦔 🦇 🐻 🐨 🐼 🦥 🦦 🦨 🦘 🦡 🐾 🦃 🐔 🐓 🐣 🐤 🐥 🐦 🐧 🕊️ 🦅 🦆 🦢 🦉 🦩 🦚 🦜 🐸 🐊 🐢 🦎 🐍 🐲 🐉 🦕 🦖 🐳 🐋 🐬 🐟 🐠 🐡 🦈 🐙 🐚 🦀 🦞 🦐 🦑 🦪 🐌 🦋 🐛 🐜 🐝 🐞 🦗 🕷️ 🕸️ 🦂 🦟 🦠 💐 🌸 💮 🏵️ 🌹 🥀 🌺 🌻 🌼 🌷 🌱 🌲 🌳 🌴 🌵 🌾 🌿 ☘️ 🍀 🍁 🍂 🍃 🍄", -- Animals & Nature
	"🍇 🍈 🍉 🍊 🍋 🍌 🍍 🥭 🍎 🍏 🍐 🍑 🍒 🍓 🥝 🍅 🥥 🥑 🍆 🥔 🥕 🌽 🌶️ 🥒 🥬 🥦 🧄 🧅 🥜 🌰 🍞 🥐 🥖 🥨 🥯 🥞 🧇 🧀 🍖 🍗 🥩 🥓 🍔 🍟 🍕 🌭 🥪 🌮 🌯 🥙 🧆 🥚 🍳 🥘 🍲 🥣 🥗 🍿 🧈 🧂 🥫 🍱 🍘 🍙 🍚 🍛 🍜 🍝 🍠 🍢 🍣 🍤 🍥 🥮 🍡 🥟 🥠 🥡 🍦 🍧 🍨 🍩 🍪 🎂 🍰 🧁 🥧 🍫 🍬 🍭 🍮 🍯 🍼 🥛 ☕ 🍵 🍶 🍾 🍷 🍸 🍹 🍺 🍻 🥂 🥃 🥤 🧃 🧉 🧊 🥢 🍽️ 🍴 🥄 🔪 🏺", -- Food & Drink
	"🌍 🌎 🌏 🌐 🗺️ 🗾 🧭 🏔️ ⛰️ 🌋 🗻 🏕️ 🏖️ 🏜️ 🏝️ 🏞️ 🏟️ 🏛️ 🏗️ 🧱 🏘️ 🏚️ 🏠 🏡 🏢 🏣 🏤 🏥 🏦 🏨 🏩 🏪 🏫 🏬 🏭 🏯 🏰 💒 🗼 🗽 ⛪ 🕌 🛕 🕍 ⛩️ 🕋 ⛲ ⛺ 🌁 🌃 🏙️ 🌄 🌅 🌆 🌇 🌉 ♨️ 🎠 🎡 🎢 💈 🎪 🚂 🚃 🚄 🚅 🚆 🚇 🚈 🚉 🚊 🚝 🚞 🚋 🚌 🚍 🚎 🚐 🚑 🚒 🚓 🚔 🚕 🚖 🚗 🚘 🚙 🚚 🚛 🚜 🏎️ 🏍️ 🛵 🦽 🦼 🛺 🚲 🛴 🛹 🚏 🛣️ 🛤️ 🛢️ ⛽ 🚨 🚥 🚦 🛑 🚧 ⚓ ⛵ 🛶 🚤 🛳️ ⛴️ 🛥️ 🚢 ✈️ 🛩️ 🛫 🛬 🪂 💺 🚁 🚟 🚠 🚡 🛰️ 🚀 🛸 🛎️ 🧳 ⌛ ⏳ ⌚ ⏰ ⏱️ ⏲️ 🕰️ 🕛 🕧 🕐 🕜 🕑 🕝 🕒 🕞 🕓 🕟 🕔 🕠 🕕 🕡 🕖 🕢 🕗 🕣 🕘 🕤 🕙 🕥 🕚 🕦 🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘 🌙 🌚 🌛 🌜 🌡️ ☀️ 🌝 🌞 🪐 ⭐ 🌟 🌠 🌌 ☁️ ⛅ ⛈️ 🌤️ 🌥️ 🌦️ 🌧️ 🌨️ 🌩️ 🌪️ 🌫️ 🌬️ 🌀 🌈 🌂 ☂️ ☔ ⛱️ ⚡ ❄️ ☃️ ⛄ ☄️ 🔥 💧 🌊", -- Travel & Places
	"🎃 🎄 🎆 🎇 🧨 ✨ 🎈 🎉 🎊 🎋 🎍 🎎 🎏 🎐 🎑 🧧 🎀 🎁 🎗️ 🎟️ 🎫 🎖️ 🏆 🏅 🥇 🥈 🥉 ⚽ ⚾ 🥎 🏀 🏐 🏈 🏉 🎾 🥏 🎳 🏏 🏑 🏒 🥍 🏓 🏸 🥊 🥋 🥅 ⛳ ⛸️ 🎣 🤿 🎽 🎿 🛷 🥌 🎯 🪀 🪁 🔫 🎱 🔮 🎮 🕹️ 🎰 🎲 🧩 🧸 ♠️ ♥️ ♦️ ♣️ ♟️ 🃏 🀄 🎴 🎭 🖼️ 🎨 🧵 🧶", -- Activities
	"👓 🕶️ 🥽 🥼 🦺 👔 👕 👖 🧣 🧤 🧥 🧦 👗 👘 🥻 🩱 🩲 🩳 👙 👚 👛 👜 👝 🛍️ 🎒 👞 👟 🥾 🥿 👠 👡 🩰 👢 👑 👒 🎩 🎓 🧢 ⛑️ 📿 💄 💍 💎 🔇 🔈 🔉 🔊 📢 📣 📯 🔔 🔕 🎼 🎵 🎶 🎙️ 🎚️ 🎛️ 🎤 🎧 📻 🎷 🎺 🎸 🎹 🎻 🪕 🥁 📱 📲 ☎️ 📞 📟 📠 🔋 🔌 💻 🖥️ 🖨️ ⌨️ 🖱️ 🖲️ 💽 💾 💿 📀 🧮 🎥 🎞️ 📽️ 🎬 📺 📷 📸 📹 📼 🔍 🔎 🕯️ 💡 🔦 🏮 🪔 📔 📕 📖 📗 📘 📙 📚 📓 📒 📃 📜 📄 📰 🗞️ 📑 🔖 🏷️ 💰 💴 💵 💶 💷 💸 💳 🧾 💹 ✉️ 📧 📨 📩 📤 📥 📦 📫 📪 📬 📭 📮 🗳️ ✏️ ✒️ 🖋️ 🖊️ 🖌️ 🖍️ 📝 💼 📁 📂 🗂️ 📅 📆 🗒️ 🗓️ 📇 📈 📉 📊 📋 📌 📍 📎 🖇️ 📏 📐 ✂️ 🗃️ 🗄️ 🗑️ 🔒 🔓 🔏 🔐 🔑 🗝️ 🔨 🪓 ⛏️ ⚒️ 🛠️ 🗡️ ⚔️ 💣 🏹 🛡️ 🔧 🔩 ⚙️ 🗜️ ⚖️ 🦯 🔗 ⛓️ 🧰 🧲 ⚗️ 🧪 🧫 🧬 🔬 🔭 📡 💉 🩸 💊 🩹 🩺 🚪 🛏️ 🛋️ 🪑 🚽 🚿 🛁 🪒 🧴 🧷 🧹 🧺 🧻 🧼 🧽 🧯 🛒 🚬 ⚰️ ⚱️ 🧿 🗿", -- Objects
	"🏧 🚮 🚰 ♿ 🚹 🚺 🚻 🚼 🚾 🛂 🛃 🛄 🛅 ⚠️ 🚸 ⛔ 🚫 🚳 🚭 🚯 🚱 🚷 📵 🔞 ☢️ ☣️ ⬆️ ↗️ ➡️ ↘️ ⬇️ ↙️ ⬅️ ↖️ ↕️ ↔️ ↩️ ↪️ ⤴️ ⤵️ 🔃 🔄 🔙 🔚 🔛 🔜 🔝 🛐 ⚛️ 🕉️ ✡️ ☸️ ☯️ ✝️ ☦️ ☪️ ☮️ 🕎 🔯 ♈ ♉ ♊ ♋ ♌ ♍ ♎ ♏ ♐ ♑ ♒ ♓ ⛎ 🔀 🔁 🔂 ▶️ ⏩ ⏭️ ⏯️ ◀️ ⏪ ⏮️ 🔼 ⏫ 🔽 ⏬ ⏸️ ⏹️ ⏺️ ⏏️ 🎦 🔅 🔆 📶 📳 📴 ♀️ ♂️ ⚧️ ✖️ ➕ ➖ ➗ ♾️ ‼️ ⁉️ ❓ ❔ ❕ ❗ 〰️ 💱 💲 ⚕️ ♻️ ⚜️ 🔱 📛 🔰 ⭕ ✅ ☑️ ✔️ ❌ ❎ ➰ ➿ 〽️ ✳️ ✴️ ❇️ ©️ ®️ ™️ #️⃣ *️⃣ 0️⃣ 1️⃣ 2️⃣ 3️⃣ 4️⃣ 5️⃣ 6️⃣ 7️⃣ 8️⃣ 9️⃣ 🔟 🔠 🔡 🔢 🔣 🔤 🅰️ 🆎 🅱️ 🆑 🆒 🆓 ℹ️ 🆔 Ⓜ️ 🆕 🆖 🅾️ 🆗 🅿️ 🆘 🆙 🆚 🈁 🈂️ 🈷️ 🈶 🈯 🉐 🈹 🈚 🈲 🉑 🈸 🈴 🈳 ㊗️ ㊙️ 🈺 🈵 🔴 🟠 🟡 🟢 🔵 🟣 🟤 ⚫ ⚪ 🟥 🟧 🟨 🟩 🟦 🟪 🟫 ⬛ ⬜ ◼️ ◻️ ◾ ◽ ▪️ ▫️ 🔶 🔷 🔸 🔹 🔺 🔻 💠 🔘 🔳 🔲", -- Symbols
	"🏁 🚩 🎌 🏴 🏳️ 🏳️‍🌈 🏳️‍⚧️ 🏴‍☠️ 🇦🇨 🇦🇩 🇦🇪 🇦🇫 🇦🇬 🇦🇮 🇦🇱 🇦🇲 🇦🇴 🇦🇶 🇦🇷 🇦🇸 🇦🇹 🇦🇺 🇦🇼 🇦🇽 🇦🇿 🇧🇦 🇧🇧 🇧🇩 🇧🇪 🇧🇫 🇧🇬 🇧🇭 🇧🇮 🇧🇯 🇧🇱 🇧🇲 🇧🇳 🇧🇴 🇧🇶 🇧🇷 🇧🇸 🇧🇹 🇧🇻 🇧🇼 🇧🇾 🇧🇿 🇨🇦 🇨🇨 🇨🇩 🇨🇫 🇨🇬 🇨🇭 🇨🇮 🇨🇰 🇨🇱 🇨🇲 🇨🇳 🇨🇴 🇨🇵 🇨🇷 🇨🇺 🇨🇻 🇨🇼 🇨🇽 🇨🇾 🇨🇿 🇩🇪 🇩🇬 🇩🇯 🇩🇰 🇩🇲 🇩🇴 🇩🇿 🇪🇦 🇪🇨 🇪🇪 🇪🇬 🇪🇭 🇪🇷 🇪🇸 🇪🇹 🇪🇺 🇫🇮 🇫🇯 🇫🇰 🇫🇲 🇫🇴 🇫🇷 🇬🇦 🇬🇧 🇬🇩 🇬🇪 🇬🇫 🇬🇬 🇬🇭 🇬🇮 🇬🇱 🇬🇲 🇬🇳 🇬🇵 🇬🇶 🇬🇷 🇬🇸 🇬🇹 🇬🇺 🇬🇼 🇬🇾 🇭🇰 🇭🇲 🇭🇳 🇭🇷 🇭🇹 🇭🇺 🇮🇨 🇮🇩 🇮🇪 🇮🇱 🇮🇲 🇮🇳 🇮🇴 🇮🇶 🇮🇷 🇮🇸 🇮🇹 🇯🇪 🇯🇲 🇯🇴 🇯🇵 🇰🇪 🇰🇬 🇰🇭 🇰🇮 🇰🇲 🇰🇳 🇰🇵 🇰🇷 🇰🇼 🇰🇾 🇰🇿 🇱🇦 🇱🇧 🇱🇨 🇱🇮 🇱🇰 🇱🇷 🇱🇸 🇱🇹 🇱🇺 🇱🇻 🇱🇾 🇲🇦 🇲🇨 🇲🇩 🇲🇪 🇲🇫 🇲🇬 🇲🇭 🇲🇰 🇲🇱 🇲🇲 🇲🇳 🇲🇴 🇲🇵 🇲🇶 🇲🇷 🇲🇸 🇲🇹 🇲🇺 🇲🇻 🇲🇼 🇲🇽 🇲🇾 🇲🇿 🇳🇦 🇳🇨 🇳🇪 🇳🇫 🇳🇬 🇳🇮 🇳🇱 🇳🇴 🇳🇵 🇳🇷 🇳🇺 🇳🇿 🇴🇲 🇵🇦 🇵🇪 🇵🇫 🇵🇬 🇵🇭 🇵🇰 🇵🇱 🇵🇲 🇵🇳 🇵🇷 🇵🇸 🇵🇹 🇵🇼 🇵🇾 🇶🇦 🇷🇪 🇷🇴 🇷🇸 🇷🇺 🇷🇼 🇸🇦 🇸🇧 🇸🇨 🇸🇩 🇸🇪 🇸🇬 🇸🇭 🇸🇮 🇸🇯 🇸🇰 🇸🇱 🇸🇲 🇸🇳 🇸🇴 🇸🇷 🇸🇸 🇸🇹 🇸🇻 🇸🇽 🇸🇾 🇸🇿 🇹🇦 🇹🇨 🇹🇩 🇹🇫 🇹🇬 🇹🇭 🇹🇯 🇹🇰 🇹🇱 🇹🇲 🇹🇳 🇹🇴 🇹🇷 🇹🇹 🇹🇻 🇹🇼 🇹🇿 🇺🇦 🇺🇬 🇺🇲 🇺🇳 🇺🇸 🇺🇾 🇺🇿 🇻🇦 🇻🇨 🇻🇪 🇻🇬 🇻🇮 🇻🇳 🇻🇺 🇼🇫 🇼🇸 🇽🇰 🇾🇪 🇾🇹 🇿🇦 🇿🇲 🇿🇼 🏴󠁧󠁢󠁥󠁮󠁧󠁿 🏴󠁧󠁢󠁳󠁣󠁴󠁿 🏴󠁧󠁢󠁷󠁬󠁳󠁿", -- Flags
}

local Emoji = { All = {} :: { string }, Starts = {} :: { number } } -- Starts: where each group begins in All
for _, group in GROUPS do
	table.insert(Emoji.Starts, #Emoji.All + 1)
	for emoji in string.gmatch(group, "%S+") do
		table.insert(Emoji.All, emoji)
	end
end

return Emoji
end)()

local Keyboard = (function()
-- A keyboard on the screen for a gamepad and VR, with the keys where Steam's has them. It opens for the menu's text boxes.
-- In VR, every pull of the trigger takes the cursor out of a text box, wherever it points at. So the text is kept here,
-- and at the end given to the box as if it had been typed in there. From Keyboard.luau of roblox-drawer-ui.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


local Keyboard = {}

type TypeKey = (button: Enum.KeyCode, state: Enum.UserInputState, position: Vector3) -> boolean
type Context = {
	shared: any, -- one table for every script on this client
	recent: { string }, -- emoji, the last one first
	save: () -> (), -- after a change of that
	root: Frame, -- of the screen
	menu: GuiObject, -- it is for the text boxes in there
	board: Board.Board,
	covers: (object: GuiObject, point: Vector3) -> boolean,
	isPress: (input: InputObject) -> boolean,
	onHover: (object: GuiObject, paint: (hot: boolean) -> ()) -> (),
	mover: (parent: GuiObject, way: Board.Way) -> TextButton, -- a bar below it that moves its board
	take: (run: TypeKey?) -> (), -- the gamepad's buttons, until it is nil. That returns whether it was for the keyboard
	play: (effect: string) -> (),
}
type Keyboard = {
	Active: () -> boolean,
	Covers: (point: Vector3) -> boolean, -- on its board, or on the screen
	Over: (input: InputObject) -> boolean,
	Close: () -> (),
	Destroy: () -> (),
}

local WIDE, HIGH, LINE, GAP = 960, 356, 44, 4 -- LINE: that with the text
local BACK, KEY, PLAIN, HOT, LIT = Color3.fromRGB(26, 57, 76), Color3.fromRGB(39, 69, 82), Color3.fromRGB(8, 28, 43), Color3.fromRGB(78, 84, 96), Color3.fromRGB(50, 181, 255)
local WHITE, MUTED, DARK = Color3.new(1, 1, 1), Color3.fromRGB(184, 184, 184), Color3.fromRGB(25, 25, 25)

-- width: in keys. upper: with Shift. does: what a key without a character is for. button: does it too, on a gamepad
-- emoji: what it is instead while there are emoji. group: of emoji, that it goes to
type Spec = { width: number, text: string, upper: string?, does: string?, button: string?, emoji: Spec?, group: number? }
type Key = {
	plain: Spec, -- without emoji
	spec: Spec, -- now
	button: TextButton,
	small: TextLabel,
	hint: TextLabel,
	ring: UIStroke, -- marks a tab for the gamepad, as its color marks the open one
	row: number,
	middle: number,
	place: number?, -- which one it is of the keys with an emoji
	hot: boolean,
}
-- 15 wide
local function row(first: { Spec }, lower: string, upper: string, last: { Spec }): { Spec }
	for at = 1, #lower do
		table.insert(first, { width = 1, text = string.sub(lower, at, at), upper = string.sub(upper, at, at) })
	end
	return table.move(last, 1, #last, #first + 1, first)
end
local ROWS: { { Spec } } = {
	row({}, "`1234567890-=", "~!@#$%^&*()_+", { { width = 2, text = "Backspace", does = "Back", button = "ButtonX" } }),
	row({ { width = 1.5, text = "Tab", does = "Tab" } }, "qwertyuiop[]", "QWERTYUIOP{}", { { width = 1.5, text = "\\", upper = "|" } }),
	row({ { width = 1.75, text = "Caps", does = "Caps", button = "ButtonL3" } }, "asdfghjkl;'", 'ASDFGHJKL:"', {
		{ width = 2.25, text = "Enter", does = "Enter", button = "ButtonR2" },
	}),
	row({ { width = 2.25, text = "Shift", does = "Shift", button = "ButtonL2" } }, "zxcvbnm,./", "ZXCVBNM<>?", {
		{ width = 2.75, text = "Shift", does = "Shift", button = "ButtonL2" },
	}),
	{
		{ width = 1.25, text = "😀", does = "Emoji" },
		{ width = 7.75, text = "", does = "Space", button = "ButtonY" },
		{ width = 1.25, text = "◀", does = "Left" },
		{ width = 1.25, text = "▶", does = "Right" },
		{ width = 1.75, text = "Paste", does = "Paste" },
		{ width = 1.75, text = "⌨▼", does = "Hide" },
	},
}
-- While there are emoji, the row above the space bar has a tab for each group, and first one for those typed last
ROWS[3][1].emoji = { width = 1.75, text = "Caps", does = "Caps" }
ROWS[4][1].emoji = { width = 2.25, text = "◀ Page", does = "Before", button = "ButtonL3" }
ROWS[4][12].emoji = { width = 2.75, text = "Page ▶", does = "After", button = "ButtonL2" }
for index, picture in { "🕒", "😀", "👋", "🐻", "🍕", "🚗", "🎈", "💡", "❤", "🏁" } do
	ROWS[4][index + 1].emoji = { width = 1, text = picture, does = "Group", group = index - 1 }
end

function Keyboard.New(context: Context): Keyboard
	local board = context.board
	local target: TextBox? = nil
	local settling = false -- the box gets the cursor for a moment, to be given the text
	local first, openedAt = "", 0
	local text, caret = "", 0 -- the cursor is after that many bytes
	local shift, held, caps, emoji = false, false, false, false -- shift: for one character; held: with the trigger
	local places = 0 -- how many keys have an emoji
	local pages: { { group: number, list: { string } } } = { { group = 0, list = {} } } -- group 0: those typed last
	local page = 2
	local whole: TextButton? = nil -- made the first time
	local line: TextLabel
	local mover: TextButton
	local rows: { { Key } } = {}
	local all: { Key } = {}
	local focus: Key? = nil -- with a gamepad
	local connections: { RBXScriptConnection } = {}
	local again: { run: () -> (), at: number }? = nil -- goes on while it is held
	local way: string? = nil
	-- While VR's trigger is held, the press can arrive again and again. Only the first one counts, until it is let go.
	local pressed, pulled = false, false -- on a key; the trigger as a button, which ends after the click does

	-- --- looks ---
	local function characterOf(key: Key): string
		local spec, up = key.spec, shift or held
		if emoji and key.place then
			return pages[page].list[key.place] or "" -- not every page is full
		elseif spec.upper and (if string.find(spec.text, "%a") then up ~= caps else up) then
			return spec.upper
		end
		return spec.text
	end
	local function paint()
		for _, key in all do
			local does = key.spec.does
			local lit = (does == "Shift" and (shift or held)) or (does == "Caps" and caps) or (does == "Emoji" and emoji)
			local open = key.spec.group == pages[page].group -- a tab
			local on = key == focus and not VRService.VREnabled -- there, it is what the laser is on
			if not does then
				key.button.Text = characterOf(key)
			end
			local full = open or (on and not key.spec.group)
			key.button.BackgroundColor3 = if full then LIT elseif key.hot then HOT elseif does then PLAIN else KEY
			key.button.TextColor3 = if full then DARK elseif lit then LIT else WHITE
			key.ring.Enabled = on and key.spec.group ~= nil
			key.small.Visible = not emoji
		end
	end
	local function paintHints()
		for _, key in all do
			local name = key.spec.button
			key.hint.Text = if name and not (board.Floats() and string.find(name, "2$")) then string.sub(name, 7) else "" -- those click there
		end
	end
	local function paintText()
		local box = target
		if box then
			line.Text = if text == ""
				then `| {box.PlaceholderText}`
				else (string.gsub(`{string.sub(text, 1, caret)}|{string.sub(text, caret + 1)}`, "%s", " "))
			line.TextColor3 = if text == "" then MUTED else WHITE
			-- A long one: its end
			line.TextXAlignment = if line.TextBounds.X > line.AbsoluteSize.X then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		end
	end

	-- --- typing ---
	local function write(new: string, to: number)
		text, caret = new, to
		local box = target
		if box then
			box.Text = new
			if box:IsFocused() then
				box.CursorPosition = to + 1
			end
		end
		paintText()
	end
	local function insert(what: string)
		write(string.sub(text, 1, caret) .. what .. string.sub(text, caret + 1), caret + #what)
	end
	-- By what one sees as one: a flag is several characters
	local function before(): number
		local from = 0
		for start in utf8.graphemes(text) do
			if start > caret then
				break
			end
			from = start - 1
		end
		return from
	end
	local function after(): number
		for _, last in utf8.graphemes(text) do
			if last > caret then
				return last
			end
		end
		return #text
	end

	-- enter: as the Enter key. done: the box already has its text
	local function close(enter: boolean, done: boolean?)
		local box, made = target, whole
		if not box or not made then
			return
		end
		target, again, way = nil, nil, nil
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		if context.shared.DrawerUITyping == "XboxMenu" then
			context.shared.DrawerUITyping = nil
		end
		context.take(nil)
		made.Visible, mover.Visible = false, false
		for _, key in all do
			key.hot = false -- Roblox may not tell that the laser left it
		end
		if done or not box.Parent then
			return
		elseif box:IsFocused() then
			box:ReleaseFocus(enter)
		elseif enter or text ~= first then
			local typed = text
			settling = true
			box:CaptureFocus()
			task.wait()
			box.Text = typed
			box:ReleaseFocus(enter)
			settling = false
		end
	end

	-- --- keys ---
	local function turnTo(to: number)
		page = (to - 1) % #pages + 1
		pages[1].list = table.clone(context.recent) -- only now, so that they don't move while one types them
	end
	local function showEmoji(on: boolean)
		emoji = on
		for _, key in all do
			local other = key.plain.emoji
			if other then
				key.spec = if on then other else key.plain
				key.button.Text = key.spec.text
			end
		end
		turnTo(page)
		paintHints()
	end
	local function typedEmoji(what: string)
		local recent = context.recent
		local at = table.find(recent, what)
		if at then
			table.remove(recent, at)
		end
		table.insert(recent, 1, what)
		recent[places + 1] = nil
		context.save()
	end
	local function press(key: Key)
		local does = key.spec.does
		context.play("Click")
		if not does then
			local what = characterOf(key)
			insert(what)
			shift = false
			if emoji and what ~= "" then
				typedEmoji(what)
			end
		elseif does == "Before" then
			turnTo(page - 1)
		elseif does == "After" then
			turnTo(page + 1)
		elseif does == "Group" then
			for index, one in pages do
				if one.group == key.spec.group then
					turnTo(index)
					break
				end
			end
		elseif does == "Back" then
			local from = before()
			write(string.sub(text, 1, from) .. string.sub(text, caret + 1), from)
		elseif does == "Space" then
			insert(" ")
		elseif does == "Tab" then
			insert("\t")
		elseif does == "Left" then
			write(text, before())
		elseif does == "Right" then
			write(text, after())
		elseif does == "Shift" then
			shift = not shift
		elseif does == "Caps" then
			caps = not caps
		elseif does == "Emoji" then
			showEmoji(not emoji)
			shift, held, again = false, false, nil -- the left trigger does something else now
		elseif does == "Paste" then
			if getclipboard then
				local ok, copied = pcall(getclipboard)
				if ok and type(copied) == "string" and utf8.len(copied) then
					insert(copied)
				end
			else -- few executors let scripts read what was copied. Without that, the key empties the text
				write("", 0)
			end
		else
			close(does == "Enter")
			return
		end
		paint()
	end
	local function hold(run: () -> ())
		again = { run = run, at = os.clock() + Pad.Delay }
		run()
	end
	local function pressDown(key: Key)
		local does = key.spec.does
		if does == "Back" or does == "Left" or does == "Right" or does == "Before" or does == "After" then
			hold(function()
				press(key)
			end)
		else
			press(key)
		end
	end
	local function keyFor(name: string): Key?
		for _, key in all do
			if key.spec.button == name then
				return key
			end
		end
		return nil
	end
	local function covers(point: Vector3?): boolean
		local made = whole
		return target ~= nil and made ~= nil and point ~= nil
			and (context.covers(made, point) or (mover.Visible and context.covers(mover, point)))
	end
	local function over(input: InputObject): boolean
		return covers(if board.Floats() then board.Aim("keys") else input.Position)
	end

	-- --- gamepad ---
	local function step(to: string)
		local from = focus
		if not from then
			return
		end
		if to == "Left" or to == "Right" then
			local keys = rows[from.row]
			local at = table.find(keys, from) :: number
			focus = keys[(at - 1 + (if to == "Right" then 1 else -1)) % #keys + 1]
		else
			local keys = rows[(from.row - 1 + (if to == "Down" then 1 else -1)) % #rows + 1]
			local best = keys[1]
			for _, key in keys do
				if math.abs(key.middle - from.middle) < math.abs(best.middle - from.middle) then
					best = key
				end
			end
			focus = best
		end
		context.play("Hover")
		paint()
	end
	local function head(to: string?)
		if to ~= way then
			way, again = to, nil
			if to then
				hold(function()
					step(to)
				end)
			end
		end
	end
	local function onPad(button: Enum.KeyCode, state: Enum.UserInputState, position: Vector3): boolean
		local name, begin, ended = button.Name, state == Enum.UserInputState.Begin, state == Enum.UserInputState.End
		if VRService.VREnabled then
			if name == "ButtonL2" or name == "ButtonR2" then
				if begin then
					pulled = true
				elseif ended then
					pressed, pulled = false, false
				end
				return covers(board.Aim("keys")) -- the laser clicks. The game's gun must not
			elseif name == "ButtonA" then
				local aimed: Key? = nil
				for _, key in all do
					aimed = if key.hot then key else aimed
				end
				if aimed and begin then
					pressDown(aimed)
				elseif ended then
					again = nil
				end
				return aimed ~= nil
			elseif name ~= "ButtonB" and not keyFor(name) then
				return false -- the sticks and the grips
			end
		end
		local toward = string.match(name, "^DPad(%a+)$")
		if button == Enum.KeyCode.Thumbstick1 then
			head(Pad.WayOf(position))
		elseif toward then
			if begin then
				head(toward)
			elseif ended and way == toward then
				head(nil)
			end
		elseif name == "ButtonL2" and not emoji then
			if begin or ended then
				held = begin
				paint()
			end
		elseif ended then
			again = nil
		elseif begin and name == "ButtonB" then
			close(false)
		elseif begin and (name == "ButtonL1" or name == "ButtonR1") then
			hold(function()
				write(text, if name == "ButtonL1" then before() else after())
			end)
		elseif begin then
			local key = if name == "ButtonA" then focus else keyFor(name)
			if key then
				pressDown(key)
			end
		end
		return true
	end

	-- --- opening ---
	local function build(): TextButton
		local function label(parent: Instance, name: string, size: number, at: UDim2, large: UDim2): TextLabel
			local new = Instance.new("TextLabel")
			new.Name, new.Position, new.Size, new.BackgroundTransparency = name, at, large, 1
			new.Font, new.TextSize, new.TextColor3, new.Text = Enum.Font.SourceSans, size, MUTED, ""
			new.Parent = parent
			return new
		end
		local function round(object: Instance, radius: number)
			local corner = Instance.new("UICorner")
			corner.CornerRadius, corner.Parent = UDim.new(0, radius), object
		end
		local made = Instance.new("TextButton") -- so that a click between the keys doesn't reach what is behind it
		made.Name, made.Text, made.AutoButtonColor, made.Selectable = "Keyboard", "", false, false
		made.Size, made.BackgroundColor3, made.BorderSizePixel, made.ZIndex = UDim2.new(1, -32, 0, HIGH), BACK, 0, 50
		round(made, 6)
		local most = Instance.new("UISizeConstraint")
		most.MaxSize, most.Parent = Vector2.new(WIDE, math.huge), made
		line = label(made, "Text", 24, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 0, LINE))
		line.ClipsDescendants = true
		for index, specs in ROWS do
			local keys: { Key }, x = {}, 0
			for _, spec in specs do
				local new = Instance.new("TextButton")
				new.Name, new.Text, new.AutoButtonColor, new.Selectable = spec.does or spec.text, spec.text, false, false
				new.Font, new.TextSize, new.BorderSizePixel = Enum.Font.SourceSans, if spec.does then 20 else 26, 0
				-- 4 pixels around all of the keys
				local from, part, down = x / 15, spec.width / 15, (index - 1) / 5
				new.Position = UDim2.new(from, 4 + GAP / 2 - from * 8, down, LINE + GAP / 2 - down * (LINE + 4))
				new.Size = UDim2.new(part, -GAP - part * 8, 1 / 5, -GAP - (LINE + 4) / 5)
				round(new, 4)
				local typesEmoji = not spec.does and not spec.emoji
				if typesEmoji then
					places += 1
				end
				local ring = Instance.new("UIStroke")
				ring.Color, ring.Thickness, ring.ApplyStrokeMode, ring.Enabled = WHITE, 2, Enum.ApplyStrokeMode.Border, false
				ring.Parent = new
				local letter = string.find(spec.text, "^%a$") ~= nil
				local key: Key = {
					plain = spec,
					spec = spec,
					button = new,
					small = label(new, "Small", 16, UDim2.fromOffset(6, 2), UDim2.fromOffset(16, 16)),
					hint = label(new, "Hint", 16, UDim2.new(0, 4, 0.5, -10), UDim2.fromOffset(24, 20)),
					ring = ring,
					row = index,
					middle = x + spec.width / 2,
					place = if typesEmoji then places else nil,
					hot = false,
				}
				key.small.Text = if letter then "" else spec.upper or ""
				x += spec.width
				if spec.does == "Paste" and not getclipboard then
					new.Text = "Clear"
				end
				context.onHover(new, function(hot)
					key.hot = hot
					paint()
				end)
				new.InputBegan:Connect(function(input)
					if target and context.isPress(input) and not pressed then
						pressed = true
						pressDown(key)
					end
				end)
				new.Parent = made
				table.insert(keys, key)
				table.insert(all, key)
			end
			table.insert(rows, keys)
		end
		for group, start in Emoji.Starts do
			local last = (Emoji.Starts[group + 1] or #Emoji.All + 1) - 1
			for from = start, last, places do
				table.insert(pages, { group = group, list = table.move(Emoji.All, from, math.min(from + places - 1, last), 1, {}) })
			end
		end
		mover = context.mover(made, "keys")
		mover.Position, mover.ZIndex = UDim2.new(0.5, 0, 0.5, HIGH / 2), 51
		whole = made
		return made
	end
	local function open(box: TextBox)
		-- With roblox-drawer-ui running too, its keyboard opens for this box as well. The first one gets it
		if context.shared.DrawerUITyping then
			return
		end
		context.shared.DrawerUITyping = "XboxMenu"
		target, openedAt = box, os.clock()
		shift, held, caps = false, false, false
		pressed, pulled = false, false
		text = box.Text
		first, caret = text, #text

		local made = whole or build()
		focus = rows[3][6] -- G, in the middle
		local own = board.Keys()
		made.Parent = own or context.root
		made.AnchorPoint = Vector2.new(0.5, if own then 0.5 else 1)
		made.Position = if own then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 1, -16)
		mover.Parent, mover.Visible = made.Parent, own ~= nil
		board.Front("keys")
		showEmoji(false)
		paint()
		paintText()
		made.Visible = true
		context.take(onPad)

		local function on(signal: RBXScriptSignal, run: (...any) -> ())
			table.insert(connections, signal:Connect(run))
		end
		on(RunService.RenderStepped, function()
			local repeats = again
			if not box.Parent then
				close(false, true)
			elseif repeats and os.clock() >= repeats.at then
				repeats.at = os.clock() + Pad.Repeat
				repeats.run()
			end
		end)
		on(UserInputService.InputEnded, function(input: InputObject)
			if context.isPress(input) then
				again, pressed = nil, pulled
			end
		end)
		on(UserInputService.InputBegan, function(input: InputObject)
			-- Elsewhere, so the box has lost the cursor by now, unless that was on the box
			if context.isPress(input) and not over(input) and not box:IsFocused() then
				close(false)
			end
		end)
		-- Also typed with a real keyboard
		local function sync()
			if box:IsFocused() then
				text = box.Text
				caret = if box.CursorPosition > 0 then math.min(#text, box.CursorPosition - 1) else #text
				paintText()
			end
		end
		on(box:GetPropertyChangedSignal("Text"), sync)
		on(box:GetPropertyChangedSignal("CursorPosition"), sync)
		on(box.FocusLost, function(enter: boolean, cause: InputObject?)
			local device = if cause then cause.UserInputType else nil
			-- By a click: InputBegan knows where. By nothing: a script did it, but not one that reacts to it opening
			if enter or device == Enum.UserInputType.Keyboard or (not device and os.clock() - openedAt > 0.3) then
				close(false, true)
			end
		end)
	end

	local focused = UserInputService.TextBoxFocused:Connect(function(box: TextBox)
		local pad = string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
		if not settling and not target and box:IsDescendantOf(context.menu) and (VRService.VREnabled or pad) then
			open(box)
		end
	end)

	return {
		Active = function()
			return target ~= nil
		end,
		Covers = covers,
		Over = over,
		Close = function()
			close(false)
		end,
		Destroy = function()
			close(false, true)
			focused:Disconnect()
		end,
	}
end

return Keyboard
end)()

local Classic = (function()
-- Roblox's old UI in the game, instead of today's: the top bar, or what the Xbox had in its corner, and what these open.
local ContextActionService: any = game:GetService("ContextActionService")
local CoreGui = game:GetService("CoreGui")
local GuiService: any = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui: any = game:GetService("StarterGui")
local TextChatService: any = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


local Classic = {}

Classic.Modes = { "Off", "PC 2016", "Xbox 2019" }
local ORDER = 6 -- below the Xbox menu
local TALL, COLUMN, NAME = 36, 75, 170 -- of the top bar
local OFTEN = 0.25 -- seconds between two looks at the scores
local WAKE = 2 -- seconds; Roblox's chat fades after 5, also while it is on
local DARK = Color3.fromRGB(31, 31, 31)
local MUTED, LOUD = "VoiceChat/MicLight/Muted@3x.png", "VoiceChat/MicLight/Unmuted0@3x.png"
local HURT = "rbxassetid://34854607"
local COLORS = { { 0.1, Color3.fromRGB(255, 28, 0) }, { 0.5, Color3.fromRGB(250, 235, 0) }, { 0.8, Color3.fromRGB(27, 252, 107) } } :: { { any } }
local TODAY = { { "TopBarApp", "TopBarApp" }, { "PlayerList" } } -- Roblox's own, in CoreGui

-- What the keyboard for the chat takes from the game. Start would open Roblox's own menu
local KEYS: { EnumItem } = {
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonStart, Enum.KeyCode.Thumbstick1,
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
}

type Wishes = { health: boolean, today: boolean, lower: boolean, gamepad: number?, emoji: { string } } -- see Files.Saved. They can change at any time
type Menu = { IsOpen: () -> boolean, Close: () -> () } -- the Xbox menu

-- If this executor lets us have Escape and Tab
function Classic.Works(): boolean
	return (pcall(function()
		ContextActionService:UnbindCoreAction("OldUiProbe") -- a name that nothing has: this also runs while ours are in use
	end))
end
-- The nearer a part of the bar's colors, the more of it
function Classic.ColorOf(health: number): Color3
	if health <= COLORS[1][1] then
		return COLORS[1][2]
	elseif health >= COLORS[3][1] then
		return COLORS[3][2]
	end
	local sum, weights = Vector3.zero, 0
	for _, one in COLORS do
		local color: Color3, away = one[2], health - one[1]
		if away == 0 then
			return color
		end
		sum += Vector3.new(color.R, color.G, color.B) / away ^ 2
		weights += 1 / away ^ 2
	end
	sum /= weights
	return Color3.new(sum.X, sum.Y, sum.Z)
end

-- mode: one of Classic.Modes, but not "Off". Returns what takes it all away again
function Classic.Start(mode: string, menu: Menu, wishes: Wishes, save: () -> ()): () -> ()
	local xbox = mode == "Xbox 2019"
	local me = Players.LocalPlayer :: Player
	local gui = Kit.New("ScreenGui", nil, { Name = "OldRobloxUI", ResetOnSpawn = false, DisplayOrder = ORDER, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	gui.Parent = if gethui then gethui() else CoreGui
	local root = Kit.New("Frame", gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
	local scale = Kit.New("UIScale", root, {})
	local below = if xbox then 0 else TALL
	local body = Kit.New("Frame", root, { Name = "Body", Position = UDim2.fromOffset(0, below), Size = UDim2.new(1, 0, 1, -below) }) -- all that isn't the bar
	local connections: { RBXScriptConnection } = {}
	local hidden: { [any]: boolean } = {} -- what of Roblox's was there
	local listed = not xbox -- whether the user wants the leaderboard
	local listening = false -- the gamepad is in it
	local passing = false -- the next Escape is for Roblox
	local unread, health = 0, nil :: number?
	local hub: Hub.Hub
	local list: Leaderboard.List
	local radial: Radial.Radial
	local refresh: () -> ()

	local function on(signal: any, run: (...any) -> ())
		table.insert(connections, (signal:Connect(run)))
	end
	local function core(name: string): boolean -- the game can switch parts off
		local ok, enabled = pcall(function()
			return StarterGui:GetCoreGuiEnabled((Enum.CoreGuiType :: any)[name])
		end)
		return not ok or enabled
	end
	local function send(key: Enum.KeyCode)
		pcall(function()
			local keys: any = game:GetService("VirtualInputManager" :: any)
			keys:SendKeyEvent(true, key, false, game)
			task.wait(0.05)
			keys:SendKeyEvent(false, key, false, game)
		end)
	end
	local function own()
		passing = true
		send(Enum.KeyCode.Escape)
		task.wait(0.1)
		passing = false
	end
	local function chatting(): boolean
		local ok, active = pcall(function()
			return StarterGui:GetCore("ChatActive")
		end)
		return ok and active == true
	end
	local function setChat(on: boolean) -- on also lights it up again if it has faded
		pcall(function()
			StarterGui:SetCore("ChatActive", on)
		end)
	end
	local function toggleChat()
		setChat(not chatting())
		refresh()
	end
	-- With a gamepad, one types in here, on the keyboard of the Xbox menu's search. It is off the screen: the keyboard shows the text
	local shared_: any = if getgenv then getgenv() else _G
	local box = Kit.New("TextBox", body, { Name = "Say", Position = UDim2.fromOffset(-100, -100), Size = UDim2.fromOffset(10, 10), Text = "", PlaceholderText = "Say something to everybody here. Start hides the chat", ClearTextOnFocus = false, Selectable = false })
	local wokenAt = 0
	local keyboard: Keyboard.Keyboard
	keyboard = Keyboard.New({
		shared = shared_,
		recent = wishes.emoji,
		save = save,
		root = body,
		menu = body, -- it has no other text box
		board = { -- never in VR, see typeChat
			Floats = function()
				return false
			end,
			Keys = function() end,
			Front = function() end,
		} :: any,
		covers = function(object, point)
			local at = Vector2.new(point.X, point.Y) - object.AbsolutePosition
			return at.X >= 0 and at.Y >= 0 and at.X <= object.AbsoluteSize.X and at.Y <= object.AbsoluteSize.Y
		end,
		isPress = function(input)
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end,
		onHover = function(object, paint)
			object.MouseEnter:Connect(function()
				paint(true)
			end)
			object.MouseLeave:Connect(function()
				paint(false)
			end)
		end,
		mover = function(parent)
			return Kit.New("TextButton", parent, { Name = "Mover", Visible = false })
		end,
		take = function(run)
			Kit.Unbind("Type")
			if run then
				Kit.Bind("Type", 3, KEYS, function(began, input)
					if began and input.KeyCode == Enum.KeyCode.ButtonStart then
						keyboard.Close()
						setChat(false)
						return true
					end
					return run(input.KeyCode, input.UserInputState, input.Position)
				end, true)
			end
		end,
		play = function() end,
	})
	-- The chat that everybody in the server sees, whatever tab is open
	local function channel(): any
		local ok, found = pcall(function(): any
			local all = TextChatService:FindFirstChild("TextChannels")
			local general = all and all:FindFirstChild("RBXGeneral")
			return general or TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration").TargetTextChannel
		end)
		return if ok then found else nil
	end
	box.FocusLost:Connect(function(enter: boolean)
		local text, to = box.Text, channel()
		if enter and to and string.find(text, "%S") then
			box.Text = "" -- once
			pcall(function()
				to:SendAsync(text)
			end)
		end
	end)
	local function typeChat()
		local pad = string.find(UserInputService:GetLastInputType().Name, "^Gamepad") ~= nil
		if not pad or VRService.VREnabled or shared_.DrawerUITyping or not channel() then
			toggleChat()
			return
		end
		setChat(true)
		wokenAt = os.clock()
		box.Text = ""
		box:CaptureFocus() -- opens the keyboard
	end
	-- Roblox's voice chat, nil if the user isn't in it
	local function voice(): any
		local ok, service = pcall(function()
			local internal: any = game:GetService("VoiceChatInternal" :: any)
			return if internal:GetGroupId() ~= "" then internal else nil
		end)
		return if ok then service else nil
	end
	local function muted(): boolean
		local ok, off = pcall(function()
			return voice():IsPublishPaused()
		end)
		return not ok or off
	end
	local function toggleVoice()
		pcall(function()
			voice():PublishPause(not muted())
		end)
		refresh()
	end
	local function toggleBackpack()
		send(Enum.KeyCode.Backquote)
		refresh()
	end
	local function listen(to: boolean)
		if to ~= listening then
			listening = to
			if to then
				Kit.Bind("ListFreeze", 1, { Enum.UserInputType.Gamepad1 }, function()
					return true
				end)
				Kit.Bind("List", 2, { Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonStart }, function(began)
					if began and not list.Back() then
						listed = false
						refresh()
					end
					return true
				end)
			else
				Kit.Unbind("List")
				Kit.Unbind("ListFreeze")
			end
		end
		list.Focus(to)
	end
	local function toggleList()
		listed = not listed
		refresh()
	end
	local function toggleHub()
		if hub.IsOpen() then
			hub.Close()
		else
			hub.Open()
		end
	end

	-- --- the bar, or the corner ---
	local bar = Kit.New("Frame", root, {
		Name = "TopBar", BackgroundColor3 = DARK, ZIndex = 10, Active = not xbox,
		Position = if xbox then UDim2.new(1, -360, 0, 10) else UDim2.new(), Size = if xbox then UDim2.fromOffset(350, 100) else UDim2.new(1, 0, 0, TALL),
	})
	local icons: { [string]: any } = {}
	local fill: any, holder: any, shade: any, counter: any, who: any, name: any, stats: any, stat: any
	if xbox then
		holder = Kit.New("Frame", bar, { Name = "Health", Position = UDim2.fromOffset(92, 0), Size = UDim2.new(1, -86, 0, 50), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 })
		fill = Kit.New("Frame", Kit.New("Frame", holder, { Name = "Inside", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }), { Name = "Fill", BackgroundTransparency = 0 })
		Kit.New("TextLabel", holder, { Name = "Text", Text = "Health", Position = UDim2.fromOffset(-100, 0), Size = UDim2.fromOffset(98, 50), TextSize = 36, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 })
		stat = Kit.New("Frame", bar, { Name = "Stat", Size = UDim2.new(1, 0, 0, 36) })
		for index, part in { "Name", "Value" } do
			Kit.New("TextLabel", stat, {
				Name = `Stat{part}`, Position = UDim2.fromScale((index - 1) / 2, 0), Size = UDim2.new(0.5, 0, 0, 36), TextSize = 36, ClipsDescendants = true,
				TextStrokeColor3 = Color3.fromRGB(104, 104, 104), TextStrokeTransparency = 0, TextXAlignment = if index == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			})
		end
	else
		shade = Kit.New("ImageLabel", bar, { Name = "Shadow", Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), Image = Kit.Picture("TopBar/dropshadow.png"), Visible = false })
		local function icon(id: string, picture: string, down: string, size: Vector2, up: number, run: () -> ())
			local new = Kit.New("ImageButton", bar, { Name = id, Size = UDim2.new(0, 50, 0, TALL), Selectable = false })
			local image = Kit.New("ImageLabel", new, { Name = "Icon", Position = UDim2.new(0.5, -size.X // 2, 0.5, up), Size = UDim2.fromOffset(size.X, size.Y) })
			new.Activated:Connect(run)
			icons[id] = { button = new, image = image, up = Kit.Picture(picture), down = Kit.Picture(down) }
		end
		icon("Settings", "Menu/Hamburger.png", "Menu/HamburgerDown.png", Vector2.new(32, 25), -12, toggleHub)
		icon("Chat", "Chat/Chat.png", "Chat/ChatDown.png", Vector2.new(28, 27), -13, toggleChat)
		icon("Backpack", "Backpack/Backpack.png", "Backpack/Backpack_Down.png", Vector2.new(22, 28), -14, toggleBackpack)
		icon("Voice", MUTED, LOUD, Vector2.new(48, 48), -24, toggleVoice)
		counter = Kit.New("ImageLabel", icons.Chat.image, { Name = "Counter", Position = UDim2.new(1, -12, 0, -4), Size = UDim2.fromOffset(18, 18), Image = Kit.Picture("Chat/MessageCounter.png"), Visible = false })
		Kit.New("TextLabel", counter, { Name = "Count", Position = UDim2.new(0.5, -7, 0.5, -7), Size = UDim2.fromOffset(13, 9), Font = Kit.Bold, TextSize = 14 })
		who = Kit.New("TextButton", bar, { Name = "Who", Size = UDim2.new(0, NAME, 1, 0), Selectable = false })
		name = Kit.New("TextLabel", who, { Name = "Username", Text = me.Name, Position = UDim2.fromOffset(7, 0), Font = Kit.Bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
		holder = Kit.New("Frame", who, { Name = "Health", Position = UDim2.new(0, 7, 1, -9), Size = UDim2.new(1, -14, 0, 3), BackgroundColor3 = Color3.fromRGB(228, 236, 246), BackgroundTransparency = 0 })
		fill = Kit.New("Frame", holder, { Name = "Fill", BackgroundTransparency = 0 })
		stats = Kit.New("TextButton", bar, { Name = "Stats", Selectable = false })
		who.Activated:Connect(toggleList)
		stats.Activated:Connect(toggleList)
	end
	local lower = Lower.New(bar, root)
	local overlay = Kit.New("ImageLabel", root, { Name = "Hurt", Image = HURT, Visible = false, ZIndex = -1 })
	local fading: Tween? = nil
	local function hurt()
		if fading then
			fading:Cancel()
		end
		overlay.Position, overlay.Size, overlay.Visible = UDim2.new(), UDim2.fromScale(1, 1), true
		local new = Kit.Tween(overlay, 10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromScale(-10, -10), Size = UDim2.fromScale(20, 20) })
		fading = new
		new.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				overlay.Visible = false
			end
		end)
	end
	local function showHealth()
		local human = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if not human then
			health = nil
			return
		end
		local now, most = human.Health, human.MaxHealth
		if now ~= health then
			local part = if most > 0 then math.clamp(now / most, 0, 1) else 0
			fill.Size, fill.BackgroundColor3 = UDim2.fromScale(part, 1), Classic.ColorOf(part)
			if health and health - now >= most * 0.05 and now ~= most and core("Health") then
				hurt()
			end
			health = now
		end
	end

	-- --- what it opens ---
	hub = Hub.New({
		root = body, xbox = xbox, own = own,
		today = function()
			return wishes.today
		end,
		talks = function()
			return voice() ~= nil
		end,
		keep = function(gamepad)
			wishes.gamepad = gamepad
			save()
		end,
		height = function()
			return body.AbsoluteSize.Y / scale.Scale
		end,
		changed = function()
			refresh()
		end,
	})
	list = Leaderboard.New(body, xbox, function(run)
		listed = listed and not xbox -- there it is in front of Roblox's questions
		listen(false)
		refresh()
		run()
	end, function()
		if xbox then -- its menu had no page for that
			own()
		else
			hub.Open("Report")
		end
	end)
	local chat = Chat.Start(below)
	local function slice(title: string, there: () -> boolean, run: () -> ()): Radial.Slice
		return { name = title, run = function()
			return if there() then run else nil
		end }
	end
	local function always()
		return true
	end
	radial = Radial.New(body, xbox, {
		slice("Settings", always, function()
			hub.Open()
		end),
		slice("Player List", function()
			return core("PlayerList")
		end, function()
			listed = true
			refresh()
			listen(true)
		end),
		{ -- here were the notifications: Roblox has no list of them in the game any more
			name = "Microphone",
			run = function()
				return if voice() then toggleVoice else nil
			end,
			now = function()
				return if muted() then "Unmute Mic" else "Mute Mic", if muted() then MUTED else LOUD
			end,
		},
		slice("Leave Game", always, function()
			hub.Open("Leave")
		end),
		slice("Backpack", function()
			return core("Backpack")
		end, toggleBackpack),
		slice("Chat", function()
			return core("Chat")
		end, typeChat),
	})

	function refresh()
		-- As large as on a TV
		scale.Scale = if xbox then math.max(gui.AbsoluteSize.Y / 1080, 0.1) else 1
		chat.Update()
		root.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
		body:SetAttribute("Scale", scale.Scale)
		local opened = hub.IsOpen()
		if menu.IsOpen() then
			hub.Close()
			radial.Close()
			keyboard.Close()
		elseif keyboard.Active() and os.clock() - wokenAt >= WAKE then
			wokenAt = os.clock()
			setChat(true)
		end
		local scores = core("PlayerList")
		local board = Leaderboard.Read()
		local seen = listed and scores and not opened
		if seen then
			list.Update(board)
		end
		list.Show(seen)
		if listening then
			listen(seen)
		end
		local mine: { [string]: any } = {}
		for _, group in board.groups do
			for _, entry in group.entries do
				if entry.player == me then
					mine = entry.values
				end
			end
		end
		holder.Visible = wishes.health or core("Health")
		if xbox then
			local first = board.stats[1]
			stat.Visible, stat.Position = first ~= nil and scores, UDim2.fromOffset(0, if holder.Visible then 54 else 0)
			if first then
				stat.StatName.Text, stat.StatValue.Text = ` {first}:`, if mine[first] == nil then "" else tostring(mine[first])
			end
			local high = if stat.Visible then stat.Position.Y.Offset + 36 elseif holder.Visible then 50 else 0
			bar.Size = UDim2.fromOffset(350, high)
			lower.Update(wishes.lower and high > 0)
			return
		end
		lower.Update(wishes.lower)
		local see = 0.5
		pcall(function()
			see = (me :: any).PlayerGui:GetTopbarTransparency()
		end)
		bar.BackgroundTransparency, shade.Visible = if opened then 0 else see, opened
		local active = chatting()
		if active then
			unread = 0
		end
		counter.Visible, counter.Count.Text = unread > 0, if unread < 100 then tostring(unread) else "!"
		local pack: any = CoreGui:FindFirstChild("RobloxGui")
		pack = pack and pack:FindFirstChild("Backpack")
		pack = pack and pack:FindFirstChild("Inventory")
		local x = 0
		for _, one in { { "Settings", true, opened }, { "Chat", core("Chat"), active }, { "Backpack", core("Backpack"), pack ~= nil and pack.Visible }, { "Voice", voice() ~= nil, not muted() } } :: { { any } } do
			local icon = icons[one[1]]
			icon.button.Visible, icon.button.Position = one[2], UDim2.fromOffset(x, 0)
			icon.image.Image = if one[3] then icon.down else icon.up
			x += if one[2] then 50 else 0
		end
		local count = if scores then #board.stats else 0
		local wide = count * (COLUMN + 2)
		stats.Position, stats.Size = UDim2.new(1, -wide, 0, 0), UDim2.new(0, wide, 1, 0)
		who.Position, who.Visible = UDim2.new(1, -wide - NAME, 0, 0), scores or holder.Visible
		name.Size = if holder.Visible then UDim2.new(1, -14, 0, 22) else UDim2.new(1, -14, 1, 0)
		name.TextYAlignment = if holder.Visible then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center
		for index = 1, 4 do
			local column = stats:FindFirstChild(`Column{index}`)
			if index > count then
				if column then
					column:Destroy()
				end
				continue
			end
			if not column then
				column = Kit.New("Frame", stats, { Name = `Column{index}`, Position = UDim2.fromOffset(2 + (COLUMN + 2) * (index - 1), 0), Size = UDim2.new(0, COLUMN, 1, 0) })
				Kit.New("TextLabel", column, { Name = "Title", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 10), TextSize = 14 })
				Kit.New("TextLabel", column, { Name = "Score", Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 10), TextSize = 14, Font = Kit.Bold })
			end
			local title = board.stats[index]
			column.Title.Text, column.Score.Text = title, if mine[title] == nil then "" else Leaderboard.Format(mine[title])
		end
	end

	-- --- Roblox's own, and the keys ---
	local function hide()
		for _, path in TODAY do
			local object: any = CoreGui
			for _, step in path do
				object = object and object:FindFirstChild(step)
			end
			if object and object:IsA("ScreenGui") and object.Enabled then -- also if Roblox shows it again
				hidden[object] = true
				object.Enabled = false
			end
		end
	end
	local taken = false
	Kit.Bind("Main", 0, { Enum.KeyCode.Escape, Enum.KeyCode.Tab, Enum.KeyCode.ButtonStart }, function(began, input)
		if not began then
			return taken
		end
		local key = input.KeyCode
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		taken = not passing and not GuiService.MenuIsOpen
		if not taken then
			return false
		elseif menu.IsOpen() then
			taken = key ~= Enum.KeyCode.Tab
			if taken then
				menu.Close()
			end
			if key == Enum.KeyCode.ButtonStart then
				radial.Open()
			end
		elseif key == Enum.KeyCode.Tab then
			taken = core("PlayerList")
			if taken then
				toggleList()
			end
		elseif key == Enum.KeyCode.Escape and shift then
			taken = false
		elseif hub.IsOpen() then
			hub.Back()
		elseif xbox and listed then
			toggleList()
		elseif key == Enum.KeyCode.Escape then
			radial.Close()
			hub.Open()
		else
			radial.Open()
		end
		return taken
	end)
	on(GuiService.MenuOpened, function()
		hub.Close()
		radial.Close()
		keyboard.Close()
		listen(false)
	end)
	pcall(function() -- not in games with the old chat
		on(TextChatService.MessageReceived, function()
			unread += 1
		end)
	end)
	local waited = 0
	on(RunService.Heartbeat, function(seconds: number)
		hide()
		showHealth()
		waited += seconds
		if waited >= OFTEN then
			waited = 0
			refresh()
		end
	end)
	hide()
	refresh()

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		Kit.Unbind("Main")
		listen(false)
		keyboard.Destroy()
		radial.Destroy()
		hub.Destroy()
		list.Destroy()
		chat.Destroy()
		lower.Destroy()
		gui:Destroy()
		for object in hidden do
			object.Enabled = true
		end
	end
end

return Classic
end)()

local Console = (function()
-- Roblox's main menu as it was on the Xbox One in 2019: home, games, friends and the avatar editor, in a window.
-- Drawn for a screen of 1920 x 1080 and scaled to the window. It has its own colors, whatever the theme.
-- The pictures of that app aren't part of this library. With a copy of them in Files.Folder, it uses those.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")


local Console = {}

Console.Size = Vector2.new(1920, 1080)
Console.Tabs = { "Home", "Avatar", "Games", "Friends" }

-- What the window gives the menu to work with, see Window.luau
type App = {
	press: (button: TextButton, run: () -> (), adjust: ((by: number) -> ())?) -> (), -- with the mouse, the laser or a gamepad
	onHover: (object: GuiObject, paint: (hot: boolean) -> ()) -> (),
	isPress: (input: InputObject) -> boolean,
	startDrag: (input: InputObject, move: (position: Vector3) -> (), finish: (() -> ())?) -> (),
	at: (input: InputObject) -> Vector3,
	focus: (within: Instance) -> (), -- the gamepad goes on in there
	covered: { [Instance]: GuiObject }, -- it doesn't find what is in there while that is visible
	toast: (message: string, level: string?) -> (),
	tween: (object: Instance, info: TweenInfo, goal: { [string]: any }) -> Tween, -- at once for those who want no motion
	still: () -> boolean, -- they do
	shown: () -> boolean, -- the user sees it
}
type Context = App & {
	visited: { Games.Game }, -- the last one first
	background: () -> string, -- one of BACKGROUNDS
	setBackground: (name: string) -> (),
	auto: () -> boolean?, -- it runs again in the next game. nil: this executor can't
	setAuto: (on: boolean) -> (),
	music: () -> number, -- how loud, in percent
	setMusic: (percent: number) -> (),
	sounds: () -> number,
	setSounds: (percent: number) -> (),
	mute: () -> boolean, -- the game, while the menu is open
	setMute: (on: boolean) -> (),
	classic: () -> string?, -- one of Classic.Modes. nil: this executor can't
	setClassic: (mode: string) -> (),
	health: () -> boolean, -- its health bar is always there
	setHealth: (on: boolean) -> (),
	today: () -> boolean, -- its settings have the options of today, too
	setToday: (on: boolean) -> (),
	lower: () -> boolean, -- what the game has behind its top bar or corner moves down
	setLower: (on: boolean) -> (),
	helper: () -> string, -- one of Files.HelperModes
	setHelper: (mode: string) -> (),
	loading: () -> string, -- one of Loading.Modes
	setLoading: (mode: string) -> (),
	light: () -> boolean, -- lighting from before 2019
	setLight: (on: boolean) -> (),
	arrow: () -> boolean, -- the old mouse cursor
	setArrow: (on: boolean) -> (),
	shortcut: () -> (string, string), -- that opens the menu: the key, and the gamepad's buttons. See Files.Saved
	setShortcut: (key: string, pad: string) -> (),
}
type Console = {
	Content: Frame, -- goes into a window
	Fit: (size: Vector2) -> (), -- of that window
	Go: (tab: string) -> (), -- "Editor": that of the avatar
	Step: (by: number) -> (), -- to another tab
	Back: () -> boolean, -- one page. false: it is on the first one
	Focused: (object: GuiObject?) -> (), -- by the gamepad
	Hint: (key: string) -> { does: string, run: () -> () }?, -- what that gamepad button does on this page
	Sound: (effect: string) -> boolean, -- one of EFFECTS. false: its file isn't there
	Recording: () -> boolean, -- what is pressed becomes the shortcut
	Turn: (by: number) -> boolean, -- the avatar, in radians. false: there is none here
	Destroy: () -> (),
}
type Hint = { does: string, run: () -> () }
type Screen = {
	frame: Frame,
	hints: { [string]: Hint }, -- by gamepad button
	title: string?,
	over: GuiObject?, -- it lies over the page below: what comes in from its side
	back: (() -> boolean)?, -- it went back inside of it
	left: (() -> ())?, -- it is closed for good
	turn: ((by: number) -> ())?,
}

-- As the app had them, all of it at 1920 x 1080
local WHITE = Color3.new(1, 1, 1)
local NAVY = Color3.fromRGB(8, 28, 43)
local PANEL = Color3.fromRGB(26, 57, 76)
local BLUE = Color3.fromRGB(50, 181, 255) -- what has the focus
local FAINT = Color3.fromRGB(0, 116, 189) -- the tabs that aren't picked
local CARD = Color3.fromRGB(39, 69, 82) -- behind pictures of avatars
local OWNED = Color3.fromRGB(45, 96, 128)
local GRAY = Color3.fromRGB(78, 84, 96) -- buttons, and tiles without a picture
local PLAY, PLAY_HOT = Color3.fromRGB(2, 163, 77), Color3.fromRGB(63, 198, 121)
local GREEN, RED = Color3.fromRGB(2, 183, 87), Color3.fromRGB(216, 104, 104)
local LIGHT = Color3.fromRGB(184, 184, 184)
local LINE = Color3.fromRGB(78, 78, 78)
local DIM = Color3.fromRGB(128, 128, 128)
local ENABLED, DISABLED = Color3.new(0, 0.9, 0), Color3.new(0.9, 0, 0)
local DARK = Color3.fromRGB(25, 25, 25)
local OK = Color3.fromRGB(0, 162, 255)
local WRONG = "An Error Occurred" -- the title for all that has none of its own
local THIN, BOLD = Enum.Font.SourceSansLight, Enum.Font.SourceSansBold
local CENTER = Enum.TextXAlignment.Center

-- What can be behind the pages, the best one first
local BACKGROUNDS: { { name: string, about: string, there: () -> boolean } } = {
	{ name = "Blurred", about = "The moving worlds, as on the Xbox", there = function()
		return Files.Has("blur-1.jpg")
	end },
	{ name = "Sharp", about = "The worlds in 3D. Slower", there = function()
		return Scenery.Has("City")
	end },
	{ name = "Picture", about = "Stands still", there = function()
		return true
	end },
	{ name = "Game", about = "The game you are in, darker", there = function()
		return true
	end },
}
local CLASSIC = { "The game keeps the UI of today", "The old top bar, settings and leaderboard", "The same as on the TV: larger, without the bar" } -- about Classic.Modes
local HELPER: { [string]: string } = { -- about Files.HelperModes
	Never = "Only Roblox's own way. When a game refuses, you get the link",
	["If Refused"] = "Roblox's own way first. When a game refuses, the helper starts it",
	Always = "The helper starts every game, without trying Roblox's own way",
}
local SHADE = 0.25 -- how much of the game comes through

-- The app's sounds, by what the panel calls them
local EFFECTS: { [string]: string } = {
	Click = "ButtonPress", Hover = "MoveSelection", Error = "Error", Message = "PopUp", Success = "PurchaseSuccess",
	Page = "ScreenChange", Settings = "SideMenuSlideIn", Open = "OverlayOpen",
}

local LEFT, WIDE = 100, 1720 -- what is on every TV
local TOP = 254 -- where the pages start, below the tabs
local PER_ROW = 24 -- games in a row of the list. More would be slow to draw

local MODIFIERS = {
	{ name = "Ctrl", left = Enum.KeyCode.LeftControl, right = Enum.KeyCode.RightControl },
	{ name = "Alt", left = Enum.KeyCode.LeftAlt, right = Enum.KeyCode.RightAlt },
	{ name = "Shift", left = Enum.KeyCode.LeftShift, right = Enum.KeyCode.RightShift },
}
-- A key with the modifiers that are held. A modifier alone is just itself
function Console.ComboOf(key: Enum.KeyCode): string
	local combo = ""
	for _, modifier in MODIFIERS do
		if key == modifier.left or key == modifier.right then
			return key.Name
		elseif UserInputService:IsKeyDown(modifier.left) or UserInputService:IsKeyDown(modifier.right) then
			combo ..= `{modifier.name}+`
		end
	end
	return combo .. key.Name
end

local function eased(seconds: number, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): TweenInfo
	return TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
end
local PAGE = eased(0.5)
local POPUP = eased(0.3)
local FOCUS = eased(0.2)
local SIDE = eased(0.25, nil, Enum.EasingDirection.InOut)
local TOOLS = eased(0.2, nil, Enum.EasingDirection.InOut) -- of the avatar editor
local CAMERA = eased(0.5, nil, Enum.EasingDirection.InOut)
local FADE = 1.5 -- seconds, of the music

local pictures: { [string]: string } = {}
-- One of the app's own pictures, or nil
local function art(name: string): string?
	if not pictures[name] then
		pictures[name] = Files.Asset(`{name}.png`) or ""
	end
	local found = pictures[name]
	return if found and found ~= "" then found else nil
end

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(class :: any)
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	for name, value in props do
		instance[name] = value
	end
	instance.Parent = parent
	return instance
end
local function frame(parent: Instance?, x: number, y: number, wide: number, high: number, props: { [string]: any }?): Frame
	local new = make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1 })
	for name, value in props or {} do
		new[name] = value
	end
	new.Parent = parent
	return new
end
local function filled(parent: Instance?, x: number, y: number, wide: number, high: number, color: Color3, clear: number?): Frame
	return frame(parent, x, y, wide, high, { BackgroundTransparency = clear or 0, BackgroundColor3 = color })
end
local function round(object: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end
local function text(parent: Instance?, words: string, size: number, x: number, y: number, wide: number, high: number, props: { [string]: any }?): TextLabel
	local label = make("TextLabel", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1,
		Font = Enum.Font.SourceSans, Text = words, TextSize = size, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for name, value in props or {} do
		label[name] = value
	end
	label.Parent = parent
	return label
end
local function image(parent: Instance?, content: string, x: number, y: number, wide: number, high: number, props: { [string]: any }?): ImageLabel
	local label = make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1, Image = content })
	for name, value in props or {} do
		label[name] = value
	end
	label.Parent = parent
	return label
end
local function button(parent: Instance?, name: string, x: number, y: number, wide: number, high: number): TextButton
	return make("TextButton", {
		Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), BackgroundColor3 = GRAY,
		AutoButtonColor = false, Text = "", Font = Enum.Font.SourceSans, TextSize = 36, TextColor3 = WHITE,
	}, parent)
end
-- As large as what is put in it: its CanvasSize is set by hand, as Roblox's own way to is off with a UIScale
local function scroller(parent: Instance?, x: number, y: number, wide: number, high: number, across: boolean): ScrollingFrame
	return make("ScrollingFrame", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
		ScrollingDirection = if across then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
		ScrollBarThickness = if across then 0 else 8, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6, Selectable = false,
	}, parent)
end
local function clear(parent: Instance)
	for _, child in parent:GetChildren() do
		child:Destroy()
	end
end
local function measure(words: string, size: number, font: Enum.Font?, within: number?): Vector2
	return TextService:GetTextSize(words, size, font or Enum.Font.SourceSans, Vector2.new(within or 1e4, 1e4))
end

function Console.New(context: Context): Console
	local content = frame(nil, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Console", ClipsDescendants = true, BackgroundTransparency = 0, BackgroundColor3 = NAVY })
	-- In the middle. On a screen of another shape, only the world and the background reach the edges
	local canvas = frame(content, 0, 0, Console.Size.X, Console.Size.Y, {
		Name = "Canvas", ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	})
	local scale = make("UIScale", {}, canvas)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 130, 150)) }, content)
	local world: Scenery.World? = nil
	local worldIs = "" -- which background it is for
	local worldHidden = false -- the room of the avatar editor is in front of it
	-- The one the user chose, or the next one if its files aren't there
	local function backgroundOf(): number
		local from = 1
		for index, one in BACKGROUNDS do
			if one.name == context.background() then
				from = index
			end
		end
		while not BACKGROUNDS[from].there() do -- the picture always is
			from += 1
		end
		return from
	end
	local function paintWorld()
		local name = BACKGROUNDS[backgroundOf()].name
		if world and worldIs ~= name then
			world.Destroy()
			world = nil
		end
		if not world and (name == "Blurred" or name == "Sharp") then
			local new = (if name == "Blurred" then Scenery.Film else Scenery.World)(context.shown, context.still)
			new.Frame.ZIndex, new.Frame.Parent = 0, content
			world, worldIs = new, name
		end
		if world then
			world.Frame.Visible = not worldHidden
		end
		local through = name == "Game" and not worldHidden
		content.BackgroundTransparency = if through then SHADE else 0
		local picture = content:FindFirstChild("Background") :: ImageLabel?
		if picture then
			picture.Visible = not through
		end
	end
	-- The old music, while the user sees the menu. It fades in and out, also after the menu is closed
	local tune = Files.Asset("music.ogg")
	local listening: RBXScriptConnection? = nil
	local hush = Hush.New(content)
	local function fader(): (on: boolean, seconds: number) -> number
		local part = 0
		return function(on, seconds)
			part = math.clamp(part + (if on then seconds else -seconds) / FADE, 0, 1)
			return if part < 0.5 then 2 * part ^ 2 else 1 - 2 * (1 - part) ^ 2
		end
	end
	local function startMusic()
		local sound = if tune then make("Sound", { Name = "Music", SoundId = tune, Looped = true }, content) :: Sound else nil
		local playing = false
		local fade, fadeGame = fader(), fader()
		listening = RunService.Heartbeat:Connect(function(seconds)
			local shown = context.shown()
			hush.Set(1 - fadeGame(shown and context.mute(), seconds))
			if not sound then
				return
			end
			local percent = context.music()
			local loud = fade(shown, seconds)
			sound.Volume = percent / 100 * loud
			local wanted = percent > 0 and loud > 0
			if wanted ~= playing then
				playing = wanted
				if wanted then
					sound:Resume()
				else
					sound:Pause()
				end
			end
		end)
	end
	local effects: { [string]: Sound } = {}
	local waiting: Sound? = nil
	local playedAt = -math.huge
	-- One press can mean several things: only the last one is heard
	local function play(name: string): boolean
		local effect = effects[name]
		if not effect then
			return false
		elseif name == "Hover" and (waiting or os.clock() - playedAt < 0.1) then
			return true -- a new page came under the mouse
		end
		if not waiting then
			task.defer(function()
				local last = waiting :: Sound
				waiting, playedAt = nil, os.clock()
				last.Volume = context.sounds() / 100 * (if last == effects.Hover then 0.35 else 1)
				last:Play()
			end)
		end
		waiting = effect
		return true
	end
	local background = art("background")
	if background then
		image(content, background, 0, 0, 0, 0, { Name = "Background", ZIndex = -1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop })
	end

	-- Every page comes in from the right and fades in. In a CanvasGroup only meanwhile: that can blur text
	local function enter(page: Frame, home: Instance)
		if context.still() then
			return
		end
		local veil = make("CanvasGroup", {
			Name = "Veil", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(258, 0), BackgroundTransparency = 1, GroupTransparency = 1,
		}, home)
		page.Parent = veil
		context.tween(veil, PAGE, { GroupTransparency = 0, Position = UDim2.new() }).Completed:Connect(function()
			if page.Parent == veil then
				page.Parent = home
			end
			veil:Destroy()
		end)
	end
	local function fadeIn(picture: ImageLabel)
		picture.ImageTransparency = 1
		context.tween(picture, PAGE, { ImageTransparency = 0 })
	end

	local screens: { Screen } = {}
	local lights: { [GuiObject]: (on: boolean) -> () } = {}
	local lit: GuiObject? = nil
	local currentTab = ""
	local onTabs = false -- a gamepad is on the tabs: they switch the page, and it stays there
	local body: Frame -- the page below the tabs
	local paintTabs: () -> ()
	local onTabsChanged: (() -> ())? = nil -- for the page
	local go: (tab: string) -> ()
	local openGame: (universe: number, name: string) -> ()
	local openList: (title: string, read: () -> { Games.Game }) -> ()
	local openEditor: () -> ()

	local function arrive(within: Instance)
		if not onTabs then
			context.focus(within)
		end
	end

	-- What can be pressed gets a white frame with a blue glow under the mouse, the laser or the gamepad
	-- hot: draws it in another way, too. pad: it is the gamepad. bare: without the frame
	local function pressable(object: TextButton, radius: number, run: () -> (), hot: ((on: boolean, pad: boolean) -> ())?, adjust: ((by: number) -> ())?, bare: boolean?)
		local light: GuiObject? = nil
		if not bare then
			local glow = art("selector")
			local around = if glow then 7 else 4
			local new: GuiObject = if glow
				then image(object, glow, -around, -around, 0, 0, { ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(31, 31, 63, 63) })
				else frame(object, -around, -around, 0, 0)
			new.Name, new.Visible, new.ZIndex = "Light", false, 5
			new.Size = UDim2.new(1, around * 2, 1, around * 2)
			if not glow then
				round(new, radius + around)
				make("UIStroke", { Color = WHITE, Thickness = 4 }, new)
			end
			light = new
		end
		local function paint(on: boolean, pad: boolean)
			if light then
				light.Visible = on
			end
			if hot then
				hot(on, pad)
			end
		end
		lights[object] = function(on)
			paint(on, true)
		end
		object.Destroying:Connect(function()
			lights[object] = nil
		end)
		context.onHover(object, function(on)
			if on then
				play("Hover")
			end
			paint(on, false)
		end)
		context.press(object, run, adjust)
	end
	-- A button with words, that changes its color. Returns its label, too
	local function action(parent: Instance, words: string, x: number, y: number, wide: number, high: number, color: Color3, hot: Color3, run: () -> ()): (TextButton, TextLabel)
		local new = button(parent, words, x, y, wide, high)
		new.BackgroundColor3 = color
		round(new, 4)
		local label = text(new, words, 36, 0, 0, wide, high, { TextXAlignment = CENTER })
		pressable(new, 4, run, function(on)
			new.BackgroundColor3, label.TextColor3 = if on then hot else color, if on then DARK else WHITE
		end, nil, true)
		return new, label
	end

	-- A bar with a knob, its name and value above it. get: nil if there is none yet. amount: shows the value instead.
	-- Returns what draws it again
	local function slider(parent: Instance, name: string, x: number, y: number, wide: number, low: number, high: number, step: number, get: () -> number?, set: (value: number) -> (), say: (value: number) -> string, amount: TextLabel?): () -> ()
		if not amount then
			text(parent, name, 28, x, y, wide - 200, 30)
		end
		local value_ = amount or text(parent, "", 28, x + wide - 200, y, 200, 30, { Name = "Amount", TextXAlignment = Enum.TextXAlignment.Right })
		local bar = button(parent, name, x, y + 42, wide, 48)
		bar.BackgroundTransparency = 1
		local track = filled(bar, 0, 18, wide, 12, WHITE, 0.5)
		round(track, 6)
		local fill = filled(track, 0, 0, 0, 12, BLUE)
		round(fill, 6)
		local knob = frame(bar, 0, 0, 48, 48, { BackgroundTransparency = 0, BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0) })
		round(knob, 24)
		local function paint()
			local value = get()
			if value then
				local part = math.clamp((value - low) / (high - low), 0, 1)
				value_.Text = say(value)
				fill.Size, knob.Position = UDim2.new(part, 0, 1, 0), UDim2.fromScale(part, 0)
			end
		end
		local function change(value: number)
			if get() then
				local near = math.floor(value / step + 0.5) * step
				set(math.clamp(math.floor(near * 100 + 0.5) / 100, low, high)) -- 0.7, not 0.7000000000000001
				paint()
			end
		end
		paint()
		pressable(bar, 24, function() end, function(on)
			knob.BackgroundColor3 = if on then BLUE else WHITE
		end, function(by)
			change((get() or low) + by * step)
		end)
		bar.InputBegan:Connect(function(input)
			if context.isPress(input) then
				local function follow(position: Vector3)
					change(low + (high - low) * math.clamp((position.X - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1))
				end
				follow(context.at(input))
				context.startDrag(input, follow)
			end
		end)
		return paint
	end

	-- Shows something that has to be waited for, or why it isn't there
	local function fetch(parent: GuiObject, read: () -> any, show: (result: any) -> ())
		local size = parent.Size
		local note = text(parent, "Loading…", 36, 0, 0, 0, 0, {
			Name = "Note", Size = UDim2.new(1, 0, 0, math.min(size.Y.Offset, 600)), TextColor3 = LIGHT, TextWrapped = true, TextXAlignment = CENTER,
		})
		local wheel = art("spinner")
		if wheel then
			note.Text = ""
			local round_ = image(note, wheel, 0, 0, 100, 100, { Name = "Wheel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			context.tween(round_, TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
		end
		task.spawn(function()
			local ok, result = pcall(read)
			if note.Parent == nil then
				return -- the user went on meanwhile
			end
			clear(note)
			if ok then
				note:Destroy()
				show(result)
			else
				note.Text = tostring(result)
			end
		end)
	end

	-- --- pages on top of each other ---
	local function back(quick: boolean?): boolean
		local top = screens[#screens]
		if top and top.back and top.back() then
			return true
		elseif #screens < 2 then
			return false
		end
		table.remove(screens)
		if top.left then
			top.left()
		end
		local below, over = screens[#screens].frame, top.over
		context.covered[below] = nil
		if over and not quick then
			play("Message")
			top.frame.Name = "Gone"
			if over.Name == "SideBar" then
				context.tween(over, SIDE, { Position = UDim2.fromOffset(Console.Size.X, 0) })
			else
				over.Visible = false
			end
			context.tween(top.frame, SIDE, { BackgroundTransparency = 1 }).Completed:Connect(function()
				top.frame:Destroy()
			end)
		else
			top.frame:Destroy()
			below.Visible = true
			if not over then
				play("Page")
				if not quick then
					enter(below, canvas)
				end
			end
		end
		context.focus(below)
		return true
	end
	local function push(): Screen
		local new: Screen = {
			frame = frame(canvas, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Screen" }),
			hints = {}, title = nil, over = nil, back = nil, left = nil, turn = nil,
		}
		table.insert(screens, new)
		return new
	end
	-- At the bottom: X on the right, Y on the left. They can be pressed, too
	local function hint(screen: Screen, key: string, does: string, run: () -> ())
		screen.hints[key] = { does = does, run = run }
		local wide = 83 + 8 + measure(does, 42).X + 6
		local new = button(screen.frame, does, if key == "ButtonX" then LEFT + WIDE - wide else LEFT, 957, wide, 83)
		new.BackgroundTransparency, new.ZIndex = 1, 3
		local picture = art(if key == "ButtonX" then "button-x" else "button-y")
		if picture then
			image(new, picture, 0, 0, 83, 83)
		else
			local ring = text(new, string.sub(key, -1), 42, 12, 12, 60, 60, { TextXAlignment = CENTER })
			round(ring, 30)
			make("UIStroke", { Color = WHITE, Thickness = 3 }, ring)
		end
		text(new, does, 42, 91, 0, wide - 91, 83, { TextTruncate = Enum.TextTruncate.None })
		pressable(new, 8, run)
	end
	-- stays: it moves its parts itself
	local function open(title: string, stays: boolean?): Screen
		play("Page")
		local below = screens[#screens]
		below.frame.Visible = false
		local new = push()
		new.title = title
		local from = below.title or currentTab
		local way = button(new.frame, "Back", LEFT, 36, 56 + measure(from, 36).X + 10, 56)
		way.BackgroundTransparency = 1
		local arrow = art("back")
		if arrow then
			image(way, arrow, 0, 4, 48, 48)
		else
			local ring = text(way, "◀", 22, 0, 4, 48, 48, { TextXAlignment = CENTER })
			round(ring, 24)
			make("UIStroke", { Color = WHITE, Thickness = 3 }, ring)
		end
		text(way, from, 36, 56, 0, measure(from, 36).X + 10, 56)
		text(new.frame, title, 60, LEFT + 16, 162, 1500, 64, { Name = "Title", Font = THIN })
		pressable(way, 8, function()
			back()
		end)
		if not stays then
			enter(new.frame, canvas)
		end
		return new
	end
	-- Something over the page, which gets darker. over: what doesn't close it when it is pressed
	local function cover(effect: string, build: (screen: Screen) -> GuiObject)
		local below = screens[#screens].frame
		local new = push()
		play(effect)
		local shade = new.frame
		shade.BackgroundColor3, shade.Active, shade.ZIndex = Color3.new(), true, 10
		context.covered[below] = shade -- a gamepad doesn't find what is below
		local over = build(new)
		new.over = over
		context.tween(shade, SIDE, { BackgroundTransparency = 0.3 })
		shade.InputBegan:Connect(function(input)
			if context.isPress(input) and screens[#screens] == new then
				local at = context.at(input)
				local low, high = over.AbsolutePosition, over.AbsolutePosition + over.AbsoluteSize
				if at.X < low.X or at.X > high.X or at.Y < low.Y or at.Y > high.Y then
					back()
				end
			end
		end)
		context.focus(shade)
	end
	-- What went wrong, until it is closed. code: the app's own number for it
	local function fail(title: string, message: string, code: number)
		local top = screens[#screens].over
		if top and top.Name == "Error" then
			back(true) -- only the last one
		end
		cover("Error", function(screen)
			local box = filled(screen.frame, 0, 225, Console.Size.X, 690, PANEL)
			box.Name = "Error"
			local icon = art("error")
			if icon then
				image(box, icon, LEFT + 288 - 321 / 2, 345 - 264 / 2, 321, 264)
			else
				text(box, "!", 300, LEFT, 195, 576, 300, { TextXAlignment = CENTER, Font = BOLD })
			end
			text(box, title, 60, 776, 104, 1044, 64, { Name = "Title" })
			text(box, `{message}\nError Code: {code}`, 42, 776, 198, 762, 304, {
				Name = "Message", Font = THIN, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			})
			local ok = button(box, "Ok", 776, 524, 320, 66)
			ok.BackgroundColor3, ok.Text, ok.TextColor3 = OK, "Ok", DARK
			pressable(ok, 0, function()
				back()
			end)
			return box
		end)
	end
	-- The menu that comes in from the right. words: if there is nothing to pick
	local function sideBar(entries: { Hint }, words: string)
		cover("Settings", function(screen)
			local bar = filled(screen.frame, Console.Size.X, 0, 576, Console.Size.Y, PANEL)
			bar.Name = "SideBar"
			for index, entry in entries do
				local new = button(bar, entry.does, 0, 156 + (index - 1) * 75, 576, 75)
				new.BackgroundColor3, new.BackgroundTransparency = BLUE, 1
				local label = text(new, entry.does, 48, 65, 0, 500, 75)
				pressable(new, 0, function()
					back()
					entry.run()
				end, function(on)
					new.BackgroundTransparency, label.TextColor3 = if on then 0 else 1, if on then DARK else WHITE
				end, nil, true)
			end
			if #entries == 0 then
				text(bar, words, 32, 65, 156, 411, 400, { TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top })
			end
			context.tween(bar, SIDE, { Position = UDim2.fromOffset(Console.Size.X - 576, 0) })
			return bar
		end)
	end

	-- --- games ---
	local known: { [number]: Games.Details } = {}
	local function detailsOf(universe: number): Games.Details
		local found = known[universe] or Games.Details(universe)
		known[universe] = found
		return found
	end
	local function join(place: number, server: string?)
		local uncover = Loading.Show(context.loading(), place)
		if not uncover then
			context.toast("Joining…")
		end
		Games.Join(place, server, function(why)
			if uncover then
				uncover()
			end
			-- Many games don't let anything send players to someone else's game
			local link = if server
				then `https://www.roblox.com/games/start?placeId={place}&gameInstanceId={server}`
				else `https://www.roblox.com/games/{place}`
			local copied = setclipboard ~= nil and pcall(setclipboard, link)
			fail("Unable to Join", `{why}\n{if copied then `The link to {if server then "their server" else "the game"} is copied, open it in a browser.` else link}`, 112)
		end, context.helper(), function()
			if not uncover then
				context.toast("The helper starts it from outside…")
			end
		end)
	end
	-- How many like it: green, then red. Grey without any votes
	local function rating(parent: Instance, x: number, y: number, up: number, down: number)
		local bar = frame(parent, x, y, 203, 16, { Name = "Rating" })
		local shape = art("rating")
		local function paint(within: Instance, color: Color3)
			if shape then
				image(within, shape, 0, 0, 203, 16, { ImageColor3 = color })
			else
				filled(within, 0, 0, 203, 16, color)
			end
		end
		paint(bar, if up + down > 0 then RED else GRAY)
		if up > 0 then
			paint(frame(bar, 0, 0, 0, 0, { Name = "Liked", Size = UDim2.fromScale(up / (up + down), 1), ClipsDescendants = true }), GREEN)
		end
	end
	-- One line: the rating, and who made it
	local function factsOf(parent: Instance, y: number, found: Games.Details)
		local line = frame(parent, 0, y, 900, 30, { Name = "Facts" })
		local function icon(name: string, x: number, size: number)
			local picture = art(name)
			if picture then
				image(line, picture, x, 15 - size / 2, size, size)
			end
		end
		icon("up", 0, 28)
		rating(line, 38, 7, found.up, found.down)
		icon("down", 251, 28)
		icon("dot", 303, 10)
		icon("roblox", 337, 24)
		text(line, found.by, 30, 369, 0, 530, 30)
	end
	local function card(parent: Instance, one: Games.Game, x: number, y: number, size: number, hot: ((on: boolean, pad: boolean) -> ())?): (TextButton, Frame)
		local new = button(parent, one.name, x, y, size, size)
		local inside = frame(new, 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
		text(inside, one.name, 28, 16, 0, 0, 0, { Size = UDim2.new(1, -32, 1, 0), TextWrapped = true, TextColor3 = LIGHT, TextXAlignment = CENTER })
		fadeIn(image(inside, Games.Icon(one.universe, if size > 256 then 512 else 256), 0, 0, 0, 0, { Name = "Picture", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop }))
		pressable(new, 0, function()
			openGame(one.universe, one.name)
		end, hot)
		return new, inside
	end
	-- Its name comes up from its lower edge while it has the focus. inside: where the rest of it is
	local function popup(inside: Frame, words: string, size: number): (on: boolean, pad: boolean) -> ()
		local high = math.min(measure(words, 42, THIN, size - 32).Y + 14, size * 0.75)
		local box = filled(inside, 0, 0, size, high, Color3.new(), 0.3)
		box.Name, box.Position = "Popup", UDim2.fromScale(0, 1)
		text(box, words, 42, 16, 6, size - 32, high - 12, { Font = THIN, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		return function(on, _)
			context.tween(box, POPUP, { Position = UDim2.new(0, 0, 1, if on then -high else 0) })
		end
	end
	local function tile(parent: Instance, one: Games.Game, x: number, y: number, size: number)
		local rise: (on: boolean, pad: boolean) -> ()
		local _, inside = card(parent, one, x, y, size, function(on, pad)
			rise(on, pad)
		end)
		rise = popup(inside, one.name, size)
	end
	-- One tile that has the focus is larger, and the others give way. For a gamepad, it is also the first one on the left.
	-- stays: it stays the larger one. picked: is told about it. Returns what makes one the larger one
	local function carousel(row: ScrollingFrame, games: { Games.Game }, small: number, big: number, gap: number, stays: boolean, picked: (index: number?, pad: boolean) -> ()): (index: number) -> ()
		local cards: { TextButton } = {}
		local now: number? = nil
		local pitch, extra = small + gap, (big - small) / 2
		local function place(index: number?, info: TweenInfo)
			now = index
			for at, one in cards do
				local shift = if not index or at == index then 0 elseif at < index then -extra else extra
				local size = if at == index then big else small
				context.tween(one, info, {
					Position = UDim2.fromOffset(LEFT + extra + (at - 1) * pitch + small / 2 + shift, row.Size.Y.Offset / 2), Size = UDim2.fromOffset(size, size),
				})
			end
		end
		for index = 1, #games do
			local new = card(row, games[index], 0, 0, big, function(on, pad)
				if on then
					place(index, FOCUS)
					if pad then
						context.tween(row, FOCUS, { CanvasPosition = Vector2.new((index - 1) * pitch * scale.Scale, 0) })
					end
					picked(index, pad)
				elseif now == index and not stays then
					place(nil, FOCUS)
					picked(nil, pad)
				end
			end)
			new.AnchorPoint = Vector2.new(0.5, 0.5)
			table.insert(cards, new)
		end
		row.CanvasSize = UDim2.fromOffset(LEFT * 2 + extra * 2 + #games * pitch - gap, 0)
		place(nil, eased(0))
		return function(index)
			place(index, eased(0))
		end
	end

	-- Adds a game to the player's favorites, or takes it from them. Returns what tells it which game it is for
	local function favoriteButton(parent: Instance, x: number, y: number): (place: number) -> ()
		local current = 0
		local favorite, asking = false, false
		local paint: () -> ()
		local new, label = action(parent, "Favorite", x, y, 228, 72, GRAY, BLUE, function()
			if asking then
				return
			end
			asking = true
			local place = current
			local ok, done = pcall(Avatar.SetFavorite, place, not favorite)
			asking = false
			if not ok then
				fail("Cannot Favorite Game", tostring(done), 301)
			elseif done then
				context.toast(if favorite then "Removed from your favorites." else "Added to your favorites.", "Success")
				if place == current then
					favorite = not favorite
					paint()
				end
			end
		end)
		local star = art("favorite")
		local mark = if star then image(new, star, 16, 20, 32, 31) else nil
		function paint()
			if new.Parent then
				label.Text = if favorite then "Favorited" else "Favorite"
				label.Position = UDim2.fromOffset(if favorite and mark then 24 else 0, 0)
				if mark then
					mark.Visible = favorite
				end
			end
		end
		paint()
		return function(place)
			current, favorite = place, false
			paint()
			task.spawn(function()
				local ok, on = pcall(Avatar.Favorite, place)
				if ok and place == current then
					favorite = on
					paint()
				end
			end)
		end
	end

	-- One picture after the other, in front of the page
	local function openPictures(list: { string }, index: number)
		cover("Open", function(screen)
			local strip = filled(screen.frame, 0, 226, Console.Size.X, 668, PANEL)
			strip.Name, strip.ClipsDescendants = "Pictures", true
			local picture = image(strip, list[index], 445, 44, 1030, 580, { Name = "Picture", ScaleType = Enum.ScaleType.Fit })
			local count = text(strip, "", 36, 0, 624, Console.Size.X, 44, { TextXAlignment = CENTER })
			local function say()
				count.Text = `{index}/{#list}`
			end
			say()
			for _, way in if #list > 1 then { -1, 1 } else {} do
				local new = button(strip, if way < 0 then "Previous" else "Next", if way < 0 then 300 else 1540, 274, 80, 120)
				new.BackgroundTransparency, new.Text = 1, if way < 0 then "◀" else "▶"
				pressable(new, 4, function()
					index = (index - 1 + way) % #list + 1
					picture.Image = list[index]
					picture.Position = UDim2.fromOffset(445 + way * Console.Size.X, 44)
					context.tween(picture, SIDE, { Position = UDim2.fromOffset(445, 44) })
					say()
				end)
			end
			return strip
		end)
	end

	function openGame(universe: number, name: string)
		local screen = open(name)
		local page = frame(screen.frame, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Game" })
		local row = scroller(page, 0, 250, Console.Size.X, 690, true)
		row.Name = "Row"
		fetch(row, function()
			return detailsOf(universe)
		end, function(found: Games.Details)
			local start = LEFT + 8
			image(row, Games.Icon(universe, 512), start, 28, 566, 566, { Name = "Icon", BackgroundTransparency = 0, BackgroundColor3 = GRAY })
			local x = start + 566 + 38
			local function column(title: string, wide: number): Frame
				local new = frame(row, x, 0, wide, 640, { Name = title })
				text(new, title, 28, 0, 0, wide, 33)
				x += wide
				return new
			end
			local function line()
				filled(row, x + 32, 33, 2, 566, LINE)
				x += 32 + 2 + 52
			end

			local about = column("Rating & Description", 394)
			local votes = found.up + found.down
			rating(about, 96, 74, found.up, found.down)
			local words = text(about, if votes == 0 then "Be the first to rate it" else "", 28, 0, 112, 394, 30, { TextXAlignment = CENTER, Font = BOLD })
			if votes > 0 then
				text(about, Games.Long(found.up), 28, 0, 112, 180, 30, { TextColor3 = GREEN })
				text(about, Games.Long(found.down), 28, 214, 112, 180, 30, { TextColor3 = RED, TextXAlignment = Enum.TextXAlignment.Right })
			end
			local function rate()
				if universe ~= game.GameId then
					fail("Cannot Vote", "You must play this game before voting.", 202)
					return
				end
				local ok, done = pcall(Games.Rate)
				if not ok then
					fail(WRONG, `Couldn't rate it: {done}`, 0)
				elseif done then
					context.toast("Roblox has your rating.", "Success")
					if words.Parent then
						words.Text = ""
					end
				end
			end
			for _, thumb in { "Like", "Dislike" } do
				local new = button(about, thumb, if thumb == "Like" then 18 else 311, 43, 66, 66)
				new.BackgroundTransparency = 1
				local off, on_ = art(string.lower(thumb)), art(`{string.lower(thumb)}-on`)
				local picture = if off then image(new, off, 9, 9, 48, 48) else nil
				if not picture then
					new.Text, new.TextSize = thumb, 24
				end
				pressable(new, 4, rate, function(on)
					if picture then
						picture.Image = (if on then on_ else nil) or off or ""
					end
				end)
			end
			filled(about, 0, 147, 362, 2, LINE)
			local box = scroller(about, 0, 169, 394, 430, false)
			local long = text(box, found.about, 28, 0, 0, 380, 0, {
				Name = "About", TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top, AutomaticSize = Enum.AutomaticSize.Y,
			})
			local function fit()
				box.CanvasSize = UDim2.fromOffset(0, long.AbsoluteSize.Y / math.max(scale.Scale, 0.01))
			end
			long:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
			fit()
			line()

			if #found.pictures > 2 then
				local images = column("Game Images", 630)
				for index, spot in { { 0, 33, 630, 374 }, { 0, 415, 310, 184 }, { 320, 415, 310, 184 } } do
					local new = button(images, `Picture {index}`, spot[1], spot[2], spot[3], spot[4])
					fadeIn(image(new, found.pictures[index], 0, 0, spot[3], spot[4], { Name = "Picture", ScaleType = Enum.ScaleType.Crop }))
					pressable(new, 0, function()
						openPictures(found.pictures, index)
					end)
				end
				x += 52
			end

			local badges = frame(row, x, 0, 568, 640, { Name = "Badges", Visible = false })
			local more = frame(row, 0, 0, 386, 640, { Name = "More Details" })
			text(more, "More Details", 28, 0, 0, 386, 33)
			for index, one in {
				{ "Last updated", found.updated }, { "Created", found.created }, { "Max players", tostring(found.most) }, { "Created by", found.by },
				{ "Playing", Games.Long(found.game.playing or 0) }, { "Visits", Games.Short(found.visits) },
			} do
				text(more, one[1], 24, 0, 70 + (index - 1) * 92, 386, 26, { TextColor3 = LIGHT })
				text(more, one[2], 42, 0, 98 + (index - 1) * 92, 386, 46, { Font = THIN })
			end
			local function settle(at: number) -- where the last column is
				more.Position = UDim2.fromOffset(at, 0)
				row.CanvasSize = UDim2.fromOffset(at + 386 + LEFT, 0)
			end
			settle(x)
			task.spawn(function()
				local ok, list = pcall(Games.Badges, universe)
				if not ok or #list == 0 or badges.Parent == nil then
					return
				end
				badges.Visible = true
				text(badges, "Badges", 28, 0, 0, 568, 33)
				for index, badge in list do
					local new = button(badges, badge.name, (index - 1) % 2 * 291, 33 + (index - 1) // 2 * 291, 277, 277)
					new.BackgroundColor3, new.BackgroundTransparency = if badge.owned then OWNED else Color3.fromRGB(13, 28, 38), if badge.owned then 0 else 0.5
					local inside = frame(new, 0, 0, 277, 277, { ClipsDescendants = true })
					image(inside, `rbxthumb://type=BadgeIcon&id={badge.id}&w=150&h=150`, 24, 24, 228, 228)
					local check = art("check")
					if badge.owned and check then
						image(inside, check, 234, 8, 35, 35)
					end
					pressable(new, 0, function() end, popup(inside, badge.name, 277))
				end
				settle(x + 568 + 86)
				filled(row, x + 568 + 32, 33, 2, 566, LINE)
			end)

			local start_ = action(page, "Play", LEFT, 963, 228, 72, PLAY, PLAY_HOT, function()
				join(found.game.place)
			end)
			favoriteButton(page, LEFT + 238, 963)(found.game.place)
			context.focus(start_.Parent :: Instance)
		end)
	end

	-- A field for the name of a game
	local function askSearch()
		local box: TextBox
		cover("Open", function(screen)
			local field = button(screen.frame, "Field", 510, 420, 900, 100)
			field.BackgroundColor3 = PANEL
			round(field, 8)
			box = make("TextBox", {
				Name = "Box", Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -64, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = 42,
				TextColor3 = WHITE, PlaceholderText = "Search for a game", PlaceholderColor3 = LIGHT, Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
			}, field)
			pressable(field, 8, function()
				box:CaptureFocus()
			end)
			box.FocusLost:Connect(function(enter_: boolean)
				local words = string.match(box.Text, "^%s*(.-)%s*$") or ""
				if enter_ and words ~= "" then
					back()
					openList(`Searching for "{words}"`, function()
						return Games.Search(words)
					end)
				end
			end)
			return field
		end)
		box:CaptureFocus()
	end

	-- Games in one row, the one with the focus larger, and what it is below that
	function openList(title: string, read: () -> { Games.Game })
		local screen = open(title)
		hint(screen, "ButtonX", "Search", askSearch)
		local page = screen.frame
		local row = scroller(page, 0, 265, Console.Size.X, 480, true)
		row.Name = "Rows"
		fetch(row, read, function(found: { Games.Game })
			if #found == 0 then
				text(row, "No games found.", 48, 0, 0, Console.Size.X, 480, { TextColor3 = LIGHT, TextXAlignment = CENTER })
				return
			end
			local list = table.move(found, 1, math.min(60, #found), 1, {})
			local name = text(page, "", 60, LEFT + 18, 742, 1500, 62, { Name = "Name", Font = THIN })
			local facts = frame(page, LEFT + 18, 804, 1500, 120)
			local current = 0
			action(page, "Play", LEFT + 18, 950, 228, 72, PLAY, PLAY_HOT, function()
				join(list[current].place)
			end)
			local favor = favoriteButton(page, LEFT + 256, 950)
			local function pick(index: number)
				if index == current then
					return
				end
				current = index
				local one = list[index]
				name.Text = one.name
				clear(facts)
				task.delay(0.2, function() -- not for those that are only passed
					if current ~= index or page.Parent == nil then
						return
					end
					favor(one.place)
					local ok, details = pcall(detailsOf, one.universe)
					if ok and current == index and facts.Parent then
						factsOf(facts, 0, details)
						text(facts, details.about, 32, 0, 50, 850, 68, { Font = THIN, TextColor3 = LIGHT, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
					end
				end)
			end
			local start = carousel(row, list, 300, 450, 18, true, function(index)
				if index then
					pick(index)
				end
			end)
			start(1)
			pick(1)
			context.focus(row)
		end)
	end
	local function moreButton(parent: Instance, title: string, games: { Games.Game }, x: number, y: number)
		local new = button(parent, "More", x, y, 108, 50)
		local off, on_ = art("more"), art("more-on")
		local picture = if off then image(new, off, 0, 0, 108, 50) else nil
		if picture then
			new.BackgroundTransparency = 1
		else
			new.Text = "…"
			round(new, 4)
		end
		pressable(new, 4, function()
			openList(title, function()
				return games
			end)
		end, function(on)
			if picture then
				picture.Image = (if on then on_ else nil) or off or ""
			else
				new.BackgroundColor3, new.TextColor3 = if on then BLUE else GRAY, if on then DARK else WHITE
			end
		end, nil, true)
	end

	-- --- the pages of the tabs ---
	local function friendMenu(friend: Games.Friend)
		local entries: { Hint } = {}
		local place = friend.place
		if place then
			table.insert(entries, { does = "Join Game", run = function()
				join(place, friend.server)
			end })
			table.insert(entries, { does = "View Game Details", run = function()
				local ok, universe = pcall(Games.UniverseOf, place)
				if ok then
					openGame(universe, friend.status)
				else
					fail(WRONG, tostring(universe), 0)
				end
			end })
		end
		sideBar(entries, `{friend.name} isn't in a game that you can join.`)
	end
	local function colorOf(friend: Games.Friend): Color3
		return if friend.place then GREEN elseif friend.online then FAINT else LIGHT
	end
	-- The name that can't be changed, with Roblox's mark
	local function userOf(parent: Instance, friend: Games.Friend, size: number, x: number, y: number, wide: number): TextLabel
		local mark = art("roblox")
		if mark then
			image(parent, mark, x, y + size / 2 - 12, 24, 24)
		end
		return text(parent, if mark then friend.user else `@{friend.user}`, size, if mark then x + 32 else x, y, wide - 32, size)
	end

	local function home(page: Frame)
		local me = Players.LocalPlayer :: Player
		text(page, me.DisplayName, 28, LEFT, 0, 450, 38)
		local own = button(page, "My avatar", LEFT, 37, 450, 300)
		own.BackgroundColor3 = CARD
		image(own, `rbxthumb://type=Avatar&id={me.UserId}&w=420&h=420`, 0, 0, 450, 300, { ImageRectSize = Vector2.new(420, 280) })
		pressable(own, 0, function()
			go("Avatar")
		end)
		text(page, "Friend Activity", 28, LEFT, 353, 450, 50)
		local friends = scroller(page, LEFT - 12, 397, 474, 410, false)
		friends.Name = "Activity"
		fetch(friends, function()
			return Games.Friends(true)
		end, function(list: { Games.Friend })
			for index, friend in list do
				local row = button(friends, friend.name, 12, 6 + (index - 1) * 140, 446, 114)
				row.BackgroundColor3, row.BackgroundTransparency = WHITE, 1
				image(row, Games.Face(friend.id), 5, 5, 104, 104, { BackgroundTransparency = 0, BackgroundColor3 = CARD })
				text(row, friend.name, 36, 116, 2, 326, 36)
				userOf(row, friend, 36, 116, 38, 326)
				round(filled(row, 116, 84, 19, 19, colorOf(friend)), 10)
				text(row, friend.status, 32, 143, 76, 299, 34, { TextColor3 = LIGHT })
				filled(row, 116, 112, 330, 2, LINE)
				pressable(row, 0, function()
					friendMenu(friend)
				end, function(on)
					row.BackgroundTransparency = if on then 0.75 else 1
				end)
			end
			friends.CanvasSize = UDim2.fromOffset(0, 12 + #list * 140)
			if #list == 0 then
				text(friends, "No friends online", 32, 12, 0, 446, 60, { Font = BOLD, TextColor3 = Color3.new(0.5, 0.5, 0.5) })
			end
		end)

		local list = scroller(page, 574, 0, Console.Size.X - 574, 700, true)
		list.Name = "Rows"
		fetch(list, function()
			local ok, favorites = pcall(Games.Favorites)
			return { favorites = if ok then favorites else {}, rows = Games.Rows() }
		end, function(found: { favorites: { Games.Game }, rows: { Games.Row } })
			local x = 12
			local both = #found.favorites > 2 and #context.visited > 2
			-- side: of its largest tile. The others are as large, or it is one with two below it
			local function group(title: string, games: { Games.Game }, side: number, columns: number, gaps: Vector2)
				local wide = columns * (side + gaps.X) - gaps.X
				local new = frame(list, x, 0, wide, 700, { Name = title })
				text(new, title, 28, 0, 0, wide, 36)
				local high, shows = 0, 0
				if columns == 1 then
					tile(new, games[1], 0, 36, side)
					for index = 2, 3 do
						tile(new, games[index], (index - 2) * 194, 36 + side + 10, 184)
					end
					high, shows = side + 10 + 184, 3
				else
					shows = math.min(columns * 2, #games)
					for index = 1, shows do
						tile(new, games[index], (index - 1) % columns * (side + gaps.X), 36 + (index - 1) // columns * (side + gaps.Y), side)
					end
					high = side * 2 + gaps.Y
				end
				if #games > shows then
					moreButton(new, title, games, wide - 108, 36 + high + 12)
				end
				x += wide + if both then 50 else 28
				list.CanvasSize = UDim2.fromOffset(x, 0)
			end
			local one = Vector2.new(10, 10)
			if #found.favorites > 2 then
				group("Favorites", found.favorites, 378, 1, one)
			end
			if #context.visited > 2 then
				group("Recently Played", context.visited, 378, 1, one)
			end
			local first = found.rows[1]
			if first and #first.games > 2 then
				if both then
					group(first.name, first.games, 378, 1, one)
				elseif x > 12 then
					group(first.name, first.games, 276, 3, Vector2.new(15, 20))
				else
					group(first.name, first.games, 300, 4, Vector2.new(12, 12))
				end
			end
		end)
	end

	local function games(page: Frame)
		hint(screens[1], "ButtonX", "Search", askSearch)
		-- what the game with the focus is, above the rows
		local head = frame(page, 0, -204, Console.Size.X, 380, { Name = "Head", Visible = false })
		local first = image(head, "", 1120, 0, 700, 380, { Name = "Picture", ScaleType = Enum.ScaleType.Crop })
		local name = text(head, "", 60, LEFT, 172, 980, 62, { Name = "Name" })
		local facts = frame(head, LEFT, 238, 980, 150)
		local current: Games.Game? = nil
		local function tell(one: Games.Game)
			if one == current then
				return
			end
			current = one
			name.Text = one.name
			clear(facts)
			first.ImageTransparency = 1
			task.delay(0.2, function() -- not for those that are only passed
				if current ~= one or page.Parent == nil then
					return
				end
				local ok, found = pcall(detailsOf, one.universe)
				if not ok or current ~= one or facts.Parent == nil then
					return
				end
				factsOf(facts, 0, found)
				text(facts, found.about, 32, 0, 38, 900, 100, { Font = THIN, TextColor3 = LIGHT, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
				local index = 1
				while found.pictures[index] and current == one and first.Parent do -- one after another
					first.Image = found.pictures[index]
					context.tween(first, eased(1), { ImageTransparency = 0 })
					if #found.pictures == 1 then
						break
					end
					task.wait(4)
					if current == one and first.Parent then
						context.tween(first, eased(1), { ImageTransparency = 1 })
						task.wait(1)
					end
					index = index % #found.pictures + 1
				end
			end)
		end

		local list = scroller(page, 0, -20, Console.Size.X, Console.Size.Y - TOP + 20, false)
		list.Name = "Rows"
		fetch(list, Games.Rows, function(rows: { Games.Row })
			local pictures_: { { ImageLabel } } = {}
			local function shade(now: number?) -- all but one row
				for index, row in pictures_ do
					for _, picture in row do
						picture.ImageTransparency = if now and index ~= now then 0.5 else 0
					end
				end
			end
			for index, sort in rows do
				local y = (index - 1) * 300
				text(list, sort.name, 36, LEFT + 2, y, 1000, 44)
				local row = scroller(list, 0, y + 44, Console.Size.X, 248, true)
				row.Name = sort.name
				local shown = table.move(sort.games, 1, math.min(PER_ROW, #sort.games), 1, {})
				carousel(row, shown, 200, 232, 20, false, function(at, pad)
					if at then
						tell(shown[at])
					end
					if pad then
						shade(if at then index else nil)
						if at then
							context.tween(list, FOCUS, { CanvasPosition = Vector2.new(0, y * scale.Scale) })
						end
					end
				end)
				local found = {}
				for _, one in row:GetChildren() do
					local picture = one:FindFirstChild("Picture", true)
					if picture then
						table.insert(found, picture :: ImageLabel)
					end
				end
				table.insert(pictures_, found)
			end
			list.CanvasSize = UDim2.fromOffset(0, #rows * 300 + 100)
			if rows[1] then
				tell(rows[1].games[1])
			end
			-- The rows make room for it. Not while a gamepad is on the tabs
			local function settle()
				local high = if onTabs then -20 else 180
				head.Visible = not onTabs
				context.tween(list, eased(0.35, nil, Enum.EasingDirection.InOut), {
					Position = UDim2.fromOffset(0, high), Size = UDim2.fromOffset(Console.Size.X, Console.Size.Y - TOP - high),
				})
			end
			onTabsChanged = settle
			settle()
			arrive(list)
		end)
	end

	local function friendsPage(page: Frame)
		local left = LEFT + 58
		local holder = frame(page, 0, 0, Console.Size.X, Console.Size.Y - TOP)
		local picture = image(page, "", 1139, 60, 680, 680, { Name = "Picture" })
		local all = false
		local paints: { () -> () } = {}
		local read = 0
		local function show()
			read += 1
			local this = read
			clear(holder)
			picture.Image = ""
			local list = scroller(holder, 598 - 12, 11, 480, 780, false)
			list.Name = "List"
			fetch(list, function()
				return Games.Friends(not all)
			end, function(found: { Games.Friend })
				local count = 0
				local function add() -- some have a thousand
					for index = count + 1, math.min(count + 30, #found) do
						local friend = found[index]
						local row = button(list, friend.name, 12, 12 + (index - 1) * 140, 440, 120)
						row.BackgroundColor3, row.BackgroundTransparency = WHITE, 0.8
						round(row, 4)
						image(row, Games.Face(friend.id), 10, 10, 100, 100, { BackgroundTransparency = 0, BackgroundColor3 = CARD })
						local words = { text(row, friend.name, 30, 126, 10, 304, 32), userOf(row, friend, 30, 126, 44, 304), text(row, friend.status, 26, 152, 80, 278, 30) }
						local color = colorOf(friend)
						round(filled(row, 126, 86, 18, 18, color), 9)
						pressable(row, 4, function()
							friendMenu(friend)
						end, function(on)
							row.BackgroundColor3, row.BackgroundTransparency = if on then BLUE else WHITE, if on then 0 else 0.8
							for at, label in words do
								label.TextColor3 = if on then DARK elseif at == 3 then color else WHITE
							end
							if on then
								picture.Image = `rbxthumb://type=Avatar&id={friend.id}&w=720&h=720`
							end
						end)
						count = index
					end
					list.CanvasSize = UDim2.fromOffset(0, 12 + count * 140)
				end
				add()
				list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
					if count < #found and list.CanvasPosition.Y + list.AbsoluteWindowSize.Y * 2 > list.AbsoluteCanvasSize.Y then
						add()
					end
				end)
				if this == read and #found > 0 then
					picture.Image = `rbxthumb://type=Avatar&id={found[1].id}&w=720&h=720`
				elseif #found == 0 then
					local nobody = art("friends")
					if nobody then
						image(holder, nobody, 598 + 413, 100, 296, 259)
					end
					text(holder, if all then "You have no friends on Roblox yet." else "None of your friends are online.", 36, 598, 392, 1122, 50, { TextXAlignment = CENTER })
				end
				arrive(list)
			end)
		end
		for index, name in { "Online", "All" } do
			local new = button(page, name, left, 23 + (index - 1) * 88, 360, 80)
			round(new, 4)
			local label = text(new, name, 36, 24, 0, 300, 80)
			local arrow = art("right")
			local mark = if arrow then image(new, arrow, 368, 25, 15, 30) else nil
			local hot = false
			local function paint()
				local on = hot or all == (index == 2)
				new.BackgroundColor3, new.BackgroundTransparency = if on then BLUE else WHITE, if on then 0 else 0.8
				label.TextColor3 = if on then DARK else WHITE
				if mark then
					mark.Visible = all == (index == 2)
				end
			end
			table.insert(paints, paint)
			paint()
			pressable(new, 4, function()
				all = index == 2
				for _, other in paints do
					other()
				end
				show()
			end, function(on)
				hot = on
				paint()
			end)
		end
		show()
	end

	-- What the player saved as outfits, to put on at once
	local function avatarPage(page: Frame)
		local me = Players.LocalPlayer :: Player
		text(page, me.DisplayName, 28, LEFT + 12, 0, 600, 40)
		for _, layer in { { name = "glow", seconds = 30, by = 360 }, { name = "glow-top", seconds = 120, by = -360 } } do
			local shine = art(layer.name)
			if shine then
				local new = image(page, shine, LEFT + 327, 400, 1015, 1002, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 0.2, ZIndex = -1 })
				context.tween(new, TweenInfo.new(layer.seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = layer.by })
			end
		end
		image(page, `rbxthumb://type=Avatar&id={me.UserId}&w=720&h=720`, LEFT + 327 - 390, 10, 780, 780, { Name = "Picture" })
		local x = LEFT + WIDE * 0.4
		text(page, "Outfits", 28, x, 0, 1000, 40)
		local list = scroller(page, x - 12, 40, Console.Size.X - x + 12, 520, true)
		list.Name = "Outfits"
		hint(screens[1], "ButtonY", "Avatar Editor", function()
			openEditor()
		end)
		fetch(list, function()
			local ok, items = pcall(Avatar.Closet)
			if not ok then
				error(Games.Failed, 0)
			end
			return items
		end, function(items: { Avatar.Item })
			for index, item in items do
				local new = button(list, item.name, 12 + (index - 1) // 2 * 245, 12 + (index - 1) % 2 * 245, 220, 220)
				new.BackgroundColor3 = OWNED
				local inside = frame(new, 0, 0, 220, 220, { ClipsDescendants = true })
				fadeIn(image(inside, `rbxthumb://type=Outfit&id={item.id}&w=420&h=420`, 0, 0, 220, 220))
				pressable(new, 0, function()
					local ok, done = pcall(function()
						local description = Avatar.Outfit(item.id)
						local worn = Avatar.Save(description, Avatar.Rig())
						description:Destroy()
						return worn
					end)
					if not ok then
						fail("Unable to Select", tostring(done), 601)
					elseif done then
						context.toast("Saved. Most games show it when you respawn or join again.", "Success")
					end
				end, popup(inside, item.name, 220))
			end
			list.CanvasSize = UDim2.fromOffset(24 + math.ceil(#items / 2) * 245 + LEFT, 0)
			if #items == 0 then
				text(list, "You have no saved outfits. Make one in the avatar editor.", 32, 12, 0, 1000, 60, { TextColor3 = LIGHT })
			end
			arrive(list)
		end)
	end

	-- --- the avatar editor ---
	function openEditor()
		local screen = open("Avatar Editor", true)
		local page = screen.frame
		local description: HumanoidDescription? = nil
		local rig = Enum.HumanoidRigType.R15
		local changed = false

		-- the avatar in its old room. Without that, on a carpet
		local view = make("ViewportFrame", {
			Name = "View", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0,
			Ambient = Color3.fromRGB(170, 160, 150), LightColor = Color3.fromRGB(255, 240, 215), LightDirection = Vector3.new(0.4, -1, 0.7),
		}, page)
		local stage = make("WorldModel", {}, view)
		local camera = make("Camera", { FieldOfView = 70, VRTiltAndRollEnabled = true }, view) -- else it can't look down in VR
		view.CurrentCamera = camera
		local model: Model? = nil
		local rest = CFrame.new() -- of the avatar, before it is turned
		local angle, whole = math.rad(-12), false
		local looksAt: Avatar.Look? = nil
		local function turned()
			if model then
				model:PivotTo(CFrame.Angles(0, angle, 0) * rest)
			end
		end
		local function aim(info: TweenInfo)
			-- The places of the old camera, seen from the middle of the carpet
			local to = CFrame.new(0, if whole then 3.99 else 4.09, if whole then -6.06 else -8.26) * CFrame.Angles(math.rad(9.6), math.pi, 0)
			if looksAt and not whole then
				to = CFrame.lookAt(Vector3.new(0, looksAt.high, -looksAt.far), Vector3.new(0, looksAt.high, 0))
			end
			context.tween(camera, info, { CFrame = to })
		end
		camera.CFrame = CFrame.new(0, 4.37, -14.85) * CFrame.Angles(math.rad(22.5), math.pi, 0)
		aim(eased(1))
		task.spawn(function()
			local room = Scenery.Load("room")
			if page.Parent == nil then
				if room then
					room:Destroy()
				end
			elseif room then
				room.Parent = stage
				view.BackgroundTransparency, view.BackgroundColor3 = 0, Color3.fromRGB(150, 195, 225) -- outside of its windows
				worldHidden = true
				paintWorld()
			else
				for index, disc in { { wide = 6.4, color = Color3.fromRGB(122, 62, 45) }, { wide = 5, color = Color3.fromRGB(214, 200, 170) } } do
					local part = make("Part", { Name = "Carpet", Anchored = true, Shape = Enum.PartType.Cylinder, Color = disc.color, Material = Enum.Material.Fabric }, stage)
					part.Size = Vector3.new(0.1, disc.wide, disc.wide)
					part.CFrame = CFrame.new(0, -0.15 + index * 0.05, 0) * CFrame.Angles(0, 0, math.rad(90))
				end
			end
		end)
		screen.turn = function(by: number)
			angle += by
			turned()
		end
		local handle = button(page, "Turn", 460, 100, 870, 800)
		handle.BackgroundTransparency, handle.ZIndex, handle.Selectable = 1, 0, false
		handle.InputBegan:Connect(function(input)
			if context.isPress(input) then
				local last = context.at(input).X
				context.startDrag(input, function(position)
					angle += (position.X - last) / math.max(1, handle.AbsoluteSize.X) * math.pi
					last = position.X
					turned()
				end)
			end
		end)

		local drawn = 0
		local function draw()
			local now = description
			if not now then
				return
			end
			drawn += 1
			local this = drawn
			local copy, kind = now:Clone(), rig
			task.spawn(function()
				local ok, new = pcall(Avatar.Model, copy, kind)
				copy:Destroy()
				if not ok or this ~= drawn or page.Parent == nil then
					if ok then
						new:Destroy()
					elseif this == drawn then
						fail(WRONG, `Couldn't draw your avatar: {new}`, 0)
					end
					return
				end
				if model then
					model:Destroy()
				end
				model = new
				new.Parent = stage
				local box, size = new:GetBoundingBox()
				rest = CFrame.new(-box.X, size.Y / 2 - box.Y, -box.Z) * new:GetPivot() -- its feet on the carpet
				turned()
				local body_ = new:FindFirstChildOfClass("Humanoid")
				local root = new:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					root.Anchored = true
				end
				pcall(function() -- it stands still without
					local idle = Instance.new("Animation")
					idle.AnimationId = if kind == Enum.HumanoidRigType.R6 then "rbxassetid://180435571" else "rbxassetid://507766666"
					local animator = (body_ :: Humanoid):FindFirstChildOfClass("Animator") or make("Animator", {}, body_)
					animator:LoadAnimation(idle):Play()
				end)
			end)
		end

		local shade = art("overlay")
		local shadow = if shade then image(page, shade, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Shade", ZIndex = 0 }) else nil
		local low_ = art("overlay-bottom")
		if low_ then
			image(page, low_, 0, Console.Size.Y - 200, Console.Size.X, 200, { ZIndex = 0 })
		end

		-- what is over it: all of it hides for the full view
		local tools = frame(page, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Tools" }) -- on the right
		local list = frame(page, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Categories" }) -- on the left
		for _, name in { "Back", "Title" } do
			(page:FindFirstChild(name) :: Instance).Parent = list
		end
		local AWAY = { [tools] = 620, [list] = -700 }
		local menu = scroller(list, LEFT - 16, 254, 396, 680, false)
		menu.Name, menu.ScrollBarThickness = "Menu", 0
		local parts = scroller(list, LEFT + 120 - 16, 254, 396, 680, false)
		parts.Name, parts.ScrollBarThickness = "Parts", 0
		local cards = scroller(tools, 1314, 254, 560, 680, false)
		cards.Name = "Cards"
		if not shadow then
			frame(tools, 1314, 180, 560, 760, { BackgroundTransparency = 0.45, BackgroundColor3 = NAVY, ZIndex = 0 })
		end
		local caption = text(tools, "", 28, 1330, 190, 510, 48, { Name = "Caption" })
		local saveButton: TextButton
		local marks: { () -> () } = {}
		local shown = 0 -- counts what the cards show, for those that are still on their way
		local function change()
			changed = true
			if not saveButton.Visible then
				saveButton.Visible = true
			end
			for _, mark in marks do
				mark()
			end
			draw()
		end
		local function save()
			local now = description
			if not now then
				return
			end
			local copy = now:Clone()
			local ok, done = pcall(Avatar.Save, copy, rig)
			copy:Destroy()
			if not ok then
				fail(WRONG, `Couldn't save your avatar: {done}`, 0)
			elseif done then
				changed = false
				saveButton.Visible = false
				context.toast("Saved. Most games show it when you respawn or join again.", "Success")
			end
		end
		screen.left = function()
			drawn += 1 -- what is still on its way isn't needed
			worldHidden = false
			paintWorld()
			if changed then
				task.spawn(save) -- Roblox asks first, and the user can go on meanwhile
			end
			if description then
				description:Destroy()
			end
		end

		local function card(item: Avatar.Item, index: number, worn: () -> boolean, run: () -> ())
			local new = button(cards, item.name, 16 + (index - 1) % 3 * 170, 16 + (index - 1) // 3 * 170, 150, 150)
			round(new, 16)
			new.BackgroundColor3 = OWNED
			local type_ = if item.kind == "Outfit" then "Outfit" else "Asset"
			local picture = image(new, `rbxthumb://type={type_}&id={item.id}&w=150&h=150`, 5, 5, 140, 140, { Name = "Picture" })
			round(picture, 16)
			fadeIn(picture)
			local edge = art("wearing")
			local mark: GuiObject = if edge then image(new, edge, 0, 0, 150, 150) else frame(new, 3, 3, 144, 144)
			mark.Name, mark.ZIndex = "Wearing", 3
			if not edge then
				round(mark, 13)
				make("UIStroke", { Color = GREEN, Thickness = 5 }, mark)
			end
			local function paint()
				mark.Visible = worn()
			end
			table.insert(marks, paint)
			paint()
			pressable(new, 16, run, function(on)
				if on then
					caption.Text = item.name
				end
			end)
		end
		local function show(what: Avatar.Page)
			shown += 1
			local this = shown
			looksAt = what.look
			aim(CAMERA)
			clear(cards)
			table.clear(marks)
			cards.CanvasPosition, cards.CanvasSize = Vector2.zero, UDim2.new()
			caption.Text = what.name
			if what.special == "Skin" then
				fetch(cards, Avatar.Rules, function(rules)
					local colors = rules.BasicBodyColorsPalette or rules.BodyColorsPalette
					local high = 20 + math.ceil(#colors / 5) * 94
					round(filled(cards, 16, 16, 490, high, WHITE, 0.75), 8)
					for index, raw in colors do
						local ok, color = pcall(Color3.fromHex, raw.HexColor)
						if not ok then
							continue
						end
						local dot = button(cards, raw.Name, 36 + (index - 1) % 5 * 94, 36 + (index - 1) // 5 * 94, 74, 74)
						dot.BackgroundColor3 = color
						round(dot, 37)
						pressable(dot, 37, function()
							if description then
								Avatar.Skin(description, color)
								change()
							end
						end, function(on)
							if on then
								caption.Text = raw.Name
							end
						end)
					end
					cards.CanvasSize = UDim2.fromOffset(0, 32 + high)
				end)
				return
			elseif what.special == "Scale" then
				local ok, rules = pcall(Avatar.Rules)
				if this ~= shown or cards.Parent == nil then
					return
				end
				for index, one in Avatar.Scales do
					local limit = if ok and rules.Scales then rules.Scales[one.key] else nil
					local low, high = if limit then limit.Min else one.min, if limit then limit.Max else one.max
					local y = 30 + (index - 1) * 120
					table.insert(marks, slider(cards, one.name, 40, y, 442, low, high, 0.01, function()
						return if description then (description :: any)[one.property] else nil
					end, function(value)
						if description then
							Avatar.Scale(description, one.property, value)
							change()
						end
					end, function(value)
						return string.format("%d%%", value * 100 + 0.5)
					end))
				end
				cards.CanvasSize = UDim2.fromOffset(0, 30 + #Avatar.Scales * 120)
				return
			end

			local count = 0
			local more: (() -> Avatar.List)? = nil
			local reading = false
			local outfits = what.special == "Outfits"
			local function add(list: Avatar.List)
				for _, item in list.items do
					count += 1
					card(item, count, function()
						return not outfits and description ~= nil and Avatar.Wears(description, item)
					end, function()
						if not description then
							return
						elseif outfits then
							local ok, new = pcall(Avatar.Outfit, item.id)
							if not ok then
								fail("Unable to Select", tostring(new), 601)
								return
							elseif page.Parent == nil then
								return
							end
							description:Destroy()
							description = new
						else
							Avatar.Toggle(description, item)
						end
						change()
					end)
				end
				more = list.more
				cards.CanvasSize = UDim2.fromOffset(0, 32 + math.ceil(count / 3) * 170)
			end
			fetch(cards, function()
				return if outfits then Avatar.Outfits() else Avatar.Inventory(what.kinds :: { string })
			end, function(list)
				add(list)
				if count == 0 and not more then
					text(cards, "You don't have any of these.", 28, 16, 16, 494, 60, { TextColor3 = LIGHT })
				end
			end)
			-- The next ones, near the end
			local watch: RBXScriptConnection
			watch = cards:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				local next_ = more
				if this ~= shown then
					watch:Disconnect()
				elseif next_ and not reading and cards.CanvasPosition.Y + cards.AbsoluteWindowSize.Y * 2 > cards.AbsoluteCanvasSize.Y then
					reading = true
					local ok, list = pcall(next_)
					reading = false
					if ok and this == shown and cards.Parent then
						add(list)
					end
				end
			end)
		end

		-- The lists on the left. The categories shrink to their icons when one of them has parts, which come beside them
		local inside = false
		type Entry = { name: string, icon: string?, run: () -> () }
		-- Returns what shows only their icons. picked: the one that is on
		local function entries(into: ScrollingFrame, list: { Entry }, picked: string): (small: boolean) -> ()
			clear(into)
			local paints: { () -> () } = {}
			local resizes: { (small: boolean) -> () } = {}
			for index, entry in list do
				local new = button(into, entry.name, 16, 16 + (index - 1) * 100, 360, 80)
				round(new, 8)
				local icon = entry.icon
				local light, dark = if icon then art(icon) else nil, if icon then art(`{icon}-dark`) else nil
				local picture = if light then image(new, light, 24, 24, 32, 32) else nil
				local label = text(new, entry.name, 36, if picture then 80 else 20, 0, 270, 80)
				local short = if icon and not picture then text(new, string.sub(entry.name, 1, 1), 36, 0, 0, 80, 80, { TextXAlignment = CENTER, TextTransparency = 1 }) else nil
				local tiny = false
				local function paint()
					local on = entry.name == picked
					new.BackgroundColor3, new.BackgroundTransparency = if on then BLUE else WHITE, if on then 0 else 0.75
					label.TextColor3 = if on then DARK else WHITE
					if picture then
						picture.Image = (if on then dark else light) or ""
						picture.ImageTransparency = if tiny and not on then 0.5 else 0
					end
				end
				table.insert(paints, paint)
				table.insert(resizes, function(small)
					tiny = small
					context.tween(new, TOOLS, { Size = UDim2.fromOffset(if small then 80 else 360, 80) })
					context.tween(label, TOOLS, { TextTransparency = if small then 1 else 0 })
					if short then
						context.tween(short, TOOLS, { TextTransparency = if small then 0 else 1 })
					end
					paint()
				end)
				paint()
				pressable(new, 8, function()
					picked = entry.name
					for _, other in paints do
						other()
					end
					entry.run()
				end)
			end
			into.CanvasPosition, into.CanvasSize = Vector2.zero, UDim2.fromOffset(0, 32 + #list * 100)
			return function(small)
				for _, resize in resizes do
					resize(small)
				end
			end
		end
		local shrink: (small: boolean) -> ()
		local function openParts(category: Avatar.Category?)
			inside = category ~= nil
			parts.Visible = inside
			-- the menu must not lie over them
			menu.Size = UDim2.fromOffset(if inside then 104 else 396, 680)
			shrink(inside)
			if category then
				local pages: { Entry } = {}
				for _, one in category.pages do
					table.insert(pages, { name = one.name, run = function()
						show(one)
					end })
				end
				entries(parts, pages, category.pages[1].name)
			end
			context.focus(if inside then parts else menu)
		end
		local all: { Entry } = {}
		for _, category in Avatar.Categories do
			table.insert(all, {
				name = category.name,
				icon = category.icon,
				run = function()
					play("Open")
					openParts(if #category.pages > 1 then category else nil)
					show(category.pages[1])
				end,
			})
		end
		shrink = entries(menu, all, Avatar.Categories[1].name)
		parts.Visible = false
		local viewText: TextLabel
		local function setWhole(on: boolean)
			whole = on
			viewText.Text = if on then "Return to edit" else "Full View"
			aim(CAMERA)
			if shadow then
				context.tween(shadow, TOOLS, { ImageTransparency = if on then 1 else 0 })
			end
			for side, away in AWAY do
				side.Visible = true
				context.tween(side, TOOLS, { Position = UDim2.fromOffset(if on then away else 0, 0) }).Completed:Connect(function()
					side.Visible = not whole -- else a gamepad finds what is in it
				end)
			end
		end
		screen.back = function()
			if whole then
				setWhole(false)
				return true
			elseif inside then
				openParts(nil)
				return true
			end
			return false
		end

		-- the buttons at the bottom
		local function low(name: string, icon: string, x: number, wide: number, run: () -> ()): TextLabel
			local new = button(page, name, x, 937, wide, 83)
			new.BackgroundTransparency = 1
			local picture = art(icon)
			if picture then
				image(new, picture, 0, 0, 83, 83)
			end
			local label = text(new, name, 36, if picture then 99 else 0, 0, if picture then wide - 99 else wide, 83, {
				TextXAlignment = if picture then Enum.TextXAlignment.Left else CENTER,
			})
			pressable(new, 8, run)
			return label
		end
		local rigText: TextLabel
		local function paintRig()
			rigText.Text = if rig == Enum.HumanoidRigType.R6 then "Switch to R15" else "Switch to R6"
		end
		rigText = low("Switch to R6", "button-select", 640, 300, function()
			if description then
				rig = if rig == Enum.HumanoidRigType.R6 then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
				paintRig()
				change()
			end
		end)
		viewText = low("Full View", "button-r3", 1000, 280, function()
			setWhole(not whole)
		end)
		low("Save as outfit", "", LEFT, 250, function()
			if not description then
				return
			end
			local ok, done = pcall(Avatar.SaveOutfit, description, rig)
			if not ok then
				fail(WRONG, `Couldn't save the outfit: {done}`, 0)
			elseif done then
				context.toast("Saved as an outfit.", "Success")
			end
		end)
		saveButton = action(page, "Save avatar", 1592, 36, 228, 72, PLAY, PLAY_HOT, save)
		saveButton.Name, saveButton.Visible = "Save", false

		context.focus(menu)
		task.spawn(function()
			local ok, problem = pcall(function()
				rig = Avatar.Rig()
				description = Avatar.Load()
			end)
			if page.Parent == nil then
				return
			elseif not ok then
				clear(cards)
				text(cards, `{Games.Failed}\n{problem}`, 28, 16, 16, 494, 200, { TextColor3 = LIGHT, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
				return
			end
			paintRig()
			draw()
			for _, mark in marks do -- the user may have been faster
				mark()
			end
			if shown == 0 then
				show(Avatar.Categories[1].pages[1])
			end
		end)
	end

	-- --- the settings ---
	local recording: { RBXScriptConnection } = {}
	local function stopRecording()
		for _, connection in recording do
			connection:Disconnect()
		end
		table.clear(recording)
	end
	-- Takes the next key, or gamepad buttons that are pressed together. One button alone would open the menu all the
	-- time, and in VR the laser's trigger is one.
	local function record(done: () -> ())
		local key: Enum.KeyCode? = nil
		local combo = ""
		local buttons: { string } = {}
		table.insert(recording, UserInputService.InputBegan:Connect(function(input)
			local code = input.KeyCode
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if code.Name ~= "Unknown" and code ~= Enum.KeyCode.Escape then
					key, combo = code, Console.ComboOf(code)
				end
			elseif (string.find(code.Name, "^Button[ABXYLR]") or string.find(code.Name, "^DPad")) and not table.find(buttons, code.Name) then
				table.insert(buttons, code.Name)
			end
		end))
		-- When it is let go: on the press, the new shortcut would close the menu already
		table.insert(recording, UserInputService.InputEnded:Connect(function(input)
			local code = input.KeyCode
			local oldKey, oldPad = context.shortcut()
			if not context.shown() then -- the menu was closed meanwhile
				stopRecording()
			elseif code == key then
				stopRecording()
				if code == Enum.KeyCode.Backspace then
					context.setShortcut("None", "None")
				else
					context.setShortcut(combo, oldPad)
				end
			elseif table.find(buttons, code.Name) then
				if #buttons < 2 then
					table.clear(buttons)
					return
				end
				stopRecording()
				context.setShortcut(oldKey, table.concat(buttons, "+"))
			else
				return
			end
			done()
		end))
	end
	local function classicOf(): number
		return table.find(Classic.Modes, context.classic() or "") or 1
	end
	-- --- pages that look like the app's page for playing with other platforms ---
	-- count: how many buttons it has. Returns the words below them, too
	local function column(page: Frame, x: number, y: number, title: string, count: number): (Frame, TextLabel)
		local new = frame(page, x, 275 + y, 765, 245, { Name = title })
		text(new, title, 28, 26, -4, 520, 30, { TextYAlignment = Enum.TextYAlignment.Bottom })
		return new, text(new, "", 24, 26, 50 + count * 85, 520, 110, {
			Name = "About", Font = BOLD, TextColor3 = DIM, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local function status(parent: Instance, name: string, index: number, run: () -> ()): (TextLabel, Frame)
		local new = button(parent, name, 26, 46 + (index - 1) * 85, 520, 75)
		new.BackgroundTransparency = 0.25
		round(new, 4)
		local dot = filled(new, 20, 21, 32, 32, WHITE)
		dot.Name = "Dot"
		round(dot, 16)
		pressable(new, 4, run)
		return text(new, name, 36, 72, 0, 440, 75, { Name = "State" }), dot
	end
	local function onOff(page: Frame, x: number, y: number, title: string, name: string, get: () -> boolean, set: (on: boolean) -> (), enabled: string, disabled: string)
		local parent, more = column(page, x, y, title, 1)
		local show: () -> ()
		local state, light = status(parent, name, 1, function()
			set(not get())
			show()
		end)
		function show()
			local on = get()
			state.Text, light.BackgroundColor3 = if on then "Enabled" else "Disabled", if on then ENABLED else DISABLED
			more.Text = if on then enabled else disabled
		end
		show()
	end
	-- left: once it is closed
	local function openClassic(left: () -> ())
		local screen = open("Old Roblox UI")
		screen.left = left
		local page = frame(screen.frame, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Classic" })
		local modes, about = column(page, 75, 0, "Version", #Classic.Modes)
		local dots: { Frame } = {}
		local function showMode()
			local now = classicOf()
			for index, dot in dots do
				dot.BackgroundColor3 = if index == now then ENABLED else WHITE
			end
			about.Text = CLASSIC[now]
		end
		for index, mode in Classic.Modes do
			local _, dot = status(modes, mode, index, function()
				if index ~= classicOf() then
					context.setClassic(mode)
					showMode()
				end
			end)
			dots[index] = dot
		end
		showMode()
		filled(page, 840, 275, 2, 615, Color3.fromRGB(151, 151, 151))
		onOff(page, 840, 0, "Always Show Health Bar", "Health", context.health, context.setHealth,
			"The old health bar is always there. Games with their own then have two", "Games can hide the old health bar, as they could back then")
		onOff(page, 840, 205, "Options of Today", "Today", context.today, context.setToday,
			"The settings of the old menu also have the options of Roblox's menu of today", "The old menu has only the settings from back then")
		onOff(page, 75, 410, "Old Mouse Cursor", "Arrow", context.arrow, context.setArrow,
			"The arrow from back then, with every version above. Games with a cursor of their own keep it", "The mouse has the arrow and the hand of today")
		onOff(page, 840, 410, "Move Game UI Down (Experimental)", "Lower", context.lower, context.setLower,
			"What games have behind the old bar, or the corner on the Xbox, moves below it. Some games may look odd", "The old bar, or the corner on the Xbox, can cover buttons of the game")
		context.focus(page)
	end
	-- The program that starts games from outside of this one, and what happened. left: once it is closed
	local function openHelper(left: () -> ())
		local screen = open("Launch Helper")
		screen.left = left
		local page = frame(screen.frame, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Helper" })
		local use, about = column(page, 75, 0, "Use the Helper", 1)
		local showUse: () -> ()
		local mode, dot = status(use, "Use", 1, function() -- the next one
			context.setHelper(Files.HelperModes[table.find(Files.HelperModes, context.helper()) :: number % #Files.HelperModes + 1])
			showUse()
		end)
		function showUse()
			local now = context.helper()
			mode.Text, about.Text, dot.BackgroundColor3 = now, HELPER[now], if now == "Never" then DISABLED else ENABLED
		end
		showUse()
		local runs, more = column(page, 75, 205, "Program on Your PC", 1)
		local check: () -> ()
		local state, light = status(runs, "Check", 1, function()
			check()
		end)
		local checking = false
		function check()
			if checking then
				return
			end
			checking = true
			state.Text, light.BackgroundColor3, more.Text = "Checking…", WHITE, ""
			task.spawn(function()
				local on = Files.HelperRuns()
				checking = false
				state.Text, light.BackgroundColor3 = if on then "Running" else "Not Running", if on then ENABLED else DISABLED
				more.Text = if on then "Press to check again" else "Start it in Windows: github.com/stevennuggets/roblox-launch-helper"
			end)
		end
		filled(page, 840, 275, 2, 615, Color3.fromRGB(151, 151, 151))
		text(page, "Log", 28, 866, 271, 900, 30, { TextYAlignment = Enum.TextYAlignment.Bottom })
		local log = text(page, "", 26, 866, 321, 980, 569, { Name = "Lines", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		local function show() -- the newest first, as the end may not fit
			local lines, turned = Files.ReadLog(), {}
			for index = #lines, 1, -1 do
				table.insert(turned, lines[index])
			end
			log.Text = if #turned > 0 then table.concat(turned, "\n") else "Nothing yet. Games that you join from this menu are listed here."
		end
		status(column(page, 75, 410, "Clean Up", 1), "Clear Log", 1, function()
			Files.ClearLog()
			show()
		end)
		show()
		check()
		context.focus(page)
	end
	local function openSettings()
		local screen = open("Settings")
		local page = frame(screen.frame, 0, 0, Console.Size.X, Console.Size.Y, { Name = "Settings" })
		local row = scroller(page, 0, 258, Console.Size.X, 652, true)
		row.Name = "Row"
		local x = LEFT
		local function box(name: string): (Frame, TextLabel)
			local new = filled(row, x, 20, 394, 612, WHITE, 0.75)
			text(new, name, 42, 0, 612 - 120, 394, 50, { TextXAlignment = CENTER })
			x += 394 + 40
			row.CanvasSize = UDim2.fromOffset(x - 40 + LEFT, 0)
			return new, text(new, "", 96, 0, 150, 394, 120, { Name = "Amount", TextXAlignment = CENTER })
		end
		local function switch(name: string, about: string, get: () -> boolean, set: (on: boolean) -> ())
			local new, state = box(name)
			local whole = button(new, name, 0, 0, 394, 612)
			whole.BackgroundTransparency = 1
			state.Name = "State"
			text(new, about, 32, 30, 300, 334, 130, { Name = "About", TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextXAlignment = CENTER })
			local function say()
				state.Text = if get() then "On" else "Off"
			end
			say()
			pressable(whole, 0, function()
				set(not get())
				say()
			end, function(on)
				new.BackgroundTransparency = if on then 0.5 else 0.75
			end)
		end
		-- say: which it is, and more about it. after: when it is pressed. Returns what writes that again
		local function choice(name: string, say: () -> (string, string), after: () -> ()): () -> ()
			local new, state = box(name)
			local whole = button(new, name, 0, 0, 394, 612)
			whole.BackgroundTransparency = 1
			state.Name, state.TextSize = "State", 72
			local about = text(new, "", 32, 30, 300, 334, 130, { Name = "About", TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextXAlignment = CENTER })
			local function write()
				state.Text, about.Text = say()
			end
			write()
			pressable(whole, 0, function()
				after()
				write()
			end, function(on)
				new.BackgroundTransparency = if on then 0.5 else 0.75
			end)
			return write
		end
		choice("Background", function()
			local now = BACKGROUNDS[backgroundOf()]
			return now.name, now.about
		end, function() -- the next one that is there
			local index = backgroundOf()
			repeat
				index = index % #BACKGROUNDS + 1
			until BACKGROUNDS[index].there()
			context.setBackground(BACKGROUNDS[index].name)
			paintWorld()
		end)
		local function volume(name: string, get: () -> number, set: (percent: number) -> ())
			local new, amount = box(name)
			slider(new, name, 40, 330, 314, 0, 100, 5, get, set, function(percent)
				return if percent > 0 then `{percent}%` else "Off"
			end, amount)
		end
		if tune then
			volume("Music", context.music, context.setMusic)
		end
		if effects.Click then
			volume("Sounds", context.sounds, context.setSounds)
		end
		switch("Mute game", "Only the menu makes sounds while it is open", context.mute, context.setMute)
		if context.classic() then
			local write: () -> ()
			write = choice("Old Roblox UI", function()
				local index = classicOf()
				return Classic.Modes[index], CLASSIC[index]
			end, function()
				openClassic(write)
			end)
		end
		switch("Legacy Lighting", "The light and colors of games from before 2019", context.light, context.setLight)
		choice("Loading Screen", function()
			local now = context.loading()
			return now, if now == "Off" then "Today's, when you join a game" else "The old one, when you join a game"
		end, function()
			context.setLoading(Loading.Modes[(table.find(Loading.Modes, context.loading()) or 1) % #Loading.Modes + 1])
		end)
		local sayHelper: () -> ()
		sayHelper = choice("Launch Helper", function()
			return context.helper(), "When a program on your PC starts the games that you join"
		end, function()
			openHelper(sayHelper)
		end)
		if context.auto() ~= nil then
			switch("Autoload", "Also runs in the next game, when you go there from this one", function()
				return context.auto() == true
			end, context.setAuto)
		end
		local shortcut, keys = box("Shortcut")
		keys.Name, keys.TextSize, keys.TextWrapped, keys.TextTruncate = "Keys", 48, true, Enum.TextTruncate.None
		keys.Position, keys.Size = UDim2.fromOffset(20, 60), UDim2.fromOffset(354, 400)
		local function sayKeys()
			if #recording > 0 then
				keys.Text = "Press a key, or gamepad buttons together. Backspace for none."
				return
			end
			local words: { string } = {}
			for _, combo in { context.shortcut() } do
				if combo ~= "None" then
					table.insert(words, (string.gsub(string.gsub(combo, "Button(%u)", "%1"), "%+", " + ")))
				end
			end
			keys.Text = if #words > 0 then table.concat(words, "\nor\n") else "None"
		end
		sayKeys()
		local change = button(shortcut, "Shortcut", 0, 0, 394, 612)
		change.BackgroundTransparency = 1
		pressable(change, 0, function()
			if #recording == 0 then -- else it is an A for the shortcut
				record(sayKeys)
				sayKeys()
			end
		end, function(on)
			shortcut.BackgroundTransparency = if on then 0.5 else 0.75
		end)
		screen.back = function()
			local was = #recording > 0
			stopRecording()
			sayKeys()
			return was
		end
		screen.left = stopRecording
		context.focus(page)
	end

	-- --- the first page ---
	local PAGES: { [string]: (page: Frame) -> () } = { Home = home, Avatar = avatarPage, Games = games, Friends = friendsPage }
	local hub = push()
	local slots: { [string]: Frame } = {} -- where the tabs are
	local tabOf: { [GuiObject]: string } = {}
	function go(tab: string)
		while #screens > 1 do
			screens[#screens].back = nil -- all of it at once
			back(true)
		end
		play("Page")
		currentTab = tab
		paintTabs()
		onTabsChanged = nil
		for _, one in hub.hints do
			local old = hub.frame:FindFirstChild(one.does)
			if old then
				old:Destroy()
			end
		end
		table.clear(hub.hints)
		clear(body)
		if tab == "Home" then
			hint(hub, "ButtonX", "Settings", openSettings)
		end
		PAGES[tab](body)
		enter(body, hub.frame)
	end

	local logo = art("logo")
	if logo then
		image(hub.frame, logo, LEFT, 40, 232, 56)
	else
		text(hub.frame, "ROBLOX", 60, LEFT, 40, 400, 56, { Font = BOLD })
	end
	local paints: { () -> () } = {}
	local x = LEFT
	for _, name in Console.Tabs do
		local wide = measure(name, 60, THIN).X + 20
		local slot = frame(hub.frame, x, 158, wide, 64, { Name = "Tab" })
		slots[name] = slot
		local tab = button(slot, name, 0, 0, wide, 64)
		tab.Text, tab.Font, tab.TextSize, tab.BackgroundTransparency = name, THIN, 60, 1
		tabOf[tab] = name
		local light = filled(tab, 0, 55, wide, 4, BLUE)
		light.Name, light.Visible = "Light", false
		local hot = false
		local function paint()
			tab.TextColor3 = if name == currentTab or hot then WHITE else FAINT
		end
		table.insert(paints, paint)
		pressable(tab, 0, function()
			onTabs = false
			if name ~= currentTab then
				go(name)
			elseif onTabsChanged then
				onTabsChanged()
			end
			context.focus(body)
		end, function(on)
			hot, light.Visible = on, on
			paint()
		end, nil, true)
		x += wide + 30
	end
	function paintTabs()
		for _, paint in paints do
			paint()
		end
	end
	body = frame(hub.frame, 0, TOP, Console.Size.X, Console.Size.Y - TOP, { Name = "Page" })
	local begun = false

	return {
		Content = content,
		Fit = function(size)
			scale.Scale = math.min(size.X / Console.Size.X, size.Y / Console.Size.Y)
			content.Size = UDim2.fromOffset(size.X, size.Y)
		end,
		Go = function(tab)
			if not begun then -- not before: the world is large
				begun = true
				paintWorld()
				for name, file in EFFECTS do
					local id = Files.Asset(`{file}.mp3`)
					if id then
						effects[name] = make("Sound", { Name = file, SoundId = id }, content)
					end
				end
				startMusic()
			end
			onTabs = false
			go(if tab == "Editor" then "Avatar" else tab)
			if tab == "Editor" then
				openEditor()
			end
		end,
		Step = function(by)
			if #screens > 1 then
				return -- those have no tabs
			end
			local at = table.find(Console.Tabs, currentTab) or 1
			local to = Console.Tabs[(at - 1 + by) % #Console.Tabs + 1]
			go(to)
			context.focus(slots[to])
		end,
		Back = function()
			return back()
		end,
		Hint = function(key)
			return screens[#screens].hints[key]
		end,
		Sound = play,
		Recording = function()
			return #recording > 0 and context.shown()
		end,
		Focused = function(object)
			local name, before = if object then tabOf[object] else nil, if lit then tabOf[lit] else nil
			if name and not before and name ~= currentTab and slots[currentTab] then
				context.focus(slots[currentTab]) -- from the page, it goes to the tab of that
				return
			end
			local paint = if lit then lights[lit] else nil
			if paint and lit ~= object then
				paint(false)
			end
			lit = object
			paint = if object then lights[object] else nil
			if paint then
				paint(true)
			end
			if object and onTabs ~= (name ~= nil) then
				onTabs = name ~= nil
				if onTabsChanged then
					onTabsChanged()
				end
			end
			if name and name ~= currentTab then
				go(name)
			end
		end,
		Turn = function(by)
			local turn = screens[#screens].turn
			if turn then
				turn(by)
			end
			return turn ~= nil
		end,
		Destroy = function()
			stopRecording()
			if world then
				world.Destroy()
			end
			if listening then
				listening:Disconnect()
			end
			hush.Destroy()
		end,
	}
end

return Console
end)()

local Window = (function()
-- What the menu is in: the whole screen, or a board in VR. It opens and closes it with the shortcut, and gives
-- the menu the mouse, a finger, the laser and the gamepad alike.
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")


local Window = {}

type Window = {
	Open: () -> (),
	Close: () -> (),
	Toggle: () -> (),
	IsOpen: () -> boolean,
	Destroy: () -> (),
}

local RATIO = Console.Size.X / Console.Size.Y
local WIDE_IN_VR = 1000 -- pixels of Board.Pixels
local NAVY, HOT = Color3.fromRGB(8, 28, 43), Color3.fromRGB(78, 84, 96)
local WHITE, MUTED, BLUE = Color3.new(1, 1, 1), Color3.fromRGB(184, 184, 184), Color3.fromRGB(50, 181, 255)
local LEVELS: { [string]: Color3 } = {
	Info = BLUE, Success = Color3.fromRGB(2, 183, 87),
}
local TOAST = 4 -- seconds
local SMALL = 0.9 -- its size when it starts to open
local ORDER, BELOW = 7, -2 -- above Roblox's top bar, but below its errors; and below its questions
local DOUBLE = 0.35 -- seconds between two presses that count as one
local PULL = 24 -- pixels; less was a click, as pulling the trigger shakes the laser
local SCROLL = 1200 -- pixels a second, with the right stick
local DRIFT = 0.2 -- a stick counts from here
local REST = 0.1 -- what Roblox's camera takes for no movement

-- Above whatever a game binds
local PRIORITY = 1e9
local STICKS = { Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2 }
local BUTTONS = {
	Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, -- only kept from the game
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
	Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2,
}
local TYPE_BUTTONS = table.move(BUTTONS, 1, #BUTTONS, 3, { Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2 } :: { Enum.KeyCode }) -- for the keyboard
local SINK, PASS = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function isGamepad(input: InputObject): boolean
	return string.find(input.UserInputType.Name, "^Gamepad") ~= nil
end
local function still(): boolean
	return GuiService.ReducedMotionEnabled
end
local function covers(object: GuiObject, point: Vector3): boolean
	local low = object.AbsolutePosition
	local high = low + object.AbsoluteSize
	return point.X >= low.X and point.X <= high.X and point.Y >= low.Y and point.Y <= high.Y
end
-- The innermost list there that has more to show in that direction
local function listAt(parent: Instance, point: Vector3, axis: Vector2): ScrollingFrame?
	local found: ScrollingFrame? = nil
	local way = if axis.X ~= 0 then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	for _, child in parent:GetChildren() do
		if not child:IsA("GuiObject") or not child.Visible then
			continue
		elseif not child:IsA("ScrollingFrame") then
			found = listAt(child, point, axis) or found
		elseif covers(child, point) then
			local more = child.ScrollingDirection == way and (child.AbsoluteCanvasSize - child.AbsoluteWindowSize):Dot(axis) > 0
			found = listAt(child, point, axis) or (if more then child else found)
		end
	end
	return found
end
local function scrollTo(list: ScrollingFrame, to: Vector2)
	local most = list.AbsoluteCanvasSize - list.AbsoluteWindowSize
	list.CanvasPosition = Vector2.new(math.clamp(to.X, 0, math.max(0, most.X)), math.clamp(to.Y, 0, math.max(0, most.Y)))
end
local function button(name: string, parent: Instance?): TextButton
	local new = Instance.new("TextButton")
	new.Name, new.Text, new.AutoButtonColor, new.Selectable, new.BorderSizePixel = name, "", false, false, 0
	new.Font, new.TextSize, new.TextColor3 = Enum.Font.SourceSans, 24, WHITE
	new.Parent = parent
	return new
end

-- new: makes what is in it. saved: where it was, and the shortcut
function Window.New(saved: Files.Saved, save: () -> (), new: (app: Console.App) -> Console.Console): Window
	local shared_ = if getgenv then getgenv() else _G :: any
	local last: (() -> ())? = shared_.XboxMenu
	if last then -- the script was run again
		last()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.ZIndexBehavior = "XboxMenu", false, ORDER, Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true -- else it starts below Roblox's top bar
	gui.Parent = if gethui then gethui() else CoreGui
	local root = Instance.new("Frame")
	root.Name, root.Size, root.BackgroundTransparency, root.Parent = "Root", UDim2.fromScale(1, 1), 1, gui
	local frame = button("Window", root) -- a button, so that a click on it doesn't reach the game
	frame.Visible, frame.BackgroundTransparency = false, 1 -- the pages have a background, or let the game through
	frame.AnchorPoint, frame.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	local close = button("Close", frame) -- for the mouse and the laser; the old menu had none
	close.Text, close.TextSize, close.TextColor3, close.BackgroundColor3, close.BackgroundTransparency = "×", 32, MUTED, HOT, 1
	close.Position, close.Size, close.ZIndex = UDim2.new(1, -48, 0, 0), UDim2.fromOffset(48, 48), 20
	local open, started, destroyed = false, false, false
	local aside = false -- Roblox asks something
	-- What it is in while it opens and closes. Only then: a CanvasGroup can blur text
	local group, shrink = Instance.new("CanvasGroup"), Instance.new("UIScale")
	group.Name, group.BackgroundTransparency, group.BorderSizePixel = "Opening", 1, 0
	group.AnchorPoint, group.Position, group.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	shrink.Parent, group.Parent = group, root
	local grown = 0 -- 0 to 1: how far it is open
	local ui: Console.Console
	local board: Board.Board
	local pad: Pad.Pad
	local keyboard: Keyboard.Keyboard
	local connections: { RBXScriptConnection } = {}

	-- --- the mouse, a finger and the laser ---
	-- What ends each hover. Roblox may not tell that it left something that was hidden
	local hovers: { [() -> ()]: GuiObject } = {}
	local function onHover(object: GuiObject, paint: (hot: boolean) -> ())
		local function off()
			hovers[off] = nil
			paint(false)
		end
		object.MouseEnter:Connect(function()
			hovers[off] = object
			paint(true)
		end)
		object.MouseLeave:Connect(off)
	end
	type Drag = { input: InputObject, move: (position: Vector3) -> (), finish: (() -> ())? }
	local drag: Drag? = nil
	local function endDrag()
		local ended = drag
		if ended then
			drag = nil
			if ended.finish then
				ended.finish()
			end
		end
	end
	local function startDrag(input: InputObject, move: (position: Vector3) -> (), finish: (() -> ())?)
		endDrag()
		drag = { input = input, move = move, finish = finish }
	end
	local function drags(input: InputObject, mouse: Enum.UserInputType): boolean
		local from = if drag then drag.input else nil
		-- A finger keeps its InputObject; a mouse drag moves and ends as other objects
		return from ~= nil and (input == from or (from.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == mouse))
	end
	-- In VR there is no wheel, and Roblox only scrolls with a finger: hold the trigger, and the list follows the laser
	local pulledAt = 0
	local function startPull(input: InputObject)
		local from = board.At(input)
		local list: ScrollingFrame? = nil
		local axis, start = Vector2.yAxis, Vector2.zero
		startDrag(input, function(position)
			local by = Vector2.new(position.X - from.X, position.Y - from.Y)
			if not list and by.Magnitude >= PULL then
				axis = if math.abs(by.X) > math.abs(by.Y) then Vector2.xAxis else Vector2.yAxis
				list = listAt(frame, from, axis)
				if list then
					from, by, start = position, Vector2.zero, list.CanvasPosition
				end
			end
			if list then
				scrollTo(list, start - by * axis)
				pulledAt = os.clock() -- what is let go on must not count as clicked
			end
		end)
	end

	-- --- its place ---
	local function place()
		local size = if board.Floats() then Vector2.new(WIDE_IN_VR, WIDE_IN_VR / RATIO) else gui.AbsoluteSize
		frame.Size = UDim2.fromOffset(size.X, size.Y)
		frame.Visible = open or grown > 0
		ui.Fit(size)
	end
	-- hand: with its grip. nil: the laser
	local function hold(input: InputObject, way: Board.Way, hand: Enum.UserCFrame?)
		startDrag(input, function() end, function()
			board.Hold(false)
		end)
		board.Hold(true, hand, way)
	end
	-- Moves a board. Pressed twice, it goes back
	local function holds(object: TextButton, way: Board.Way)
		local pressedAt = -math.huge
		object.InputBegan:Connect(function(input)
			if not isPress(input) or not board.Floats() then
				return
			elseif os.clock() - pressedAt < DOUBLE then
				pressedAt = -math.huge
				board.Reset(way)
			else
				pressedAt = os.clock()
				hold(input, way)
			end
		end)
	end
	local function newMover(parent: GuiObject?, way: Board.Way): TextButton
		local mover = button("Mover", parent)
		mover.AnchorPoint, mover.Size, mover.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.fromOffset(196, 36), 1
		local line, round = Instance.new("Frame"), Instance.new("UICorner")
		line.Name, line.AnchorPoint, line.Position = "Line", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		line.Size, line.BorderSizePixel, line.BackgroundColor3 = UDim2.fromOffset(160, 8), 0, MUTED
		round.CornerRadius, round.Parent, line.Parent = UDim.new(1, 0), line, mover
		onHover(mover, function(hot)
			line.BackgroundColor3 = if hot then BLUE else MUTED
		end)
		holds(mover, way)
		return mover
	end
	local mover = newMover(root, "board")
	mover.Position, mover.Visible = UDim2.new(0.5, 0, 0.5, WIDE_IN_VR / RATIO / 2), false

	-- --- messages ---
	local toasts = Instance.new("Frame")
	toasts.Name, toasts.Position, toasts.Size, toasts.BackgroundTransparency = "Toasts", UDim2.new(0.5, -210, 0, 8), UDim2.new(0, 420, 1, -16), 1
	toasts.ZIndex, toasts.Parent = 30, frame
	local rows = Instance.new("UIListLayout")
	rows.Padding, rows.VerticalAlignment, rows.Parent = UDim.new(0, 8), Enum.VerticalAlignment.Bottom, toasts
	local function toast(message: string, level: string?)
		if destroyed then
			return
		end
		ui.Sound(if level == nil or level == "Info" then "Message" else level)
		local one = button("Toast", toasts)
		one.Size, one.AutomaticSize, one.BackgroundColor3 = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y, NAVY
		local edge, space = Instance.new("UIStroke"), Instance.new("UIPadding")
		edge.Color, edge.Thickness, edge.ApplyStrokeMode, edge.Parent = LEVELS[level or "Info"] or BLUE, 2, Enum.ApplyStrokeMode.Border, one
		space.PaddingTop, space.PaddingBottom, space.PaddingLeft, space.PaddingRight = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 14), UDim.new(0, 14)
		space.Parent = one
		local words = Instance.new("TextLabel")
		words.Size, words.AutomaticSize, words.BackgroundTransparency = UDim2.fromScale(1, 0), Enum.AutomaticSize.Y, 1
		words.Font, words.TextSize, words.TextColor3, words.TextWrapped = Enum.Font.SourceSans, 20, WHITE, true
		words.TextXAlignment, words.Text, words.Parent = Enum.TextXAlignment.Left, message, one
		one.Activated:Connect(function()
			one:Destroy()
		end)
		task.delay(TOAST, one.Destroy, one)
	end

	-- --- opening ---
	local holdCursor = Cursor.New()
	local navigation = true -- Roblox's own, for a gamepad
	local scroll, mouseAt = Vector3.zero, Vector3.zero -- the right stick; the mouse
	local onButton: (name: string, state: Enum.UserInputState, input: InputObject) -> Enum.ContextActionResult
	-- A stick that is pushed when the menu opens stays the game's until it is let go. Else the game would never hear of
	-- that, and keep walking.
	local rested: { [Enum.KeyCode]: boolean } = {}
	local function seeSticks()
		for _, key in STICKS do
			rested[key] = true
		end
		for _, id in UserInputService:GetConnectedGamepads() do
			for _, input in UserInputService:GetGamepadState(id) do
				if table.find(STICKS, input.KeyCode) and input.Position.Magnitude >= REST then
					rested[input.KeyCode] = false
				end
			end
		end
	end
	local function takeButtons(on: boolean)
		if on then
			seeSticks()
			navigation = GuiService.GuiNavigationEnabled
			ContextActionService:BindActionAtPriority("XboxMenu", onButton, false, PRIORITY, table.unpack(BUTTONS))
		else
			pad.Stop()
			scroll = Vector3.zero
			ContextActionService:UnbindAction("XboxMenu")
			GuiService.GuiNavigationEnabled = navigation
		end
	end
	-- Roblox's questions are drawn below the menu, and need the gamepad
	local function stepAside(on: boolean)
		if open and on ~= aside then
			aside = on
			gui.DisplayOrder = if on then BELOW else ORDER
			takeButtons(not on)
		end
	end
	-- It grows a little and fades in, and the other way around. Not by the clock: opening it can take longer than a frame
	local function animate(seconds: number)
		local to = if open and not (aside and board.Floats()) then 1 else 0
		if grown == to then
			return
		end
		local by = math.min(seconds, 1 / 30)
		grown = if still() then to else math.clamp(grown + (if to == 1 then by / Board.Opens else -by / Board.Closes), 0, 1)
		local part = 1 - (1 - grown) ^ 2
		group.GroupTransparency, shrink.Scale = 1 - part, SMALL + (1 - SMALL) * part
		group.Interactable = to == 1
		local home: Instance = if grown == 1 and to == 1 then root else group
		for _, one in { frame, mover } :: { GuiObject } do
			if one.Parent ~= home then
				one.Parent = home
			end
		end
		frame.Visible = open or grown > 0
	end
	local shownBefore = false -- the game's cursor, before the buttons of the shortcut
	local function setOpen(on: boolean, byPad: boolean?)
		if destroyed or on == open then
			return
		end
		stepAside(false) -- also if Roblox never told of an answer
		open = on
		holdCursor(on, byPad and shownBefore)
		takeButtons(on)
		if on then
			board.Front("board")
			if not started then
				started = true
				ui.Go("Home")
			end
		else
			endDrag()
			keyboard.Close()
			local typing = UserInputService:GetFocusedTextBox()
			if typing and typing:IsDescendantOf(frame) then
				typing:ReleaseFocus()
			end
			for off in table.clone(hovers) do
				off()
			end
		end
		animate(0)
		place()
	end
	close.Activated:Connect(function()
		setOpen(false)
	end)
	onHover(close, function(hot)
		close.BackgroundTransparency, close.TextColor3 = if hot then 0 else 1, if hot then WHITE else MUTED
	end)

	-- --- the gamepad ---
	local covered: { [Instance]: GuiObject } = {}
	local gripped: Enum.KeyCode? = nil -- the grip that moves a board
	local function onStick(key: Enum.KeyCode, position: Vector3): boolean -- false: it is still the game's
		if board.Held() then
			board.Push(key, position)
		elseif not rested[key] then
			rested[key] = position.Magnitude < REST
			return false
		end
		return true
	end
	function onButton(_, state, input)
		local key, begin = input.KeyCode, state == Enum.UserInputState.Begin
		if begin and Loading.Covers() then
			return SINK
		elseif table.find(STICKS, key) then
			if not onStick(key, input.Position) then
				return PASS
			elseif board.Held() then
				return SINK
			elseif key == Enum.KeyCode.Thumbstick2 then
				scroll = input.Position
				return SINK
			elseif Pad.WayOf(input.Position) then -- a resting stick still sends small changes
				pad.Start()
			end
			pad.Input(key, false, input.Position)
			return SINK
		elseif state == Enum.UserInputState.Change then -- how hard a grip is squeezed, also before it counts as pressed
			return if gripped == key then SINK else PASS
		elseif board.Floats() and (key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1) then
			if not begin and gripped == key then
				gripped = nil
				if drag and drag.input.KeyCode == key then
					endDrag()
				end
				return SINK
			end
			local hand = if key == Enum.KeyCode.ButtonL1 then Enum.UserCFrame.LeftHand else Enum.UserCFrame.RightHand
			local keys, menu = board.Aim("keys", hand), board.Aim("board", hand)
			local onKeys = keys ~= nil and keyboard.Covers(keys)
			if not begin or drag or not (onKeys or (menu and (covers(frame, menu) or covers(mover, menu)))) then
				return PASS -- the game's
			end
			gripped = key
			hold(input, if onKeys then "keys" else "board", hand)
			return SINK
		end
		if begin then
			pad.Start()
		end
		if string.find(key.Name, "^DPad") then
			pad.Input(key, begin, input.Position)
		elseif not begin then
			return SINK
		elseif key == Enum.KeyCode.ButtonA then
			pad.Press()
		elseif key == Enum.KeyCode.ButtonB then
			if not ui.Back() then
				setOpen(false)
			end
		elseif key == Enum.KeyCode.ButtonX or key == Enum.KeyCode.ButtonY then
			local hint = ui.Hint(key.Name)
			if hint then
				task.spawn(hint.run)
			end
		elseif key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1 then
			ui.Step(if key == Enum.KeyCode.ButtonL1 then -1 else 1)
		end
		return SINK
	end
	local function takeKeys(run: Keyboard.TypeKey?)
		for _, key in BUTTONS do -- let go of, for the menu: it doesn't hear of that any more
			if key == Enum.KeyCode.Thumbstick1 or string.find(key.Name, "^DPad") then
				pad.Input(key, false, Vector3.zero)
			end
		end
		scroll = Vector3.zero
		seeSticks()
		ContextActionService:UnbindAction("XboxMenu/Keys")
		if run then
			ContextActionService:BindActionAtPriority("XboxMenu/Keys", function(_, state, input: InputObject)
				if table.find(STICKS, input.KeyCode) then
					if not onStick(input.KeyCode, input.Position) then
						return PASS
					elseif board.Held() then
						return SINK
					end
				end
				return if run(input.KeyCode, state, input.Position) then SINK else PASS
			end, false, PRIORITY + 1, table.unpack(TYPE_BUTTONS))
		end
	end

	-- --- all of it together ---
	pad = Pad.New({
		root = frame,
		covers = covers,
		covered = covered,
		moved = function()
			ui.Sound("Hover")
			ui.Focused(pad.Focused())
		end,
		changed = function()
			ui.Focused(pad.Focused())
		end,
	})
	board = Board.New({
		gui = gui,
		root = root,
		open = function()
			return open and not aside -- in VR, Roblox's questions are where the board is
		end,
		typing = function()
			return keyboard.Active()
		end,
		window = function()
			return frame.AbsolutePosition, frame.AbsoluteSize
		end,
		covers = function(way, point)
			return if way == "keys" then keyboard.Covers(point) else covers(frame, point) or covers(mover, point)
		end,
		still = still,
		saved = saved,
		save = save,
		dragging = function()
			return drag ~= nil
		end,
		drag = function(to)
			if drag then
				drag.move(to)
			end
		end,
	})
	ui = new({
		press = function(object, run, adjust)
			local function press()
				ui.Sound("Click") -- run may play something else instead
				run()
			end
			object.Activated:Connect(function()
				if os.clock() - pulledAt > 0.25 then
					press()
				end
			end)
			pad.Add({ object = object, press = press, adjust = adjust })
		end,
		onHover = onHover,
		isPress = isPress,
		startDrag = startDrag,
		at = function(input)
			return board.At(input)
		end,
		focus = function(within)
			if pad.Active() then
				pad.Focus(within)
			end
		end,
		covered = covered,
		toast = toast,
		tween = function(object, info, goal)
			-- A zero-length tween still fires Completed
			local playing = TweenService:Create(object, if still() then TweenInfo.new(0) else info, goal)
			playing:Play()
			return playing
		end,
		still = still,
		shown = function()
			return open
		end,
	})
	ui.Content.Parent = frame
	keyboard = Keyboard.New({
		shared = shared_,
		recent = saved.emoji,
		save = save,
		root = root,
		menu = frame,
		board = board,
		covers = covers,
		isPress = isPress,
		onHover = onHover,
		mover = newMover,
		take = takeKeys,
		play = function(effect)
			ui.Sound(effect)
		end,
	})
	local function float()
		board.Float()
		mover.Visible = board.Floats()
		place()
	end
	float()

	local function startPad()
		pad.Start(board.Floats()) -- in VR, most use the laser
		pad.Focus(ui.Content)
	end
	local down: { [Enum.KeyCode]: boolean } = {} -- Roblox may say that a VR controller's buttons are never down
	local function isShortcut(input: InputObject): boolean
		if not isGamepad(input) then
			-- A plain key also counts with Shift, Ctrl or Alt held, as games use those to sprint or crouch
			return saved.key == Console.ComboOf(input.KeyCode) or saved.key == input.KeyCode.Name
		end
		local buttons = string.split(saved.pad, "+")
		for _, name in buttons do
			local held = false
			for key in down do
				held = held or key.Name == name
			end
			if not held then
				return false
			end
		end
		return table.find(buttons, input.KeyCode.Name) ~= nil
	end
	local function on(signal: RBXScriptSignal, run: (...any) -> ())
		table.insert(connections, signal:Connect(run))
	end
	on(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		local gamepad, key = isGamepad(input), input.UserInputType == Enum.UserInputType.Keyboard
		if gamepad then
			down[input.KeyCode] = true
		else
			pad.Stop() -- the mouse, a finger or the keyboard took over
		end
		-- Games often use the gamepad's buttons themselves. A key that is processed is typed somewhere
		if (gamepad or (key and not processed)) and isShortcut(input) and not ui.Recording() then
			setOpen(not open, gamepad)
			if open and gamepad then
				startPad()
			end
		elseif isPress(input) and open and board.Floats() and not drag and not keyboard.Over(input) and covers(frame, board.At(input)) then
			startPull(input) -- a slider that is pressed too takes over
		end
	end)
	on(UserInputService.InputChanged, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			mouseAt = input.Position
		end
		if drag and not board.Floats() and drags(input, Enum.UserInputType.MouseMovement) then
			drag.move(input.Position)
		end
	end)
	on(UserInputService.InputEnded, function(input: InputObject)
		down[input.KeyCode] = nil
		if drags(input, Enum.UserInputType.MouseButton1) then
			endDrag()
		end
	end)
	on(UserInputService.GamepadDisconnected, function()
		table.clear(down)
		pad.Stop() -- a direction that was held would go on
	end)
	on(UserInputService.WindowFocusReleased, function() -- let go in another program, a button sends nothing here
		table.clear(down)
	end)
	on(GuiService.MenuOpened, function() -- Roblox's own, with Escape: it is below this one
		if not board.Floats() and not Games.Joining then
			setOpen(false)
		end
	end)
	on(VRService:GetPropertyChangedSignal("VREnabled"), float)
	on(gui:GetPropertyChangedSignal("AbsoluteSize"), place)
	local slideAt: number? = nil -- when a slider goes on
	on(RunService.RenderStepped, function(seconds: number)
		animate(seconds)
		local pressing = false
		for key in down do
			pressing = pressing or string.find(saved.pad, key.Name, 1, true) ~= nil
		end
		if not open and not pressing then
			shownBefore = UserInputService.MouseIconEnabled
		end
		if not open or aside then
			return
		end
		-- Roblox's own navigation would move a second focus, in the game. Every frame, as some games turn it back on
		if GuiService.GuiNavigationEnabled then
			navigation = true
			GuiService.GuiNavigationEnabled = false
		end
		if GuiService.SelectedObject then
			GuiService.SelectedObject = nil
		end
		if scroll.Magnitude < DRIFT or drag then
			slideAt = nil
			return
		end
		-- The right stick moves the slider, or scrolls what the laser, the gamepad or the mouse is on. Over nothing that scrolls, it turns the avatar
		local axis = if math.abs(scroll.X) > math.abs(scroll.Y) then Vector2.xAxis else Vector2.yAxis
		local by = Vector2.new(scroll.X, -scroll.Y) * axis
		local focused = pad.Focused()
		local point: Vector3? = mouseAt
		if board.Floats() then
			point = board.Aim("board")
		elseif focused then
			local middle = focused.AbsolutePosition + focused.AbsoluteSize / 2
			point = Vector3.new(middle.X, middle.Y, 0)
		end
		local slide = if axis.X ~= 0 then pad.Slider(point) else nil
		if slide then
			if math.abs(by.X) < Pad.Deadzone then
				slideAt = nil
			elseif not slideAt or os.clock() >= slideAt then
				slideAt = os.clock() + (if slideAt then Pad.Repeat else Pad.Delay)
				slide(math.sign(by.X))
			end
			return
		end
		slideAt = nil
		local list = if point then listAt(frame, point, axis) else nil
		if list then
			scrollTo(list, list.CanvasPosition + by * by.Magnitude * SCROLL * seconds)
		elseif axis.X ~= 0 then
			ui.Turn(by.X * seconds * 3)
		end
	end)

	local function destroy()
		if destroyed then
			return
		end
		setOpen(false)
		destroyed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		keyboard.Destroy()
		board.Destroy()
		ui.Destroy()
		gui:Destroy()
		if shared_.XboxMenu == destroy then
			shared_.XboxMenu = nil
		end
	end
	shared_.XboxMenu = destroy
	Games.Aside = stepAside
	return {
		Open = function()
			setOpen(true)
		end,
		Close = function()
			setOpen(false)
		end,
		Toggle = function()
			setOpen(not open)
		end,
		IsOpen = function()
			return open
		end,
		Destroy = destroy,
	}
end

return Window
end)()

local Menu = (function()
-- Roblox's main menu of the Xbox One, by itself.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")


local Menu = {}

Menu.Version = "2.15.0"

-- The executor runs it after a teleport to another game. nil if it can't
local queue = (queue_on_teleport or queueonteleport) :: ((code: string) -> ())?
local AGAIN = [[
local FILE = "DrawerUI/xbox/menu.lua" -- the last one, as the old loading screen can't wait for a download
pcall(function() loadstring(readfile(FILE))().Loading() end)
local code
repeat
	task.spawn(function() code = game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/dist/XboxMenu.lua") end)
	task.wait(3) -- right after a join, the first try can fail
until type(code) == "string" and game:IsLoaded()
pcall(writefile, FILE, code)
loadstring(code)().Start(true)]]

-- Shows the old loading screen that the user chose, if the game still loads
function Menu.Loading()
	Loading.Show(Files.Load().loading)
end

-- Shows the menu. Run again, it replaces the one that is there. Returns its window: Open, Close, Toggle, IsOpen, Destroy
-- quietly: stays closed until the shortcut is pressed, if there is one
function Menu.Start(quietly: boolean?): Window.Window
	local saved = Files.Load()
	local teleports: RBXScriptConnection? = nil
	local queued = false
	local run = queue
	if run then
		teleports = (Players.LocalPlayer :: Player).OnTeleport:Connect(function(state)
			-- Only now, and once: this fires several times, and what is queued can't be taken back
			if saved.auto and not queued and state ~= Enum.TeleportState.Failed then
				queued = true
				Files.Save(saved) -- what was changed just now, too
				run(AGAIN)
			end
		end)
	end
	local waiting = false
	local function save()
		if not waiting then -- a slider changes it many times a second
			waiting = true
			task.delay(0.5, function()
				waiting = false
				Files.Save(saved)
			end)
		end
	end
	-- Roblox writes its settings to the disk only when it closes normally, so this one got lost
	local settings_: any = (UserSettings() :: any):GetService("UserGameSettings")
	if saved.gamepad then
		settings_.GamepadCameraSensitivity = saved.gamepad
	end
	local changed = GuiService.MenuClosed:Connect(function() -- it can be changed in Roblox's own menu, too
		if saved.gamepad and saved.gamepad ~= settings_.GamepadCameraSensitivity then
			saved.gamepad = settings_.GamepadCameraSensitivity
			save()
		end
	end)
	local showArrow = Arrow.New()
	local oldLight = Light.New()
	local window: Window.Window
	local stopClassic: (() -> ())? = nil
	local function showClassic()
		local stop = stopClassic
		stopClassic = nil
		if stop then
			stop()
		end
		if saved.classic ~= "Off" and table.find(Classic.Modes, saved.classic) and Classic.Works() then
			stopClassic = Classic.Start(saved.classic, window, saved, save)
		end
	end
	window = Window.New(saved, save, function(app)
		local context: any = table.clone(app :: any)
		context.visited = saved.visited
		context.background = function()
			return saved.background
		end
		context.setBackground = function(name: string)
			saved.background = name
			save()
		end
		context.auto = function(): boolean?
			return if queue then saved.auto else nil
		end
		context.setAuto = function(on: boolean)
			saved.auto = on
			save()
		end
		context.music = function()
			return saved.music
		end
		context.setMusic = function(percent: number)
			saved.music = percent
			save()
		end
		context.sounds = function()
			return saved.sounds
		end
		context.setSounds = function(percent: number)
			saved.sounds = percent
			save()
		end
		context.mute = function()
			return saved.mute
		end
		context.setMute = function(on: boolean)
			saved.mute = on
			save()
		end
		context.classic = function(): string?
			return if Classic.Works() then saved.classic else nil
		end
		context.setClassic = function(mode: string)
			saved.classic = mode
			save()
			showClassic()
		end
		context.health = function()
			return saved.health
		end
		context.setHealth = function(on: boolean)
			saved.health = on
			save()
		end
		context.today = function()
			return saved.today
		end
		context.setToday = function(on: boolean)
			saved.today = on
			save()
		end
		context.lower = function()
			return saved.lower
		end
		context.setLower = function(on: boolean)
			saved.lower = on
			save()
		end
		context.helper = function()
			return saved.helper
		end
		context.setHelper = function(mode)
			saved.helper = mode
			save()
		end
		context.loading = function()
			return saved.loading
		end
		context.setLoading = function(mode)
			saved.loading = mode
			save()
		end
		context.arrow = function()
			return saved.arrow
		end
		context.setArrow = function(on: boolean)
			saved.arrow = on
			save()
			showArrow(on)
		end
		context.light = function()
			return saved.light
		end
		context.setLight = function(on: boolean)
			saved.light = on
			save()
			oldLight(on)
		end
		context.shortcut = function()
			return saved.key, saved.pad
		end
		context.setShortcut = function(key: string, pad: string)
			saved.key, saved.pad = key, pad
			save()
		end
		local ui = Console.New(context)
		local destroy = ui.Destroy
		ui.Destroy = function()
			changed:Disconnect()
			if teleports then
				teleports:Disconnect()
			end
			local stop = stopClassic
			if stop then
				stop()
			end
			showArrow(false)
			oldLight(false)
			destroy()
		end
		return ui
	end)
	showClassic()
	showArrow(saved.arrow)
	oldLight(saved.light)
	if not quietly or (saved.key == "None" and saved.pad == "None") then
		window.Open()
	end
	task.spawn(function() -- for "Recently Played"
		local ok, found = pcall(Games.Details, game.GameId)
		if ok then
			local visited, now = saved.visited, found.game
			for index = #visited, 1, -1 do
				if visited[index].universe == now.universe or index >= 12 then
					table.remove(visited, index)
				end
			end
			table.insert(visited, 1, { universe = now.universe, place = now.place, name = now.name })
			save()
		end
	end)
	return window
end

return Menu
end)()

return Menu
