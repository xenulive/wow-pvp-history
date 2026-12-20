# World PvP

With War Mode on, or while you're flagged for PvP on a realm with no War Mode, the addon saves your
fights in the open world as outings. Each outing counts your
honorable kills and your deaths, and your outings have their own **World PvP** tab in the
[match history window](Match-History-Window).

## When an outing starts and ends

An outing starts with your first honorable kill, or your first death, in the open world with War Mode
on, or flagged for PvP on a realm with no War Mode. Nothing inside a dungeon, a battleground or an
arena counts, and nothing while War Mode is off on a realm that has it.

On a realm with no War Mode, the game's death recap says what killed you. A death to another player
counts, and starts an outing if none is going. A death to a creature, a fall or your own spell doesn't
count, even during an outing. Where the recap can't tell, a death counts only during an outing one of
your kills started.

It ends when 15 minutes pass with no kill and no death, when you enter an instance, or when you log
out. An outing that was still going when the game closed is closed at your next login, as of its last
kill or death.

## What an outing holds

- **Kills**: the game's own count of your honorable kills during the outing.
- **Deaths**: how many times you died in it.
- **Who killed you**, with DeathHistory installed: the outing's window lists each death in it, who killed
  you and the spell, from what DeathHistory stored.
- **Where**: the zone the outing started in.
- **How long**: from its start to its last kill or death.
- **The realm's kind**, on a realm the game marks as having its own rules: `PvP realm`, `RP realm`,
  `RP-PvP realm` or `Hardcore realm`, and a Hardcore realm's kind can carry the others too, as in
  `Hardcore PvP realm`. An outing on a realm with none of these rules, and an outing saved before
  version 0.75.50, names no kind.

An outing has no winner, so it has no win rate, takes no typed result, and never becomes the format of
the [recent results bar](Match-History-Window#the-recent-results-bar).

## The World PvP tab

![The World PvP tab: your kills and deaths over seven outings, the trend, KILLS PER DEATH, TIME OUT and LAST OUT, then an afternoon session open on its three outings, over made-up outings](images/world-tab.png)

Across the top of the tab:

- **WORLD PVP**: your kills and deaths, with how many outings that is under them.
- A trend with a pair of bars for each of your newest 20 outings, spread across its whole width,
  oldest at the left:
  kills rising in green and deaths falling in red.
- **KILLS PER DEATH**, with your best outing's kills, deaths and zone under it.
- **TIME OUT**: how long you've been out in hours and minutes, such as `1h 19m`, with the average
  outing under it.
- **LAST OUT**: the day of your newest outing, such as `Sat 24 Oct`.

Under the strip, your outings are grouped into sessions as on every other tab. Each session's line shows
its **TIME**, its **KILLS AND DEATHS** as a green mark for each kill and a red mark for each death with
the two figures beside them, its **K/D** and how many **OUTINGS** it holds.

Each outing in an open session shows **OUTING** with its number, **TIME**, **ZONE**, **KILLS AND DEATHS**,
**K/D** and **LENGTH**. Its edge is green where you killed more than you died, red where you died more,
and gray where they were level.

**The filters** on this tab are a zone dropdown, reading **All zones** until you pick one, and the time
range. The search box searches names, classes, zones and the realm's kind, so typing `hardcore` lists
your outings on a Hardcore realm. A spec or result filter picked on another tab doesn't hide your
outings. `/pvph filter zone` with a zone, or `all`, sets the zone from chat. The count beside the search
box shows only while a search or a zone narrows the list, such as `2 of 8 outings`.

## One outing, in its own window

Click an outing to open it. Its title bar reads **Outing** and its number. The realm's kind, where the
outing has one, follows the zone. Under the zone are its start
and end times, its length and whether War Mode was on, then **KILLS**, **DEATHS** and **K/D**.

![An outing in its own window: the zone, 15:15 to 15:29, 14 minutes with War Mode on, then 3 kills, 1 death and a K/D of 3.00, with Note this outing at the bottom, over a made-up outing](images/world-window.png)

**Note this outing**, at the bottom, puts the cursor in the note box, which reads
`Note on this outing, then Enter`. Right-clicking an outing in the list offers **Open**,
**Note this outing**, **Print in chat** and **Compare**.

## Where you fight

Click **Stats** on the **World PvP** tab for the same strip as on **History**, then **WHERE YOU FIGHT**
in place of the question cards: a row for each zone with your **OUTINGS**, your **KILLS AND DEATHS** and
your **K/D**, best K/D first. A zone where no outing recorded a kill or a death shows a dash and sorts
last. Click a zone to list its outings, and click an outing to open its window.

## Most killed

Click **Most killed** beside **Where you fight** at the top of the **Stats** view to see the players you
killed most. Pick **Today**, **This week**, **This month** or **All time** beside it; the window starts on
**All time** and stays as you left it until you log out or reload. Each row shows the **PLAYER**, their
**CLASS**, your **KILLS** on them, the **OUTINGS** you killed them in, the **LAST ZONE** you met them in and
when you **LAST MET**, most kills first. Click a player to open their window.

Each kill counts on the day you landed it, so an outing that runs past midnight counts on both days.
Kills from before version 0.75.73 count at the time their outing ended. A player whose name the game never
gave is counted as **Unnamed** and their class, one row for each class, and that row opens nothing.

`/pvph killed` prints the list in chat, and `/pvph killed today`, `week`, `month` or `all` picks the window.

## Who you killed

When you land the killing blow on a player, the addon tries to add them to the outing: their name,
class, race and faction, how many times you killed them, and on your own line how many killing blows
you landed. They then appear in the [players window](Players-and-Notes) like anyone else you've met.

When you have that player targeted, the game lets the addon read who they were, and the outing names
them. Whether it can when you had nothing targeted hasn't been checked yet. If it can't, the outing
still counts your kills and deaths, and names nobody for that kill. See
[What it cannot record](What-It-Cannot-Record). If their nameplate was showing, the outing takes their
class, race and faction from it even when they weren't your target, mouseover or focus.

## After a kill in the open world

Once the addon has added a player you killed to the outing, one line in chat names them, how many times
you have killed them this outing and in all your outings, and your wins and losses against them in
matches, such as `Killed <player>, 2nd time this outing, 5 in all, 3 and 1 against them in matches`. A
part with nothing to add is left out: the first kill of an outing says nothing about the outing, and a
player you have never met in a match gets no matches part. Where the game gave no name, the line names
the class, such as `Killed a Mage`, and where it gave neither, no line prints.

**Chat line after a world kill**, under **IN THE OPEN WORLD** on the **Alerts** page of the
[settings](Settings-and-Storage), turns the line off.
