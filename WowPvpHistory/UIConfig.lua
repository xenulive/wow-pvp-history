-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local FLAT={
	sessionGround={0.102,0.114,0.137},

	repBad={0.880,0.360,0.340},
	level={0.620,0.640,0.670},

	horde={0.784,0.180,0.220},
	alliance={0.380,0.600,0.960},

	cardMatches={0.435,0.659,0.863},
	cardLength={0.659,0.545,0.878},

	caution={0.784,0.514,0.306},

	regard={0.290,0.678,0.780},

	noteWord={0.851,0.682,0.235},

	caveat={1,0.624,0.227},

	savedGround={0.047,0.157,0.086,0.88},

	standing={0.784,0.643,0.361},
	routine={0.541,0.573,0.612},
	event={0.902,0.910,0.925},

	pinGround={0.090,0.102,0.122},
	sessionRule={1,1,1,0.09},
	gridRule={0,0,0,0},
	sessionOpen={0.102,0.114,0.137},

	underText={0.357,0.384,0.420},
	barMid={1,1,1,0.25},

	heatMid={0.165,0.180,0.208},
	heatBlank={1,1,1,0.10},

	tierBand={1,1,1,0.045},
	tierRule={1,1,1,0.50},

	cardGround={0,0,0,0},

	cardPanel={0.059,0.071,0.086,0.96},
	cardBorder={1,1,1,0.14},
	chipEdge={1,1,1,0.14},
	chipText={0.765,0.784,0.812},
}

local BLIZZARD={
	sessionGround={0,0,0,0},

	pinGround={0,0,0,0.45},
	sessionRule={1,0.820,0,0.10},
	gridRule={1,0.820,0,0.10},
	sessionOpen={1,0.820,0,0.06},

	cardGround={0.090,0.102,0.122,0.86},

	cardPanel={0.031,0.031,0.078,0.92},
	cardBorder={0.557,0.557,0.588,1},
	chipEdge={1,1,1,0.22},
}

local SIZES={
	bannerName={size=16,flags="OUTLINE"},
	bannerRecord={size=13,flags="OUTLINE"},
	bannerTag={size=12,flags="OUTLINE"},
	bannerLabel={size=13,flags="OUTLINE"},
	bannerMark={size=10,flags=""},
	dossier={size=22,flags=""},
	cardName={size=18,flags=""},
	stripChange={size=14,flags=""},
	stripTier={size=13,flags=""},
}

local ROLES={
	stripChange={file="IBMPlexMono-Regular.ttf",scale="stripChange",fallback="GameFontHighlight"},
	stripTier={file="IBMPlexMono-Regular.ttf",scale="stripTier",fallback="GameFontHighlightSmall"},
	announceName={file="BarlowSemiCondensed-SemiBold.ttf",scale="bannerName",fallback="GameFontNormalLargeOutline",
		names=true},
	announceRecord={file="IBMPlexMono-Regular.ttf",scale="bannerRecord",fallback="GameFontNormalOutline"},
	announceTag={file="BarlowSemiCondensed-Regular.ttf",scale="bannerTag",fallback="GameFontNormalOutline"},
	announceLabel={file="BarlowSemiCondensed-SemiBold.ttf",scale="bannerLabel",fallback="GameFontNormalOutline"},
	announceMark={file="BarlowSemiCondensed-SemiBold.ttf",scale="bannerMark",fallback="GameFontNormalOutline"},
	dossierName={file="BarlowSemiCondensed-SemiBold.ttf",scale="dossier",fallback="GameFontNormalLarge",
		names=true},
	cardName={file="BarlowSemiCondensed-SemiBold.ttf",scale="cardName",fallback="GameFontNormalLarge",
		names=true},
	cardValue={file="IBMPlexMono-Regular.ttf",scale="medium",fallback="GameFontHighlight"},
	nameCardText={file="BarlowSemiCondensed-Regular.ttf",scale="cardText",fallback="GameFontHighlight",
		names=true},
}

local METRICS={
	frameWidth=1069,
	listWidth=462,
	margin=14,
	paneGap=8,

	paneSplitGap=22,
	paneRightPad=12,

	windowMinRows=12,

	windowRows=18,

	gripInset=2,

	headerHeight=30,

	summaryGap=6,

	editHeight=24,

	paneEditGap=4,

	rowHeight=16,

	rowListRow=32,

	rowChip=20,
	rowChipGap=3,

	rowTalentIcon=14,
	rowTalentGap=3,

	rowPip=6,
	rowPipGap=2,

	rowStar=12,

	rowChangeHalf=18,
	rowChangeBar=6,
	rowChangeScaleCap=60,

	rowColChip=24,
	rowColLobby=112,
	rowColRounds=92,
	rowColChange=80,

	rowMarkGap=4,

	participantRow=22,

	headPad=4,
	headGap=8,
	headCrestGap=6,
	headPipWidth=7,
	headPipHeight=14,
	headPipGap=3,
	headChipPad=6,
	bannerPad=10,
	ladderPad=6,
	ladderBar=6,
	ladderGap=2,
	ladderMark=12,
	roundCellMark=10,
	roundCardPad=6,
	roundCardGap=6,
	roundCardMin=120,
	roundCardLine=2,
	roundCardEdge=2,
	buildIcon=22,

	classEdge=3,

	barHeight=5,

	rowKb=26,
	rowBar=100,
	rowRole=34,

	rowDispels=33,

	rowHonor=44,

	rowDamageValue=52,

	rowSpec=98,

	rowName=162,

	rowBarFill=0.75,
	rowBarTrack=0.08,
	rowWashFill=0.40,
	rowWashTrack=0.08,

	rowHeal=58,

	rowIcon=14,
	rowIconTrim=0.08,
	rowObjective=58,
	rowDamageBar=60,
	rowHealBar=60,

	rowNamePad=8,
	rowCellGap=6,

	rowMapMin=10,

	plotPanelGap=10,

	rowColMatch=48,
	rowColLength=56,

	rowColRating=56,
	rowColMmr=84,

	rowColCrest=16,

	rowColWhere=130,
	rowColOpponent=108,
	rowColPair=184,
	rowColKind=54,

	rowColWhen=70,
	rowColStamp=112,
	rowColResult=60,

	rowColRecord=44,

	rowColFormat=136,

	rowColSize=40,

	lobbyRoundGap=2,
	lobbyRunGap=12,
	lobbyRound=31,
	lobbyFigure=25,
	lobbySwing=42,

	rowResultMark=2,

	rowHeadRow=18,
	rowExpandPad=6,

	rowDayRow=26,

	gridSession=206,
	gridTime=84,
	gridFormat=72,
	gridRating=72,
	gridRecord=72,
	gridMmr=72,
	gridMatches=52,
	gridResultsFloor=204,
	gridRow=38,
	gridRowFold=46,
	gridTick=7,
	gridTickHeight=12,
	gridTickGap=2,
	gridDot=3,
	kdMark=3,
	kdMarkGap=1,
	kdMarkHeight=12,
	rowColTally=150,
	rowColKd=56,

	standingStrip=84,
	standingPad=18,
	standingLineGap=4,
	standingRate=190,
	standingStat=150,
	standingCellFloor=120,
	standingBar=14,
	standingBarGap=2,
	standingBarFloor=3,
	standingTrendFloor=120,
	standingTrendInset=10,
	standingFigure=108,
	standingRankCell=210,
	standingHonorCell=150,
	standingGap=18,
	standingSquare=12,
	duelPanel=260,
	duelPanelRow=38,
	partnerPanel=300,
	partnerWl=44,
	partnerRating=44,
	partnerLast=70,

	rowLabelPad=4,

	rowObjectiveMax=2,

	rosterHeadRow=16,
	rosterHeadGap=3,
	footAir=6,
	lobbySortAir=24,

	detailTextInset=8,
	detailBarInset=12,

	detailRows=10,
	detailCascade=26,
	detailGap=8,

	objectivesPad=8,
	objectivesGap=5,
	objectivesSide=68,
	objectivesCell=88,

	paceRow=12,
	paceGap=3,
	paceLabel=24,
	paceValue=52,

	compRow=26,
	compLength=52,
	compDelta=46,
	compRecord=48,

	compGames=44,

	compHeadRoom=0.85,

	compPct=44,

	compSwatch=8,
	compChipGap=10,
	compChipInner=4,

	cardPad=6,
	cardLabelGap=4,
	cardGap=8,
	cardCaptionGap=3,

	cardHeadGap=8,

	metChange=36,
	metRating=40,

	playerRow=34,
	playerSection=22,
	playerLane=3,
	playerLaneGap=10,
	playerColMet=40,
	playerColTrend=44,
	playerColSide=92,

	standPad=8,
	repBarHeight=10,
	repBarGap=2,
	standLead=150,
	standTile=84,
	repSwatch=8,

	playerSearch=200,

	repStepGap=3,

	sideCardPad=6,
	sideCardGap=8,

	encRow=30,
	encColMatch=44,
	encColWhen=64,
	encColWhereMin=72,
	encColSide=78,
	encColResult=52,
	encColChange=50,
	encColWhereWide=180,
	roundMark=10,
	roundMarkHeight=12,
	roundMarkGap=3,

	roundBox=40,
	roundBoxHeight=18,
	roundBoxGap=4,

	headingPad=4,
	commentPad=4,

	announceStripWidth=900,
	announcePillEdge=4,
	announcePillPadLeft=12,
	announcePillPadRight=10,
	announcePillPadY=5,
	announcePillLine=20,
	announcePillPartGap=7,
	announcePillRowGap=4,
	announceNoteMark=14,
	announceTagHeight=16,
	announceTagPad=5,
	announceTagGap=4,
	announcePillGap=6,
	announceLabelGap=6,
	announceStripLineGap=6,
	announceSideGap=14,
	announceSideRule=1,
	announceSideRuleHeight=26,
	announceCardWidth=320,
	announceCardPad=10,
	announceCardBar=5,
	announceCardBarGap=8,
	announceCardHead=18,
	announceCardRowGap=4,
	announceCardRunGap=8,
	announceCardSubGap=2,
	announceHeadlinePadX=12,
	announceHeadlinePadY=7,

	compShareBar=66,
	compShareAlpha=0.22,

	compListGames=2,

	chipGap=8,

	lineHeight=13,

	plotHeight=74,
	stripGap=10,

	readingRow=13,
	readingPad=3,
	readingKeyWidth=92,
	readingKeyGap=10,

	readingGap=4,

	plotNotePad=4,

	titleActionGap=4,
	titleActionFallback=28,
	titleActionDrop=6,

	plotLabelDrop=16,

	plotCurveMin=20,

	plotPointMin=3,

	plotGutter=34,
	plotLabelPad=5,
	plotDotSize=5,
	plotTickMax=4,

	plotMmrAlpha=0.3,

	plotMmrThickness=1.2,

	plotMmrShare=2/3,

	tilePad=6,

	headlineJoin=6,
	tileGap=20,

	tileMinWidth=44,

	tileAsideGap=8,
	tileTrendWidth=108,
	tileTrendFloor=44,
	tileAsideFloor=36,
	tileTrendBar=6,
	tileTrendLine=1,
	tileDoorMark=5,
	tileEdgeLane=2,

	opponentRow=14,

	headlineGap=4,
	stripPad=2,

	tileLabelGap=2,
	tileValueGap=1,

	startTileWidth=184,
	startTilePad=10,
	startTileLine=6,
	startTileGap=8,
	startGroupGap=16,
	startLineGap=4,
	startPanelLevel=10,

	notesListWidth=450,

	searchHeight=20,

	tagBoxMin=90,

	tagButton=18,

	optionsReadingKey=72,

	storeWidth=560,
	storeRow=32,
	storeDot=8,
	storeNameInset=18,
	storeReadingInset=90,

	storeOffsetX=120,
	storeOffsetY=80,

	compareWidth=780,
	compareHeight=620,
	compareFloorWidth=640,
	compareOffsetX=-160,
	compareOffsetY=60,
	compareLabel=120,
	compareHead=66,
	compareRow=24,
	compareGroupRow=22,
	compareTab=24,
	compareTabPad=8,
	compareRoundLine=40,
	compareRoundIcon=14,
	compareLobbyRow=22,
	compareChipPad=3,
	compareColumnGap=6,
	compareSquare=9,
	compareSquareGap=2,
	compareIcon=16,
	compareDiffGap=4,
	compareBar=30,
	compareBox=12,

	announceCardPreviewW=190,
	announceCardPreviewH=116,

	meterBar=10,
	slotCard=62,

	aboutIcon=64,
	aboutLeft=340,
	aboutPad=22,
	aboutGap=14,
	aboutKeyColumn=76,
	aboutFactRow=30,
	aboutBestRow=40,
	aboutTile=72,
	aboutTileGap=10,
	aboutWeekChart=140,
	aboutWeekGap=8,
	aboutWeekMin=36,
	weekBarMax=24,
	aboutCharRow=28,
	aboutCharName=150,
	aboutCharCount=44,
	aboutCharBar=6,
	aboutFormatBar=12,

	optionsNote=16,

	optionsDot=8,

	transferWidth=560,
	transferHeight=140,
	sheetWidth=700,
	sheetHeight=420,

	transferButton=160,
	sheetButton=200,

	holdLine=3,
	holdGap=6,
	holdStandInHeight=21,
	holdStandInMargin=100,

	panelTabInset=11,
	panelTabGap=1,

	tabRowGap=2,

	resultMin=56,

	tagMin=36,
	tagPad=16,

	tagRow=22,

	nameCardWidth=300,
	nameCardWidthMax=400,
	nameCardPadX=12,
	nameCardPadY=10,
	nameCardGap=8,
	nameCardChipHeight=18,
	nameCardChipPad=7,
	nameCardChipInset=10,
	nameCardTagPad=6,
	nameCardTagGap=5,
	nameCardNameGap=6,
	nameCardRulePad=6,
	nameCardTagHeight=16,
	nameCardChipEdge=1,
	nameCardEdge={blizzard=2,flat=1},
	nameCardDash=3,
	nameCardDashGap=2,

	finderPadX=12,
	finderPadY=10,
	finderGap=6,
	finderColGap=12,
	finderRowHeight=16,
	finderGroupGap=4,
	finderFormatWidth=96,
	finderRatingWidth=36,
	finderRecordWidth=40,
	finderRateWidth=32,
	finderSinceWidth=52,
}

METRICS.rowLeadInset=METRICS.rowResultMark+METRICS.rowCellGap-METRICS.rowLabelPad
METRICS.rowColChip=METRICS.rowColChip+METRICS.rowLeadInset
METRICS.rowColCrest=METRICS.rowColCrest+METRICS.rowLeadInset

METRICS.rowColPick=METRICS.compareBox+METRICS.rowLeadInset
METRICS.compareBoxInset=METRICS.rowLabelPad+METRICS.rowLeadInset

METRICS.rowColStar=METRICS.rowStar+METRICS.rowLeadInset

local ROW_LINES={
	rowListRow={lines={"bodyText"},gap=0},
	gridRow={lines={"numberSmall"},gap=0},
	gridRowFold={lines={"label","rowClock"},gap=math.floor(METRICS.rowExpandPad*0.5)},
	rowDayRow={lines={"label"},gap=0},
	playerRow={lines={"bodyMedium","rowNote"},gap=2},
}

local DENSE_MARKS={rowChip="rowClock",gridTickHeight=true,compareBox=true}

local USAGE={
	"/pvph                the match history window",
	"/pvph help           this list. commands is the same word",
	"/pvph show [id]      the same window, on one match when an id is given. last is the newest,",
	"                     last <format> the newest of one format, world among them",
	"/pvph show <words>   on a tab, a half, a card and a scope: all or a format, matches stats,",
	"                     beats where worth comp (comps specs maps bests builds zones killed ask), season season<n> alltime",
	"                     180d 90d 30d 7d 3d 1d, in any order",
	"/pvph status         what is held: version, counts, the last match, the drops",
	"/pvph options        the settings, and closes them from there. client says where the game's Options holds them",
	"/pvph options <page> the settings on one page: general, appearance, alerts,",
	"                     aftermatch, notes, skill, recording, data or diagnostic. The older words all,",
	"                     window, minimap, history and storage still open the page that holds",
	"                     their rows",
	"/pvph options close  closes the window from the settings, as Escape does",
	"/pvph options find [words]  sets the settings' find box for this session; bare clears it",
	"/pvph options slot <latest||pinned>  the copy the restore card reads, for this session",
	"/pvph options click <erase||cancel||readpaste||store||backup||readcopy||paste>  presses that settings button as a click does; cancel closes the transfer window unconfirmed and readpaste presses its Read the paste, never a write",
	"/pvph options switch <key> <on||off||back>  turns that settings switch as a click does and keeps the value before; back writes that value back",
	"/pvph options read   prints what each control on the page in the game's options reads beside the stored value, and each row the settings draw",
	"/pvph options hover [row]  shows a settings row's tooltip as the pointer does, the row named by its switch's key; bare takes it down",
	"/pvph options scroll <n||top||bottom>  turns the wheel over the settings pane, n notches down or a negative n up",
	"/pvph settings       the same word as options, its page, close, find and slot included",
	"/pvph about          the window on its About tab: the name, the version and the license",
	"/pvph about copy     the About tab with the website's copy box open",
	"/pvph appearance     which appearance draws. game or dark holds one for this session, stored ends it",
	"/pvph appearance colors [green||blue||white]  the win and loss colors; bare names the choice",
	"/pvph appearance text [large||normal]  Large text, the list text one size up; bare names it",
	"                     text try large or normal holds one for this session; text try stored ends it",
	"/pvph appearance rows [dense||normal]  Dense rows, the list rows two thirds as tall; bare names it",
	"/pvph appearance realms [on||off]  Realm names beside names in lists and chat lines; bare names it",
	"/pvph appearance clock [game||24||12]  the clock every time draws in; bare names it",
	"/pvph tab            whether the window opens on the tab last selected. remember or all",
	"/pvph minimap        show or hide the minimap button. reset puts it back, where says where it sits,",
	"                     hover shows its tooltip as a pointer would",
	"                     click [right] presses it as a left or a right click does",
	"                     group says whether the addons' buttons are folded into one",
	"/pvph alert          name who in a group or a finished match is already in the history",
	"/pvph login          name the loaded version at every load. on or off",
	"/pvph groupnotes     show the rating and the note on who joins, under the alerts",
	"/pvph announce       name who you know across the screen when a match's roster resolves",
	"                     preview draws a sample to drag; reset puts it back",
	"                     preview full draws fifteen for this session, so a side wraps",
	"                     last draws the last one again, as the card",
	"                     time [2-30] how many seconds it stays up; size [percent] how large it draws",
	"                     opacity [percent] how dark the ground behind each name is",
	"                     shape card, headline, side or column holds one for this session,",
	"                     stored ends it",
	"                     crowd [players] how many the card lists before it is the headline",
	"                     comp on or off warns of the other team's classes when you lose to them",
	"                     rematch on or off says when the other team played you earlier this sitting",
	"                     lock or unlock holds one for this session, lock stored ends it",
	"                     try off holds the switch off for this session; try stored ends it",
	"                     time try [2-30] holds a time for this session; time try stored ends it",
	"                     time minus or plus clicks the Announcement time row's button as a pointer would",
	"/pvph overlay        a bar of the newest results of the format last played. on or off;",
	"                     bare prints the settings and the ids it draws, newest first",
	"                     count <4-10> how many; opacity <0-100> how dark the background is",
	"                     combat on or off hides it in combat; two on or off adds a second row",
	"                     for a second format played today; preview holds it up for this",
	"                     session without storing, preview off puts it away",
	"                     preview <format> holds it on that stored format for this session;",
	"                     preview opacity <0-100> draws the background so for this session",
	"                     hover <n> shows tile n's tooltip as a pointer would; hover off hides it",
	"                     try off holds the switch off for this session; try stored ends it",
	"/pvph tally          the round strip in a Solo Shuffle. on or off; bare prints its state",
	"                     preview holds a sample up until typed again; reset puts it back",
	"                     lock or unlock keeps it in place or lets it be dragged",
	"/pvph postgame       the lines after a match or a duel. on or off; a fault still prints",
	"                     nudge <2-10||off> one more line at that many losses in a row; bare nudge reads it",
	"/pvph toast          a result card after a match that opens it on a click. on or off;",
	"                     bare prints its state. preview holds a sample up until typed again;",
	"                     lock or unlock keeps it in place or lets it be dragged; reset puts it back",
	"                     seconds [2-30] how long it stays up; bare seconds reads it",
	"                     seconds try [2-30] holds a time for this session; seconds try stored ends it",
	"/pvph sound <bad||best||saved> [on||off]  a sound when somebody at the worst skill or attitude arrives, a best falls or a",
	"                     match is saved. The word alone plays it once; bare reads all three",
	"/pvph aftermatch     open the match's window once its instance is left. on or off; bare reads it",
	"/pvph closeall       close every match and player window with the main window. on or off; bare reads it",
	"/pvph sight          mark and name a player you wrote about when they appear. on or off; bare reads it",
	"/pvph rivals         the players met 3 or more times against you, most first. on or off marks them; bare lists them",
	"/pvph chatmark       a bar before the name of a player you wrote about in chat. on, off or sample; bare reads it",
	"/pvph chat           which chat window the lines print in, and every window the General settings page offers",
	"/pvph menu           write a note and a rating from the player right-click menu",
	"/pvph tooltip        put the record, the last rating and the note on a unit tooltip",
	"/pvph duel           record completed duels. on or off, and what the readout can see",
	"/pvph world          record World PvP outings. on or off; bare reads it",
	"/pvph record         record on the logged-in character. on or off; bare names every character not recorded",
	"/pvph pause [minutes]  stop recording for that many minutes; bare says whether a pause is running",
	"/pvph resume         end a running pause",
	"/pvph hold           hold the exit while the scoreboard is read. on or off;",
	"                     preview saving [seconds], saved or off draws its cover for this session",
	"/pvph debug          record what the addon decides. on or off, show [cat] [n], clear [cat], export, fault",
	"                     fault copy presses the staged fault panel's Copy a report as a click does",
	"                     try off holds the ring off for this session; try stored ends it",
	"                     type <text> types into the match list's search box a letter at a time",
	"/pvph debug text     show the harvest reading and the decoded columns on a match",
	"/pvph repaint        the newest switch's timing. full or lean sets how a switch repaints",
	"/pvph perf           what the addon takes of each frame, from the client's profiler",
	"/pvph perf trace     what one debug ring write takes; again after a switch counts its writes",
	"/pvph list [format]  the stored matches, newest first",
	"/pvph search <text>  narrow the match list to names, specs or a map; commas join terms, - excludes, * is starred. No text clears it",
	"/pvph filter result <all||won||lost||even||starred>  narrow the match list by result or to starred matches; all widens it again",
	"/pvph filter remember <on||off>  whether the search and the filters are kept for the next load",
	"                     remember try off keeps nothing for this session; remember try stored ends it",
	"/pvph filter follow <on||off>  whether the strip, the graph and Stats read only what the search and filters leave",
	"/pvph star [id]  star or unstar one match; alone, lists the starred matches",
	"/pvph filter spec <spec||all>  narrow it to the spec you played. /pvph filter prints the choices and the count",
	"/pvph filter zone <zone||all>  narrow the World PvP list and its strip to one zone; all widens it again",
	"/pvph summary [fmt]  what a format adds up to: rating, win rate, length, counts, for the window's character and range",
	"/pvph summary <fmt> <n>  the same figures for one season",
	"/pvph comps [fmt] [n]  the enemy comps you have faced, worst first. n opens a row",
	"/pvph comps pairs [fmt] [n] | trios [fmt]  the enemy pairs, and the window on Pairs or back for this session; nothing is stored",
	"/pvph bests [fmt]    your bests per spec on a tab: damage, healing, peak rating and MMR, fastest win",
	"/pvph milestones [fmt]  your milestones on a tab, newest first: round match counts, longest win streaks, first wins against a comp",
	"/pvph medals [fmt]   your battleground medals on a tab: times taken, share and the last match for each",
	"/pvph killed [today||week||month||all]  the players you killed most in World PvP over a window, held for this session",
	"/pvph killed click  opens the first named Most killed row's player, as a click on the row does",
	"/pvph partners [fmt]  who you queued with on an arena tab: matches, won-lost, rating change and the last day",
	"/pvph ask [format]   the cards the Stats half draws on that tab, over the stored scope",
	"/pvph ask sort <card> <met||won||default>  reorder one card's table, as a header click does",
	"/pvph ask open [n||divider]  open row n of the lit card's table; divider clicks the comp table's divider; no number closes it; refused under Where you fight, Most killed, Maps, Bests, Builds or the All overview",
	"/pvph ask under <on||off>  show the rows under the floor after the ranked rows, for this session; refused under Where you fight, Most killed, Maps, Bests, Builds or the All overview",
	"/pvph ask specs <on||off>  the specs view in place of the cards, for this session",
	"/pvph ask specs sort <column>  reorder the specs view, as a header click does",
	"/pvph fold <graph||details> <open||shut>  fold for this session; nothing is stored",
	"/pvph fold graph stored  let the graph's session fold go, so the stored fold draws again",
	"/pvph graph mmr <on||off>  whether the Stats graph draws the gray MMR line; bare prints the switch",
	"/pvph session [<n> <open||shut>]  each History session's key, count and fold, on All the grid lines drawn; n counts from the newest, held for this session",
	"/pvph session recap [format]  the newest session's record, rating, best win, worst comp met and who you played most with",
	"/pvph session recap hover [cell]  shows a recap cell's comp tooltip as the pointer does, best or worst on retail; bare takes it down",
	"/pvph finder [on||off||dock||undock||reset]  the group finder's season tooltip; all but reset hold for the session",
	"/pvph tiers          each rated format's PvP tiers and the rating each starts at",
	"/pvph builds         the talent window's PvPHistory Builds window for your active spec: each build's share, win rate, rating change and marks",
	"/pvph builds click   presses the PvPHistory Builds button on the Talents tab, as a click does",
	"/pvph goal [<played> [won]||off]  the weekly goal of rated matches to play and win, 1 to 50 each;",
	"                     bare reads it and this week's count, off removes it, and a played figure",
	"                     alone clears the won one",
	"/pvph lastweek       last week's rated and unrated matches, rating changes and World PvP outings on this character",
	"/pvph rank           on Forever, your PvP rank and the points toward the next, and the week's honor and honor per hour",
	"/pvph region [fmt]   what the summary strip and graph work out to, block by block",
	"/pvph region list    the match list's edges and where each drawn element stands",
	"/pvph region band    where the History search box, its count and the three filters stand",
	"/pvph faults         checks that against what the models declare, and names what fails",
	"/pvph faults verbose the same, naming every family it checked on a clean run",
	"/pvph window [reset] each window's authored size, its smallest size and what is stored; reset puts the windows back",
	"/pvph window reset announcements  the roster banner, round tally, result card and results bar back at their default places",
	"/pvph window size [players] <w> [h]  both halves' size: a number, min, max, authored or same.",
	"                     never stored; session says so",
	"/pvph window size match|player <w> [h]  the newest match or player window, this session, never stored",
	"/pvph window scale [<percent>||reset]  every window's scale. A percentage holds for this session and stores nothing; reset puts the setting back",
	"/pvph window scroll top  the History list back to its top. Holds nothing and stores nothing",
	"/pvph window scroll overview [top|bottom]  the All tab's Stats page moved to its top or bottom, or where it is. Holds nothing and stores nothing",
	"/pvph window store   the store panel. window player <who> opens that player's window",
	"/pvph window menu <id||last||draw||typed||short> [open||note||star||roster||print||talents||compare||result <win||loss||draw>]  a match row's menu, or one entry of it. menu close closes an open menu",
	"/pvph window menu <id> reason <token||none>  picks from a left-early row's Set a reason menu, the id the entry's own",
	"/pvph window hover [<id||last||draw||typed||short||left>]  the Shift tooltip on a match row where it is drawn; left takes the newest left-early row. No id hides it",
	"/pvph compare        the matches picked for comparing: count, format, base, each id in column order, and the boxes the last list paint drew",
	"/pvph compare add <id||last [n]>  pick a match; last n is the nth newest on the tab. remove <id> and clear take them out",
	"/pvph compare box <id||last [n]>  press a row's pick box as a click there does; last n is the nth newest of the newest match's type",
	"/pvph compare open   the Compare window over the picked matches. close shuts it and keeps them",
	"/pvph compare tab <figures||rounds>  open the Compare window's Figures tab or its second tab, Rounds and lobby or Lobby",
	"/pvph compare base <id>  make a picked match the base. rows prints each drawn row, its values, the best, each difference, the SAME IN ALL line, and on the second tab the rounds and each lobby row",
	"/pvph compare scroll <n>  turns the wheel over the Lobby table, n notches down or a negative n up",
	"/pvph window round [n]  the hover over round n's card in the newest match window. No number hides it",
	"/pvph window round <n> click [right]  a click on round n's card: an open round takes won, or lost with right, and a typed one clears. It writes to the stored match",
	"/pvph window dropdown [character||scope||result||spec]  open that dropdown's list. No word closes it",
	"/pvph window dropdown <which> <n||fewest>  pick choice n, or the one with the fewest above 0, through its row's click. A character or scope pick holds for this session; dropdown stored puts the stored one back",
	"/pvph window tile [rate||matches||mmr||length||last||rank]  a summary card's hover, rank the PVP RANK cell's. No word hides it",
	"/pvph window tile <card> click  a click on that card, the LAST MATCH card opening the newest match",
	"/pvph window scroll list||ask||match <notches||bottom>  the wheel over the History list, the Stats table or the newest match window. A negative count goes up; bottom turns until it stops",
	"/pvph window half <history||stats||players||settings||about>  a click on that tab under the half on screen",
	"/pvph window select <id||last||oldest||draw||typed||short>  a click on that match's row in the History list, which opens its window or closes it",
	"/pvph window focus [search||note||player||tag||comment||transfer]  give that box the keyboard as a click into it does. No word takes the keyboard back",
	"/pvph window type <note||player||tag||comment||transfer> <text>  types the text into that box as keys do; text in double quotes keeps its spaces",
	"/pvph window key <enter||escape> <note||player||tag||comment>  presses that key in that box: Enter saves what it holds, Escape puts it back",
	"/pvph window card [hover||click <key||dashed>]  a Stats answer card's hover or click; dashed is the first whose hover names the floor. No word hides it",
	"/pvph window cell [hover <row> <heading>]  the pointer over a cell of the newest match window, row counting the players' rows. No word hides it",
	"/pvph window heading [hover <heading>]  the pointer on a heading over the newest match window's lobby table, WITH, VS or ROUNDS. No word hides it",
	"/pvph window rect <history||summary||players||match||table||player||banner||overlay||overlaytile||tooltip||finder||card||hold||grip||compare||menu||addons>  where it sits on screen, in pixels. grip is the history window's 64 pixel corner",
	"/pvph window grip [hover]  the history window's resize grip as a pointer over it. No word puts it back",
	"/pvph window grip press||release||reach  press the resize grip with the pointer still, let go of it, or say where it can be pressed",
	"/pvph window escape  close the history window as the Escape key does",
	"/pvph window keep||back  keep the history window's size and place, or put the kept ones back",
	"/pvph window addons  open the game's AddOns list with this addon in view. window close hides it",
	"/pvph window finder open||close  the group finder on its Player vs. Player tab, or put away",
	"/pvph window close  close every match window and player window",
	"/pvph window click [players] <who> [shift||ctrl||alt||shift-alt||ctrl-alt]  a click on that name in the newest match window, or in the players window. #N is a roster row; a modifier adds the name or the spec to the search instead",
	"/pvph season        the client's season and rated counters, and what is declared. start, end, label, forget",
	"/pvph season card <n> [format]  the season card of an ended season, as the lines Copy as text gives",
	"/pvph left           matches left or abandoned, as the Other tab lists them for the window's character",
	"/pvph incomplete     the same entries in a window, with the reason menu",
	"/pvph <id>           one match in full",
	"/pvph last [format]  the newest match in full, or the newest of one format, the ones show last opens",
	"/pvph meter [id]     the newest match's dispels, or one match's, round by round",
	"/pvph edit <id>      fill a field the capture did not record, marked as hand entered",
	"/pvph notes          the players window: the index, and what you wrote on it",
	"/pvph notes last     that window, scoped to the newest match. notes #<id> for one match",
	"/pvph notes sort <recent||met||skill||attitude||player||trend||record||with||against> [up||down]  order the players list for this session",
	"/pvph scoreboard sort <name||damage||healing||kb||honor||dispels||objective||swing||wins> [up||down]  order the match window for this session",
	"/pvph notes skill <weak||below||average||good||strong||none||off>  narrow the list to one skill step",
	"/pvph notes attitude <toxic||rude||neutral||friendly||great||none||off>  narrow the list to one attitude step",
	"/pvph notes format <format||all>  narrow the list to players met in one format",
	"/pvph notes side <with||against||all>  narrow the list to players met on one side",
	"/pvph notes rivals <on||off>  narrow the list to rivals, most meetings against you first, for this session",
	"/pvph notes search [text]  search the players list as the box does. No text clears it",
	"/pvph notes open     presses the pane's Open window, opening the selected player's own window",
	"/pvph notes chip <tag>  presses the tag chip naming it: a held tag's comes off, an offered one is added",
	"/pvph notes tagbox [text]  types into the tag box, so the offered chips narrow; bare clears it",
	"/pvph notes step <skill||attitude> <step>  presses that step; pressing the stored step clears it",
	"/pvph notes window <chip||step||tagbox> ...  the same press on the selected player's own window",
	"/pvph notes band <tag>  presses the roster band's chip, which takes that tag off the roster",
	"/pvph notes comment remove <n>  presses the x on comment n of the selected player's window, from the top",
	"/pvph card [name]    the group finder's name card for one name, none for your own. No name hides it",
	"/pvph players        who has been played with and against, most matches first",
	"/pvph player <text>  one player in full, matched on a stored name, with the player window's figures",
	"/pvph note <who>     what you thought of a player. No text clears it",
	"/pvph template <1-5> [text]  a phrase the note chips write into a note. No text clears it; bare lists them",
	"/pvph rate <who>     set a player's skill from +2 to -2 or a step word. No value clears it",
	"/pvph attitude <who>  set a player's attitude from +2 to -2 or a step word. No value clears it",
	"/pvph words <skill||attitude> <1-5> [word]  replace a step word, worst step first. No word restores it; bare lists them",
	"/pvph tag <who>      add one or more tags to a player",
	"/pvph untag <who>    remove tags from a player. No tag removes all of them",
	"/pvph tags           every tag in use with a count, most used first",
	"/pvph roster <id>    tag or untag everyone in one match's roster in a single write",
	"/pvph error         what threw last and when. clear forgets it",
	"/pvph rebuild        rebuild the player index from the stored matches",
	"/pvph undo           put back the last note, rating, tag or comment a window removed, within five seconds",
	"/pvph tidy           players met once, over a year ago, with nothing written. confirm drops them from the players list",
	"/pvph debug fixture [n]  write generated records, so the empty screens can be seen",
	"/pvph debug fixture healer  deal the generated shuffles from a healer seat rather than a damage one",
	"/pvph debug fixture samespec  put two of a generated shuffle lobby on one spec",
	"/pvph debug fixture winning  win every generated shuffle round",
	"/pvph debug fixture unrated  write only the generated matches that move no rating",
	"/pvph debug fixture clear [confirm]  the bare word lists what would go; confirm removes every generated record, keeping what you wrote",
	"/pvph debug sandbox [end]  this session reads an empty store that generated matches can fill, and your history is untouched. /reload or end ends it",
	"/pvph debug ceiling <n||clear>  in the sandbox, measure the room against n values instead of the file's limit",
	"/pvph debug announce <id||last>  in the sandbox, the announcement for that match's roster, drawn once",
	"/pvph debug tooltip [who]  in the sandbox, the unit tooltip's block for that player. No name hides it",
	"/pvph debug group <who> [who ...]  in the sandbox, the group alert's lines as if they had joined",
	"/pvph debug gates <id||last>  in the sandbox, the gates line for that match's own side",
	"/pvph size           how much is stored, how much is left, and what it is made of",
	"/pvph room <n>       past 90% of the room, keep the newest n seasons: copy the older ones out, read the copy back, then remove them",
	"/pvph backup         copy the whole history into this character's own file",
	"/pvph restore        what the backup would add beside the stored matches. confirm after it adds them",
	"/pvph restore pinned the same for the pinned copy, which a reset sets aside",
	"/pvph restore replace  the copy in place of the whole history. pinned names the copy, confirm does it",
	"/pvph lost [accept]  whether a loss of the history waits for an answer. accept keeps the history as it is",
	"/pvph reset          what erasing everything would destroy. confirm after it does it",
	"/pvph export         the whole history as one string, to copy out of the game",
	"/pvph import         paste a history string back in. A copy of older seasons adds beside what is stored",
	"/pvph export settings  your settings alone as one string, without positions or window sizes",
	"/pvph import settings  paste a settings string in. The first click names what it holds, the second writes it",
	"/pvph export csv    the history as a CSV file. [format] [since <date>] [last <n>] [part]",
	"/pvph import csv     paste a CSV back in. Adds what is new, skips what is stored. force overrides",
}

A.UI_CONFIG={
	folder="WowPvpHistory",
	name="PvPHistory",
	sections={"After a match","Notes and players","Skill and attitude"},
	ui=function(create)
		local db=type(A.db)=="function"and A.db()or nil
		if type(db)~="table"then
			return nil
		end
		if create and type(db.ui)~="table"then
			db.ui={}
		end
		return type(db.ui)=="table"and db.ui or nil
	end,
	windowEvent=function(event,fields,frame)
		if type(A.windowEvent)=="function"then
			A.windowEvent(event,fields,frame)
		end
	end,
	palette={flat=FLAT,blizzard=BLIZZARD},
	overlay=function()
		if type(A.resultPairOverlay)=="function"then
			return A.resultPairOverlay()
		end
		return nil
	end,
	overlayName="pair",
	sizes=SIZES,
	roles=ROLES,
	metrics=METRICS,
	rows=ROW_LINES,
	denseMarks=DENSE_MARKS,
	metric=function(name)
		if type(A.computedMetric)=="function"then
			return A.computedMetric(name)
		end
		return nil
	end,
	repaint=function()
		if type(A.repaintOthers)=="function"then
			A.repaintOthers()
		end
	end,
	author={
		credit="Xenu",
		forever={name="Xenu Live",note="Normal",faction="Alliance",class="WARLOCK"},
		retail={name="Xenu",note="Sentinels",faction="Alliance",class="WARLOCK"},
	},
	commands={slash="/pvph",usage=USAGE},
	minimap={
		icon=A.ICON_TEXTURE,
		click=function()
			A.toggleWindow()
		end,
		lines=function()
			return A.minimapTooltipLines()
		end,
		menu=function()
			return A.minimapMenuEntries()
		end,
		fallback=function()
			A.minimapMenuFallback()
		end,
	},
}
