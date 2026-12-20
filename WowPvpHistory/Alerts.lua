-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local SETTLE_SECONDS=1

local announced
local token=0

local announcedChat=false
local announcedBanner=false

local reported=false

function A.alertsEnabled()
	local db=A.db()
	if not db then
		return false
	end
	return type(db.ui)~="table"or db.ui.alerts~=false
end

function A.setAlerts(enabled)
	local db=A.db()
	if not db then
		return false
	end
	db.ui=db.ui or{}
	if enabled==false then
		db.ui.alerts=false
	else
		db.ui.alerts=nil
	end

	if A.notifyAlertsSetting then
		A.notifyAlertsSetting()
	end
	return true
end

function A.postGameEnabled()
	local db=A.db()
	if not db then
		return false
	end
	return type(db.ui)~="table"or db.ui.postGame~=false
end

function A.setPostGame(enabled)
	local db=A.db()
	if not db then
		return false
	end
	db.ui=db.ui or{}
	if enabled==false then
		db.ui.postGame=false
	else
		db.ui.postGame=nil
	end

	if A.notifyPostGameSetting then
		A.notifyPostGameSetting()
	end
	return true
end

function A.openAfterMatchEnabled()
	local db=A.db()
	if not db then
		return false
	end
	return type(db.ui)~="table"or db.ui.openAfterMatch~=false
end

function A.setOpenAfterMatch(enabled)
	local db=A.db()
	if not db then
		return false
	end
	db.ui=db.ui or{}
	if enabled==false then
		db.ui.openAfterMatch=false
	else
		db.ui.openAfterMatch=nil
	end

	if A.notifyOpenAfterMatchSetting then
		A.notifyOpenAfterMatchSetting()
	end
	return true
end

local NUDGE_MIN,NUDGE_MAX=2,10

function A.lossNudge()
	local db=A.db()
	if not db or type(db.ui)~="table"then
		return nil
	end
	local held=db.ui.lossNudge
	if type(held)~="number"or held~=math.floor(held)or held<NUDGE_MIN or held>NUDGE_MAX then
		return nil
	end
	return held
end

function A.lossNudgeRange()
	return NUDGE_MIN,NUDGE_MAX,1
end

function A.setLossNudge(value)
	local db=A.db()
	if not db then
		return false
	end
	if value~=nil and(type(value)~="number"or value~=math.floor(value)
		or value<NUDGE_MIN or value>NUDGE_MAX)
	then
		return false
	end
	db.ui=db.ui or{}
	db.ui.lossNudge=value
	if A.notifyLossNudgeSetting then
		A.notifyLossNudgeSetting()
	end
	return true
end

function A.lossNudgeChoice()
	local held=A.lossNudge()
	return held and tostring(held)or"off"
end

function A.setLossNudgeChoice(value)
	if value=="off"then
		return A.setLossNudge(nil)
	end
	return A.setLossNudge(tonumber(value))
end

function A.streakClause(streak)
	if type(streak)~="table"or type(streak.count)~="number"or streak.count<2 then
		return nil
	end
	if streak.result=="loss"then
		return("%d losses in a row"):format(streak.count)
	end
	return streak.word
end

function A.nudgeLine(streak)
	local at=A.lossNudge()
	if at==nil or type(streak)~="table"or streak.result~="loss"or type(streak.count)~="number"then
		return nil,nil
	end
	if streak.count==at then
		return("%d in a row. A break is a setting away."):format(at),"said"
	end
	if streak.count>at then
		return nil,"repeat"
	end
	return nil,nil
end

function A.reportLossNudge(word)
	if word==nil then
		local held=A.lossNudge()
		A.say(held and("the line after %d losses in a row is on"):format(held)
			or"the line after losses in a row is off")
		return
	end
	if word=="off"then
		if not A.setLossNudge(nil)then
			A.say("no database, so the setting could not be stored")
			return
		end
		A.say("the line after losses in a row is off")
		return
	end
	local figure=word:match("^%d+$")and tonumber(word)or nil
	if figure==nil or figure~=math.floor(figure)or figure<NUDGE_MIN or figure>NUDGE_MAX then
		A.say(("unknown nudge figure %q. %d to %d, or off"):format(word,NUDGE_MIN,NUDGE_MAX))
		return
	end
	if not A.setLossNudge(figure)then
		A.say("no database, so the setting could not be stored")
		return
	end
	A.say(("the line after %d losses in a row is on"):format(figure))
end

function A.groupNotesEnabled()
	local db=A.db()
	if not db then
		return false
	end
	return type(db.ui)~="table"or db.ui.groupNotes~=false
end

function A.setGroupNotes(enabled)
	local db=A.db()
	if not db then
		return false
	end
	db.ui=db.ui or{}
	if enabled==false then
		db.ui.groupNotes=false
	else
		db.ui.groupNotes=nil
	end

	if A.notifyGroupNotesSetting then
		A.notifyGroupNotesSetting()
	end
	return true
end

function A.groupNotesAvailable()
	return A.alertsEnabled()
end

local function contained(fn)
	local ok,err=pcall(fn)
	if ok then
		return
	end

	A.noteError(err,"alert")

	if not reported then
		reported=true
		A.say("the group and match alerts stopped: "..tostring(err)
			..". /pvph alert off silences them")
	end
end

local function traceAlert(reason,n,restriction,noted,found)
	A.trace("alert",{reason=reason,n=n,restriction=restriction,noted=noted,
		found=found})
end

function A.groupGuids()
	local count=A.guardedCall(GetNumGroupMembers)
	if not A.canRead(count)or type(count)~="number"or count<1 then
		return{},nil
	end
	local raid=A.guardedCall(IsInRaid)
	if type(raid)~="nil"and not A.canRead(raid)then
		return{},nil
	end

	local selfGuid=A.guardedCall(UnitGUID,"player")
	if not(type(selfGuid)=="string"and A.canRead(selfGuid))then
		selfGuid=nil
	end

	local prefix=(raid==true)and"raid"or"party"

	local guids={}
	for i=1,count do
		local guid=A.guardedCall(UnitGUID,prefix..i)
		if type(guid)=="string"and A.canRead(guid)and guid~=selfGuid then
			guids[#guids+1]=guid
		end
	end

	return guids,selfGuid
end

local function signature(guids)
	local sorted={}
	for i=1,#guids do
		sorted[i]=guids[i]
	end
	table.sort(sorted)
	return table.concat(sorted,"|")
end

local function surfaces()
	local banner=type(A.announceEnabled)=="function"and type(A.announceGroupRoster)=="function"
		and(A.announceEnabled()or(type(A.soundEnabled)=="function"and A.soundEnabled("badArrival")))
	return A.alertsEnabled(),banner
end

local function stillDue(sig)
	local chat,banner=surfaces()
	local same=sig==announced
	return chat and not(same and announcedChat),banner and not(same and announcedBanner)
end

local function forget()
	announced=nil
	announcedChat,announcedBanner=false,false
	if type(A.announceGroupLeft)=="function"then
		A.announceGroupLeft()
	end
end

local function heldOff()
	local chatOn,bannerOn=surfaces()
	if not(chatOn or bannerOn)then
		traceAlert("switch")
		return true
	end
	local suppressed,reading=A.pvpRestricted()
	if suppressed then
		traceAlert("restriction",nil,reading)
		return true
	end
	if A.inPvpInstance()then
		traceAlert("instance")
		return true
	end
	return false
end

local function announce()
	if heldOff()then
		return
	end

	local guids,selfGuid=A.groupGuids()
	if#guids==0 then
		forget()
		traceAlert("no-group",0)
		return
	end

	local sig=signature(guids)
	local chatDue,bannerDue=stillDue(sig)
	if not(chatDue or bannerDue)then
		traceAlert("unchanged",#guids)
		return
	end
	if sig~=announced then
		announced=sig
		announcedChat,announcedBanner=false,false
	end

	local known,noted
	if chatDue then
		announcedChat=true
		local withNotes=A.groupNotesEnabled()
		known,noted=A.sayGroupLines(guids,selfGuid,withNotes)
		noted=withNotes and noted or nil
	else
		known=A.knownPlayers(guids,selfGuid)
	end

	if bannerDue then
		announcedBanner=true
		A.announceGroupRoster(guids,selfGuid)
	end

	traceAlert("announced",#guids,nil,noted,known and known.found or 0)
end

local function sayNotes(guids,selfGuid)
	local noted=0
	contained(function()
		local found=A.authoredInGroup(guids,selfGuid)
		noted=#found
		for _,written in ipairs(A.authoredGroupLines(found))do
			A.say(written)
		end
	end)
	return noted
end

function A.sayGroupLines(guids,selfGuid,withNotes)
	local known=A.knownPlayers(guids,selfGuid)
	local line=A.knownLine(known,"group")
	if line then
		A.say(line)
	end

	local noted=withNotes and sayNotes(guids,selfGuid)or 0
	return known,noted,line~=nil
end

local function schedule()
	token=token+1
	local mine=token

	local after=C_Timer and C_Timer.After
	if type(after)~="function"then
		announce()
		return
	end

	pcall(after,SETTLE_SECONDS,function()
		if mine~=token then
			return
		end
		contained(announce)
	end)
end

local function onRoster()
	if heldOff()then
		return
	end

	local guids=A.groupGuids()
	if#guids==0 then
		forget()
		traceAlert("no-group",0)
		return
	end

	local chatDue,bannerDue=stillDue(signature(guids))
	if not(chatDue or bannerDue)then
		traceAlert("unchanged",#guids)
		return
	end

	A.trace("alert",{reason="scheduled",n=#guids,source="roster"})
	schedule()
end

A.on("GROUP_ROSTER_UPDATE",function()
	contained(onRoster)
end)

function A.alertGatesGroup(rows,selfName,selfQualified,nameIndex)
	if not A.alertsEnabled()then
		A.trace("alert",{source="gates",reason="switch"})
		return false
	end

	local said=false
	contained(function()
		local withNotes=A.groupNotesEnabled()
		local known,resolved,noted,printed=A.sayGatesLines(rows,selfName,selfQualified,nameIndex,
			withNotes)
		if not known then
			A.trace("alert",{source="gates",reason=resolved,
				n=type(rows)=="table"and#rows or nil})
			return
		end
		said=printed==true
		A.trace("alert",{source="gates",reason="announced",n=known.offered,
			found=known.found,noted=withNotes and noted or nil})
	end)
	return said
end

function A.sayGatesLines(rows,selfName,selfQualified,nameIndex,withNotes)
	local known,resolved=A.knownOnOwnSide(rows,selfName,selfQualified,nameIndex)
	if not known then
		return nil,resolved
	end

	local line=A.knownLine(known,"group")
	if line then
		A.say(line)
	end

	local noted=withNotes and sayNotes(resolved,nil)or 0
	return known,resolved,noted,line~=nil
end

function A.matchKnownClause(record)
	if not(A.alertsEnabled()and type(record)=="table")then
		return nil
	end

	local participants=record.participants
	if type(participants)~="table"then
		return nil
	end

	local guids={}
	for guid in pairs(participants)do
		if type(guid)=="string"then
			guids[#guids+1]=guid
		end
	end

	local known=A.knownPlayers(guids,record.character)
	if(known.offered or 0)==0 then
		return nil
	end
	local found=known.found or 0
	return(", %d met before"):format(found),found
end

function A.afterMatchBestsLine(record,bestsSet)
	local bestLine=A.newBestLine(bestsSet)
	local ok,set,kinds=pcall(A.newMilestones,record)
	if not ok then
		A.noteError(set,"harvest.milestones")
		return bestLine,nil
	end
	local milestoneLine=A.milestoneLine(set)
	if bestLine and milestoneLine then
		return bestLine.."; "..milestoneLine,kinds
	end
	return bestLine or milestoneLine,kinds
end

function A.matchLinkLine(record)
	if type(record)~="table"or type(record.id)~="number"or not A.linksAvailable()then
		return nil
	end
	local id=record.id
	return("%s %s to rate and note players"):format(A.matchLink(id,"Open match #"..A.matchIdText(id)),
		A.rosterLink(id,"Rate players"))
end

local pendingId
local waitedOn

local function traceAfterMatch(state,id,reason,source)
	A.trace("after-match",{state=state,id=id,reason=reason,source=source},"capture")
end

function A.afterMatchHeld(source,waited)
	if A.inPvpInstance()then
		return"instance"
	end
	if A.inCombatLockdown()then
		return"combat"
	end
	if source=="PLAYER_REGEN_ENABLED"and(waited=="instance"or waited=="loading")then
		return"loading"
	end
	return nil
end

local function attempt(source)
	local id=pendingId
	if id==nil then
		return nil
	end
	if not A.openAfterMatchEnabled()then
		pendingId,waitedOn=nil,nil
		traceAfterMatch("off",id,nil,source)
		return"off"
	end

	local held=A.afterMatchHeld(source,waitedOn)
	if held then
		if waitedOn~=held then
			waitedOn=held
			traceAfterMatch("waiting",id,held)
		end
		return"waiting"
	end

	pendingId,waitedOn=nil,nil
	local _,outcome=A.raiseMatchWindow("match",id,"aftermatch")
	traceAfterMatch(outcome or"refused",id,outcome==nil and"no-outcome"or nil,source)
	return outcome
end

function A.holdAfterMatch(id)
	if type(id)~="number"then
		return nil
	end
	if pendingId~=nil and pendingId~=id then
		traceAfterMatch("dropped",pendingId,"newer-store")
	end
	pendingId,waitedOn=id,nil
	traceAfterMatch("pending",id)
	return attempt("store")
end

function A.afterMatchPending()
	return pendingId
end

function A.dropAfterMatch()
	local id=pendingId
	pendingId,waitedOn=nil,nil
	if id~=nil then
		traceAfterMatch("dropped",id,"replaced")
	end
	return id~=nil
end

function A.reportAfterMatch(word)
	if word=="on"or word=="off"then
		local wanted=word=="on"
		if not A.setOpenAfterMatch(wanted)then
			A.say("no database, so the setting could not be stored")
			return
		end
		A.say("the window after a match "..(wanted and"on"or"off"))
		return
	end

	if word then
		A.say(("unknown aftermatch command %q. on or off"):format(word))
		return
	end

	local state=A.openAfterMatchEnabled()and"on"or"off"
	if pendingId~=nil then
		A.say(("the window after a match %s, match #%s pending")
			:format(state,A.matchIdText(pendingId)))
	else
		A.say(("the window after a match %s, nothing pending"):format(state))
	end
end

local function onLift(event)
	if pendingId==nil then
		A.trace("after-match",{state="lift",source=event,reason="nothing-pending"},"capture")
		return
	end
	A.trace("after-match",{state="lift",source=event,id=pendingId},"capture")
	local ok,err=pcall(attempt,event)
	if not ok then
		A.noteError(err,"after-match")
	end
end

A.on("PLAYER_ENTERING_WORLD",onLift)
A.on("PLAYER_REGEN_ENABLED",onLift)
