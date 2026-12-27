--!strict
-- The old list of the players with their scores: at the right on a PC, in the middle on the Xbox.
local Players = game:GetService("Players")
local StarterGui: any = game:GetService("StarterGui")
local Teams = game:GetService("Teams")
local UserInputService = game:GetService("UserInputService")

local Kit = require("./Kit")

local Leaderboard = {}

local DARK = Color3.fromRGB(31, 31, 31)
local TEXT, STROKE = Color3.new(1, 1, 243 / 255), Color3.fromRGB(34, 34, 34)
local CHOSEN = Color3.new(0, 1, 1)
local MOST = 4 -- scores
local ADMINS = 1200769 -- Roblox's group for its staff

type Stat = { name: string, primary: boolean, priority: number, order: number }
type Entry = { player: Player, values: { [string]: any } }
type Group = { team: Team?, entries: { Entry }, sums: { [string]: number } }
export type Board = { stats: { string }, groups: { Group } }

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
export type List = { Update: (board: Board) -> (), Show: (on: boolean) -> (), Focus: (on: boolean) -> (), Back: () -> boolean, Destroy: () -> () }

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
