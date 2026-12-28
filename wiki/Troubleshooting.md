# Troubleshooting

## Start here

Most problems go away with one of these. Try them in order:

1. Type `/reload`, which reloads the game's interface and every addon's windows with it.
2. If a window is off the screen or the wrong size, type `/pvph window reset`.
3. If the windows use the game's plain font, or the minimap button is an empty circle, copy the whole
   `WowPvpHistory` folder into `Interface\AddOns` again, then log out and back in.

Still stuck? Find what you're seeing below.

## The addon's windows use the game's normal font

The `fonts` folder inside the addon's folder didn't get copied. Copy the whole `WowPvpHistory` folder
again, including `fonts` and `textures`, then log out and back in. Everything still works in the game's
font, it just doesn't look as intended.

On a Russian, Korean or Chinese game client the addon uses the game's fonts on purpose for text its own
fonts can't show. `/pvph status` says when that's the case.

## The minimap button is an empty circle

The `textures` folder didn't get copied. Copy the whole addon folder again as above. The empty button
still works in the meantime.

## I can't find the minimap button

- `/pvph minimap reset` puts it back in its original place.
- `/pvph minimap show` shows it, and `/pvph minimap hide` hides it.
- With another addon that has the same kind of button loaded, PvPHistory's button is inside
  [one shared button](Alerts#one-button-for-several-addons): click that button and pick PvPHistory from
  its list. `/pvph minimap group` says whether that is so. To give PvPHistory its own button again,
  switch off **Group minimap buttons** on the **General** page of the settings.

You can always open the history with `/pvph`, from the addon menu beside the minimap, or with a key
binding (**Open the match history**, under **Key Bindings**, in the **PvPHistory** section).

## A window is off the screen or the wrong size

Type `/pvph window reset`, or click **Reset** on **Window position and size** on the **General** page
of the [settings](Settings-and-Storage). Either one puts every window the addon has back in its place,
match windows included.

## A map name or other value is cut short

The window is narrow enough that the value doesn't fit its column. Drag the grip in the bottom right
corner to make the window wider, and the columns spread with it. Column headings are never cut, and the
window won't get narrower than they need, with one exception: in the [spec table](Specs) under
**Stats**, a narrow window can cut the table's column headings. The **AGAINST YOU** and **WITH YOU**
headings above them stay whole, and widening the window brings the rest back.

A figure on a card or in the strip above the list isn't cut: it steps down to a shorter form, or is
left off where none fits.

## A match window won't come to the front

Clicking a match whose window is already open closes that window. Click the match again and it opens
in front.

## The addon doesn't open the game's own options

That's on purpose, since opening them from an addon can make the game throw an error when you change a
setting. Press Escape and open **Options**, **AddOns**, **PvPHistory**, or type `/pvph options` for the
addon's own settings.

## A match is missing

- **Did you leave before the end?** Matches left early are under the **Other** tab. See
  [Duels and unfinished matches](Duels-and-Unfinished-Matches).
- **Was it a duel?** A duel is only saved when the game prints its result in chat.
- **Was recording off or paused?** `/pvph record` names every character that isn't recorded, and
  `/pvph pause` says whether a pause is running. Both are under **Recording** in the
  [settings](Settings-and-Storage).
- **Was it a practice match against bots?** Some aren't saved, because the game reports nothing about the
  match itself. The chat line after one starts `match not recorded`. See
  [What it cannot record](What-It-Cannot-Record).
- **Did the game crash or get closed from outside?** The game only saves addon data to disk when you log
  out, type `/reload`, or exit normally. Matches played since the last save can be lost if it crashes.
- **Still missing?** `/pvph status` shows whether the addon had to skip any matches, and the [Debug log](Debug-Log) page says what to include in a report.

## A character in the dropdown has no name

A character appears by name once you've logged into it with the addon installed. Log into it once and
its name will show.

## Points are missing from the rating graph

If a match's rating is wildly different from the match before it (more than 1,000 points), the addon
treats it as a bad reading from the game and leaves it off the graph. It's counted as skipped, and the
match itself is still in your history. See [Summary and rating graph](Summary-and-Rating-Graph).

## A Solo Shuffle round has no result

Sometimes neither the round counter nor the scoreboard totals can settle a round. You can fill it in
yourself. See [Filling in a missing round](Solo-Shuffle#filling-in-a-missing-round).

## A session's ROUNDS figure is dimmed

One of that session's Solo Shuffles has rounds that don't add up, so it's left out of the sum rather
than guessed. Hover the figure to see how many of the session's matches it covers. See
[Solo Shuffle](Solo-Shuffle#elsewhere).

## A Stats card shows a dash

A card only names an answer once enough games are behind it, 20 rounds for a spec, 10 games for a team
composition and 8 decided matches for a map, and only where the record answers its question: **WORST
COMP** names a composition you lose to at least as often as you beat, not one you beat. Until a row
qualifies the card shows a dash; rest the pointer on it to see what a row needs. See
[Only rows with enough games are ranked](Ask#only-rows-with-enough-games-are-ranked).

## My World PvP kills aren't being saved

War Mode has to be on, or on a realm with no War Mode you have to be flagged for PvP, and only kills and deaths in the open world count, never inside a dungeon, a
battleground or an arena. See [World PvP](World-PvP).

## Nobody gets a mark on their nameplate

The mark only shows outside battlegrounds and arenas, and only for a player you've rated, tagged,
noted or commented on. Someone in your group is never marked. Check that **Mark noted players on
sight**, under **ON NAMEPLATES** on the **Notes and players** page of the settings, is on, or type `/pvph sight` to see whether it is and how many
nameplates carry a mark. See [Alerts](Alerts#when-someone-you-wrote-about-appears).

## The group finder card doesn't show for an applicant

Your own characters get no card, and neither does a name that two players in your history share
without a realm to tell them apart. Someone you've never met gets a card reading `Not met before.`
See [In the group finder](Alerts#in-the-group-finder).

## A message at login says the backup couldn't be made

At logout the addon couldn't read your history, so it kept your previous backup rather than overwrite it. The message says how long this has been happening and how old the kept backup is.

Don't erase anything. `/pvph restore` shows what the kept backup would add without changing anything. If you're not sure what happened, report it as the [Debug log](Debug-Log) page describes.

## A message at login says the history was lost

The saved history is gone, or holds fewer matches than this character last saw. Every login says so until
you answer it, and the backup from before the loss is kept until then: no new backup is written on this
character. `/pvph lost` says whether a loss is still waiting for an answer. Any of these answers it:

- **Restore the backup.** `/pvph restore` shows what it would add, and `/pvph restore confirm` adds it
  beside anything you've played since. See [Backups](Settings-and-Storage#backups).
- **Import a whole history** you exported earlier. This replaces what you have now. Importing a CSV or a
  copy of older seasons only adds matches, so the message stays.
- **Keep the history as it is now** with `/pvph lost accept`. Backups are written again, and in time they
  take the place of the one from before the loss.
- **Erase everything** with `/pvph reset confirm`, to start over.

## A message at login says the history was saved by a later version

An older version of the addon is installed than the one that last saved your history. Your history is
left as it was and you can still read it, but matches played on the older version aren't kept. Update the
addon to record again. See [Updating the addon](Settings-and-Storage#updating-the-addon).

## The players window shows PLAYERS DID NOT DRAW

The players window hit an error while drawing. Click **Copy a report**, press Ctrl+C, and include the
text in your report. Closing and opening the window again usually draws it.

## The addon shows an error

`/pvph error` shows the last error it hit and when. Include that in your report.

## Running out of room

`/pvph size` shows how much space your history uses and how much is left before the game can't load the
file. Once your history fills half of what the game can load, a line at login says how many more matches fit.
If it's getting full, export a copy (see [Settings and storage](Settings-and-Storage)). Past 90%,
**STORED HISTORY** on the **Data and backups** page offers to move your older seasons into a text copy; see
[How much room is left](Settings-and-Storage#how-much-room-is-left).

A line at login that opens `this character's own file` is about a different file, the one holding your
backup and the debug log. `/pvph debug clear` empties the log to make room in it.
