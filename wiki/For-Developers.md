# For developers

This page is for working on the addon or testing it. You never need anything here to use the addon.

## Layout and speed

`/pvph region`, `/pvph faults`, `/pvph debug fault`, `/pvph window rect` and `/pvph perf` report on the
window's layout and on how much of each frame the addon takes.

| Command | What it does |
| --- | --- |
| `/pvph region list` | The History list's edges, and where each element it draws stands |
| `/pvph region band` | Where the History search box, its count and the three filters stand |
| `/pvph faults verbose` | The same check as `/pvph faults`, naming every family it checked even when none fails |
| `/pvph perf trace` | How long one debug log write takes; typed again after a switch, how many writes the switch made |
| `/pvph repaint full` or `lean` | Whether switching between views skips work it doesn't need. `lean` is the normal way; bare prints how long the last switch took |
| `/pvph window rect <surface>` | Where one window or part of one sits on screen, as left, top, width and height in pixels. The surfaces are `history`, `summary` (the headline, cards and graph at the top of the history window), `players`, `match` and `table` (the newest match window, and its table of players), `player` (the newest player window), `banner` (the announcement), `overlay` and `overlaytile` (the recent results bar, and its first tile), `tooltip`, `finder` (the season record in the group finder), `card` (the group finder's card on an applicant), `hold` (the stand-in the leave-button preview covers), `grip` (a 64-pixel square at the history window's bottom right corner), `compare` (the [Compare window](Match-History-Window#comparing-matches)) and `menu` (the open right-click menu on a match row). Typed alone, it lists them; a surface that isn't up says `not shown` |
| `/pvph compare rows` | Prints each row the Compare window's **Figures** tab draws: every match's value with its difference from the base, `(0)` where it equals the base, and which matches are best, then the rows left out and the `SAME IN ALL` line. With the second tab open it also prints each match's rounds, each spec's row of the lobby table and the **shared with base** line |

## Driving the windows by typing

These do by typing what you'd normally do with the mouse, so a test script can drive the windows. The
ones that change a setting hold it only until you log out or reload.

| Command | What it does |
| --- | --- |
| `/pvph window menu <id\|last\|draw\|typed\|short> [open\|note\|star\|roster\|print\|compare\|talents\|result <win\|loss\|draw>]` | Opens the [right-click menu](Match-History-Window#the-right-click-menu) on a match in the list, or runs one of its entries. `compare` picks the match or takes it out, as the **Compare** entry does |
| `/pvph window menu close` | Closes an open right-click menu, as a click away from it does |
| `/pvph compare box <id\|last [n]>` | Presses a match row's pick box, as a click on it does, a refused one included; `last n` is the `n`th newest row of the newest match's type |
| `/pvph compare add last [n]` | Picks the newest match the list shows for [comparing](Match-History-Window#comparing-matches), after its search and filters, or the `n`th newest |
| `/pvph compare` | Says how many matches are picked, their format, which one is the base, each match number in the window's order, which tab the Compare window shows, and how many picked, empty and faint boxes the list last drew |
| `/pvph compare add <id>` | Picks a match |
| `/pvph compare remove <id>` | Takes a picked match out |
| `/pvph compare clear` | Takes every picked match out |
| `/pvph compare open` | Opens the Compare window. It needs two picked matches |
| `/pvph compare base <id>` | Makes a picked match the base, the leftmost column |
| `/pvph compare tab <figures\|rounds>` | Opens the Compare window's **Figures** tab, or with `rounds` its second tab, **Rounds and lobby** or **Lobby**. A duel or a World PvP outing has no second tab, and the word says so |
| `/pvph compare close` | Closes the Compare window and keeps your picks |
| `/pvph window scroll top` | Scrolls the match list back to the top |
| `/pvph window scroll overview [top\|bottom]` | Moves the All tab's Stats page to its top or its bottom, or with no place prints where it is scrolled to. Off that page it says so and moves nothing |
| `/pvph session [<n> <open\|shut>]` | Lists the sessions in the match list. With a number, counting from the newest, opens or folds that session until you log out or reload |
| `/pvph ask sort <question> <met\|won\|default>` | Sorts one of the Ask tables, as clicking its heading does. The questions are `beats`, `where`, `worth` and `comp`. `/pvph ask sort maps` with `met`, `won`, `length`, `honor`, `kb` or `default` sorts the Maps view |
| `/pvph ask open [n]` | Opens row `n` of the lit card's table. With no number, closes it |
| `/pvph ask under <on\|off>` | Lists the rows that haven't reached the bar after the ranked ones, until you log out or reload |
| `/pvph ask specs <on\|off>` | Shows the [spec table](Specs) in place of the cards, until you log out or reload. `/pvph ask specs sort` with `spec`, `rounds-against`, `wl-against`, `won-against`, `rounds-with`, `wl-with`, `won-with` or `default` sorts it |
| `/pvph fold <graph\|details> <open\|shut>` | Folds the graph or the **Details** lines until you log out or reload. A click on a tab or on **Stats**, or `/pvph fold graph stored`, ends a graph fold typed this way and goes back to your saved fold |
| `/pvph overlay preview [format]` | Holds the bar up for this session, on one format if you name it. `preview off` takes it down, and `preview opacity <0-100>` tries a background |
| `/pvph appearance game`, `dark` or `stored` | Tries a window appearance until you log out or reload. `stored` goes back to your setting |
| `/pvph window hover [<id\|last\|draw\|typed\|short\|left>]` | Shows the [`Shift` tooltip](Match-History-Window#the-tooltip) on a match in the list. `draw`, `typed` and `short` pick the newest match that is a draw, carries a result you typed, or is a Solo Shuffle with fewer than six rounds; `left` picks the newest match left early. Bare, hides it |
| `/pvph window dropdown [character\|scope\|result\|spec]` | Opens that dropdown's list: the character, the time range, the result or the spec. Bare, closes it |
| `/pvph window tile [rate\|matches\|mmr\|length\|last\|rank]` | Shows the hover on one of the figure cards, which **Stats** draws in place of the strip only where the strip could not be read. Elsewhere it says the card isn't drawn. `rank` shows the hover on the strip's PVP RANK cell instead. Bare, hides it |
| `/pvph builds click` | Presses the PvPHistory Builds button on the Talents tab, as a click does, then prints what the window shows |
| `/pvph killed click` | Clicks the first row of **Most killed** that names a player, as a click does, which opens that player's window |
| `/pvph window grip [hover]` | Shows the history window's resize corner as it looks with the pointer over it. Bare, puts it back |
| `/pvph window grip press` | Presses that corner without moving the pointer, then says the window's size before and after, whether the game refused, and the smallest and largest size it can take |
| `/pvph window grip release` | Lets go of a typed press and keeps the size, as letting go of the mouse does |
| `/pvph window grip reach` | Says how much of the corner can be pressed, whether it sits inside the window and whether anything covers it |
| `/pvph window keep` | Sets the history window's saved size and place aside, even across a reload, so `back` can restore them. It won't replace a pair already kept |
| `/pvph window back` | Puts the kept size and place back, or the normal ones where none was saved |
| `/pvph window escape` | Closes the history window, and every other window Escape closes, as the Escape key does, then says whether the game menu opened |
| `/pvph window addons` | Opens the game's AddOns list, scrolled to PvPHistory. `/pvph window close` hides it again |
| `/pvph window finder <open\|close>` | Opens the group finder on its **Player vs. Player** tab, or closes it. It does nothing in combat. Type `/reload` when you are done, since opening the finder this way might make the game refuse its queue buttons in a match |
| `/pvph window round [n]` | Shows the hover over round `n`'s card in your newest match window, as on the [Solo Shuffle](Solo-Shuffle#at-the-top) page. Bare, hides it |
| `/pvph window round <n> click [right]` | Clicks round `n`'s card in your newest match window, or right-clicks it with `right`, as the pointer does |
| `/pvph window tile <card> click` | Clicks one of the figure cards, such as `last` for **LAST MATCH**, as the pointer does |
| `/pvph window half <history\|stats\|players\|settings\|about>` | Clicks that tab at the top of the window, as the pointer does |
| `/pvph window select <id\|last\|oldest>` | Clicks a match's row in the list, which opens or closes its window |
| `/pvph window scroll <list\|ask\|match> <notches\|bottom>` | Turns the mouse wheel over the match list, the Ask table or your newest match window, a notch at a time, or to the bottom |
| `/pvph window dropdown <character\|scope> <n\|fewest>` | Picks the `n`th choice in that dropdown, or the character with the fewest matches above 0, until you log out or reload. `/pvph window dropdown stored` goes back to your setting |
| `/pvph window focus [search\|note\|player\|tag\|comment\|transfer]` | Puts the typing cursor in that box. `comment` is the comment box in your newest player window. Bare, takes it out |
| `/pvph window type <note\|player\|tag\|comment\|transfer> <text>` | Types the text into that box as keys do, without saving it. Text in double quotes keeps its spaces |
| `/pvph window key <enter\|escape> <note\|player\|tag\|comment>` | Presses Enter or Escape in that box. Enter saves what the box holds, as the key does. The reply reads like "the newest player window's comment box took Enter and holds 0 characters", or "the newest player window's comment box is not on screen, so no key was pressed" where the window is closed |
| `/pvph window card hover <key>` or `card click <key>` | Shows the hover on, or clicks, one of the Ask cards: `beats`, `worth`, `comp`, `where`, or `dashed` for the first faded one. Bare, hides the hover |
| `/pvph window cell hover <row> <heading>` | Shows the hover on one cell of your newest match window's table. Bare, hides it |
| `/pvph window heading hover <heading>` | Shows the hover on one of the lobby table's headings, such as WITH, VS or ROUNDS. Bare, hides it |
| `/pvph ask open divider` | Clicks the divider row in the comp table, which shows or hides the rows under it |
| `/pvph window click [players] <name> [shift\|ctrl\|alt\|shift-alt\|ctrl-alt]` | Clicks a player's name in your newest match window, or in the players window with `players`. A modifier [adds the name or spec to the search](Match-History-Window#one-match-in-its-own-window) instead |
| `/pvph options find [words]` | Types into the settings' find box until you log out or reload. Bare, clears it |
| `/pvph options slot <latest\|pinned>` | Chooses which copy the backup card reads, until you log out or reload |
| `/pvph options read` | Lists every setting on the addon's page in the game's options with the value it shows and the value saved, then the rows on the **Settings** tab while it is open. The last line counts the ones that differ or are missing |
| `/pvph options close` | Closes the window from the settings, as Escape does |
| `/pvph options click <erase\|cancel\|store\|backup\|readcopy\|paste\|readpaste>` | Presses that settings button as a click does: **Erase**, **Open** beside the store, **Back up now**, **Read the chosen copy** or **Paste** beside **Your settings alone**. `readpaste` presses **Read the paste** in the paste window, and does nothing once the button would write your settings. `cancel` closes the Erase or paste window without doing anything |
| `/pvph options switch <key> <on\|off\|back>` | Turns a settings switch on or off as a click does, such as `denserows` for **Dense rows**, and remembers how it was, even across a reload. `back` puts it back the way it was |
| `/pvph options hover [row]` | Shows a settings row's tooltip, as resting the pointer on it does. Bare, hides it |
| `/pvph options scroll <n\|top\|bottom>` | Turns the mouse wheel over the settings page, `n` notches down, or up for a negative `n` |
| `/pvph overlay hover <n>` | Shows the tooltip of square `n` on the recent results bar. `hover off` hides it |
| `/pvph overlay try off` | Turns **Recent results on screen** off until you log out or reload, without changing your setting. `try stored` goes back to your setting |
| `/pvph debug try off` | Turns the debug log off until you log out or reload, without changing your setting. `try stored` goes back to your setting |
| `/pvph announce try off` | Turns the names at the start of a match off until you log out or reload. `try stored` goes back to your setting |
| `/pvph announce time try <2-30>` | Shows those names for that many seconds until you log out or reload. `time try stored` goes back to your setting |
| `/pvph announce time minus` or `plus` | Presses the minus or plus on **Announcement time**, as a click does |
| `/pvph toast seconds try <2-30>` | Shows the after-match card for that many seconds until you log out or reload. `seconds try stored` goes back to your setting |
| `/pvph appearance text try large` or `normal` | Tries large or normal text until you log out or reload. `text try stored` goes back to your setting |
| `/pvph filter remember try off` | Stops the window keeping your search and filters until you log out or reload. `try stored` goes back to your setting |
| `/pvph minimap hover` | Shows the minimap button's tooltip, as resting the pointer on it does |
| `/pvph minimap click [right]` | Clicks the minimap button, or right-clicks it with `right`. While the button is folded into one with other addons', this and `hover` say so and do nothing |
| `/pvph notes open` | Presses **Open window** in the Players pane, which opens the selected player's own window |
| `/pvph notes chip <tag>` | Presses a tag chip: a tag the player has comes off, an offered one is added |
| `/pvph notes tagbox [text]` | Types into the tag box, so the offered chips narrow. Bare, clears it |
| `/pvph notes step <skill\|attitude> <step>` | Presses that Skill or Attitude step. Pressing the step already set clears it |
| `/pvph notes window <chip\|step\|tagbox> ...` | The same press in the selected player's own window |
| `/pvph notes band <tag>` | Presses a tag chip in the roster band, which takes that tag off the roster |
| `/pvph notes comment remove <n>` | Presses the x on comment `n` in the selected player's window, counted from the top |
| `/pvph compare scroll <n>` | Turns the mouse wheel over the Compare window's lobby table |
| `/pvph session recap hover [best\|worst]` | Shows the comp tooltip on the session recap's best win or worst comp. Bare, hides it |
| `/pvph window menu <id> reason <reason\|none>` | Picks from a left-early row's **Set a reason** menu. `none` is **Not set** |
| `/pvph debug fault copy` | Presses **Copy a report** on the test fault panel |
| `/pvph debug type <text>` | Opens the match list, clears its search box and types the text into it a letter at a time, as you would, so you can check that the list waits for the last letter before it redraws. The [debug log](Debug-Log) has to be on, and the text stays in the box as a search you typed does |
| `/pvph announce shape card`, `headline`, `side`, `column` or `stored` | Tries a shape for the names at the start of a match until you log out or reload. `stored` goes back to the one set in the settings |
| `/pvph announce unlock`, `lock` or `lock stored` | Unlocks or locks those names for dragging until you log out or reload. `lock stored` goes back to the setting |

## Test data

The sandbox and the plain fixture are on [Commands](Commands#trying-the-windows-on-made-up-matches).
These shape the made-up matches and show what the alerts would do with them.

| Command | What it does |
| --- | --- |
| `/pvph debug fixture healer` | Makes the made-up Solo Shuffles from a healer's seat, played by the second made-up character in Holy, since the first is a Demonology Warlock. `damage` is the usual one |
| `/pvph debug fixture samespec` | Puts two players on the same spec in the made-up Solo Shuffles |
| `/pvph debug fixture unrated` | Adds only made-up matches that move no rating |
| `/pvph debug fixture winning` | Wins every round of the made-up Solo Shuffles |
| `/pvph debug announce <id\|last>` | In the sandbox, shows the names at the start of that match |
| `/pvph debug tooltip [name]` | In the sandbox, shows that player's tooltip lines. Bare, hides them |
| `/pvph debug group <name> [name ...]` | In the sandbox, prints the group alert as if those players had joined |
| `/pvph debug gates <id\|last>` | In the sandbox, prints the line for your side at the start of that match |
| `/pvph debug ceiling <n\|clear>` | In the sandbox, measures the room against `n` values instead of the file's limit, so the buttons that [make room](Settings-and-Storage#how-much-room-is-left) can be tried. `clear` goes back to the file's limit |

Outside the sandbox, `/pvph debug fixture` works only while the [debug log](Debug-Log) is on, and adds
the made-up matches to your own history.
