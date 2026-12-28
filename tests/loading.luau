-- The old loading screens: lune run tests/loading
local h = require("./harness")
local task = require("@lune/task")
local env, root, is = h.env, h.root, h.is

h.test(function()
	local gone, message = false, ""
	env.game.PlaceId = 0
	h.gui.GetErrorMessage = function() return message end
	h.services.ReplicatedFirst = { IsDefaultLoadingGuiRemoved = function() return gone end }
	h.services.MarketplaceService = { GetProductInfoAsync = function(_, place) return { Name = `Game {place}`, Creator = { Name = "Ann" } } end }
	local menu = env.loadstring(env.game:HttpGet())()
	local function screen() return root:find("OldLoadingScreen") end
	local function show(mode)
		h.files["DrawerUI/xbox/saved.json"] = `\{"loading":"{mode}"}`
		menu.Loading()
	end
	menu.Loading()
	show("Off")
	show("nonsense")
	is(screen(), nil, "off at first, and with a mode that isn't there")

	show("PC 2016")
	show("PC 2016")
	is(#root:GetChildren(), 1, "one at a time")
	is(screen():find("Place").Text, "", "Roblox doesn't know the place yet")
	env.game.PlaceId = 7
	task.wait(0.1)
	is(`{screen():find("Place").Text}, {screen():find("Maker").Text}`, "Game 7, By Ann", "now it does")
	h.frame:Fire(0.5)
	is(`{screen():find("Circle").Rotation} {screen():find("Words").Text}`, "90 Loading.", "the circle turns, and the dots go on")
	h.frame:Fire(10)
	is(screen() ~= nil, true, "it stays as long as Roblox's own")
	gone = true
	h.frame:Fire(0.25)
	is(string.format("%.2f %.2f %.2f", screen():find("Back").BackgroundTransparency, screen():find("Place").TextTransparency, screen():find("Circle").ImageTransparency), "0.45 0.45 0.45", "then it fades")
	h.frame:Fire(0.5)
	is(`{screen()} {h.frame:Count()}`, "nil 0", "and is gone")
	show("PC 2016")
	is(screen(), nil, "nothing in a game that is there")

	gone = false
	show("Xbox 2019")
	is(`{screen():find("Place").Text}, {screen():find("Maker").Text}, {screen():find("Picture").Image}`, "Game 7, Ann, rbxthumb://type=GameThumbnail&id=7&w=576&h=324", "the Xbox's has a picture")
	h.frame:Fire(0.5)
	is(screen():find("Tilt").Rotation, 22.5, "its logo starts slowly")
	h.frame:Fire(0.5)
	is(screen():find("Tilt").Rotation, 180, "and is half around in the middle")
	message = "Disconnected"
	h.frame:Fire(0.1)
	is(`{screen()} {h.frame:Count()}`, "nil 0", "Roblox's message isn't covered")
	message = ""
	h.vr.VREnabled = true
	show("Xbox 2019")
	is(screen(), nil, "not in VR")
end)
