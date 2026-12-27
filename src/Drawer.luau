--!strict
-- If another script runs roblox-drawer-ui, its panel gets a tab that opens the menu. That library isn't needed here.
local Console = require("./Console")

local Drawer = {}

export type Drawer = {
	IsOpen: () -> boolean, -- whether one of its panels is
	Close: () -> (),
	Destroy: () -> (),
}

local LOOK = 1 -- seconds between two looks for new panels

local function addTab(shared: any, window: any)
	local tab = window:AddTab({ Name = "Xbox menu", Icon = "🎮" })
	tab:AddLabel("Roblox's main menu as it was on the Xbox One, in a window of its own.")
	for _, name in Console.Tabs do
		tab:AddButton({
			Name = if name == "Home" then "Open the main menu" elseif name == "Avatar" then "Avatar editor" else name,
			Callback = function()
				local go: ((page: string) -> ())? = shared.XboxMenuGo -- of the menu that runs now: a tab can't be taken away again
				if go then
					go(if name == "Avatar" then "Editor" else name)
				else
					window:Toast("The Xbox menu is gone. Run its script again.", "Warn")
				end
			end,
		})
	end
end

-- shared: what all scripts see. go: opens the menu on that page
function Drawer.New(shared: any, go: (page: string) -> ()): Drawer
	local gone = false
	shared.XboxMenuGo = go
	local function windows(): { [string]: any }
		return shared.DrawerUIWindows or {}
	end
	task.spawn(function()
		local seen: { [any]: boolean } = {}
		while not gone do
			for _, window in windows() do
				-- Not at first sight: its script may still add its own tabs, which go before this one
				if seen[window] and not window.Gui:GetAttribute("XboxMenu") then
					window.Gui:SetAttribute("XboxMenu", true)
					local ok, problem = pcall(addTab, shared, window)
					if not ok then
						warn(`XboxMenu: no tab in the panel of drawer-ui: {problem}`)
					end
				end
				seen[window] = true
			end
			task.wait(LOOK)
		end
	end)
	return {
		IsOpen = function()
			for _, window in windows() do
				if window:IsOpen() then
					return true
				end
			end
			return false
		end,
		Close = function()
			for _, window in windows() do
				if window:IsOpen() then
					window:Close()
				end
			end
		end,
		Destroy = function()
			gone = true
			if shared.XboxMenuGo == go then
				shared.XboxMenuGo = nil
			end
		end,
	}
end

return Drawer
