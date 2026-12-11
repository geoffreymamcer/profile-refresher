# Browser Profile Refresher (Windows 11)

**Developed by Jeymeyzer. XYZ Chatter (Team Mel)**

A small WPF (.NET 10) utility that works through your open Chrome or Edge profiles one at a time.
It has three tasks:

- **Refresh one tab** refreshes one tab in each profile.
- **Post I'm hosting in the global chat** opens *Your Cruiser Profile → Edit*, sets the cruising
  status, clicks Done, clicks Save and closes the profile. Saving makes the site post the
  "I'm hosting" message. This task needs the helper extension (see below).
- **Autopilot mode** replies to unread chats with your own messages and keeps the refresh and
  I'm hosting passes going until you press Terminate. It can alert your phone on Telegram.

## Install

Download **ProfileRefresher-Setup.exe** (GitHub → Actions → latest run → Artifacts → ProfileRefresher-Setup)
and run it. It installs for your Windows user only, so it never asks for administrator rights, and it
brings its own .NET: there is nothing else to install. You get a Start Menu shortcut (and a desktop one
if you leave that ticked) and an entry under Windows Settings → Apps to uninstall it.

**Updates.** The app checks for a new version when it starts and every few hours (or click
**Check for updates**). When there is one, a banner shows what's new; click **Update now** and the app
downloads it, closes, installs it and opens again by itself. It's only offered while no task is running.
Your settings and chat logs are kept (they live in `%AppData%\ProfileRefresher` and
`Documents\ProfileRefresher`), also when you uninstall. You can also run a newer Setup over the old one.

New versions are published as GitHub Releases: raise `<Version>` in `ProfileRefresher.csproj`, add a
section for it at the top of `CHANGELOG.md` (shown in the banner), and push to `main`.

The helper extension is installed next to the app; the Start Menu shortcut
**Browser Profile Refresher extension folder** opens it. Windows can't add an extension to Chrome or Edge
for you, so load it once in each profile (see the one-time setup below), from
`%LOCALAPPDATA%\Programs\ProfileRefresher\extension` (paste that into the folder picker's address bar).
After an update the extension reloads itself, and the site tab, the next time a task runs. If you loaded
it from another folder it can't, and the log tells you to load it from the folder above instead.

**"Windows protected your PC".** The installer is not signed with a paid certificate, so SmartScreen may
show this the first time. Click **More info → Run anyway**.

## Build it yourself

1. Install the **.NET 10 SDK** (x64): https://dotnet.microsoft.com/download/dotnet/10.0
2. Double-click `build.bat`.
3. Run `publish\ProfileRefresher.exe`.

The installer is built by GitHub Actions on every push (`installer/ProfileRefresher.iss`, Inno Setup), and
tested there: it is installed on a clean Windows machine, the app is started and checked, then uninstalled.

## One-time setup for "Post I'm hosting": the helper extension

The `extension` folder is a small Chrome extension. It clicks the site's buttons by their
`data-testid`, so it doesn't break when windows move or pages load slowly.

**Keep the folder in one fixed place**, for example `C:\Tools\ProfileRefresherExtension`.
Every profile loads it from there.

In **each** profile:

1. Open `chrome://extensions` (Edge: `edge://extensions`).
2. Turn on **Developer mode**.
3. Click **Load unpacked** and choose the extension folder.
4. Open `chrome://extensions/shortcuts` and check that **Profile Refresher Helper → Run the job** is
   set to **Alt+Shift+H**. Chrome usually sets it automatically, but leaves it blank if another
   extension already uses that key. If you choose a different key, enter the same one in the app.

If the site changes and I send you an updated `steps.js`, replace the file in the folder and restart
Chrome. All profiles pick up the change.

## Use "Post I'm hosting"

1. Make sure the site is open in every profile.
2. Pick the browser and click **Detect profiles**. Tick the profiles to include.
3. Choose the task **Post I'm hosting in the global chat**.
4. Check the options:
   - **Status to set**: exactly as shown in the picker, e.g. `I'm hosting`.
   - **Status field label**: the text next to the status dropdown (default `Hosting Status`).
   - **Site tab**: part of the site's address, such as the domain. The extension then finds the
     right tab even if it isn't the active one. Leave it empty to use the active tab.
   - **Delay / random extra delay**: time between profiles.
   - **Loops**: usually `1` for this task.
5. Click **Test 1 profile** first and watch it. When it works, click **Start**.

For each profile, the app brings that profile's window to the front and presses the shortcut. The
extension runs the steps and reports back, and the log shows the result or the exact step that
failed. A failed profile is skipped and the run continues. If the status is already set, the app
skips the picker and still clicks Save.

**Don't use the mouse or keyboard during the run.** The app needs to bring each window to the front.

## "Refresh + I'm hosting combined" (hidden for now)

This task is not in the **What to do** list at the moment; Autopilot mode covers it.

Mixes both tasks in one run. Set **Refresh passes, then** to how many refresh passes come before each
I'm hosting pass. With `5` the order is:

```
Refresh, Refresh, Refresh, Refresh, Refresh, I'm hosting, Refresh, …
```

Each "pass" goes through every ticked profile once, in the run order. **Number of loops** is the total
number of passes, counting both kinds, so 12 gives 10 refresh passes and 2 I'm hosting passes. The app
shows the order under the setting (R = refresh, H = I'm hosting) before you start. Both tasks' options
apply. **Test 1 profile** runs one refresh pass, then one I'm hosting pass, on the first ticked profile.

## "Check & read new chats (no replies)" (hidden for now)

This task is not in the **What to do** list at the moment. Autopilot mode with **Dry run** ticked reads
and saves chats the same way without sending anything.

Read-only. Nothing is ever sent. For each profile, in run order:

1. Checks the **left Messages icon** for the orange dot, without resizing the window. The global-chat
   icon on the right is ignored.
2. If there's a dot: makes the window as tall as the screen (same width; restored afterwards), opens the chat list, and opens every unread conversation
   (`NEW` / number badge) one by one. **The ad row ("Sniffies Plus" / "One-Day Deal…") is never
   clicked**, and four separate checks guard against it.
3. In each chat, scrolls up until the whole history is loaded, reads every message, then goes Back, Back
   to the list.
4. Closes the list (clicks Messages again) and restores the window to its small size.

Each conversation is saved to
`Documents\ProfileRefresher\Conversations\<profile folder>\<userId>.json` (the **Open chat logs folder**
button opens it). Every message is stored once, by its message ID, with:
`seq` (position in the chat), `from` (`them`/`us`), `n` (1st, 2nd… text from that side), `type`
(`text`/`photo`), `text`, `altText` (if the hidden label differs, e.g. edited), `imageUrl` (photos), and
`time` (decoded from the message ID). Photos are logged but **not counted**.

When a conversation reaches **10 received and 10 sent** text messages, its file gets
`"status": "needs_review"`, and later runs skip that chat without opening it.

Opening a chat marks it as read on the site, the same as when you open it yourself.

## Gaming while it runs (Background mode and game guard)

A game loses its mouse lock when another window comes to the front. Two settings under
**How it works with your PC** (every task) keep that from happening:

- **Background mode**: the extension refreshes, posts I'm hosting and replies by itself, without
  bringing windows forward or pressing keys. A profile whose extension isn't linked yet (it links on its
  first Focus-mode step, e.g. Test 1 profile once) or doesn't answer would use Focus mode for that step.
- **Don't interrupt games** (on by default): before anything that brings a browser window forward (Focus
  mode, a Background-mode step that has to use Focus mode, or the reload button / F5 refresh), the app
  checks what's in front. If it's a full-screen app, or a program in the list (default `GenshinImpact,
  YuanShen`, for games played in a window), it waits until you leave the game or switch windows. The log
  says when it waits and continues.

## Frozen page fix (auto-refresh)

The site's page sometimes stops updating: new chats don't show up in the list and the orange dot doesn't
appear until you refresh. The helper extension fixes this by refreshing the site tab itself (no focus,
no keys), also while the app is closed:

- right away when the page's live connection to the site closed and didn't come back within 30 s,
  or when the "lost your internet connection" banner has been up for a minute;
- every 10 minutes (setting under **Helper extension → Frozen page fix**), but only when that tab
  wasn't used for 2 minutes and nothing is typed in the message box.

It never refreshes a tab where an app step is running, a page loaded less than a minute ago, or the same
tab twice within 2 minutes. While the app runs a task, the log shows each one: `Auto-refresh: <profile>'s
site tab was refreshed by the extension (<reason>)`. The extension keeps the last setting the app sent it.

## Open all profiles at once

**Open all profiles with the extension** (Profiles card) opens every profile of the selected browser that
has the helper extension loaded, one at a time, sorted by name (prem2 before prem10) so the taskbar keeps
that order. Profiles that are already open are skipped; when it's done, the list is detected.

- **Site to open**: each profile opens straight to this address (for example `example.com`). Leave it
  empty to open only the profiles.
- **Wait between**: seconds between one profile and the next (default 20). The status line counts down
  to the next one; click the button (now **Stop opening**) to stop.

A profile where the extension is turned off is named in the log.

## Use "Autopilot mode"

Replies in unread chats with your own messages, and keeps the refresh and I'm hosting passes going.
It runs until you press **Terminate**; the loop count is not used.

**Focus mode or Multitask mode** (under *While Autopilot runs*).
- **Focus mode** brings each profile's window to the front and presses the extension shortcut. It's the
  fastest and most reliable, but it takes over the keyboard: use it when you're away from the PC.
- **Multitask mode** (new, testing) leaves your keyboard and windows alone, so you can keep typing in
  other apps. The extension asks the app for work itself, refreshes the tab itself, and doesn't maximize
  the window. It can be slower, because Chrome slows down windows that are hidden or covered.
  A profile whose extension isn't linked yet (it links on its first Focus-mode step) or doesn't answer
  uses Focus mode for that step, and the log says so: `[Multitask] <profile>: ... Used Focus mode`.
  Keep the browser windows a normal size (not minimized) for the site to show the chat list.

**Messages to send (in order).** Type each message in its own box. **+ Add message** adds a box and
**✕** removes one. The list is a sequence, shared by all profiles: in each chat, the first reply is
message 1, the next reply in that chat is message 2, and so on. The position is worked out from how many
text messages we have already sent in that chat, so a message you send by hand also moves it along.

For each unread chat it:

1. Opens and reads the chat (same as "Check & read new chats").
2. Replies only if the **last message is theirs**. If all messages of the sequence have been sent, it
   doesn't reply.
3. Types the next message, waits **Wait before sending** (default 2 s), presses Send, and checks the
   message appears in the chat. The chat log is saved with the reply included.
4. If that message was the **second-to-last** of the list, it sends the **last** one right after it,
   without waiting for another reply (each still waits **Wait before sending**). With a list of 2,
   both go out together in the first reply.

**The schedule:**

1. **Scan.** Each profile's site tab reports live whether the orange dot is on the Messages icon
   (`extension/dotwatch.js`). A **chat pass** opens only the profiles that have the dot, waiting
   **Delay after each chat check** (default 0.5 s) after each. Profiles with no dot are not touched.
2. Chat passes repeat while a pass still read at least one chat (a reply may bring a new message).
3. When no profile has new chats, one **refresh pass** runs over all profiles, waiting
   **Delay after each refresh** (default 5 s) after each, then it goes back to step 1.
4. Every **I'm hosting every** minutes (default 20; the first one 20 minutes after Start) an I'm hosting
   pass runs. If it falls due in the middle of a pass, the current pass finishes first.

Chats that are `needs_review` (10/10) stay unread and skipped, so a dot that only has those doesn't
keep the chat passes going.

**Profiles without a live report** are checked one by one, the old way, and the log names them. A
profile starts reporting once (a) the updated extension is loaded and the site tab was reloaded after
that, and (b) the app has run one job in it (it learns which profile the extension belongs to; this
is remembered in `%AppData%\ProfileRefresher\extension-clients.json`). A report older than 75 s is
not trusted, so a closed or frozen tab falls back to the direct check.

**Notification when someone replies after your last message.** When a chat already got the whole
sequence and they write again, a small window opens in the bottom-right corner (with a sound) showing
the **Chrome profile**, who replied and their message. **Open profile** brings that profile's window
to the front; entries stay until you dismiss them. The log shows the same with `!! NEW REPLY`.

**Phone notifications (Telegram).** The same reply alert can go to your phone through a Telegram bot.
Nothing is hosted on this PC; the app sends the message to Telegram over the internet.

1. In Telegram, open **@BotFather**, send `/newbot`, pick a name and a username ending in `bot`.
   It replies with a **token** like `123456789:AA...`. Paste it into **Bot token**.
2. Open your new bot in Telegram and press **Start** (or send it any message).
3. Click **Get chat ID** in the app; it fills in your chat ID.
4. Tick **Telegram: notify my phone…**, click **Send test**, and check your phone.

**Replying from your phone.** While Autopilot mode is running, reply to a notification in
Telegram (swipe it, or long-press → Reply) and type a message or send a photo (a caption is sent after
the photo). The bot answers "⏳ Sending…", and after the profile the app is working on it opens that
person's chat on the right profile, sends it, and answers "✅ Sent" or "❌ Not sent: reason". You can
reply several times, and you can also reply to the ✅ message. Only messages from your chat ID are
accepted. Messages sent while the app wasn't running are ignored (the bot tells you). Dry run applies
here too.

**Seeing the conversation first.** Notifications include the last 8 messages of the chat (when
**Include their message text** is ticked). Tap **📜 Full conversation** under a notification, or reply
to it with `/history`, to get the whole saved conversation; you can reply to that too. This works while
Autopilot mode is running.

Photos are put into the site's photo upload (the **+** button) without opening a file dialog. If the
site's photo flow needs a step the app doesn't know, the bot says why it wasn't sent.

Untick **Include their message text** to send only the profile name and who replied. The token is
stored encrypted for your Windows user. If a notification can't be sent (no internet, wrong token),
the log says so and the run carries on.

**Dry run** (on by default): types each message, waits, then clears it without pressing Send. Use it
with **Test 1 profile** (one chat pass on the first ticked profile) to watch it work, then untick it.

The log shows what happened in each chat, e.g. `→ sent #2`, `→ no reply: all messages already sent`,
`→ no reply: last message is ours; waiting for their reply` or `→ reply #1 FAILED: …`.

## Use "Refresh one tab"

Choose the tab (the active tab, or the first tab whose title contains some text), set the delay and
loops, and click **Start**. The app presses the window's own Reload button through Windows
accessibility, without moving focus. The F5 fallback is optional.

## Run order

**Run order → By taskbar position (left to right)** (the default) follows the order of the Chrome/Edge
buttons on your taskbar. Each profile has its own taskbar button. To change the order, drag the buttons
on the taskbar. The app reads the taskbar again when you click **Start**, so the run always matches
what you see. Profiles it can't match to a button go last. If the taskbar is vertical, it reads top to
bottom.

**By time opened** processes profiles in the order you **opened** them, earliest
first, so a profile opened at 7:01 runs before one opened at 7:02. Each profile's open time and its
position (1, 2, 3…) show in the list after **Detect profiles**.

How it knows: every time a profile opens, Chrome/Edge starts a new session file in that profile's
`Sessions` folder, named with the exact time. The app uses the earliest one since the browser started.
If you close a profile and open it again, it keeps its first open time for that browser session.
Profiles whose time can't be read show "opened: unknown" and go last.

**By profile name** uses the previous fixed order.

## Controls

**Pause/Resume** holds the countdown between profiles. **Terminate** cancels everything that remains.
Neither one closes the browser or changes profile data. A profile that's already in progress
finishes its current steps in the page.

## Troubleshooting

| Log message | Fix |
|---|---|
| `the extension did not respond` | The extension isn't loaded in that profile, or its shortcut isn't set (step 4 above). |
| `could not bring this profile's window to the front` | Another app is holding focus. Close full-screen apps and try again. |
| `couldn't find the "Hosting Status" field` | Change **Status field label** to the exact text shown next to the dropdown. |
| `could not select "…" in the picker` | Check **Status to set** matches the option text exactly. |
| `no tab whose address or title contains …` | Fix **Site tab**, or leave it empty and make the site the active tab. |
| Port 47821 error at start | Another copy of the app is already running. |

Settings are saved in `%APPDATA%\ProfileRefresher\settings.json`.
