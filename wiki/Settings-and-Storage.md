# Settings and storage

## The short version

- Your history is backed up by itself every time you log out.
- To move it to another computer, use **Export** and **Import** on the **Data and backups** page of the settings.
- Updating or removing the addon doesn't touch your history.

## Opening the settings

- the **Settings** tab under the match history window, at its bottom right
- `/pvph options`
- the **Settings** entry in the minimap button's right-click menu

The settings are a part of the [match history window](Match-History-Window#the-tabs-under-the-window),
so they take its size and place. `/pvph options` and the minimap menu entry close the window again when
the settings are already showing.

Most of the same settings are also in the game's own options. Press Escape and open **Options**,
**AddOns**, **PvPHistory**. That page has a heading for each page of the **Settings** tab but **Skill
and attitude**, with the same names in the same order. `/pvph options client` tells you the same. The addon doesn't open the game's
options for you, since that can make the game throw an error when you change one.

These are only in the addon's window:

- **Skill and attitude**, and the note templates
- the announcement's **Layout** and **Headline above**, and every **Lock** row
- **Round tally position**, **Result card position** and **Place of every announcement**
- the four rows under **Recent results on screen**
- the weekly goal, the pause and **TIDY**
- everything on **Data and backups** except **Erase everything stored**
- the **Play** button beside each sound, and **New chat window**

It doesn't matter where you change a setting: the window, the game's settings and the `/pvph` commands
all change the same thing.

## How it's laid out

![The settings window on its Alerts section](images/settings-alerts.png)

The pages are listed down the left: **General**, **Appearance**, **Alerts**, **After a match**, **Notes
and players**, **Skill and attitude**, **Recording** and **Data and backups**. Click one to show it; its
name heads the pane beside the list. Each page is a few cards with a title such as **AT THE GATES**,
and each setting is a row on a card with its control at the right. A page taller than the window scrolls
with the mouse wheel.

What a button did, or why it was refused, shows as one line under the page's name. It goes when you pick
another page or type in the find box.

Every switch reads **On** or **Off** in a word beside it. A setting that only works with another one on
stands indented under it behind a thin rule, and goes dim and stops answering while the switch it needs
reads **Off**. Hover a row to see what it does, whether or not it answers. The tooltip of a dimmed row
says which switch it needs.

**Preview** puts a sample on screen and keeps its word while the sample is up. Press it again to put the
sample away. Escape puts away the announcement's sample and the result card's too.

**The find box** at the top of the page list searches every page. It matches the start of any word in a
row's name, its tooltip or its button, such as `backup` or `index`. The rows it finds show under the
heading **Find**, and the page list keeps only the pages they belong to. A found row that depends on a
switch shows with its switch above it. Clearing the box, or picking a page, brings the page back.

`/pvph options` followed by a page's word opens the window on that page: `general`, `appearance`,
`alerts`, `aftermatch`, `notes`, `skill`, `recording` or `data`. The older words still work: `window`
and `minimap` open **General**, `history` opens **Recording**, `storage` and `diagnostic` open **Data and
backups**, and `all` opens **General**, or the page of the word after it, as in `/pvph options all storage`.

## What's on each page

**General**:

- **MINIMAP AND LOGIN**:
  - **Show the minimap button** shows or hides the button. Drag the button to move it around the
    minimap's edge, or hold `Shift` while you drag to put it anywhere on the screen. A plain drag on a
    button you placed freely puts it back on the edge.
  - **Minimap button position**, whose **Reset** puts the button back at its first place and shows it.
    `/pvph minimap where` says where it is, in whole degrees around the minimap, such as `243°`.
  - **Group minimap buttons** folds this button and those of other addons built with the same button
    into [one that lists each addon](Alerts#one-button-for-several-addons); switch it off to give each
    addon its own. It applies while two or more of those addons are loaded, and they share the choice.
  - **Print a line at login** names the version that loaded each time you log in.
  - **Messages print in** picks the chat tab PvPHistory's lines print in on this character: **Main
    chat**, or any other chat tab you have open, by its name. Each character keeps its own pick, since
    each lays out its own chat tabs. The Combat Log isn't offered, since the game clears what prints
    there. **New chat window** beside it opens a chat tab named PvPHistory that carries PvPHistory's
    lines and none of your other chat, and picks it, or picks the one you already have. If you close the
    tab you picked, the lines go back to the main chat. `/pvph chat` says where they print now and lists
    the tabs you can pick.
- **WINDOWS**:
  - **Remember the selected tab**.
  - **Remember the search and filters**, on to start, keeps the match list's search box and dropdowns
    through a logout or a reload.
  - **Window position and size**, whose **Reset** puts every window the addon has back at its normal size
    and place, puts any open match windows back beside the match list, forgets where you left match and
    player windows, and docks the season record back on the group finder.
  - **Place of every announcement**, whose **Reset** puts the roster banner, the round tally, the result
    card and the results bar back at their normal places. `/pvph window reset announcements` does the
    same.
  - **Close every window together**, on to start, closes every match window and player window whenever
    you close the main window. `/pvph closeall on` and `/pvph closeall off` do the same.

**Appearance**, one card, **APPEARANCE**:

- **Look**, where **Match the game** uses the game's own window frames and colors and is the default,
  and **Dark panel** is the addon's own flat dark look. The change applies straight away, to every
  window already open.
- **Window scale**: the minus and the plus draw every PvPHistory window one step smaller or larger, text
  included, from 70% to 150% in steps of 5, and the figure between them is the size the windows draw at
  now. The announcement keeps its own size. `/pvph window scale` and a percentage tries a size until you
  log out or reload without changing your setting, and `/pvph window scale reset` goes back to the one
  you picked. A window you move while trying a size stays where you left it.
- **Large text** draws the words and figures in the lists one size larger, and the windows keep their
  size. `/pvph appearance text large` and `/pvph appearance text normal` do the same.
- **Dense rows** draws the match list's rows two thirds as tall, so more matches show at once.
  `/pvph appearance rows dense` and `/pvph appearance rows normal` do the same.
- **Clock**: **As the game's** follows the game's own 24-hour setting, and **24-hour** or **12-hour**
  sets every time the addon draws. `/pvph appearance clock` with `game`, `24` or `12` does the same.
- **Win and loss colors**: **Green and red**, **Blue and orange** or **White and gray**, used for every
  win and loss the addon draws. `/pvph appearance colors` with `green`, `blue` or `white` does the same.
- **MMR line on the graph** draws the gray MMR line on the
  [rating graph](Summary-and-Rating-Graph#the-rating-graph).
- **Realm names** draws each player's realm beside the name in lists and chat lines. With it off, rest
  the pointer on a name to see the realm. A player's own window keeps the realm, and so do two players
  who share a name. `/pvph appearance realms on` and `/pvph appearance realms off` do the same.

Each `/pvph appearance` word alone names the choice you have.

**Alerts**:

- **IN A GROUP**: **Group and match alerts**. **Notes on who joins your group**, under **Notes and
  players**, needs it on.
- **AT THE GATES**: **Announce who you know at gates**, and under it:
  - **Announcement time**, **Announcement size** and **Announcement opacity**
  - **Layout** (**Card**, **Headline**, **Side by side** or **One column**) and **Headline above**
  - **Announcement preview**, whose **Preview** shows a sample to drag
  - **Announcement position**, whose **Reset** puts it back, and **Lock the announcement**
  - **Warn on a comp you lose to** and **Name a team you met earlier**
- **HOW IT LOOKS**: a small picture of the announcement, with what you have set.
- **IN A SOLO SHUFFLE**: **Round tally in Solo Shuffle**, and under it **Round tally position**, with
  **Preview** and **Reset**, and **Lock the round tally**. See
  [In a Solo Shuffle](Alerts#in-a-solo-shuffle).
- **IN THE OPEN WORLD**: **Chat line after a world kill**. See
  [After a kill in the open world](World-PvP#after-a-kill-in-the-open-world).
- **SOUNDS**: **Sound on a player rated worst**, off to start, with a **Play** button. See
  [Sounds](Alerts#sounds).

See [Alerts](Alerts).

**After a match**:

- **AFTER A MATCH**, see [After a match](Alerts#after-a-match):
  - **Result card after a match**, and under it **Result card time**, in seconds, **Result card
    position**, with **Preview** and **Reset**, and **Lock the result card**
  - **Open the match after it ends**
  - **Chat after a match**, with **Chat line on losses in a row** under it
  - **Last week's recap at login**, see [Last week](Alerts#last-week)
- **RESULTS ON SCREEN**: **Recent results on screen**, with **Second format**, **Matches shown**,
  **Background** and **Hide in combat** under it, for the
  [results bar](Match-History-Window#the-recent-results-bar).
- **SOUNDS**: **Sound on a new best** and **Sound when a match is saved**, each off to start with a
  **Play** button. See [Sounds](Alerts#sounds).
- **GOAL**: a weekly goal of rated matches, **Rated matches to play** and **Of them to win**, each
  reading **Off** at its lowest step. The goal shows on the
  [strip above the list](Match-History-Window#your-standing-above-the-list) and on the minimap button's
  tooltip, and starts again at the game's weekly reset. `/pvph goal 10 6` sets it to play 10 and win 6,
  `/pvph goal off` removes it, and `/pvph goal` alone says what it is and this week's count.

**Chat after a match** covers the lines the addon prints after a match or a duel. With it off, the
routine lines stay quiet, and a line reporting a fault still prints. `/pvph postgame on` and `off` do
the same.

**Notes and players**:

![The settings window on its Notes section: Unit tooltip lines and Right-click menu entry, both on](images/settings-notes.png)

- **WHERE YOUR NOTES SHOW**: **Notes on who joins your group**, which needs **Group and match alerts**
  on, **Unit tooltip lines** and **Right-click menu entry**.
- **ON NAMEPLATES**: **Mark noted players on sight**, the mark on somebody you wrote about when they
  appear, and **Mark rivals when they appear**, the mark on a [rival](Alerts#rivals).
- **IN CHAT**: **Mark noted players in chat**, the bar before the name of somebody you wrote about when
  they talk in chat.
- **NOTE TEMPLATES**: five boxes, **Template 1** to **Template 5**, for short phrases that appear as
  chips beside a player's tags. See [Players and notes](Players-and-Notes).
- **TIDY**: see [Tidying the players list](Players-and-Notes#tidying-the-players-list).

Typing `mark` in the find box finds all three marks.

**Skill and attitude**:

- **SKILL WORDS** and **ATTITUDE WORDS**: a box for each of the five steps of each scale, **Worst**,
  **Low**, **Middle**, **High** and **Best**, where you type your own word for a step. See [Your own words](Players-and-Notes#your-own-words).

**Recording**:

- **WHAT IS RECORDED**:
  - **Record on this character**. Off, the addon records nothing on the character you are logged in on,
    and what is already saved still shows. `/pvph record on` and `/pvph record off` do the same, and
    `/pvph record` alone names every character that isn't recorded.
  - **Record duels**.
  - **Record World PvP**, on to start, which keeps your [World PvP](World-PvP) outings. Turning it off
    ends an outing already going. `/pvph world on` and `/pvph world off` do the same.
  - **Hold the exit after a match**: when a match ends, the leave button is covered for a few seconds so
    the addon can finish reading the scoreboard. It lets go as soon as the match is saved. See
    [When a match ends](Alerts#when-a-match-ends).
- **PAUSE**: **Pause an hour** stops recording matches, duels and World PvP on every character for an
  hour. While it runs, the row reads `Paused until` and the time, and **Resume** ends it. `/pvph pause`
  and a number of minutes pauses for that long, `/pvph pause` alone says whether a pause is running, and
  `/pvph resume` ends it.
- **GROUP FINDER**: **Season record by group finder**, see
  [In the group finder](Alerts#in-the-group-finder), and under it **Dock the season record**, on by
  default. Turn it off to drag the season record anywhere on the screen.

**Data and backups** has **STORED HISTORY**, **BACK UP AND RESTORE**, **OUT OF THE GAME**, **DIAGNOSTIC**
and **ERASE**, described below.

## How much room is left

The game can only load an addon's saved file up to a certain size. **STORED HISTORY**, at the top of
**Data and backups**, shows how much of that room your history is using, as a bar that changes color as it
fills, with about how many more matches fit. `/pvph size` shows the same in chat, with what's taking up
the space. Once your history fills half of the room, a line each time you log in says about how many more
matches fit. That figure is counted when you log out, so it can be a few matches behind.

**Each character also has a saved file of its own**, which holds that character's backup and debug log and
has the same limit. The last line of `/pvph size` says how full it is. Past half, a line says so each time
you log in and in `/pvph status`. `/pvph debug clear` makes room by emptying the [debug log](Debug-Log).

**Past 90% of the room, STORED HISTORY also helps you make room.** It says how many matches are older than
your newest seasons, and offers **Keep 1 season**, **Keep 2 seasons** and **Keep 3 seasons**. Each one
moves the older matches into a text copy first:

1. Click the button for how many seasons to keep. A window holds the older matches as text. Press
   Ctrl+C, and keep the copy outside the game.
2. Click **Read the copy back**, and the box empties. Paste the copy you kept into it and click
   **Read the copy back** again. Nothing is removed unless the paste is the copy this window made, read back whole.
3. The button then reads `Remove 140 matches` or similar. Click it to take them out of your history.

Your players and notes stay. `/pvph room` and a number of seasons does the same from chat. To bring the
older matches back, paste the copy into **Import**: it adds them beside the matches you have rather than
replacing them, and the first click says how many it will add. That works after an erase too: a match
whose number is already in use gets a new one. If they would make the history too big for the game to
load, the import is refused and nothing changes.

A player you met once, long ago, also takes room in the players list; see
[Tidying the players list](Players-and-Notes#tidying-the-players-list).

## Backups

**Your history is backed up automatically every time you log out.** The backup is kept in your
character's own saved file.

Under **BACK UP AND RESTORE**:

- **Back up now** (or `/pvph backup`) makes one straight away.
- Two cards hold the copies you can go back to: **Latest**, the newest backup, and **Pinned**, the copy
  kept when you last erased everything or when a restore couldn't fit all of it (or **Nothing pinned**).
  Click one to choose it.
- **Read the chosen copy** shows what that copy holds and changes nothing. Once it has been read, two
  buttons work: **Add matches** and **Replace all**.

**Add matches** brings back the matches your history is missing and puts them beside the ones you have.
Nothing you've played since is lost, and your notes and settings stay as they are. Notes on players you
have none for now come back too, and so do matches you left early. In chat, `/pvph restore` shows what
the latest backup would add, and `/pvph restore confirm` adds it.

**Replace all** puts the copy in place of your whole history, settings included, so anything recorded
since that backup goes. `/pvph restore replace` shows what would be replaced, and
`/pvph restore replace confirm` does it. It's refused when the backup alone is too big for the game to
load.

For the pinned copy, put `pinned` after `restore`, as in `/pvph restore pinned confirm` or
`/pvph restore pinned replace confirm`.

**If there isn't room for every match**, **Add matches** brings back the newest ones that fit, and the copy
that holds the rest is pinned, unless the pinned copy already holds as many. If none fit, nothing changes.

**Replace all** also brings back your choice between
[one shared minimap button](Alerts#one-button-for-several-addons) and a button for each addon, and puts the
shared button back where the backup had it. This changes it in every addon that shares the button.

**If your history is ever lost**, every login says so until you restore, import a whole history, erase
everything or type `/pvph lost accept`. The backup from before the loss is kept until then, and no new
one is written. `/pvph lost` says whether a loss is still waiting for an answer. See
[A message at login says the history was lost](Troubleshooting#a-message-at-login-says-the-history-was-lost).

## Moving your history to another character or computer

**OUT OF THE GAME** has **Export**, on **A text copy to keep or move**, and **Import**, on **Bring in a
text copy** (or `/pvph export` and `/pvph import`). Export gives you
your whole history as one block of text to copy, and Import takes one pasted back in: paste it into
the box and click **Read the paste**, which says what the paste holds and changes nothing, then click
the button again, now reading `Replace 120 with 140` or similar, to replace your history with it. An
import too big for the game to load is refused before anything changes.

**Import replaces your matches, players and notes, and keeps this computer's own setup**: your settings,
the list of characters that have logged in here, and the last error the addon hit. **Replace all** from a
backup is different: it's your own character's copy, so it brings back the settings too. A restore or an import of a copy
taken during a World PvP outing closes that outing, so your next kill starts a new one. On Forever, a
restore or an import also takes the realm text off any player name an older version stored after the
surname.

**Keep that text private.** It holds the names of everyone you've played with, and it can be read outside
the game.

### Your settings alone

**Your settings alone**, on the same card, has **Copy** and **Paste**. **Copy** gives your settings as
one block of text, without where your windows sit or how large they are, and **Paste** takes one back
in: the first click on the button says what the paste holds, and the second writes it. It carries your note templates. Each setting
takes effect at once, and one this version doesn't take is named in chat. Your matches, players and
notes don't move. `/pvph export settings` and `/pvph import settings` do the same.

### As a spreadsheet

`/pvph export csv` opens a window holding your history as CSV text, with one row per player in each
match. Press Ctrl+A then Ctrl+C to copy it, and save it outside the game as a `.csv` file to open in a
spreadsheet. You can narrow it down:

- a format word, such as `shuffle` or `bg`
- `since` and a date written as `YYYY-MM-DD`
- `last` and a number, for your most recent matches

For example, `/pvph export csv shuffle last 20`. A large history comes out in several parts, each a
complete file; add the part number to the command to get the next one. An export taken during a World PvP
outing leaves that outing out until it ends and says so, so importing the file later adds no second copy.

`/pvph import csv` opens a window to paste a CSV's text into; click **Import** to read it in. It adds matches you don't already have and skips the ones
you do, so you can combine the history from two computers. A file that was changed after it was exported
is refused unless you add `force`, which turns the button into **Import, forced**. A file from an older version that only lacks columns this version
added still imports, with those cells left empty. A file whose columns this version no longer has, or one
from a newer version, is refused, so bring both computers to the same version and export it again. The command refuses
a format word you have no matches in, saying which formats you do have, and
`since` with no date, `last` with no number, and two format words, rather than treating them as a format.

An import, of a CSV or of pasted text, is refused while a match is being recorded, until the match is
saved. An export is refused while the [sandbox](Commands#trying-the-windows-on-made-up-matches) is up,
since it would hold the made-up matches; a `/reload` brings your own history back first.

The CSV holds your matches and their players, with the talent loadout and talent string you played
where the match saved them, but not your notes or settings. A World PvP outing goes
in with its zone, dates and length, and without its kills and deaths. To move everything, use the
regular export.

## Rebuilding the players list

**Rebuild the index**, on **Rebuild who you met** under **OUT OF THE GAME** (or `/pvph rebuild`),
rebuilds the [players list](Players-and-Notes) from your saved matches. You won't normally need it.

## Starting over

**Erase everything stored**, at the bottom of **Data and backups**, has an **Erase** button that opens a
window to confirm in. It's in the game's own options too. In chat, `/pvph reset` shows
what erasing would remove. Erasing deletes every match, the players list, your notes and your unfinished matches, and puts the settings back to their defaults.

It asks you to confirm first, and it keeps a copy before erasing: the **Pinned** copy under **BACK UP
AND RESTORE**. The confirm window says what will happen to the pinned copy before you click **Erase all of it**, which
then reads `Click again to erase`.
Where an older pinned copy is larger, it's kept rather than overwritten, and the window says so. Where a recent backup is larger still, that backup becomes the pinned copy instead, so the largest copy you had is the one kept. `/pvph restore pinned confirm` brings its matches and notes
back, and `/pvph restore pinned replace confirm` brings back the settings as well, as long as your
character's saved file hasn't been deleted.

Restore, Import and Erase all change your whole history, so each one shows you what it's about to do and
needs a second step.

## Where your history is kept

Your history isn't inside the addon's folder. The game keeps it in its `WTF` folder, inside `_retail_`, or `_forever_` on the Forever client:

- `WTF\Account\<your account>\SavedVariables\WowPvpHistory.lua` holds your matches, players, notes and
  settings, shared by every character on the account.
- `WTF\Account\<your account>\<realm>\<character>\SavedVariables\WowPvpHistory.lua`, one per character,
  holds that character's backups and debug log.

The game writes these files when you log out, type `/reload` or exit, so only copy or change them with
the game closed.

## Updating the addon

Exit the game, copy the new `WowPvpHistory` folder over the old one in `Interface\AddOns`, including
`fonts` and `textures`, and start the game again. Your history is kept, because it isn't in that folder.
`/pvph status` says which version loaded.

**Going back to an older version can stop recording.** Some versions change how the history is saved, and an
older version leaves a history saved the newer way as it was. You can still read it, and a line at each
login says matches played on the older version aren't kept. Update the addon to record again.

If you installed it through the CurseForge app or the Wago app, the app updates it for you. It's the
same zip as the release download and the one on [its WoWInterface page](https://www.wowinterface.com/downloads/info27266-PVPHistory.html).

## Removing the addon

Delete the `WowPvpHistory` folder from `Interface\AddOns`. Your history files stay where they are, so
installing the addon again later brings everything back. To remove your history as well, delete the
`WowPvpHistory.lua` files listed above with the game closed.

## Diagnostic

The **DIAGNOSTIC** card stands near the foot of **Data and backups**, above **ERASE**:

- **Debug ring** turns the [debug log](Debug-Log) on and off.
- **Debug detail on screen** and **Open** on **Read the state of the store** work while **Debug ring** is
  on, and are dimmed while it's off.
- **Copy** on **The ring** opens the log as text to copy. It works with the log off too, for what the log
  still holds.

These are for reporting problems. See [Debug log](Debug-Log).
