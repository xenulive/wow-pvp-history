# PvPHistory

[![publish](https://github.com/xenulive/wow-pvp-history/actions/workflows/publish.yml/badge.svg)](https://github.com/xenulive/wow-pvp-history/actions/workflows/publish.yml)

**Every arena, every battleground, every opponent, remembered.**

The scoreboard disappears the moment you leave a match. PvPHistory keeps it: every arena, Solo Shuffle,
battleground, Blitz, duel and World PvP fight is saved with its full roster, so you can look back at how
a match went, how your rating moved, and who you've played with and against.

Everything stays in the game's own addon files on your computer. It needs no account, website or
companion app.

[Download the latest release](https://github.com/xenulive/wow-pvp-history/releases) or get it
[on CurseForge](https://www.curseforge.com/wow/addons/wow-pvp-history) or
[on Wago](https://addons.wago.io/addons/wow-pvp-history) or
[on WoWInterface](https://www.wowinterface.com/downloads/info27266-PVPHistory.html), read
[the guide](https://github.com/xenulive/wow-pvp-history/wiki), visit
[the website](https://pvphistory.xenu.live), or
[report a problem](https://github.com/xenulive/wow-pvp-history/issues).

![The match history window on the Arena (2v2) tab](screenshots/01-arena-history.png)

## What it does

- Every match goes into one searchable list, grouped into play sessions, with result, map, opponents,
  length and rating change. Open any match in its own window to see the whole scoreboard, with both
  teams' MMR in rated Blitz and Solo Shuffle.
- Compare up to four matches of one format side by side, each figure set against the one you pick as the
  base.
- Your current rating and tier for each bracket, your win rate, and a rating graph over the season or
  any time range you pick.
- Solo Shuffle round by round: who was on your team each round, who won it, and how each player's
  results changed your rating.
- The team comps, enemy healer pairs and specs you struggle against, taken from your own games.
- The **Stats** tab answers four questions from your own games: what beats you, your best teammate,
  the comp you do worst against, and where you lose.
- Everyone you've met, with your own notes and tags, and their skill (**Weak** to **Strong**) and
  attitude (**Toxic** to **Great**) as you rate them. Your notes show up on tooltips, in the group
  finder, and as a banner at the start of a match when someone you know is in it. A player you keep
  meeting on the other side is marked as a rival on their nameplate and tooltip.
- Milestones such as your 50th match of a format or a new longest win streak, and a recap of last
  week's matches and World PvP.
- Battleground medals for top damage, top healing, most killing blows, most honorable kills and a match
  with no deaths, with how often you take each.
- On the Forever client, your PvP rank and the points to the next one, with this week's honor and your
  honor per hour.
- With DeathHistory installed, each match and World PvP outing lists the deaths you had in it, and a
  click opens that death in DeathHistory.
- Duel results, and your kills and deaths in the open world with War Mode on, or while flagged for PvP on a realm with no War Mode, with the players you killed most today, this week, this month or of all time.
- Automatic backups on logout, and a restore that adds back what's missing beside what you've played
  since. Export and import move your history between computers or characters, and a CSV export goes to
  spreadsheets.
- A minimap button with a right-click menu. With DeathHistory installed, the two addons' buttons fold into
  one, or stay apart if you prefer.

<p align="center">
  <img src="screenshots/02-match-window.png" alt="A Solo Shuffle match, round by round" width="720">
</p>

## Install

1. Download the zip from the newest [release](https://github.com/xenulive/wow-pvp-history/releases).
2. Close the game.
3. Unzip it into `World of Warcraft\_retail_\Interface\AddOns`, so a `WowPvpHistory` folder sits there.
   On the Forever client, unzip the same zip into `World of Warcraft\_forever_\Interface\AddOns`.
4. Log in. Recording starts on its own; there's nothing to set up.

To check it worked, click **AddOns** on the character select screen: **PvPHistory** should be in
the list, under the **PvP** heading. If it isn't, look for `WowPvpHistory.toc` one folder too deep, such as
`AddOns\WowPvpHistory-<version>\WowPvpHistory`, and move the inner `WowPvpHistory` folder up into
`AddOns`. [Getting started](https://github.com/xenulive/wow-pvp-history/wiki/Getting-Started) walks
through it step by step.

Every release is also on CurseForge and on Wago as the same zip, on the
[CurseForge page](https://www.curseforge.com/wow/addons/wow-pvp-history) and the
[Wago page](https://addons.wago.io/addons/wow-pvp-history): install it from either with its app
to keep it up to date. A release candidate shows on CurseForge and Wago as a beta. Every final
release is also on the [WoWInterface page](https://www.wowinterface.com/downloads/info27266-PVPHistory.html), and a release
candidate is not, since WoWInterface has no beta channel.

Built for Retail WoW and the Forever client, from one zip. CurseForge, Wago and WoWInterface list
a release for both. Releases marked **Pre-release** are release candidates.

**Updating:** exit the game, delete the old `WowPvpHistory` folder, and unzip the new one in its place.
Your history isn't stored in that folder, so it's kept.

## Use

After a match, open your history any of these ways:

- type `/pvph`
- click the minimap button, or pick it from the addon menu beside the minimap
- bind a key under **Key Bindings**, in the **PvPHistory** section

The commands you'll use most:

| Command | What it does |
| --- | --- |
| `/pvph` | Opens the match history window |
| `/pvph show last` | Opens your newest match |
| `/pvph notes` | Opens the players window |
| `/pvph note <name> <text>` | Writes a note on a player |
| `/pvph options` | Opens the settings |
| `/pvph backup` | Backs up your history now |
| `/pvph status` | Shows the version and what's stored |
| `/pvph window reset` | Puts every window back on screen at its normal size |
| `/pvph help` | Lists every command |

The full list is on the [Commands](https://github.com/xenulive/wow-pvp-history/wiki/Commands) page.

## Documentation

The [wiki](https://github.com/xenulive/wow-pvp-history/wiki) covers every window and setting:

- [Getting started](https://github.com/xenulive/wow-pvp-history/wiki/Getting-Started), from installing
  it to your first saved match
- [Questions](https://github.com/xenulive/wow-pvp-history/wiki/Questions), short answers to what people
  ask most
- [Match history window](https://github.com/xenulive/wow-pvp-history/wiki/Match-History-Window)
- [Summary and rating graph](https://github.com/xenulive/wow-pvp-history/wiki/Summary-and-Rating-Graph)
- [Solo Shuffle](https://github.com/xenulive/wow-pvp-history/wiki/Solo-Shuffle)
- [Compositions](https://github.com/xenulive/wow-pvp-history/wiki/Compositions) and
  [Specs](https://github.com/xenulive/wow-pvp-history/wiki/Specs)
- [Ask](https://github.com/xenulive/wow-pvp-history/wiki/Ask)
- [Players and notes](https://github.com/xenulive/wow-pvp-history/wiki/Players-and-Notes)
- [Alerts](https://github.com/xenulive/wow-pvp-history/wiki/Alerts)
- [Duels and unfinished matches](https://github.com/xenulive/wow-pvp-history/wiki/Duels-and-Unfinished-Matches)
- [World PvP](https://github.com/xenulive/wow-pvp-history/wiki/World-PvP)
- [Settings and storage](https://github.com/xenulive/wow-pvp-history/wiki/Settings-and-Storage)
- [Commands](https://github.com/xenulive/wow-pvp-history/wiki/Commands)
- [Troubleshooting](https://github.com/xenulive/wow-pvp-history/wiki/Troubleshooting)
- [Words used here](https://github.com/xenulive/wow-pvp-history/wiki/Words-Used-Here), for MMR, comp,
  spec and the rest

## Limits

Blizzard decides what addons can see during a match. Who killed whom inside a match and crowd-control
breaks need the combat log, which addons can't use. Interrupts aren't saved, because the game's meter
misses casts stopped by crowd control; dispels are. Matches you leave early are saved without a roster,
and Solo Shuffle round winners are worked out rather than read, since the scoreboard doesn't show them.

Details are on [What it cannot record](https://github.com/xenulive/wow-pvp-history/wiki/What-It-Cannot-Record).

## Your data

Your history lives in the game's `WTF` folder, not in the addon:

- `WTF\Account\<account>\SavedVariables\WowPvpHistory.lua` holds matches, players, notes and settings,
  shared by all characters on the account.
- `WTF\Account\<account>\<realm>\<character>\SavedVariables\WowPvpHistory.lua` holds that character's
  backups and debug log.

Nothing is sent anywhere. An export contains the names of everyone you've played with, so keep exported
text private.

## Problems and feedback

Check [Troubleshooting](https://github.com/xenulive/wow-pvp-history/wiki/Troubleshooting) first. If that
doesn't help, [open an issue](https://github.com/xenulive/wow-pvp-history/issues) with your version
(`/pvph status`), the last error (`/pvph error`) and, if you can, the
[debug log](https://github.com/xenulive/wow-pvp-history/wiki/Debug-Log): turn it on with
`/pvph debug on`, repeat what went wrong, then copy it out with `/pvph debug export`.

## License

[MIT](LICENSE), copyright 2026 Xenu-Sentinels ([xenu.live](https://xenu.live)).

The bundled Barlow Semi Condensed and IBM Plex Mono fonts are under the
[SIL Open Font License](WowPvpHistory/fonts/OFL.txt).

World of Warcraft is a trademark of Blizzard Entertainment, Inc. This addon is not affiliated with or
endorsed by Blizzard.

<!-- reviewed at 0.76.2 -->
