-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

function A.canary()
	local canary=WowPvpHistoryCanaryDB
	if type(canary)~="table"then
		return nil
	end
	return canary
end

function A.noteCanary()
	if A.sandboxed()or A.newerStore()then
		return nil
	end
	local db=A.db()
	if not db then
		return nil
	end

	local canary=A.canary()
	if not canary then
		canary={}
		WowPvpHistoryCanaryDB=canary
	end

	canary.matches=#db.matches
	canary.nextMatchId=type(db.nextMatchId)=="number"and db.nextMatchId or nil
	local ok,stamp=pcall(A.stamp)
	canary.at=ok and stamp or nil
	local okEpoch,epoch=pcall(time)
	canary.epoch=okEpoch and epoch or nil

	canary.constants,canary.constantsAt=nil,nil

	return canary
end

local PRUNE_LOG_BOUND=8

function A.notePrune(op,before)
	local db=A.db()
	if not db then
		return nil
	end

	local log=db.pruneLog
	if type(log)~="table"then
		log={}
		db.pruneLog=log
	end

	local ok,epoch=pcall(time)
	log[#log+1]={
		op=op,
		epoch=ok and epoch or nil,
		before=before,
		after=#db.matches,
	}
	while#log>PRUNE_LOG_BOUND do
		table.remove(log,1)
	end
	db.sizeSeen=nil

	return A.noteCanary()
end

local PRUNE_WORDS={
	fixture="generated-record run",
	["fixture-clear"]="generated-record clear",
	reset="reset",
	import="import",
	restore="restore",
	csv="CSV import",
	tidy="players-list tidy",
	room="move of older seasons out of the history",
	["import-add"]="import of older seasons",
}

local function pruneWord(op)
	return PRUNE_WORDS[op]or"deliberate change"
end

local FOUND={lost=true,short=true,rebuilt=true}

local function matchWord(n)
	return n==1 and"match"or"matches"
end

local LOSS_LOG_BOUND=8

function A.lossUnanswered()
	local canary=A.canary()
	local loss=canary and canary.unanswered
	return type(loss)=="table"and type(loss.matches)=="number"and loss or nil
end

local function recordLoss(db,state)
	local canary=A.canary()
	local seenId=canary and canary.nextMatchId
	if type(seenId)=="number"and type(db.nextMatchId)=="number"and db.nextMatchId<seenId then
		db.nextMatchId=seenId
	end
	if not state.told then
		local ok,epoch=pcall(time)
		db.lossLog=type(db.lossLog)=="table"and db.lossLog or{}
		db.lossLog[#db.lossLog+1]={epoch=ok and epoch or nil,matches=state.held}
		while#db.lossLog>LOSS_LOG_BOUND do
			table.remove(db.lossLog,1)
		end
	end

	canary=A.noteCanary()
	if not canary then
		return
	end
	canary.lost={matches=state.held,at=canary.at}
	local standing=A.lossUnanswered()
	if not standing or standing.matches<state.held then
		canary.unanswered={matches=state.held,nextMatchId=seenId,at=canary.at}
	end
	A.trace("loss",{state="recorded",reason=state.state,n=state.held},"data")
end

function A.answerLoss(how)
	local loss=A.lossUnanswered()
	if not loss then
		return false
	end
	A.canary().unanswered=nil
	A.trace("loss",{state="answered",reason=how,n=loss.matches},"data")
	return true
end

function A.canaryState()
	local db=A.savedDB()
	if not db then
		return{state="absent"}
	end

	local stored=#db.matches
	local canary=A.canary()
	local seen=canary and canary.matches
	local held=seen

	local stampedAt=canary and canary.epoch
	local via,undated
	local log=db.pruneLog
	local newest=type(log)=="table"and log[#log]or nil
	if type(seen)=="number"and type(newest)=="table"and type(newest.after)=="number"then
		if type(newest.epoch)~="number"then
			undated=true
		elseif type(stampedAt)~="number"or newest.epoch>stampedAt then
			held=newest.after
			via=newest.op
		end
	end

	local losses=db.lossLog
	local loss=type(losses)=="table"and losses[#losses]or nil
	local told=type(seen)=="number"and seen>0 and type(stampedAt)=="number"
		and type(loss)=="table"and type(loss.epoch)=="number"and loss.epoch>stampedAt
	if told then
		held,via,undated=seen,nil,nil
	end
	local nextSeen=canary and canary.nextMatchId
	local idsWentBack=type(nextSeen)=="number"and type(db.nextMatchId)=="number"
		and db.nextMatchId<nextSeen and via==nil

	local result={
		stored=stored,
		held=held,
		seen=seen,
		via=via,
		at=canary and canary.at,
		lost=canary and canary.lost,
		told=told,
	}

	if type(held)~="number"then
		result.state="absent"
	elseif told and stored>0 then
		result.state="rebuilt"
	elseif stored>=held and held>0 and idsWentBack then
		result.state=undated and"unknown"or"rebuilt"
	elseif stored>=held then
		result.state="agreeing"
	elseif undated then
		result.state="unknown"
	elseif stored==0 then
		result.state="lost"
	else
		result.state="short"
	end

	return result
end

function A.closeLossLines(lines)
	local restorable=A.backupLossLine()
	if restorable then
		lines[#lines+1]=restorable
		lines[#lines+1]="that copy is kept until then. /pvph lost accept lets it go and keeps the "
			.."history as it is now"
	else
		lines[#lines+1]="/pvph lost accept keeps the history as it is now and ends this line"
	end
	return lines
end

local function standingLossLines(loss)
	local db=A.savedDB()
	local stored=db and#db.matches or 0
	return A.closeLossLines({("a loss of %d %s is not answered yet, found %s. The stored history holds %d now")
		:format(loss.matches,matchWord(loss.matches),
			loss.at and tostring(loss.at)or"at a login whose clock did not answer",stored)})
end

function A.canaryLossLines(state)
	local lines={}

	if state.state=="rebuilt"then
		lines[#lines+1]=("the stored history was lost and built up again: it holds %d %s now, and "
			.."this character last saw %d before the loss"):format(state.stored,matchWord(state.stored),
			state.held)
		return A.closeLossLines(lines)
	end

	local held=("%d %s"):format(state.held,matchWord(state.held))
	local now=state.stored==0 and"empty"or("down to "..state.stored)
	if state.via then
		lines[#lines+1]=("the stored history is %s and held %s after the last %s")
			:format(now,held,pruneWord(state.via))
	else
		lines[#lines+1]=("the stored history is %s and this character last saw %s")
			:format(now,held)
	end

	if state.state=="short"then
		lines[#lines+1]="the saved-variables file loaded, holding fewer matches than this "
			.."character last saw. Nothing stored separates records removed on purpose from "
			.."records the client dropped"
		lines[#lines+1]="the previous save is still at WTF\\Account\\<id>\\SavedVariables\\"
			.."WowPvpHistory.lua.bak until the next clean exit writes over it"
	else
		lines[#lines+1]="the saved-variables file did not load. Its chunk exceeding the Lua "
			.."constant ceiling does this, and the client overwrites the file and its backup"
		lines[#lines+1]="check _retail_\\Logs\\FrameXML.log for a constant table overflow "
			.."line. Nothing is recoverable from in game"

		lines[#lines+1]="the client keeps one previous copy. WTF\\Account\\<id>\\"
			.."SavedVariables\\WowPvpHistory.lua.bak still holds it until the next clean exit "
			.."writes over it: exit now and copy that file out"
	end

	return A.closeLossLines(lines)
end

function A.canaryReading(state)
	if state.state=="absent"then
		return"none on this character yet, so a load failure here would not be caught"
	end

	local text
	if state.state=="agreeing"then
		text=("%d %s, agreeing"):format(state.held,matchWord(state.held))
		if state.at then
			text=text..(", stamped %s"):format(tostring(state.at))
		end
	elseif state.state=="short"then
		text=("%d %s held against %d stored, which is short rather than lost. The file loaded "
			.."and holds fewer matches than %s")
			:format(state.held,matchWord(state.held),state.stored,
				state.via and("the last "..pruneWord(state.via).." left")
					or"this character last saw")
	elseif state.state=="unknown"then
		text=("%d %s held against %d stored, beside a deliberate change to the history that "
			.."carries no time. Whether it came after this character's count cannot be told, so "
			.."neither a loss nor agreement is claimed")
			:format(state.held,matchWord(state.held),state.stored)
	elseif state.state=="rebuilt"then
		text=("%d %s last seen, and %d stored in a history built up again after a loss")
			:format(state.held,matchWord(state.held),state.stored)
	else
		text=("%d %s held against %d stored. THE HISTORY WAS LOST")
			:format(state.held,matchWord(state.held),state.stored)
	end

	if state.lost and not FOUND[state.state]then
		text=text..(". A loss of %d %s was recorded %s"):format(state.lost.matches,
			matchWord(state.lost.matches),
			state.lost.at and tostring(state.lost.at)or"at a login whose clock did not answer")
		if A.lossUnanswered()then
			text=text.." and is not answered yet"
		end
	end

	return text
end

function A.canaryLine(state)
	return"canary: "..A.canaryReading(state)..(A.lossUnanswered()and". /pvph lost says how to"or"")
end

function A.canaryWillAnnounce()
	return FOUND[A.canaryState().state]==true or A.lossUnanswered()~=nil
end

local announcedThisLogin=false

function A.canaryAnnouncedThisLogin()
	return announcedThisLogin
end

local function check()
	if A.newerStore()then
		A.trace("canary",{state="newer-store"})
		return
	end
	local state=A.canaryState()
	local found=FOUND[state.state]==true
	local standing=A.lossUnanswered()

	A.trace("canary",{
		state=state.state,
		n=state.stored,
		kept=state.seen,
		heldCount=state.via and state.held or nil,
		via=state.via,
	})

	announcedThisLogin=found or standing~=nil
	if announcedThisLogin then
		local lines=found and A.canaryLossLines(state)or standingLossLines(standing)
		for i=1,#lines do
			A.say(lines[i],"fault")
		end
	end

	if found then
		recordLoss(A.savedDB(),state)
	else
		A.noteCanary()
	end
end

A.on("PLAYER_LOGIN",check)

function A.reportLost(accept)
	local loss=A.lossUnanswered()
	if not loss then
		A.say("no loss of the stored history is recorded on this character"
			..(accept and", so there is nothing to accept"or""))
		return
	end
	if not accept then
		local lines=standingLossLines(loss)
		for i=1,#lines do
			A.say(lines[i])
		end
		return
	end
	A.answerLoss("accept")
	A.releaseLargerCopy(A.savedDB())
	A.say(("the loss of %d %s is accepted. The history stays as it is, and backups are written again")
		:format(loss.matches,matchWord(loss.matches)))
end
