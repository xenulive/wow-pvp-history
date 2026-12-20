-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local ADDON,A=...

local NO_SEASON=0

A.SEASON_LABEL_MAX=40

local function readableNumber(value)
	if not A.canRead(value)or type(value)~="number"then
		return nil
	end
	return value
end

function A.arenaSeasonNow()
	return readableNumber(A.guardedCall(GetCurrentArenaSeason))
end

function A.displaySeasonNow()
	return readableNumber(A.pvpCall("GetUIDisplaySeason"))
end

local function seasonPair()
	return A.seasonPairOf(A.arenaSeasonNow(),A.displaySeasonNow())
end

function A.seasonNow()
	local _,display=seasonPair()
	return display
end

function A.gameSeasonNow()
	return(seasonPair())
end

function A.seasonPairNow()
	return seasonPair()
end

local heldPair=nil

local function seasonPairHeld()
	if heldPair==nil then
		local game,display=seasonPair()
		if game==nil then
			return nil,nil
		end
		heldPair={game,display}
	end
	return heldPair[1],heldPair[2]
end

function A.seasonPairOf(game,display)
	if game==nil or game==NO_SEASON or display==nil or display<=NO_SEASON then
		return nil,nil
	end
	return game,display
end

local function store(create,db)
	db=db or A.db()
	if not db then
		return nil
	end
	if type(db.seasons)~="table"then
		if not create then
			return nil
		end
		db.seasons={}
	end
	return db.seasons
end

local function stampOf(text)
	if type(text)~="string"then
		return nil
	end
	local trimmed=text:match("^%s*(.-)%s*$")
	local year,month,day=trimmed:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)")
	year,month,day=tonumber(year),tonumber(month),tonumber(day)
	if year==nil or month<1 or month>12 or day<1 then
		return nil
	end
	local leap=(year%4==0 and year%100~=0)or year%400==0
	local length=({31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31})[month]
	if day>length then
		return nil
	end
	if trimmed:match("^%d%d%d%d%-%d%d%-%d%d$")then
		return trimmed.." 00:00:00"
	end
	local hour,minute,second=trimmed:match("^%d%d%d%d%-%d%d%-%d%d (%d%d):(%d%d):(%d%d)$")
	if hour~=nil then
		if tonumber(hour)>23 or tonumber(minute)>59 or tonumber(second)>59 then
			return nil
		end
		return trimmed
	end
	return nil
end

A.seasonStamp=stampOf

local function byStart(a,b)
	return tostring(a.startedAt)<tostring(b.startedAt)
end

function A.seasonBoundaries()
	return store(false)or{}
end

function A.seasonEntry(number)
	if type(number)~="number"then
		return nil
	end
	local list=store(false)
	if not list then
		return nil
	end
	for i=#list,1,-1 do
		if list[i].season==number then
			return list[i]
		end
	end
	return nil
end

local function openEntry(list)
	for i=#list,1,-1 do
		if list[i].endedAt==nil then
			return list[i]
		end
	end
	return nil
end

function A.seasonNewest()
	local list=store(false)
	if not(list and#list>0)then
		return nil
	end
	return list[#list].season
end

function A.seasonAt(stamp)
	if type(stamp)~="string"then
		return nil
	end
	local list=store(false)
	if not list then
		return nil
	end
	for i=#list,1,-1 do
		local entry=list[i]
		local from,to=entry.startedAt,entry.endedAt
		if type(from)=="string"and stamp>=from then
			if to==nil or stamp<to then
				return entry.season
			end
			return nil
		end
	end
	return nil
end

local function recordStamp(record)
	local stamp=record.completedAt
	if type(stamp)~="string"then
		stamp=record.openedAt
	end
	return stamp
end

function A.recordSeason(record)
	if type(record)~="table"then
		return nil
	end
	if type(record.season)=="number"then
		return record.season,"client"
	end
	local resolved=A.seasonAt(recordStamp(record))
	if resolved==nil then
		return nil
	end
	return resolved,"boundary"
end

function A.recordGameSeason(record)
	if type(record)~="table"or type(record.gameSeason)~="number"then
		return nil
	end
	return record.gameSeason,"client"
end

function A.recordInSeason(record,season)
	if type(record)~="table"or A.recordSeason(record)~=season then
		return false
	end
	if type(record.gameSeason)~="number"then
		return true
	end
	local game,display=seasonPairHeld()
	if display==nil or display~=season then
		return true
	end
	return record.gameSeason==game
end

function A.outsideGameSeason(record,display,game)
	if type(record)~="table"then
		return false
	end
	local stamp=recordStamp(record)
	if type(stamp)~="string"then
		return false
	end
	local list=store(false)or{}
	for i=#list,1,-1 do
		local entry=list[i]
		if type(entry)=="table"and entry.season==display and entry.gameSeason==game
			and type(entry.startedAt)=="string"then
			local to=type(entry.endedAt)=="string"and entry.endedAt or nil
			return stamp<entry.startedAt or(to~=nil and stamp>=to)
		end
	end
	return false
end

local function expansionOffset(list)
	local game,display=A.seasonPairNow()
	if game~=nil then
		return game-display
	end
	for i=#list,1,-1 do
		local held=list[i]
		if type(held)=="table"and type(held.gameSeason)=="number"and type(held.season)=="number"then
			return held.gameSeason-held.season
		end
	end
	return nil
end

local function traceTyped(n,reason)
	A.trace("season",{source="typed",n=type(n)=="number"and n or nil,reason=reason},"data")
end

local function refuseTyped(typed,n,token,text)
	if typed then
		traceTyped(n,token)
	end
	return nil,text
end

local generation=0

function A.seasonGeneration()
	return generation
end

function A.seasonOpen(number,when,source,game,db)
	local typed=source~="client"
	if type(number)~="number"or number~=math.floor(number)or number<=0
		or number==math.huge then
		return refuseTyped(typed,nil,"bad-number","a season is a whole number above zero")
	end
	local at=when==nil and A.stamp()or stampOf(when)
	if at==nil then
		return refuseTyped(typed,number,"bad-date","a date reads YYYY-MM-DD, or leave it out for now")
	end
	local list=store(true,db)
	if not list then
		return refuseTyped(typed,number,"no-database","no database")
	end
	local taken=false
	if type(game)=="number"then
		local newest=list[#list]
		taken=type(newest)=="table"and newest.gameSeason==nil and newest.season==number
		for i=1,#list do
			if list[i].gameSeason==game then
				taken=true
			end
		end
	else
		local offset=expansionOffset(list)
		for i=1,#list do
			local held=list[i]
			if held.season==number and(offset==nil or type(held.gameSeason)~="number"
				or held.gameSeason-held.season==offset)then
				taken=true
			end
		end
	end
	if taken then
		return refuseTyped(typed,number,"already-declared",("season %d is already declared"):format(number))
	end

	local entry={
		season=number,
		gameSeason=type(game)=="number"and game or nil,
		startedAt=at,
		source=(source=="client")and"client"or"manual",
	}
	list[#list+1]=entry
	table.sort(list,byStart)

	local index
	for i=1,#list do
		if list[i]==entry then
			index=i
			break
		end
	end

	local closed
	local before=list[index-1]
	if type(before)=="table"and before.endedAt==nil then
		before.endedAt=at
		closed=before.season
	end

	local after=list[index+1]
	if type(after)=="table"then
		entry.endedAt=after.startedAt
	end

	generation=generation+1
	if typed then
		traceTyped(number,"opened")
	end
	return entry,closed
end

function A.seasonClose(when)
	local at=when==nil and A.stamp()or stampOf(when)
	if at==nil then
		return refuseTyped(true,nil,"bad-date","a date reads YYYY-MM-DD, or leave it out for now")
	end
	local list=store(false)
	if not(list and#list>0)then
		return refuseTyped(true,nil,"nothing-declared","nothing is declared")
	end
	local open=openEntry(list)
	if not open then
		return refuseTyped(true,nil,"none-open","no season is open")
	end
	if at<tostring(open.startedAt)then
		return refuseTyped(true,open.season,"before-start",
			("season %d opened at %s, so it cannot end before that"):format(open.season,tostring(open.startedAt)))
	end
	open.endedAt=at
	generation=generation+1
	traceTyped(open.season,"closed")
	return open
end

function A.seasonSetLabel(number,text)
	local entry=A.seasonEntry(number)
	if not entry then
		return refuseTyped(true,number,"not-declared","that season is not declared")
	end
	if type(text)~="string"or text:match("^%s*$")then
		entry.label=nil
		generation=generation+1
		traceTyped(number,"unlabelled")
		return entry
	end
	local trimmed=text:match("^%s*(.-)%s*$")
	if#trimmed>A.SEASON_LABEL_MAX then
		return refuseTyped(true,number,"too-long",
			("a label is at most %d bytes and that one is %d"):format(A.SEASON_LABEL_MAX,#trimmed))
	end
	entry.label=trimmed
	generation=generation+1
	traceTyped(number,"labelled")
	return entry
end

local function removeAt(list,index)
	local entry=list[index]
	local prev=list[index-1]
	if type(entry)=="table"and type(prev)=="table"and prev.endedAt==entry.startedAt then
		prev.endedAt=entry.endedAt
	end
	table.remove(list,index)
end

function A.seasonForget(number)
	local list=store(false)
	if not list then
		return refuseTyped(true,number,"nothing-declared","nothing is declared")
	end
	for i=#list,1,-1 do
		if list[i].season==number then
			local entry=list[i]
			removeAt(list,i)
			generation=generation+1
			traceTyped(number,"forgot")
			return number,entry
		end
	end
	return refuseTyped(true,number,"not-declared","that season is not declared")
end

local function remember(db,season)
	local seen=db.seasonSeen
	db.seasonSeen=season
	if type(seen)~="number"then
		return nil
	end
	return seen
end

local function onSeasonState()
	local game,season=A.seasonPairNow()
	if season==nil then
		A.trace("season",{source="client",reason="no-answer"},"data")
		return
	end
	local db=A.savedDB()
	if not db then
		A.trace("season",{source="client",n=season,reason="no-database"},"data")
		return
	end

	local seenGame=type(db.gameSeasonSeen)=="number"and db.gameSeasonSeen or nil
	db.gameSeasonSeen=game
	local seen=remember(db,season)
	local changed
	if seenGame~=nil then
		changed=seenGame~=game
	else
		changed=seen~=nil and seen~=season
	end
	if seen==nil and seenGame==nil then
		A.trace("season",{source="client",n=season,game=game,reason="first-sighting"},"data")
		return
	end
	if not changed then
		return
	end

	local entry,closed=A.seasonOpen(season,nil,"client",game,db)
	if not entry then
		A.trace("season",{source="client",n=season,game=game,reason="open-refused"},"data")
		return
	end
	A.trace("season",{
		source="client",
		n=season,
		game=game,
		reason=closed and"closed-previous"or"opened",
	},"data")
end

A.on("ARENA_SEASON_WORLD_STATE",function()
	heldPair=nil
	local ok,err=pcall(onSeasonState)
	if not ok then
		A.noteError(err,"season")
	end
end)

A.on("PLAYER_ENTERING_WORLD",function()
	if heldPair then
		A.trace("season",{source="zone",game=heldPair[1],n=heldPair[2],reason="held-dropped"},"data")
	else
		A.trace("season",{source="zone",reason="nothing-held"},"data")
	end
	heldPair=nil
end)

local function forgetFabricated()
	local db=A.db()
	if not db or type(db.seasonSeen)=="number"then
		return
	end
	local list=db.seasons
	if type(list)~="table"or#list==0 then
		return
	end

	local dropped=0
	for i=#list,1,-1 do
		local entry=list[i]
		if type(entry)=="table"and entry.source=="client"then
			removeAt(list,i)
			dropped=dropped+1
		end
	end

	if dropped==0 then
		return
	end
	if#list==0 then
		db.seasons=nil
	end
	A.trace("season",{source="client",n=dropped,reason="dropped-fabricated"},"data")
	A.say(("dropped %d season %s the previous version recorded at a login rather than at a "):format(
			dropped,dropped==1 and"boundary"or"boundaries")
		.."season change. /pvph season start <n> <date> declares the real one")
end

A.forgetFabricated=forgetFabricated

function A.backfillGameSeason()
	local db=A.db()
	if not db or db.gameSeasonFilled then
		return
	end

	local game,display=A.seasonPairNow()
	if game==nil or display==nil then
		return
	end

	local list=db.matches
	if type(list)~="table"then
		db.gameSeasonFilled=true
		return
	end

	local pending=0
	for i=1,#list do
		local record=list[i]
		if type(record)=="table"and record.gameSeason==nil and type(record.season)=="number"then
			pending=pending+1
		end
	end
	if pending==0 then
		db.gameSeasonFilled=true
		return
	end

	local entry=A.seasonEntry(display)
	local from,to=nil,nil
	if type(entry)=="table"and(type(entry.gameSeason)~="number"or entry.gameSeason==game)then
		from=type(entry.startedAt)=="string"and entry.startedAt or nil
		to=type(entry.endedAt)=="string"and entry.endedAt or nil
	end
	if from==nil then
		A.trace("season",{reason="backfill-no-boundary",season=display,arena=game},"data")
		return
	end

	local filled,left=0,0
	for i=1,#list do
		local record=list[i]
		if type(record)=="table"and record.gameSeason==nil and type(record.season)=="number"then
			local stamp=recordStamp(record)
			local inside=type(stamp)=="string"and stamp>=from and(to==nil or stamp<to)
			if record.season==display and inside then
				record.gameSeason=game
				filled=filled+1
			else
				left=left+1
			end
		end
	end

	db.gameSeasonFilled=true

	A.trace("season",{
		reason="backfill-game-season",
		n=filled,
		left=left,
		arena=game,
		season=display,
	},"data")

	if filled>0 then
		A.say(("filled the game season on %d stored %s from the client's own reading of season %d")
			:format(filled,filled==1 and"match"or"matches",game))
	end
end

A.on("ADDON_LOADED",function(_,name)
	if name==ADDON then
		forgetFabricated()
		A.backfillGameSeason()
	end
end)

local RATED_INDEX={shuffle=7,blitz=9,arena2=1,arena3=2}

local RATED_ORDER={"shuffle","blitz","arena2","arena3"}

local WEEK=604800

function A.ratedIndex(format)
	return RATED_INDEX[format]
end

function A.ratedFormats()
	local out={}
	for i=1,#RATED_ORDER do
		out[i]=RATED_ORDER[i]
	end
	return out
end

function A.ratedCountersNow(format)
	local index=RATED_INDEX[format]
	if index==nil or type(GetPersonalRatedInfo)~="function"then
		return nil
	end
	local ok,_,_,_,seasonPlayed,seasonWon,weeklyPlayed,weeklyWon,_,_,_,_,
		roundsSeasonPlayed,roundsSeasonWon,roundsWeeklyPlayed,roundsWeeklyWon=
		pcall(GetPersonalRatedInfo,index)
	if not ok then
		return nil
	end
	local out={
		seasonPlayed=readableNumber(seasonPlayed),
		seasonWon=readableNumber(seasonWon),
		weeklyPlayed=readableNumber(weeklyPlayed),
		weeklyWon=readableNumber(weeklyWon),
	}
	if format=="shuffle"then
		out.roundsSeasonPlayed=readableNumber(roundsSeasonPlayed)
		out.roundsSeasonWon=readableNumber(roundsSeasonWon)
		out.roundsWeeklyPlayed=readableNumber(roundsWeeklyPlayed)
		out.roundsWeeklyWon=readableNumber(roundsWeeklyWon)
	end
	return out
end

function A.weekStartEpoch()
	local api=C_DateAndTime
	local reader=type(api)=="table"and api.GetSecondsUntilWeeklyReset or nil
	if type(reader)~="function"then
		return nil
	end
	local ok,seconds=pcall(reader)
	if not ok or not A.canRead(seconds)or type(seconds)~="number"or seconds<0 or seconds>WEEK then
		return nil
	end
	return time()+seconds-WEEK
end

A.GOAL_MAX=50

local function goalFigure(value)
	if type(value)~="number"or value~=value or value%1~=0 or value<1 or value>A.GOAL_MAX then
		return nil
	end
	return value
end

function A.goalSet()
	local db=A.db()
	local ui=db and db.ui
	if type(ui)~="table"then
		return nil,nil
	end
	return goalFigure(ui.goalPlayed),goalFigure(ui.goalWon)
end

function A.setGoal(which,value)
	local db=A.db()
	if not db then
		return nil
	end
	local key=which=="won"and"goalWon"or"goalPlayed"
	local n=tonumber(value)
	if(value~=nil and n==nil)or(n~=nil and(n~=n or n~=math.floor(n)or n<0 or n>A.GOAL_MAX))then
		return nil,"out-of-range"
	end
	db.ui=type(db.ui)=="table"and db.ui or{}
	n=n~=nil and n>0 and n or nil
	local lowered
	if key=="goalWon"and n~=nil then
		local played=goalFigure(db.ui.goalPlayed)
		if played~=nil and n>played then
			return nil,"above-played"
		end
	elseif key=="goalPlayed"and n~=nil then
		local won=goalFigure(db.ui.goalWon)
		if won~=nil and won>n then
			db.ui.goalWon=n
			lowered="won-lowered"
		end
	end
	db.ui[key]=n
	if type(A.notifyGoalSetting)=="function"then
		A.notifyGoalSetting()
	end
	if type(A.refreshWindow)=="function"then
		pcall(A.refreshWindow)
	end
	return n,lowered
end

function A.goalRange()
	return 0,A.GOAL_MAX,1,0
end

local weekGoalWalk

function A.weekGoal(character)
	local since=A.weekStartEpoch()
	if since==nil then
		return nil,"no-week"
	end
	return A.paintHeld("weekGoal",weekGoalWalk,character,since)
end

weekGoalWalk=function(character,since)
	local db=A.db()
	if not(db and type(db.matches)=="table")then
		return nil,"no-store"
	end
	local played,won=0,0
	local matches=db.matches
	for i=1,#matches do
		local record=matches[i]
		if type(record)=="table"and record.rated==true and A.recordedBy(record,character)
			and A.recordSince(record,since)then
			played=played+1
			if A.recordVerdict(record)=="win"then
				won=won+1
			end
		end
	end
	return{played=played,won=won,since=since}
end

function A.goalResetDay()
	local since=A.weekStartEpoch()
	if since==nil then
		return nil
	end
	return date("%A",since+WEEK)
end

function A.goalProgress(character,count)
	local played,won=A.goalSet()
	if played==nil and won==nil then
		return nil
	end
	count=count or A.weekGoal(character)
	if count==nil then
		return nil
	end
	local lines={}
	if played~=nil then
		lines[#lines+1]={text=("played %d of %d"):format(count.played,played),
			share=math.min(1,count.played/played),met=count.played>=played}
	end
	if won~=nil then
		lines[#lines+1]={text=("won %d of %d"):format(count.won,won),
			share=math.min(1,count.won/won),met=count.won>=won}
	end
	local day=A.goalResetDay()
	return{lines=lines,reset=day and("resets "..day)or nil,
		ring=("%d/%d"):format(count.played,count.won)}
end

local lastWeekWalk

function A.lastWeek(character)
	local start=A.weekStartEpoch()
	if start==nil then
		return nil,"no-week"
	end
	return A.paintHeld("lastWeek",lastWeekWalk,character,start-WEEK,start)
end

local function weekReading(record)
	local participants=record.participants
	local row=type(participants)=="table"and type(record.character)=="string"
		and participants[record.character]or nil
	if type(row)~="table"or type(row.rating)~="number"or type(row.ratingChange)~="number"
		or row.rating==0 or A.ladderSilent(row)then
		return nil
	end
	return row.rating,row.rating+row.ratingChange
end

lastWeekWalk=function(character,from,to)
	local db=A.db()
	if not(db and type(db.matches)=="table")then
		return nil,"no-store"
	end
	local week={from=from,to=to,matches=0,rated={played=0,won=0},
		unrated={played=0,won=0},world={outings=0,kills=0,deaths=0},ratings={}}
	local ladders,order,refusals={},{},{}
	local matches=db.matches
	for i=1,#matches do
		local record=matches[i]
		local at=type(record)=="table"and A.recordedBy(record,character)and A.recordEpoch(record)or nil
		local format=at~=nil and at>=from and at<to and record.format or nil
		if format=="world"then
			week.matches=week.matches+1
			local world=week.world
			world.outings=world.outings+1
			world.kills=world.kills+(type(record.kills)=="number"and record.kills or 0)
			world.deaths=world.deaths+(type(record.deaths)=="number"and record.deaths or 0)
		elseif format~=nil and format~="duel"then
			week.matches=week.matches+1
			local side=record.rated==true and week.rated or week.unrated
			side.played=side.played+1
			if A.recordVerdict(record)=="win"then
				side.won=side.won+1
			end
			local before,after=nil,nil
			if record.rated==true then
				before,after=weekReading(record)
			end
			if before~=nil then
				refusals[format]=refusals[format]or A.ladderRefusals(format,nil,character)
			end
			if before~=nil and refusals[format][record]==nil then
				local ladder=ladders[format]
				if ladder==nil then
					ladder={readings=0}
					ladders[format]=ladder
					order[#order+1]=format
				end
				ladder.readings=ladder.readings+1
				if ladder.firstAt==nil or at<ladder.firstAt then
					ladder.firstAt,ladder.first=at,before
				end
				if ladder.lastAt==nil or at>=ladder.lastAt then
					ladder.lastAt,ladder.last=at,after
				end
			end
		end
	end
	for _,format in ipairs(order)do
		local ladder=ladders[format]
		if ladder.readings>=2 then
			week.ratings[#week.ratings+1]={format=format,change=ladder.last-ladder.first}
		end
	end
	return week
end

local function counted(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

local function playedText(side,word)
	return("%d %s, %d won"):format(side.played,word,side.won)
end

local function worldText(world)
	return("%s %s %s"):format(counted(world.outings,"outing"),counted(world.kills,"kill"),
		counted(world.deaths,"death"))
end

function A.lastWeekLines(week)
	local lines={}
	if week.rated.played>0 then
		lines[#lines+1]=playedText(week.rated,"rated")
	elseif week.unrated.played>0 then
		lines[#lines+1]=playedText(week.unrated,"unrated")
	end
	if week.world.outings>0 then
		lines[#lines+1]=worldText(week.world)
	end
	return lines
end

function A.lastWeekText(week)
	if week.matches==0 then
		return nil
	end
	local parts={}
	if week.rated.played>0 then
		parts[#parts+1]=playedText(week.rated,"rated")
	end
	for _,ladder in ipairs(week.ratings)do
		parts[#parts+1]=("%s %s"):format(A.formatLabel(ladder.format),A.signedText(ladder.change))
	end
	if week.unrated.played>0 then
		parts[#parts+1]=playedText(week.unrated,"unrated")
	end
	if week.world.outings>0 then
		parts[#parts+1]=worldText(week.world)
	end
	return"last week: "..table.concat(parts,", ")
end

function A.lastWeekRing(week)
	if week.matches==0 then
		return"-"
	end
	return("%d/%d"):format(week.rated.played,week.rated.won)
end

function A.lastWeekReadout()
	local guid=A.ownGuid()
	if guid==nil then
		return"last week cannot be counted: your character did not read"
	end
	local week,reason=A.lastWeek(guid)
	if week==nil then
		return reason=="no-week"and"last week cannot be counted: the client gives no weekly reset"
			or("last week cannot be counted (%s)"):format(tostring(reason))
	end
	return A.lastWeekText(week)or"last week: no match recorded"
end

function A.weekRecapEnabled()
	local db=A.db()
	return not(db and type(db.ui)=="table"and db.ui.weekRecap==false)
end

function A.setWeekRecap(enabled)
	local db=A.db()
	if not db then
		return false
	end
	db.ui=type(db.ui)=="table"and db.ui or{}
	if enabled==false then
		db.ui.weekRecap=false
	else
		db.ui.weekRecap=nil
	end
	if type(A.notifyWeekRecapSetting)=="function"then
		A.notifyWeekRecapSetting()
	end
	return true
end

function A.weekRecapLogin()
	local db=A.db()
	local guid=A.ownGuid()
	local start=A.weekStartEpoch()
	local reason,line,week
	if not db then
		reason="no-store"
	elseif not A.weekRecapEnabled()then
		reason="off"
	elseif start==nil then
		reason="no-week"
	elseif guid==nil then
		reason="no-character"
	else
		local seen=type(db.weekRecapSeen)=="table"and db.weekRecapSeen[guid]or nil
		if type(seen)=="number"and seen>start-WEEK/2 then
			reason="seen"
		else
			local why
			week,why=A.lastWeek(guid)
			line=week and A.lastWeekText(week)or nil
			if line==nil then
				reason=week and"empty"or why
			else
				db.weekRecapSeen=type(db.weekRecapSeen)=="table"and db.weekRecapSeen or{}
				db.weekRecapSeen[guid]=start
			end
		end
	end
	A.trace("weekrecap",{state=line and"printed"or"held",reason=reason,
		matches=week and week.matches or nil,weekRated=week and A.lastWeekRing(week)or nil,
		weekStart=start},"ui")
	return line,reason
end

local TIER_QUALITY={[0]=0,[1]=1,[6]=1,[2]=2,[7]=2,[3]=3,[8]=3,[4]=4,[5]=5}

local LADDER_STEPS=32

local heardRated=false

local ratedAsked,ratedWaiting=false,false

local ladders={}

local function tierNumber(info,key)
	return readableNumber(info[key])
end

local function tierInfo(lookup,tierID)
	local ok,info=pcall(lookup,tierID)
	if not ok then
		return nil,"threw"
	end
	if type(info)~="table"then
		return nil,"no-info"
	end
	local enum=info.pvpTierEnum
	if type(enum)=="nil"then
		return nil,"no-info"
	end
	if not A.canRead(enum)then
		return nil,"secret"
	end
	if type(enum)~="number"then
		return nil,"no-info"
	end
	return info
end

local function linkOf(info,key)
	local id=info[key]
	if type(id)=="nil"or not A.canRead(id)or type(id)~="number"or id<=0 then
		return nil
	end
	return id
end

local function walk(lookup,seed,key,seen)
	local out={}
	local info=seed
	for _=1,LADDER_STEPS do
		local nextID=linkOf(info,key)
		if nextID==nil then
			return out
		end
		if seen[nextID]then
			return nil,"loop"
		end
		local nextInfo,reason=tierInfo(lookup,nextID)
		if nextInfo==nil then
			if reason=="no-info"then
				return out
			end
			return nil,reason
		end
		seen[nextID]=true
		out[#out+1]=nextInfo
		info=nextInfo
	end
	return nil,"loop"
end

local function buildLadder(format)
	local index=A.ratedIndex(format)
	if index==nil then
		return nil,"unrated"
	end
	local pvp=C_PvP
	local lookup=type(pvp)=="table"and pvp.GetPvpTierInfo or nil
	if type(GetPersonalRatedInfo)~="function"or type(lookup)~="function"then
		return nil,"no-call"
	end
	local ok,_,_,_,_,_,_,_,_,_,seedID=pcall(GetPersonalRatedInfo,index)
	if not ok then
		return nil,"threw"
	end
	if type(seedID)=="nil"then
		return nil,"no-tier"
	end
	if not A.canRead(seedID)then
		return nil,"secret"
	end
	if type(seedID)~="number"then
		return nil,"no-tier"
	end
	local seed,reason=tierInfo(lookup,seedID)
	if seed==nil then
		return nil,reason
	end

	local seen={[seedID]=true}
	local below,belowReason=walk(lookup,seed,"descendTier",seen)
	if below==nil then
		return nil,belowReason
	end
	local above,aboveReason=walk(lookup,seed,"ascendTier",seen)
	if above==nil then
		return nil,aboveReason
	end

	local order={}
	for i=#below,1,-1 do
		order[#order+1]=below[i]
	end
	order[#order+1]=seed
	for i=1,#above do
		order[#order+1]=above[i]
	end

	local tiers={}
	for i=1,#order do
		local entry=i>1 and tierNumber(order[i-1],"ascendRating")or nil
		if i==1 then
			entry=0
		elseif entry==nil then
			return nil,"no-info"
		end
		local name=order[i].name
		if not A.canRead(name)or type(name)~="string"then
			name=nil
		end
		tiers[i]={enum=order[i].pvpTierEnum,entry=entry,name=name}
	end
	return{tiers=tiers}
end

local function ladderText(ladder)
	local parts={}
	for i=1,#ladder.tiers do
		parts[i]=ladder.tiers[i].enum..":"..ladder.tiers[i].entry
	end
	return table.concat(parts,",")
end

function A.ratingLadder(format)
	if not heardRated then
		return nil,"unheard"
	end
	local held=ladders[format]
	if held==nil then
		local ladder,reason=buildLadder(format)
		held=ladder or{reason=reason}
		ladders[format]=held
		A.trace("tiers",{
			format=format,
			ladder=ladder and ladderText(ladder)or nil,
			reason=reason,
		},"data")
	end
	if held.tiers==nil then
		return nil,held.reason
	end
	return held
end

local function tierAt(format,rating)
	if type(rating)~="number"then
		return nil,"no-rating"
	end
	local ladder,reason=A.ratingLadder(format)
	if ladder==nil then
		return nil,reason
	end
	for i=#ladder.tiers,1,-1 do
		if ladder.tiers[i].entry<=rating then
			return ladder.tiers[i],nil,ladder.tiers[i+1]
		end
	end
	return nil,"out-of-range"
end

local function component(value)
	if not A.canRead(value)or type(value)~="number"or value<0 or value>1 then
		return nil
	end
	return value
end

function A.ratingColour(format,rating)
	local tier,reason=tierAt(format,rating)
	if tier==nil then
		return nil,nil,reason
	end
	local enum=tier.enum
	local quality=enum~=nil and TIER_QUALITY[enum]or nil
	if quality==nil then
		return nil,nil,"out-of-range"
	end
	local item=C_Item
	local colour=type(item)=="table"and item.GetItemQualityColor or nil
	if type(colour)~="function"then
		return nil,nil,"no-call"
	end
	local ok,r,g,b=pcall(colour,quality)
	if not ok then
		return nil,nil,"threw"
	end
	r,g,b=component(r),component(g),component(b)
	if r==nil or g==nil or b==nil then
		return nil,nil,"no-colour"
	end
	return enum,A.channelEscape(r,g,b),nil,r,g,b
end

function A.ratingTierName(format,rating)
	local tier,reason=tierAt(format,rating)
	if tier==nil then
		return nil,reason
	end
	return A.tierWord(tier.enum,tier.name)
end

function A.ratingTierEnum(format,rating)
	local tier,reason=tierAt(format,rating)
	if tier==nil then
		return nil,reason
	end
	return tier.enum
end

function A.tierDistance(format,rating)
	local tier,why,above=tierAt(format,rating)
	if tier==nil then
		return nil,why=="no-rating"and why or"no-ladder",why
	end
	if above==nil then
		return nil,"top"
	end
	return{tier=A.tierWord(above.enum,above.name)or tostring(above.enum),points=above.entry-rating}
end

function A.tierWord(enum,raw)
	if type(enum)=="number"then
		local ok,word=pcall(rawget,_G,("PVP_RANK_%d_NAME"):format(enum))
		if ok and type(word)=="string"and word~=""then
			return word
		end
	end
	if type(raw)~="string"or raw==""then
		return nil,"no-name"
	end
	return raw:match(".* %- (.+)$")or raw
end

function A.tierRatingText(format,rating,fallback)
	local text=tostring(rating)
	local _,escape=A.ratingColour(format,rating)
	if escape then
		return escape..text.."|r"
	end
	if fallback then
		return A.colorEscape(fallback)..text.."|r"
	end
	return text
end

function A.ratedHeard()
	return heardRated
end

function A.ratingAsk()
	if heardRated or ratedAsked then
		return false
	end
	ratedAsked=true
	if type(RequestRatedInfo)~="function"then
		return false
	end
	ratedWaiting=true
	pcall(RequestRatedInfo)
	return true
end

function A.ratingTakeWaiting()
	local was=ratedWaiting
	ratedWaiting=false
	return was
end

function A.ratingTierLines()
	local lines={}
	lines[#lines+1]=("rated info: %s%s"):format(heardRated and"heard"or"not heard yet",
		ratedAsked and", asked by the window"or"")
	local formats=A.ratedFormats()
	for i=1,#formats do
		local format=formats[i]
		local ladder,reason=A.ratingLadder(format)
		if ladder==nil then
			lines[#lines+1]=("%s: no ladder (%s)"):format(A.formatLabel(format),tostring(reason))
		else
			lines[#lines+1]=("%s: %d tiers"):format(A.formatLabel(format),#ladder.tiers)
			for j=1,#ladder.tiers do
				local tier=ladder.tiers[j]
				lines[#lines+1]=("  %s   enum %d   from %d"):format(tier.name or"unnamed",
					tier.enum,tier.entry)
			end
		end
	end
	return lines
end

A.on("PVP_RATED_STATS_UPDATE",function()
	heardRated=true
	ladders={}
end)
