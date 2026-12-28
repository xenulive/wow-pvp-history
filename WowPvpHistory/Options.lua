-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

function A.optionsOutcome(lines,refused)
	local said={}
	for _,held in ipairs(type(lines)=="table"and lines or{})do
		local line=tostring(held)
		if line~=""then
			line=line:sub(1,1):upper()..line:sub(2)
			said[#said+1]=line:match("[%.%?!]$")and line or line.."."
		end
	end
	A.settingsOutcome(table.concat(said," "),refused==true)
end

local function flow(name)
	return function()
		local ok,lines=A[name]()
		A.optionsOutcome(lines,not ok)
		return ok and true or false
	end
end

local function preview(toggle,shown,ended)
	return function()
		local toggled=A[toggle]()
		A.optionsOutcome({toggled=="shown"and shown or toggled=="ended"and ended
			or"the preview could not be drawn on this client"},not toggled)
		return toggled~=false
	end
end

local function position(reset,said)
	return function()
		local ok=A[reset]()
		A.optionsOutcome({ok and said or"no database, so the position could not be cleared"},not ok)
		return ok and true or false
	end
end

function A.minimapOffNote()
	return"With the button off, /pvph show opens the history, as does the key under Key Bindings."
end

local function value(row,getter,setter,takesSource)
	row.get=function()return A[getter]()end
	row.set=function(wanted)
		if takesSource then
			A[setter](wanted,"panel")
		else
			A[setter](wanted)
		end
		return A[getter]()==wanted
	end
	return row
end

local function check(key,section,card,label,tooltip,getter,setter,more)
	local row={key=key,section=section,card=card,label=label,tooltip=tooltip,kind="check",
		default=true}
	for field,held in pairs(more or{})do
		row[field]=held
	end
	return value(row,getter,setter)
end

local function number(key,section,card,label,tooltip,getter,setter,range,more)
	local min,max,step,default=A[range]()
	local row={key=key,section=section,card=card,label=label,tooltip=tooltip,kind="number",
		min=min,max=max,step=step,default=default}
	for field,held in pairs(more or{})do
		row[field]=held
	end
	return value(row,getter,setter)
end

local function action(key,section,card,label,tooltip,text,click,more)
	local row={key=key,section=section,card=card,label=label,tooltip=tooltip,kind="action",
		text=text,click=click}
	for field,held in pairs(more or{})do
		row[field]=held
	end
	return row
end

local AFTER,NOTES,SKILL,DATA="After a match","Notes and players","Skill and attitude","Data and backups"

local function sound(key,section,kind,label,when)
	local function play()
		local played,reason=A.playCue(kind,nil,true)
		if played then
			A.optionsOutcome({("played %s"):format(A.soundCueText(kind))})
			return true
		elseif reason=="throttled"then
			return true
		end
		A.optionsOutcome({reason=="muted"and"the game's sound is off or a cutscene is playing, so nothing played"
			or reason=="no-call"and"the game did not take the sound, so nothing played"
			or"this client has no such sound, so nothing played"},true)
		return false
	end
	return{
		key=key,section=section,card="SOUNDS",label=label,kind="check",default=false,
		tooltip=("Play %s sound when %s, on the game's sound effects channel."):format(A.soundCueText(kind),when),
		get=function()return A.soundEnabled(kind)end,
		set=function(on)return A.setSound(kind,on)end,
		beside={text="Play",click=play},
	}
end

local function goal(key,which,label,tooltip)
	local min,max,step=A.goalRange()
	return{
		key=key,section=AFTER,card="GOAL",label=label,tooltip=tooltip,kind="number",tabOnly=true,
		min=min,max=max,step=step,default=min,offAt=min,
		get=function()
			local played,won=A.goalSet()
			return(which=="won"and won or which=="played"and played)or min
		end,
		set=function(wanted)
			local _,won=A.goalSet()
			if which=="played"and wanted>0 and won~=nil and wanted<won then
				A.optionsOutcome({"the played figure cannot be below the won one"},true)
				return false
			end
			local _,why=A.setGoal(which,wanted)
			if why=="above-played"then
				A.optionsOutcome({"the won figure cannot be above the played one"},true)
				return false
			end
			return why~="out-of-range"
		end,
	}
end

local function template(slot)
	return{
		key="noteTemplate"..slot,section=NOTES,card="NOTE TEMPLATES",label=("Template %d"):format(slot),
		tooltip="A phrase the chips beside a player's tags write into their note in one click. Enter saves it, and "
			.."an emptied box clears it.",
		kind="text",default="",
		get=function()return A.noteTemplates()[slot]or""end,
		set=function(text)
			local stored,_,why,got,bound=A.setNoteTemplate(slot,text)
			if stored then
				A.optionsOutcome({("template %d %s"):format(slot,A.noteTemplates()[slot]and"set"or"is empty")})
			elseif why=="too-long"then
				A.optionsOutcome({("that template is %d bytes and the bound is %d bytes. Nothing written")
					:format(got,bound)},true)
			else
				A.optionsOutcome({("%s, so the template could not be stored"):format(A.noteRefusalText(why))},true)
			end
			return stored
		end,
	}
end

local STEP_POSITIONS={"Worst","Low","Middle","High","Best"}

local function word(scale,slot)
	return{
		key=("%sWord%d"):format(scale,slot),section=SKILL,card=scale:upper().." WORDS",
		label=STEP_POSITIONS[slot],
		tooltip=("The word this %s step is drawn as, in every window, menu and chat line. Enter saves it, and an "
			.."emptied box goes back to the default. Stored ratings keep their step."):format(scale),
		kind="text",default="",
		get=function()return A.stepWord(scale,slot-3)end,
		set=function(text)
			local stored,_,why,got,bound=A.setStepWord(scale,slot,text)
			if stored then
				A.optionsOutcome({("%s step %d reads %s"):format(scale,slot,A.stepWord(scale,slot-3))})
			elseif why=="too-long"then
				A.optionsOutcome({("that word is %d bytes and the bound is %d bytes. Nothing written"):format(got,bound)},
					true)
			elseif why=="taken"then
				A.optionsOutcome({("step %d already holds that word. Nothing written"):format(got)},true)
			else
				A.optionsOutcome({("%s, so the word could not be stored"):format(A.noteRefusalText(why))},true)
			end
			return stored
		end,
	}
end

local function drawnRows()
	return{
		{shared="minimapShown",card="MINIMAP AND LOGIN",
			tooltip="Show the button that opens the match history window. "..A.minimapOffNote()},
		{shared="minimapReset",card="MINIMAP AND LOGIN",
			tooltip="Put the minimap button back at its default angle and show it."},
		{shared="minimapGroup",card="MINIMAP AND LOGIN",
			tooltip="Fold this button and those of the other addons built with the same button into one, which "
				.."lists each addon when clicked. Applies while two or more of them are loaded, and they share "
				.."the choice."},
		value({shared="loginLine",card="MINIMAP AND LOGIN",default=true,
			tooltip="Name the loaded version and the way in every time the addon loads, and say so when the "
				.."stored history did not load or something threw."},"loginLineEnabled","setLoginLine"),
		value({shared="chatWindow",card="MINIMAP AND LOGIN",default="main",
			choices=function()return A.chatWindowChoices()end,
			tooltip="The chat window PvPHistory's lines print in. A window closed later sends them back to the "
				.."main chat. New chat window makes a PvPHistory tab and chooses it.",
			beside={text="New chat window",click=function()
				local made=A.makeChatTab()
				if not made then
					A.optionsOutcome({"no chat window could be opened: the client offers no timer"},true)
				end
				return made
			end}},"chatWindowChoice","setChatWindowChoice"),
		value({shared="rememberTab",card="WINDOWS",default=true,
			tooltip="Open the match history on the format tab that was last selected, rather than on all "
				.."formats."},"rememberTab","setRememberTab"),
		value({shared="rememberFilters",card="WINDOWS",default=true,
			tooltip=("Keep what you typed in the match list's search box and the %s, result and zone you ")
				:format(A.specWord()).."picked when you log out or reload."},"rememberFilters","setRememberFilters"),
		action("windowReset","General","WINDOWS","Window position and size",
			"Put every PvPHistory window back at its normal size and place, and the match windows beside the match "
				.."list.","Reset",function()
				local lines=A.resetGeometryLines()
				for i=1,#lines do
					A.say(lines[i])
				end
				A.optionsOutcome(lines)
			end),
		action("announcementReset","General","WINDOWS","Place of every announcement",
			"Put the roster banner, the round tally, the result card and the results bar back at their normal "
				.."places.","Reset",function()
				local lines=A.resetAnnouncementLines()
				for i=1,#lines do
					A.say(lines[i])
				end
				A.optionsOutcome(lines)
			end,{tabOnly=true}),
		check("closeWithMain","General","WINDOWS","Close every window together",
			"When you close the main window, close every match window and player window too.",
			"closeWithMainEnabled","setCloseWithMain"),

		{shared="theme",card="APPEARANCE",
			tooltip="The appearance of every window. Match the game keeps the client's frame art and colors. Dark "
				.."panel is the addon's own flat dark window."},
		{shared="windowScale",card="APPEARANCE",
			tooltip="Draws every PvPHistory window larger or smaller, text included. The announcement has its own "
				.."size."},
		{shared="largeText",card="APPEARANCE",
			tooltip="Draw the words and figures in the lists one size larger, with the windows kept the same size."},
		{shared="denseRows",card="APPEARANCE",
			tooltip="Draw the match list's rows two thirds as tall, so more matches show at once."},
		value({shared="clock",card="APPEARANCE",default="game",choices=function()return A.clockChoices()end,
			tooltip="How every time of day draws: as the game's own clock, 24-hour or 12-hour."},
			"clockSetting","setClock",true),
		value({key="resultPair",section="Appearance",card="APPEARANCE",kind="list",label="Win and loss colors",
			default="green",choices=function()return A.resultPairChoices()end,
			tooltip="The two colors every win and loss draws in. Blue and orange, and white and gray, read for the "
				.."common red-green color blindness."},"resultPair","setResultPair",true),
		check("mmrLine","Appearance","APPEARANCE","MMR line on the graph",
			"Draw the gray matchmaking rating line under your rating on the Stats graph, wherever enough matches in "
				.."a row recorded one.","mmrLineEnabled","setMmrLine"),
		value({key="realms",section="Appearance",card="APPEARANCE",kind="check",label="Realm names",
			default=true,
			tooltip="Draw each player's realm beside the name in lists and chat lines. Off, a realm shows when you "
				.."rest the pointer on the name, and in the player's own window."},"realmsShown","setRealms",true),
	}
end

local function alertRows()
	local GATES,NEEDS="AT THE GATES"," Needs Announce who you know at gates."
	return{
		check("alerts","Alerts","IN A GROUP","Group and match alerts",
			"Print how many of a group's members, and of a finished match's participants, are already in the "
				.."stored history.","alertsEnabled","setAlerts"),
		check("announce","Alerts",GATES,"Announce who you know at gates",
			"When a match's roster resolves or somebody the history holds joins your group, name who you have met "
				.."or written about across the top of the screen.","announceEnabled","setAnnounce"),
		number("announceTime","Alerts",GATES,"Announcement time",
			"How long the announcement stays on screen, in seconds."..NEEDS,
			"announceTime","stepAnnounceTime","announceTimeRange",{needs="announce",unit="sec"}),
		number("announceSize","Alerts",GATES,"Announcement size",
			"How large the announcement is drawn. Where its names would run past the edge of the screen, it draws "
				.."smaller to fit."..NEEDS,"announceSize","setAnnounceSize","announceSizeRange",
			{needs="announce",unit="%"}),
		number("announceOpacity","Alerts",GATES,"Announcement opacity",
			"How dark the panel behind the announcement's names is. At 0% the names are drawn alone over the game "
				.."world."..NEEDS,"announceOpacity","setAnnounceOpacity","announceOpacityRange",
			{needs="announce",unit="%"}),
		value({key="announceShape",section="Alerts",card=GATES,kind="list",label="Layout",
			tabOnly=true,needs="announce",default=A.announceShapeChoices()[1].value,
			choices=function()return A.announceShapeChoices()end,
			tooltip="Card lists each player you know on a row of their own, with your note. Headline names the "
				.."players who matter on one line. Side by side and One column draw a strip of names."..NEEDS},
			"announceShape","setAnnounceShape"),
		number("announceCrowd","Alerts",GATES,"Headline above",
			"With the card, a lobby holding more players you know than this is drawn as the headline. At 15 the "
				.."card is always drawn."..NEEDS,"announceCrowd","setAnnounceCrowd","announceCrowdRange",
			{needs="announce",tabOnly=true}),
		action("announcePreview","Alerts",GATES,"Announcement preview",
			"Draw an invented announcement at its widest and hold it there. Drag it to choose where the real one "
				.."appears, and press this again or Escape to put it away; the position it was dragged to is kept.",
			"Preview",preview("announcePreviewToggle",
				"the announcement is drawn where it draws. Drag it, and Escape or this button puts it away",
				"the preview is put away and the position it was dragged to is kept"),{needs="announce"}),
		action("announceReset","Alerts",GATES,"Announcement position",
			"Put the announcement back a sixth of the screen down."..NEEDS,"Reset",
			position("resetAnnouncePosition","the announcement is back a sixth of the screen down"),
			{needs="announce"}),
		check("announceLocked","Alerts",GATES,"Lock the announcement",
			"Keep the announcement where it is. Off, it can be dragged while this page is open and while a match "
				.."draws it."..NEEDS,"announceLocked","setAnnounceLocked",{needs="announce",tabOnly=true}),
		check("announceComp","Alerts",GATES,"Warn on a comp you lose to",
			"At the gates, name the other team's classes and your record against them when you have lost at least as "
				.."many games against those classes as you won, over five or more this season."..NEEDS,
			"announceCompEnabled","setAnnounceComp",{needs="announce"}),
		check("announceRematch","Alerts",GATES,"Name a team you met earlier",
			"At the gates, say how long ago and how it went when two or more of the other team played you earlier in "
				.."this sitting."..NEEDS,"announceRematchEnabled","setAnnounceRematch",{needs="announce"}),
		check("tally","Alerts","IN A SOLO SHUFFLE","Round tally in Solo Shuffle",
			"During a Solo Shuffle, draw a strip at the top of the screen with the round, each round won or lost, "
				.."your record and the classes with you this round.","tallyEnabled","setTally"),
		action("tallyReset","Alerts","IN A SOLO SHUFFLE","Round tally position",
			"Put the round tally back at the top of the screen. Preview draws a sample to drag. Needs Round tally in "
				.."Solo Shuffle.","Reset",position("resetTallyPosition","the round tally is back at the top of the screen"),
			{needs="tally",tabOnly=true,beside={text="Preview",click=preview("tallyPreview",
				"the round tally sample is drawn where the strip draws. This button puts it away",
				"the round tally sample is put away")}}),
		check("tallyLocked","Alerts","IN A SOLO SHUFFLE","Lock the round tally",
			"Keep the round tally where it is. Off, it can be dragged while this page is open and during a match. "
				.."Needs Round tally in Solo Shuffle.","tallyLocked","setTallyLocked",{needs="tally",tabOnly=true}),
		check("killLine","Alerts","IN THE OPEN WORLD","Chat line after a world kill",
			"After each player you kill in the open world, print their name, how many times you have killed them this "
				.."outing and in all, and your record against them in matches.","killLineEnabled","setKillLine"),
		sound("soundBad","Alerts","badArrival","Sound on a player rated worst",
			"somebody at the worst skill or attitude joins your group or stands at the gates"),
	}
end

local function afterRows()
	local CARD,BAR="AFTER A MATCH","RESULTS ON SCREEN"
	local nudgeMin,nudgeMax,nudgeStep=A.lossNudgeRange()
	local NEEDS_CARD,NEEDS_BAR=" Needs Result card after a match."," Needs Recent results on screen."
	return{
		check("toast",AFTER,CARD,"Result card after a match",
			"When you leave a match, raise a card with the result, the rating, any new best and the run of wins or "
				.."losses for a few seconds. Click it to open the match.","toastEnabled","setToast"),
		number("toastSeconds",AFTER,CARD,"Result card time",
			"How long the result card stays on screen, in seconds."..NEEDS_CARD,"toastSeconds","stepToastSeconds",
			"toastSecondsRange",{needs="toast",unit="sec"}),
		action("toastReset",AFTER,CARD,"Result card position",
			"Put the result card back a sixth of the screen down. Preview draws a sample to drag."..NEEDS_CARD,"Reset",
			position("resetToastPosition","the result card is back a sixth of the screen down"),
			{needs="toast",tabOnly=true,beside={text="Preview",click=preview("toastPreview",
				"the result card sample is drawn where the card rises. Drag it, and this button puts it away",
				"the result card sample is put away")}}),
		check("toastLocked",AFTER,CARD,"Lock the result card",
			"Keep the result card where it is. Off, it can be dragged while it is up."..NEEDS_CARD,
			"toastLocked","setToastLocked",{needs="toast",tabOnly=true}),
		check("openAfterMatch",AFTER,CARD,"Open the match after it ends",
			"When you leave a match, open its window. It waits until you are out of combat.",
			"openAfterMatchEnabled","setOpenAfterMatch"),
		check("postGame",AFTER,CARD,"Chat after a match",
			"After a match or a duel, print what was recorded, the rating change, any new personal best and a link "
				.."that opens it. A line reporting a fault prints either way.","postGameEnabled","setPostGame"),
		{
			key="lossNudge",section=AFTER,card=CARD,label="Chat line on losses in a row",kind="number",
			tooltip="After this many losses in a row in one format, print one more line saying so, once per run. Needs "
				.."Chat after a match.",
			needs="postGame",min=nudgeMin-1,max=nudgeMax,step=nudgeStep,offAt="off",default="off",
			get=function()return A.lossNudge()or"off"end,
			set=function(wanted)
				if wanted=="off"then
					return A.setLossNudge(nil)
				end
				return A.setLossNudge(wanted)
			end,
		},
		check("weekRecap",AFTER,CARD,"Last week's recap at login",
			"At the first login after the weekly reset, print what this character played the week before: rated and "
				.."unrated matches, rating changes and World PvP outings.","weekRecapEnabled","setWeekRecap"),
		check("overlayShown",AFTER,BAR,"Recent results on screen",
			"Show a small bar of the newest results of the format last played, one cell per match. Drag it where it "
				.."should sit, and click a cell to open its match.","overlayEnabled","setOverlay",{default=false}),
		check("overlayTwo",AFTER,BAR,"Second format",
			"When you played a second format today, draw its rating, today's change and its newest results on a second "
				.."row under the first."..NEEDS_BAR,"overlayTwo","setOverlayTwo",{needs="overlayShown",tabOnly=true}),
		number("overlayCount",AFTER,BAR,"Matches shown",
			"How many of the newest results the bar shows, one cell per match."..NEEDS_BAR,"overlayCount",
			"setOverlayCount","overlayCountRange",{needs="overlayShown",tabOnly=true}),
		number("overlayOpacity",AFTER,BAR,"Background",
			"How dark the bar's ground draws behind its cells."..NEEDS_BAR,"overlayOpacity","setOverlayOpacity",
			"overlayOpacityRange",{needs="overlayShown",tabOnly=true,unit="%"}),
		check("overlayCombat",AFTER,BAR,"Hide in combat",
			"Take the bar down while you are in combat and put it back when combat ends."..NEEDS_BAR,"overlayCombat",
			"setOverlayCombat",{needs="overlayShown",tabOnly=true}),
		sound("soundBest",AFTER,"newBest","Sound on a new best","a match beats one of your bests"),
		sound("soundSaved",AFTER,"saved","Sound when a match is saved","the match is saved"),
		goal("goalPlayed","played","Rated matches to play",
			"A number of rated matches to play this week, counted on the History strip and the minimap tooltip until "
				.."the weekly reset."),
		goal("goalWon","won","Of them to win","How many of this week's rated matches to win."),
	}
end

local function noteRows()
	local rows={
		check("groupNotes",NOTES,"WHERE YOUR NOTES SHOW","Notes on who joins your group",
			"With the group alert on, show what was written on who joined: the rating, the tags and the note for each "
				.."group member who carries one. Needs Group and match alerts, under Alerts.",
			"groupNotesEnabled","setGroupNotes"),
		check("sight",NOTES,"ON NAMEPLATES","Mark noted players on sight",
			"Outside a battleground or an arena, put a mark on the nameplate of people you have rated, tagged or "
				.."written about, and name them once in chat when they appear.","sightEnabled","setSight"),
		check("chatMark",NOTES,"IN CHAT","Mark noted players in chat",
			"Outside a match, a dungeon or a raid, put a bar before the name of people you have rated, tagged or "
				.."written about when they talk in chat, colored by their skill or attitude step.",
			"chatMarkEnabled","setChatMark"),
		check("rivals",NOTES,"ON NAMEPLATES","Mark rivals when they appear",
			"Outside a battleground or an arena, mark the nameplate of a player you have met 3 or more times on the "
				.."other side, name them once in chat, and add a line to their tooltip. "..A.RIVALS_NEEDS,
			"rivalsEnabled","setRivals"),
		check("tooltip",NOTES,"WHERE YOUR NOTES SHOW","Unit tooltip lines",
			"Add the record against a player, the rating they were last seen at and whatever is written on them to "
				.."their unit tooltip.","tooltipEnabled","setTooltip"),
		check("contextMenu",NOTES,"WHERE YOUR NOTES SHOW","Right-click menu entry",
			"Add an entry to the player right-click menu that writes a note and a rating without opening a window.",
			"contextMenuEnabled","setContextMenu"),
	}
	for slot=1,A.NOTE_TEMPLATE_SLOTS do
		rows[#rows+1]=template(slot)
	end
	for _,scale in ipairs(A.SCALES)do
		for slot=1,#STEP_POSITIONS do
			rows[#rows+1]=word(scale,slot)
		end
	end
	return rows
end

local function storedRows()
	local OUT,DIAGNOSTIC="OUT OF THE GAME","DIAGNOSTIC"
	return{
		value({shared="recorded",card="WHAT IS RECORDED",default=true,
			tooltip="Record matches, duels and World PvP on the character you are logged in on. Off stops recording "
				.."on this character alone, and what is stored stays shown."},"characterRecorded","setCharacterRecorded"),
		check("duels","Recording","WHAT IS RECORDED","Record duels",
			"Keep a completed duel as a record, with its opponent attached to the player index.",
			"duelsEnabled","setDuels"),
		check("world","Recording","WHAT IS RECORDED","Record World PvP",
			"With War Mode on, or flagged for PvP on a realm with no War Mode, keep the kills and deaths of a stretch "
				.."of open-world PvP as an outing. Turning it off ends an outing already open.","worldEnabled","setWorld"),
		check("hold","Recording","WHAT IS RECORDED","Hold the exit after a match",
			"Cover the leave button on the match results frame for a few seconds after a match ends, while the "
				.."scoreboard is read, so a match left at the first opportunity is still recorded with its full roster.",
			"holdEnabled","setHold"),
		check("finder","Recording","GROUP FINDER","Season record by group finder",
			"Show this character's record for the current season beside the group finder while its Player vs. Player "
				.."tab is open.","finderEnabled","setFinder"),
		check("finderDock","Recording","GROUP FINDER","Dock the season record",
			"Keep the season record beside the group finder. When off, drag it anywhere on the screen. It shows there "
				.."each time the Player vs. Player tab opens. Needs Season record by group finder.",
			"finderDocked","setFinderDocked",{needs="finder"}),

		action("exportHistory",DATA,OUT,"A text copy to keep or move",
			"Open the whole history as one string, to copy out of the game as a backup.","Export",flow("openExport"),
			{tabOnly=true}),
		action("importHistory",DATA,OUT,"Bring in a text copy",
			"Paste a history string back in, to restore it or to add what it holds.","Import",flow("openImport"),
			{tabOnly=true}),
		action("settingsString",DATA,OUT,"Your settings alone",
			"Copy your settings as one string to share, or paste one in. Positions and window sizes stay out of it.",
			"Paste",flow("openSettingsImport"),
			{tabOnly=true,beside={text="Copy",click=flow("openSettingsExport")}}),
		action("rebuildIndex",DATA,OUT,"Rebuild who you met",
			"Rebuild the players list, the index of who you met, from the stored matches.",
			"Rebuild the index",function()
				local walked=A.rebuildIndex()
				if not walked then
					A.optionsOutcome({"no database. nothing was rebuilt"},true)
					return false
				end
				local line=("rebuilt the player index from %d stored %s: %d players, %d encounters")
					:format(walked.matches,walked.matches==1 and"match"or"matches",walked.players,walked.encounters)
				A.say(line)
				A.optionsOutcome({line})
				return true
			end,{tabOnly=true}),
		check("debug",DATA,DIAGNOSTIC,"Debug ring",
			"Record what the addon decided, per character, in a file that outlives the history.","debugEnabled",
			"setDebug",{default=false,tabOnly=true}),
		check("debugText",DATA,DIAGNOSTIC,"Debug detail on screen",
			"Show the harvest reading, the decoded columns and the instance id on a match, and the byte shares on the "
				.."storage readout. Needs Debug ring.","debugTextEnabled","setDebugText",
			{default=false,needs="debug",tabOnly=true}),
		action("store",DATA,DIAGNOSTIC,"Read the state of the store",
			"Open the panel that lists what the store holds. A second click closes it. Needs Debug ring.","Open",
			function()
				local ok=A.toggleStoreWindow()
				if not ok then
					A.optionsOutcome({"the store panel could not be opened on this client"},true)
				end
				return ok
			end,{needs="debug",tabOnly=true}),
		action("ringCopy",DATA,DIAGNOSTIC,"The ring","Open the debug ring as text, to copy out of the game.","Copy",
			flow("openDebugExport"),{tabOnly=true}),
		action("erase",DATA,"ERASE","Erase everything stored",
			"Erase the whole history: every stored match, the player index, the notes and the incomplete entries, and "
				.."return the interface to its defaults. The confirm window says whether a copy is pinned first.",
			"Erase",flow("openResetConfirm")),
	}
end

local list={}
for _,rows in ipairs({drawnRows(),alertRows(),afterRows(),noteRows(),storedRows()})do
	for _,row in ipairs(rows)do
		list[#list+1]=row
	end
end
A.settingRows(list)

local function traceSetting(name,getter)
	local ok,held=pcall(getter)
	A.trace("setting",{source=name,state=not ok and"unreadable"or held==nil and"off"or tostring(held)},"data")
end

local MOVED={
	Alerts={"alerts","alertsEnabled","alerts"},
	PostGame={"post-game","postGameEnabled","postGame"},
	KillLine={"kill-line","killLineEnabled","killLine"},
	OpenAfterMatch={"after-match","openAfterMatchEnabled","openAfterMatch"},
	Toast={"toast","toastEnabled","toast"},
	ToastSeconds={"toast-seconds","toastSeconds","toastSeconds"},
	ToastLock={"toast-lock","toastLocked","toastLocked"},
	ChatWindow={"chat-window","chatWindowChoice","chatWindow"},
	LossNudge={"loss-nudge","lossNudge","lossNudge"},
	WeekRecap={"week-recap","weekRecapEnabled","weekRecap"},
	Tooltip={"tooltip","tooltipEnabled","tooltip"},
	Sight={"sight","sightEnabled","sight"},
	Rivals={"rivals","rivalsEnabled","rivals"},
	ChatMark={"chat-mark","chatMarkEnabled","chatMark"},
	GroupNotes={"group-notes","groupNotesEnabled","groupNotes"},
	Announce={"announce","announceEnabled","announce"},
	AnnounceComp={"announce-comp","announceCompEnabled","announceComp"},
	AnnounceRematch={"announce-rematch","announceRematchEnabled","announceRematch"},
	AnnounceTime={"announce-time","announceTime","announceTime"},
	AnnounceSize={"announce-size","announceSize","announceSize"},
	AnnounceOpacity={"announce-opacity","announceOpacity","announceOpacity"},
	AnnounceShape={"announce-shape","announceShape","announceShape"},
	AnnounceCrowd={"announce-crowd","announceCrowd","announceCrowd"},
	AnnounceLock={"announce-lock","announceLocked","announceLocked"},
	Overlay={"overlay","overlayEnabled","overlayShown"},
	OverlayTwo={"overlay-two","overlayTwo","overlayTwo"},
	OverlayCount={"overlay-count","overlayCount","overlayCount"},
	OverlayOpacity={"overlay-opacity","overlayOpacity","overlayOpacity"},
	OverlayCombat={"overlay-combat","overlayCombat","overlayCombat"},
	Tally={"tally","tallyEnabled","tally"},
	TallyLock={"tally-lock","tallyLocked","tallyLocked"},
	ContextMenu={"context-menu","contextMenuEnabled","contextMenu"},
	LoginLine={"login-line","loginLineEnabled","loginLine"},
	Minimap={"minimap","minimapShown","minimapShown"},
	MinimapGroup={"minimap-group","minimapGrouped","minimapGroup"},
	Hold={"hold","holdEnabled","hold"},
	MmrLine={"mmr-line","mmrLineEnabled","mmrLine"},
	Duels={"duels","duelsEnabled","duels"},
	World={"world","worldEnabled","world"},
	CharacterRecorded={"record-character","characterRecorded","recorded"},
	Pause={"pause","pausedUntil"},
	Tab={"remember-tab","rememberTab","rememberTab"},
	Filters={"remember-filters","rememberFilters","rememberFilters"},
	CloseWithMain={"close-with","closeWithMainEnabled","closeWithMain"},
	Finder={"finder","finderEnabled","finder"},
	FinderDock={"finder-dock","finderDocked","finderDock"},
	ResultPair={"result-pair","resultPair","resultPair"},
	Realms={"realms","realmsShown","realms"},
	Clock={"clock","clockSetting","clock"},
	Theme={"theme","theme"},
	LargeText={"large-text","largeText"},
	DenseRows={"dense-rows","denseRows"},
	WindowScale={"window-scale","windowScale"},
}

for name,held in pairs(MOVED)do
	A["notify"..name.."Setting"]=function()
		traceSetting(held[1],A[held[2]])
		A.settingsMoved(held[3])
	end
end

local SOUND_ROWS={badArrival="soundBad",newBest="soundBest",saved="soundSaved"}

function A.notifySoundSetting(kind)
	traceSetting("sound-"..tostring(kind),function()return A.soundEnabled(kind)end)
	A.settingsMoved(SOUND_ROWS[kind])
end

function A.notifyGoalSetting()
	traceSetting("goal",function()
		local played,won=A.goalSet()
		return("%s/%s"):format(played or"-",won or"-")
	end)
end

function A.notifyEverySetting()
	A.notifySettingsPage()
	A.trace("setting",{source="every",state=tostring(#A.settingList())},"data")
end

function A.optionsDirections()
	if A.settingsPageState()~="built"then
		return nil
	end
	return("press Escape, then open Options, AddOns and %s"):format(A.displayName())
end

A.on("PLAYER_LOGIN",function()
	A.buildSettings()
	if A.settingsPageState()~="built"then
		A.trace("options",{state="refused",reason="login"},"ui")
	end
end)
