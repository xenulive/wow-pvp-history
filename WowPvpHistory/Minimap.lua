-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local function uiTable()
	local db=A.db()
	if not db then
		return nil
	end
	db.ui=type(db.ui)=="table"and db.ui or{}
	return db.ui
end

local function notifySetting()
	if type(A.notifyMinimapSetting)=="function"then
		A.notifyMinimapSetting()
	end
end

function A.setMinimapButton(shown)
	uiTable()
	local matched=A.setMinimapShown(shown)
	notifySetting()
	return matched
end

function A.resetMinimapButton()
	uiTable()
	local matched=A.resetMinimap()
	notifySetting()
	return matched
end

function A.minimapResetLine()
	if A.minimapState().grouped then
		return"minimap button reset to its default position, and the group button's place with it"
	end
	return"minimap button reset to its default position and shown"
end

function A.minimapGrouped()
	return not A.minimapSeparate()
end

function A.setMinimapGrouped(on)
	uiTable()
	local stored=A.setMinimapSeparate(not on)
	if type(A.notifyMinimapGroupSetting)=="function"then
		A.notifyMinimapGroupSetting()
	end
	return stored
end

local MENU_ENTRIES={
	{kind="title",text=A.displayName()},
	{kind="button",text="Match history",run=function()A.toggleWindow()end},
	{kind="button",text="Players",players=true,run=function()A.toggleNotes()end},
	{kind="button",text="Stats",run=function()A.showWindowState({body="stats",view="ask"})end},
	{kind="divider"},
	{kind="button",text="Settings",run=function()A.toggleSettings()end},
	{kind="divider"},
	{kind="button",text="Reset button position",run=function()A.resetMinimapButton()end},
	{
		kind="button",
		text="Hide this button",
		run=function()
			A.setMinimapButton(false)
			A.say("minimap button hidden. /pvph minimap shows it again")
		end,
	},
}

local function clickable()
	local n=0
	for i=1,#MENU_ENTRIES do
		if MENU_ENTRIES[i].kind=="button"then
			n=n+1
		end
	end
	return n
end

local function playersMet()
	local ok,view=pcall(A.playersView,{})
	if not ok or type(view)~="table"or type(view.strip)~="table"then
		return nil
	end
	local count=view.strip.players
	if type(count)~="number"then
		return nil
	end
	return count
end

function A.minimapMenuEntries()
	local players=playersMet()
	local entries={}
	for i=1,#MENU_ENTRIES do
		local entry=MENU_ENTRIES[i]
		if entry.players and players~=nil then
			entries[i]={kind=entry.kind,text=entry.text,run=entry.run,count=A.groupedCount(players)}
		else
			entries[i]=entry
		end
	end
	A.trace("minimap/players",{n=clickable(),players=players},"ui")
	return entries
end

function A.minimapMenuFallback()
	if not A.openSettings()then
		A.say("no menu, and "..A.settingsRefused()..". /pvph opens the window")
	end
end

local function headlineOf(record)
	local ok,lines,_,_,heads=pcall(A.detailLines,record)
	if not ok or type(lines)~="table"or type(heads)~="table"then
		return nil
	end
	for i=1,#lines do
		local head=heads[i]
		if type(head)=="table"and head.kind=="headline"then
			return head
		end
	end
	return nil
end

local heldNewest=nil

local function newestMatch(character)
	local recorder=A.barRecorder(character)
	local mark=A.storeMark()
	local held=heldNewest
	if held and held.recorder==recorder and A.storeMarkSame(held.mark,mark)then
		return held.record
	end
	local record=A.lastMatch(nil,nil,recorder,nil,true)
	heldNewest={mark=mark,recorder=recorder,record=record}
	return record
end

local MAX_LINES=9

local SLOT_FLOOR=20

local SLOT_WORDS={"morning","afternoon","early evening","evening","late evening","late night"}

local heldSlot=nil

local heldSession=nil

local heldFigures={}

local function heldFigure(name,compute,a,b)
	local db=A.db()
	local mark=A.storeMark()
	local left=db and type(db.incomplete)=="table"and#db.incomplete or 0
	local day=A.dayKey(A.stamp())
	local since=A.weekStartEpoch()
	local key=name.."|"..tostring(a).."|"..tostring(b)
	local held=heldFigures[key]
	if held and A.storeMarkSame(held.mark,mark)and held.left==left and held.day==day
		and held.since==since then
		return held.value
	end
	local value=compute(a,b)
	heldFigures[key]={mark=mark,left=left,day=day,since=since,value=value}
	return value
end

local function newestSession()
	if type(A.newestSession)~="function"then
		return nil
	end
	local mark=A.storeMark()
	local held=heldSession
	if held and A.storeMarkSame(held.mark,mark)then
		return held.session
	end
	local _,session=A.newestSession()
	heldSession={mark=mark,session=session}
	return session
end

local function bestSlot(recorder)
	local mark=A.storeMark()
	local held=heldSlot
	if held and held.recorder==recorder and A.storeMarkSame(held.mark,mark)then
		return held.slot
	end
	local cells={}
	for i=1,#SLOT_WORDS do
		cells[i]={won=0,decided=0}
	end
	for _,record in ipairs(mark.matches or{})do
		if type(record)=="table"and A.recordedBy(record,recorder)then
			local outcome,_,derived=A.recordVerdict(record)
			local _,block=A.heatCell(A.recordEpoch(record))
			if outcome~=nil and block~=nil and cells[block]then
				local cell=cells[block]
				cell.decided=cell.decided+1
				if outcome=="win"and not A.recordLevel(record,outcome,derived)then
					cell.won=cell.won+1
				end
			end
		end
	end
	local slot=nil
	for i,cell in ipairs(cells)do
		if cell.decided>=SLOT_FLOOR then
			local rate=cell.won/cell.decided
			if slot==nil or rate>slot.rate then
				slot={word=SLOT_WORDS[i],rate=rate,decided=cell.decided}
			end
		end
	end
	heldSlot={mark=mark,recorder=recorder,slot=slot}
	return slot
end

local function pair(left,right,leftColor,rightColor)
	return{left=left,right=right,leftColor=leftColor,rightColor=rightColor}
end

local function tone(name)
	local r,g,b=A.color(name)
	return{r,g,b}
end

function A.minimapTooltip()
	local accent,dim,dimmer,text=tone("accent"),tone("dim"),tone("dimmer"),tone("text")
	local hint=pair("Click: match history "..A.HEAD_DOT.." Right click: menu",nil,dimmer)
	local lines={}

	local character=A.barCharacter()
	local newest=character~=nil and newestMatch(character)or nil
	if newest==nil or newest.format==nil then
		lines[1]=hint
		return lines,{state="empty"}
	end
	local recorder=A.barRecorder(character)

	local format=newest.format
	local meta={format=format,id=newest.id}

	local figures=A.todayFigures(format,character)or{}
	if figures.rating~=nil or figures.change~=nil then
		local parts={}
		if figures.rating~=nil then
			local rr,rg,rb=A.ratingTint(format,figures.rating)
			parts[#parts+1]=A.channelEscape(rr,rg,rb)..tostring(figures.rating).."|r"
			meta.ratingFigure=figures.rating
		end
		if figures.change~=nil then
			parts[#parts+1]=A.colorEscape(figures.changeTone or"dim")..figures.change.." today|r"
			meta.today=figures.change
		end
		lines[#lines+1]=pair("Rating",table.concat(parts," "),dim,text)
	end

	if figures.record~=nil then
		lines[#lines+1]=pair("Today",figures.record,dim,tone(figures.recordTone or"dim"))
		meta.record=figures.record
	end

	local now=time()
	do
		local session=newestSession()
		local recap=session and type(A.sessionRecap)=="function"and A.sessionRecap(session,nil,recorder)or nil
		local held=recap and recap.record or nil
		if held==nil and session then
			local row={decided=0,wins=0,draws=0}
			for _,entry in ipairs(session.entries or{})do
				local record=entry.kind~="incomplete"and entry.subject or nil
				if type(record)=="table"and A.recordedBy(record,recorder)then
					A.tallyVerdict(row,record)
				end
			end
			held={wins=row.wins,losses=row.decided-row.wins-row.draws,draws=row.draws}
		end
		if session and held and held.wins+held.losses+held.draws>0 then
			local words=A.sessionRecapRecordText and A.sessionRecapRecordText(held)
				or("%d-%d"):format(held.wins,held.losses)
			local start=session.startEpoch or session.startStamp
			local clock=start and A.clockWords(start)or nil
			if clock then
				words=words..A.colorEscape("dim").." since "..clock.."|r"
			end
			local tint=held.wins>held.losses and"win"or held.wins<held.losses and"loss"or"text"
			local forms=type(A.sessionDayForms)=="function"
				and A.sessionDayForms(session.startStamp or session.endStamp,now)or nil
			local label=forms and forms[math.min(2,#forms)]or nil
			if label==nil or(label=="Today"and figures.record~=nil)then
				label="Session"
			end
			lines[#lines+1]=pair(label,words,dim,tone(tint))
			meta.sessionDay=label
			meta.tonight=("%d-%d-%d"):format(held.wins,held.losses,held.draws)
		end
	end

	if type(A.currentStreak)=="function"then
		local run=heldFigure("streak",A.currentStreak,format,recorder)
		if run then
			lines[#lines+1]=pair("Streak",run.word,dim,tone(run.result))
			meta.streak=run.word
		end
	end

	if type(A.tierDistance)=="function"and figures.rating~=nil then
		local distance,why=A.tierDistance(format,figures.rating)
		if distance then
			lines[#lines+1]=pair("Next tier",("%d below %s"):format(distance.points,distance.tier),dim,accent)
			meta.nextTier=distance.points
		else
			meta.nextTier=why
		end
	end

	if type(A.goalProgress)=="function"and type(A.weekGoal)=="function"then
		local goal=A.goalProgress(recorder,heldFigure("weekGoal",A.weekGoal,recorder))
		if goal then
			local parts,met={},true
			for _,held in ipairs(goal.lines)do
				parts[#parts+1]=held.text
				met=met and held.met
			end
			lines[#lines+1]=pair("Week",table.concat(parts,", "),dim,tone(met and"win"or"accent"))
			meta.goal=goal.ring
		end
	end

	local block={pair(" ")}
	local clock,lastDay=A.clockDayWords(newest.openedAt or newest.completedAt,now)
	meta.lastDay=lastDay
	if clock~=nil then
		block[#block+1]=pair("Last match",clock,dim,dim)
	else
		block[#block+1]=pair("Last match",nil,dim)
	end

	local head=headlineOf(newest)
	local result,side=nil,nil
	if head~=nil then
		local shown=A.matchVerdict(newest)
		local verdict=shown and shown.words or nil
		if verdict~=nil and head.mark~=nil then
			verdict=verdict.." "..A.colorEscape("dim")..head.mark.."|r"
		end
		local resultColor,deltaColor=tone(head.resultTone or"text"),tone(head.deltaTone or"text")
		if verdict~=nil then
			result=pair(verdict,head.delta,resultColor,deltaColor)
		elseif head.delta~=nil then
			result=pair(head.delta,nil,deltaColor)
		end

		local word=A.factionWord(head.faction)
		if word~=nil then
			side=pair(word,head.place,tone(A.factionTone(head.faction)),text)
			side.faction=head.faction
		elseif head.place~=nil then
			side=pair(head.place,nil,text)
		end
	end

	local tail={}
	tail[#tail+1]=result
	tail[#tail+1]=side
	local room=MAX_LINES-(#lines+2)
	for i=1,math.min(#tail,math.max(0,room))do
		block[#block+1]=tail[i]
		meta.faction=tail[i].faction or meta.faction
	end
	for _,held in ipairs(block)do
		lines[#lines+1]=held
	end

	lines[#lines+1]=pair(" ")
	lines[#lines+1]=hint
	local slot=bestSlot(recorder)
	if slot then
		lines[#lines+1]=pair(("You win %d%% of %s matches"):format(A.percentPoints(slot.rate),slot.word),nil,dimmer)
		meta.slot=slot.word
	end
	return lines,meta
end

function A.minimapTooltipLines()
	local lines,meta=A.minimapTooltip()
	if meta.state=="empty"then
		A.trace("minimap/figures",{state="empty"},"ui")
		return lines
	end
	A.trace("minimap/figures",{
		format=meta.format,
		ratingFigure=meta.ratingFigure,
		today=meta.today,
		record=meta.record,
		id=meta.id,
		faction=meta.faction,
		streak=meta.streak,
		nextTier=meta.nextTier,
		goal=meta.goal,
		tonight=meta.tonight,
		sessionDay=meta.sessionDay,
		lastDay=meta.lastDay,
		slot=meta.slot,
	},"ui")
	return lines,{right=A.formatLabel(meta.format),rightColor="dim"}
end

A.on("PLAYER_LOGIN",function()
	local ok,placed=pcall(A.applyMinimapState)
	if not ok then
		A.noteError(placed,"minimap-login")
	elseif not placed then
		A.trace("minimap",{state="unbuilt",reason="login"},"ui")
	end
end)
