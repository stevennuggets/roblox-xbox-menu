--!strict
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
export type Chat = { Update: () -> (), Destroy: () -> () }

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
