-- The old loading screens: lune run tests/loading
local h = require("./harness")
local task = require("@lune/task")
local env, root, is = h.env, h.root, h.is

h.test(function()
	local gone, message = false, ""
	env.game.PlaceId = 0
	h.gui.GetErrorMessage = function() return message end
	h.gui.kind = env.Enum.ConnectionError.DisconnectErrors
	h.services.ReplicatedFirst = { IsDefaultLoadingGuiRemoved = function() return gone end }
	h.services.MarketplaceService = { GetProductInfoAsync = function(_, place) return { Name = `Game {place}`, Creator = { Name = "Ann" } } end }
	local menu = env.loadstring(env.game:HttpGet())()
	local function screen() return root:find("OldLoadingScreen") end
	local function fade() for _ = 1, 60 do h.frame:Fire(1 / 30) end end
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
	for _ = 1, 10 do h.frame:Fire(0.025) end
	is(string.format("%.2f %.2f %.2f", screen():find("Back").BackgroundTransparency, screen():find("Place").TextTransparency, screen():find("Circle").ImageTransparency), "0.45 0.45 0.45", "then it fades")
	fade()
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

	-- --- after the normal way, for which the game before left a note ---
	gone = true -- with Roblox's copy, its own counts as gone already
	local loaded = false
	env.game.IsLoaded = function() return loaded end
	h.services.MarketplaceService.GetProductInfoAsync = function() error("offline") end
	local NOTE = "DrawerUI/xbox/arriving.json"
	local function note(place, ago) h.files[NOTE] = `\{"place":{place},"time":{os.time() - ago},"words":\{"Place":"Carried","Maker":"By Bob"}}` end
	local home = env.Instance.new("Folder") home.Name, home.Parent = "TeleportGui", root
	local copy = env.Instance.new("ScreenGui") copy.Name, copy.Parent = "OldLoadingScreen", home
	local function ours() for _, one in root:GetChildren() do if one.Name == "OldLoadingScreen" then return one end end return nil end
	local function clear() return string.format("%.2f", ours():find("Back").BackgroundTransparency) end
	note(7, 2)
	show("PC 2016")
	is(`{ours():find("Place").Text}, {ours():find("Maker").Text}, {copy.Enabled} {h.files[NOTE]}`, "Carried, By Bob, false nil", "ours goes on from Roblox's copy")
	h.frame:Fire(5)
	is(clear(), "0.00", "while the game loads")
	loaded = true
	h.frame:Fire(5)
	for _ = 1, 16 do h.frame:Fire(1 / 30) end
	is(clear(), "0.00", "and a moment longer, whatever it stutters")
	for _ = 1, 3 do h.frame:Fire(5) end
	is(tonumber(clear()) > 0 and tonumber(clear()) < 0.2, true, "then it fades, in small steps")
	fade()
	is(`{ours()} {h.frame:Count()}`, "nil 0", "and is gone")
	show("PC 2016")
	is(ours(), nil, "not a second time: this runs twice with Autoload and autoexec")
	home:Destroy()
	note(7, 2)
	show("PC 2016")
	is(clear(), "0.00", "also if Roblox was faster than us")
	fade()
	note(8, 2)
	show("PC 2016")
	is(ours(), nil, "not in another game")
	note(7, 60)
	show("PC 2016")
	is(ours(), nil, "nor much later")
	h.vr.VREnabled = true
	show("Xbox 2019")
	is(screen(), nil, "not in VR")
end)
