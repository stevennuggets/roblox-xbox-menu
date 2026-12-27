# roblox-xbox-menu

Roblox's main menu as it was on the Xbox One in 2019, in a window inside any game: Home, Avatar, Games, Friends, a search, a page for each game, and the avatar editor. For executors, with mouse, gamepad and VR.

It runs in a window of [drawer-ui](https://github.com/stevennuggets/roblox-drawer-ui) v1.91.0 or newer. This is not made by Roblox.

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/example.lua"))()
```

Then press Home on the keyboard, or L1 + R3 on a gamepad. This line always runs the newest version. It loads [example.lua](example.lua), where you can change things:

```lua
local Drawer = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-drawer-ui/v1.91.0/dist/DrawerUI.lua"))()
local Menu = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/v1.1.0/dist/XboxMenu.lua"))()

local Window = Drawer:CreateWindow({ Title = "Xbox menu" })
Menu.AddTo(Window)
Window:AddLayoutTab()
Window:AddSettingsTab()
```

In a script that has a drawer-ui window already, `Menu.AddTo(Window)` is enough. It returns the tab.

The tab "Roblox" in the panel opens the menu. In VR with "Dark around this menu" it is an app on the bar. Drag its header to move it and its corner to resize it. On a gamepad, the shoulder buttons switch its tabs, B goes back, the right stick turns the avatar, and X and Y do what the bottom of the page says. These two can be clicked as well.

- The shortcut opens the menu together with the panel. The same key closes both; on a gamepad, use B. To choose another one, press "Settings" at the bottom of Home, then "Shortcut", then a key, or at least two gamepad buttons together. Backspace turns it off. In VR with "Dark around this menu" it opens the panel, and the menu only if it was open there before.
- "Play" and "Join" leave the game for another one. Some games don't allow that. Then the link to the game is copied.
- Roblox asks before the avatar is saved. Most games show the new one after a respawn or a rejoin.
- "Recently Played" lists the games in which this ran. As in the old menu, that and "Favorites" show from three games on.
- "Favorite" on a game's page adds it to your favorites or removes it, after Roblox asked you. The thumbs open Roblox's own prompt for a rating. Roblox has that only for the game you are in.
- Friends shows those who are online, or with "All" everybody. Press one to join their game or to see its page.
- The Avatar tab has your saved outfits: press one to put it on. "Avatar Editor" at the bottom has the rest.
- Robux can't be bought in it.

## The original pictures, worlds and sounds

They belong to Roblox and aren't in here. Without them there are simple pictures, a plain background, a carpet in the avatar editor, no music, and the panel's sounds. The menu uses what it finds in `DrawerUI/xbox` in the executor's workspace folder:

- `NAME.png`: pictures. The names are in `src/Console.luau`, in the calls of `art`.
- `City.rbxm`, `Space.rbxm`, `Volcano.rbxm`: the moving worlds, with their terrain as `.mesh` files and their skies as `.jpg`. `src/Scenery.luau` says which attributes make them move.
- `room.rbxm`: the room of the avatar editor
- `music.ogg`, and the sounds: `ButtonPress.mp3` and the others in `EFFECTS` in `src/Console.luau`

With these files, "Settings" at the bottom of Home also switches the worlds off, which helps a slow computer, and sets how loud the music and the sounds are. The worlds stand still with "Reduce motion" of the panel.

`saved.json` in the same folder is what the menu remembers: these settings, the shortcut and "Recently Played".

## Source

`src/` is strict Luau. `node build.mjs` bundles it into `dist/XboxMenu.lua` and puts the version of `src/Menu.luau` into the download lines. `node check.mjs` also downloads drawer-ui and Roblox's types into `.cache/`, runs the tests in it, and checks the types. It needs [lune](https://github.com/lune-org/lune), [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) and `luau-compile` of [Luau](https://github.com/luau-lang/luau) on the PATH.

| File | What it does |
|---|---|
| `Menu.luau` | `AddTo`: puts the menu into a window |
| `Console.luau` | the pages |
| `Avatar.luau` | what the avatar wears, for the editor |
| `Games.luau` | lists of games, friends, joining |
| `Scenery.luau` | the moving worlds |
| `Files.luau` | the files above |
