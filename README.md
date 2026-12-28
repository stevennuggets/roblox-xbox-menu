# roblox-xbox-menu

Roblox's main menu as it was on the Xbox One in 2019, over the whole screen inside any game, or on a board in front of you in VR: Home, Avatar, Games, Friends, a search, a page for each game, and the avatar editor. For executors, with mouse, gamepad and VR.

It needs no other script. This is not made by Roblox.

## Run it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/example.lua"))()
```

It opens right away. After that, Home on the keyboard or L1 + R3 on a gamepad closes it and opens it again. In VR, that is the left grip and a press of the right stick. Run again, it replaces the one that is there. This line always runs the newest version. It loads [example.lua](example.lua), which has the version in it:

```lua
local Menu = loadstring(game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/v2.15.0/dist/XboxMenu.lua"))()
Menu.Start()
```

`Start(true)` keeps it closed until the shortcut is pressed. `Start` returns a table with the functions `Open`, `Close`, `Toggle`, `IsOpen` and `Destroy`. Up to v1.1.0 this was a part of a [drawer-ui](https://github.com/stevennuggets/roblox-drawer-ui) window, with `Menu.AddTo(Window)`. That is gone.

The × in the corner closes it too, and so does opening Roblox's own menu. While Roblox asks you something, the menu goes behind that. On a screen that isn't 16:9, the pages are in the middle. On a gamepad, the shoulder buttons switch its tabs, B goes back, the right stick moves the slider with the focus, scrolls, or turns the avatar, and X and Y do what the bottom of the page says. These two can be clicked as well.

- To choose another shortcut, press "Settings" at the bottom of Home, then "Shortcut", then a key, or at least two gamepad buttons together. Backspace turns it off. Then run the line again to open the menu.
- "Background" in the settings is what is behind the pages. Press it for the next one: "Blurred" (the moving worlds as on the Xbox), "Sharp" (the same worlds in 3D, slower), "Picture" (stands still) or "Game" (the game you are in, darker). The first two need the files below.
- "Mute game" in the settings makes the game quiet while the menu is open, so that you only hear the menu. The game fades back in when you close it. Roblox's own menu and, in some games, voice chat can still be heard.
- "Legacy Lighting" in the settings makes the game look as before 2019: flat light, soft shadows and paler colors. Only you see it, and it is off at first. Roblox took the real one out in 2024. This is what it gave the games that still had it, but lamps can be brighter than they were.
- "Old Roblox UI" in the settings brings back what Roblox had inside its games, instead of today's top bar and leaderboard. It stays there while the menu is closed. Press it to choose one:
  - "PC 2016": the top bar with the hamburger, the chat, the backpack, your health and your scores, the leaderboard at the right, and the old settings.
  - "Xbox 2019": the same for a TV. Everything is larger, your health is in the corner, there is no bar, and the leaderboard opens in the middle.

  With both, Roblox's chat gets the look of late 2016: the old tabs, font and sizes, "[Name]:" and the grey bar to type in. Its buttons for emojis and the microphone, and its menu with three dots, are hidden meanwhile. The bubbles above the characters look like the old ones too. It is still Roblox's own chat, so its tabs "Here" (this server), "Global" (other servers) and "Friends" (your private chats) work as before. Some games have no "Global", and Roblox decides who gets the tabs.

  Escape opens the old settings, and Tab the leaderboard. On a gamepad, Start opens the old round menu with both. "Chat" in there also opens a keyboard: the right trigger sends what you type to everybody in the server, B closes the keyboard, and Start hides the chat. In VR, "Chat" only shows and hides the chat. Press a player in the leaderboard, or A on one, for a friend request, blocking or reporting. "Gamepad Sensitivity" in the settings is new: the old menu had only one for the mouse. It is remembered, as Roblox loses it when the game doesn't close normally. Shift + Escape opens Roblox's own menu. That one is still needed to report somebody and to record videos. If you are in the game's voice chat, a microphone in the bar and in the round menu mutes and unmutes you. It needs an executor that can use Roblox's own keys: in others, this box isn't there.

  Games can hide the old health bar, as they could back then. With "Always Show Health Bar" it is there in every game. It is off at first, as a game with its own health bar then has two.

  "Options of Today" adds what Roblox's menu of today has to the old settings, below the old ones: sound devices, translations, text size, performance stats, haptics, frame rate, VR and more. It is off at first. What a script can't change has no row: connecting voice chat, chat summaries, rephrased messages, the game's language, the language of chat translation, translation feedback, chat notifications, your badges and your account. The last button opens Roblox's own menu for those.

  "Move Game UI Down (Experimental)" is for games with buttons or texts at the very top, which the top bar of "PC 2016" covers, or at the top right, where "Xbox 2019" has your health and your score. It moves them below that, within about half a second, and back when you turn it off. It is off at first, as it can only guess: something may then cover what the game has right below, windows that nearly fill the screen stay where they are, and so does what a game lines up in a list by itself. The game's own scripts can see that its buttons have moved.

  "Old Mouse Cursor" on the same page brings back the light arrow, which gets black over buttons, and a hand over what one can click in the world. It works with every version, also with "Off". Games with a cursor of their own keep it, but over buttons it is the old arrow there too. Buttons on parts in the world get the light arrow. It is off at first, and does nothing in VR or with a gamepad, which keeps Roblox's dot.
- "Autoload" in the settings runs the menu again in the next game, when you go there from a game it runs in: with "Play" or "Join", or when the game sends you to another place. There it stays closed until you press the shortcut. It needs an executor with `queue_on_teleport`. For the games you start from Roblox itself, put this into the executor's folder for scripts that run by themselves, often called `autoexec`:

  ```lua
  local FILE = "DrawerUI/xbox/menu.lua" -- the last one, as the old loading screen can't wait for a download
  pcall(function() loadstring(readfile(FILE))().Loading() end)
  local code
  repeat
  	task.spawn(function() code = game:HttpGet("https://raw.githubusercontent.com/stevennuggets/roblox-xbox-menu/main/dist/XboxMenu.lua") end)
  	task.wait(3) -- right after a join, the first try can fail
  until type(code) == "string" and game:IsLoaded()
  pcall(writefile, FILE, code)
  loadstring(code)().Start(true)
  ```
- "Loading Screen" in the settings shows Roblox's old one from when you press "Play" or "Join", and while the next game loads: that of the PC of 2016, or of the Xbox of 2019. The second part needs the script above, as it is now, or "Autoload", and works from the second game on. Roblox takes it along to the next game, but not when the launch helper starts that: then Roblox shows its own in between. If this game is still there after 15 seconds, it goes, and at once if the helper doesn't answer. It doesn't show in VR. It has no button to cancel.
- In VR, point with the laser and pull the trigger. Hold the trigger and drag to scroll. To move the menu, hold the trigger on the bar below it, or hold a grip on it. Meanwhile, the right stick moves it nearer or farther, and the left one tilts it. It stays there and opens there the next time. Press the bar twice to put it back in front of you.
- With a gamepad or in VR, a keyboard opens to search. On a gamepad, X is Backspace, Y space, the left trigger Shift, the right one Enter, LB and RB move the cursor, and B closes it. In VR, point at a key and pull the trigger or press A. The bar below the keyboard moves it. "Paste" needs an executor with `getclipboard`: in others, that key is called Clear and empties the text. 😀 shows emoji: all that Roblox can draw, without skin tones. The row above the space bar has a tab for each group there, such as animals or flags, and 🕒 for the ones typed last. The keys at its ends turn the page (left stick press, left trigger).
- "Play" and "Join" leave the game for another one. Some games don't allow that. Then the link to the game (or to the server of your friend) is copied, and the old error screen says why, instead of Roblox's own message. With [roblox-launch-helper](https://github.com/stevennuggets/roblox-launch-helper), a small program for Windows, the game starts anyway. "Launch Helper" in the settings shows whether it runs and a log of the games you joined and why Roblox refused, and sets when it is used: "Never", "If Refused" (at first) or "Always", which doesn't try Roblox's own way at all.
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
- `ui/DragCursor.png`: the hand of the old mouse cursor. Without it, that is the hand of today.
- `ui/NAME.png`: the few pictures of the old UI in the game that Roblox has changed since, under their old paths in `textures/ui`. Without them it takes those of today.
- `music.ogg`, and the sounds: `ButtonPress.mp3` and the others in `EFFECTS` in `src/Console.luau`

With these files, "Settings" at the bottom of Home also sets how loud the music and the sounds are. The music fades in and out as the menu opens and closes. The worlds stand still with "Reduce Motion" in Roblox's own settings.

`saved.json` in the same folder is what the menu remembers: these settings, the shortcut, where its board is in VR, the emoji typed last, and "Recently Played".

## Source

`src/` is strict Luau. `node build.mjs` bundles it into `dist/XboxMenu.lua` and puts the version of `src/Menu.luau` into the download lines. `node check.mjs` also downloads Roblox's types into `.cache/`, runs the tests, and checks the types. It needs [lune](https://github.com/lune-org/lune), [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) and `luau-compile` of [Luau](https://github.com/luau-lang/luau) on the PATH.

| File | What it does |
|---|---|
| `Menu.luau` | `Start`: puts it all together |
| `Window.luau` | what it is in: the screen or a board, the shortcut, the mouse and the gamepad |
| `Board.luau` | the boards in VR |
| `Pad.luau` | what the gamepad is on |
| `Keyboard.luau` | the keyboard on the screen |
| `Emoji.luau` | the emoji on it |
| `Arrow.luau` | the old mouse cursor |
| `Light.luau` | lighting from before 2019 |
| `Cursor.luau` | shows the mouse in games that hide it |
| `Console.luau` | the pages |
| `Avatar.luau` | what the avatar wears, for the editor |
| `Chat.luau` | the look of 2016 for Roblox's own chat |
| `Classic.luau` | the old UI in the game: its top bar and keys, and what these open |
| `Hub.luau` | its settings, help and players, leaving and resetting |
| `Leaderboard.luau` | its list of the players |
| `Lower.luau` | moves what the game has behind the top bar or the corner down |
| `Radial.luau` | its round menu for gamepads |
| `Kit.luau` | what these four share |
| `Games.luau` | lists of games, friends, joining |
| `Scenery.luau` | the moving worlds |
| `Hush.luau` | makes the game quiet |
| `Files.luau` | the files above |
