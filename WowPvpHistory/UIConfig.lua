-- WowPvpHistory 0.75.101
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

	cardHead=30,
	cardRow=28,
	templateBox=240,
	setCardPad=12,
	cardIndent=16,
	setCardGap=8,

	announceCardPreviewW=190,
	announceCardPreviewH=116,
	paneHeader=34,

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
	optionsDotGap=6,

	transferWidth=560,
	transferHeight=140,
	sheetWidth=700,
	sheetHeight=420,

	transferButton=160,
	sheetButton=200,

	sectionGap=14,

	actionMin=80,

	pairSwatch=12,
	pairSwatchGap=2,
	pairSwatchPad=3,
	pairSwatchEdge=1,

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

A.UI_CONFIG={
	folder="WowPvpHistory",
	name="PvPHistory",
	ui=function()
		local db=type(A.db)=="function"and A.db()or nil
		return type(db)=="table"and type(db.ui)=="table"and db.ui or nil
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
}
