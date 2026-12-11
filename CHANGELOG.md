# Changes

The app shows the section for the new version when an update is available. Keep each line short.

## v1.6.0

- Background mode now works for every task, also Refresh one tab and Post I'm hosting: no windows brought forward, no keys pressed
- New game guard: never brings a browser window forward while a game or full-screen app is in front, so the game keeps the mouse (it waits instead)
- Genshin Impact is in the game list by default; you can add other games

## v1.5.0

- Open all profiles: opens them one by one, 20 seconds apart (you can change the seconds)
- New "Site to open" field: each profile goes to your site right after it opens
- Shows a countdown to the next profile; click the button again to stop

## v1.4.1

- When replying, Autopilot makes the window full height instead of maximizing it (the width stays the same)
- The window goes back to its old size and place afterwards, as before

## v1.4.0

- Fix for the page freezing (no new chats, no orange dot until you refresh): the extension refreshes the site tab by itself
- Right away when the site's live connection drops, and every 10 min when you're not using that tab (setting in Helper extension)
- Works even when the app is closed; never while you're typing or an Autopilot step runs in that tab

## v1.3.0

- New: "Open all profiles with the extension" button in the Profiles card opens them in one click
- Can also open the site in each one (tick "Also open the site in each one")

## v1.2.3

- Faster replies: going back to the chat list and closing the message panel no longer wait out fixed pauses
- The log shows how long each part of a chat took, to find what's still slow

## v1.2.2

- Fix "chat did not open": works with the site's new message box and Send button
- The extension updates itself (no need to reload it)

## v1.2.1

- Fix: Multitask mode fell back to Focus mode (and maximized windows) when more than one profile was running

## v1.2.0

- Autopilot has two modes: Focus (as before) and Multitask (new, testing)
- Multitask mode works in the background, so you can keep typing in other windows
- In Multitask mode, a profile that isn't ready uses Focus mode for that step (shown in the log)

## v1.1.0

- Updates install from inside the app: press Update now and it restarts by itself
- The helper extension reloads itself after an update (no more chrome://extensions)
- New look: steps 1-2-3, settings grouped in cards, run bar and log always in view
- Autopilot mode (was Chat & reply); two tasks are hidden for now
- After a Telegram reply, other new chats on that profile are still answered
- Telegram alert when the site says you lost your connection or it's updating
- Chats left unread are checked again instead of being skipped
