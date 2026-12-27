# roblox-xbox-menu

Roblox's main menu as it was on the Xbox One in 2019, over the whole screen inside any game, or on a board in front of you in VR: Home, Avatar, Games, Friends, a search, a page for each game, and the avatar editor. For executors, with mouse, gamepad and VR.

It needs no other script. This is not made by Roblox.

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/example.lua"))()
```

It opens right away. After that, Home on the keyboard or L1 + R3 on a gamepad closes it and opens it again. In VR, that is the left grip and a press of the right stick. Run again, it replaces the one that is there. This line always runs the newest version. It loads [example.lua](example.lua), which has the version in it:

```lua
local Menu = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/v2.5.1/dist/XboxMenu.lua"))()
Menu.Start()
```

`Start(true)` keeps it closed until the shortcut is pressed. `Start` returns a table with the functions `Open`, `Close`, `Toggle`, `IsOpen` and `Destroy`. Up to v1.1.0 this was a part of a [drawer-ui](https://github.com/stevennuggets/roblox-drawer-ui) window, with `Menu.AddTo(Window)`. That is gone.

The × in the corner closes it too, and so does opening Roblox's own menu. While Roblox asks you something, the menu goes behind that. On a screen that isn't 16:9, the pages are in the middle. On a gamepad, the shoulder buttons switch its tabs, B goes back, the right stick moves the slider with the focus, scrolls, or turns the avatar, and X and Y do what the bottom of the page says. These two can be clicked as well.

- To choose another shortcut, press "Settings" at the bottom of Home, then "Shortcut", then a key, or at least two gamepad buttons together. Backspace turns it off. Then run the line again to open the menu.
- "Background" in the settings is what is behind the pages. Press it for the next one: "Blurred" (the moving worlds as on the Xbox), "Sharp" (the same worlds in 3D, slower), "Picture" (stands still) or "Game" (the game you are in, darker). The first two need the files below.
- "Mute game" in the settings makes the game quiet while the menu is open, so that you only hear the menu. The game fades back in when you close it. Roblox's own menu and, in some games, voice chat can still be heard.
- "Autoload" in the settings runs the menu again in the next game, when you go there from a game it runs in: with "Play" or "Join", or when the game sends you to another place. There it stays closed until you press the shortcut. It needs an executor with `queue_on_teleport`. For the games you start from Roblox itself, put this into the executor's folder for scripts that run by themselves, often called `autoexec`:

  ```lua
  local code
  repeat
  	task.spawn(function() code = game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/dist/XboxMenu.lua") end)
  	task.wait(3) -- right after a join, the first try can fail
  until type(code) == "string" and game:IsLoaded()
  loadstring(code)().Start(true)
  ```
- In VR, point with the laser and pull the trigger. Hold the trigger and drag to scroll. To move the menu, hold the trigger on the bar below it, or hold a grip on it. Meanwhile, the right stick moves it nearer or farther, and the left one tilts it. It stays there and opens there the next time. Press the bar twice to put it back in front of you.
- With a gamepad or in VR, a keyboard opens to search. On a gamepad, X is Backspace, Y space, the left trigger Shift, the right one Enter, LB and RB move the cursor, and B closes it. In VR, point at a key and pull the trigger or press A. The bar below the keyboard moves it. "Paste" needs an executor with `getclipboard`: in others, that key is called Clear and empties the text.
- "Play" and "Join" leave the game for another one. Some games don't allow that. Then the link to the game (or to the server of your friend) is copied, and the old error screen says why.
- Roblox asks before the avatar is saved. Most games show the new one after a respawn or a rejoin.
- "Recently Played" lists the games in which this ran. As in the old menu, that and "Favorites" show from three games on.
- "Favorite" on a game's page adds it to your favorites or removes it, after Roblox asked you. The thumbs open Roblox's own prompt for a rating. Roblox has that only for the game you are in.
- Friends shows those who are online, or with "All" everybody. Press one to join their game or to see its page.
- The Avatar tab has your saved outfits: press one to put it on. "Avatar Editor" at the bottom has the rest.
- Robux can't be bought in it.

## The original pictures, worlds and sounds

They belong to Roblox and aren't in here. Without them there are simple pictures, a plain background, a carpet in the avatar editor, no music and no sounds. The menu uses what it finds in `DrawerUI/xbox` in the executor's workspace folder:

- `NAME.png`: pictures. The names are in `src/Console.luau`, in the calls of `art`.
- `City.rbxm`, `Space.rbxm`, `Volcano.rbxm`: the moving worlds, with their terrain as `.mesh` files and their skies as `.jpg`. `src/Scenery.luau` says which attributes make them move.
- `blur-1.jpg` to `blur-65.jpg`: a recording of these worlds, blurred as they were on the Xbox. It takes far less of the computer than the worlds. `Scenery.Film` in `src/Scenery.luau` says how it is laid out.
- `room.rbxm`: the room of the avatar editor
- `music.ogg`, and the sounds: `ButtonPress.mp3` and the others in `EFFECTS` in `src/Console.luau`

With these files, "Settings" at the bottom of Home also sets how loud the music and the sounds are. The music fades in and out as the menu opens and closes. The worlds stand still with "Reduce Motion" in Roblox's own settings.

`saved.json` in the same folder is what the menu remembers: these settings, the shortcut, where its board is in VR, and "Recently Played".

## Source

`src/` is strict Luau. `node build.mjs` bundles it into `dist/XboxMenu.lua` and puts the version of `src/Menu.luau` into the download lines. `node check.mjs` also downloads Roblox's types into `.cache/`, runs the tests, and checks the types. It needs [lune](https://github.com/lune-org/lune), [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) and `luau-compile` of [Luau](https://github.com/luau-lang/luau) on the PATH.

| File | What it does |
|---|---|
| `Menu.luau` | `Start`: puts it all together |
| `Window.luau` | what it is in: the screen or a board, the shortcut, the mouse and the gamepad |
| `Board.luau` | the boards in VR |
| `Pad.luau` | what the gamepad is on |
| `Keyboard.luau` | the keyboard on the screen |
| `Cursor.luau` | shows the mouse in games that hide it |
| `Console.luau` | the pages |
| `Avatar.luau` | what the avatar wears, for the editor |
| `Games.luau` | lists of games, friends, joining |
| `Scenery.luau` | the moving worlds |
| `Hush.luau` | makes the game quiet |
| `Files.luau` | the files above |
