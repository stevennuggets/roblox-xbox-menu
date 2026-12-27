-- Roblox's main menu of the Xbox One, by itself: run this in an executor.
local Drawer = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-drawer-ui/v1.91.0/dist/DrawerUI.lua"))()
local Menu = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/v1.1.0/dist/XboxMenu.lua"))()

local Window = Drawer:CreateWindow({ Title = "Xbox menu" })
Menu.AddTo(Window)
Window:AddLayoutTab()
Window:AddSettingsTab()
