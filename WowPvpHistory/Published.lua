-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONTRACT_VERSION=1

local function traced(call,state,reason)
	pcall(A.trace,"published",{call=call,state=state,reason=reason},"data")
end

local function summary(kind,record)
	return{
		kind=kind,
		id=record.id,
		format=record.format,
		label=type(record.map)=="table"and record.map.name or nil,
		openedEpoch=record.openedEpoch,
		completedEpoch=record.completedEpoch,
	}
end

local function matchAt(guid,epoch)
	if A.readableString(guid)==nil or type(epoch)~="number"or not A.canRead(epoch)then
		return nil,"args"
	end
	if A.sandboxed()then
		return nil,"sandbox"
	end
	local db=A.db()
	if type(db)~="table"or type(db.matches)~="table"then
		return nil,"store"
	end
	for i=1,#db.matches do
		local record=db.matches[i]
		if type(record)=="table"and record.character==guid and record.format~="duel"
			and not A.isFixtureRecord(record)
			and type(record.openedEpoch)=="number"and type(record.completedEpoch)=="number"
			and record.openedEpoch<=epoch and epoch<=record.completedEpoch then
			return summary(record.format=="world"and"world"or"match",record)
		end
	end
	return nil,"none"
end

local function openMatch(kind,id)
	if not A.canRead(kind)or(kind~="match"and kind~="world")or not A.canRead(id)then
		return false,"args"
	end
	local record=A.match(id)
	if type(record)~="table"then
		return false,"unknown"
	end
	if(record.format=="world")~=(kind=="world")then
		return false,"unknown"
	end
	local ok,_,outcome=pcall(A.raiseMatchWindow,"match",id,"deathhistory")
	if not ok or(outcome~="opened"and outcome~="raised")then
		return false,"refused"
	end
	return true
end

local function keyed(guid)
	if A.readableString(guid)==nil then
		return false
	end
	local read,usable=pcall(A.playerKey,guid)
	return read and usable==true
end

local function copiedTags(held)
	if type(held)~="table"then
		return nil
	end
	local out={}
	for i=1,#held do
		if type(held[i])=="string"then
			out[#out+1]=held[i]
		end
	end
	return out[1]~=nil and out or nil
end

local function copiedComments(held)
	if type(held)~="table"then
		return nil
	end
	local out={}
	for i=1,#held do
		local comment=held[i]
		if type(comment)=="table"and type(comment.text)=="string"then
			out[#out+1]={
				text=comment.text,
				at=type(comment.at)=="string"and comment.at or nil,
				epoch=type(comment.epoch)=="number"and comment.epoch or nil,
			}
		end
	end
	return out[1]~=nil and out or nil
end

local function playerNote(guid)
	if not keyed(guid)then
		traced("PlayerNote","refused","args")
		return nil,"args"
	end
	if A.sandboxed()then
		traced("PlayerNote","refused","sandbox")
		return nil,"sandbox"
	end
	if type(A.db())~="table"then
		traced("PlayerNote","refused","store")
		return nil,"store"
	end
	local entry=A.noteFor(guid)
	if not A.writtenAbout(entry)then
		return nil,"none"
	end
	return{
		note=type(entry.text)=="string"and entry.text or nil,
		rating=type(entry.rating)=="number"and entry.rating or nil,
		attitude=type(entry.attitude)=="number"and entry.attitude or nil,
		tags=copiedTags(entry.tags),
		comments=copiedComments(entry.comments),
	}
end

local function openPlayer(guid)
	if not keyed(guid)then
		traced("OpenPlayer","refused","args")
		return false,"args"
	end
	if A.sandboxed()then
		traced("OpenPlayer","refused","sandbox")
		return false,"sandbox"
	end
	local ok,_,outcome=pcall(A.openPlayer,guid,false,"published")
	if not ok or(outcome~="opened"and outcome~="raised")then
		traced("OpenPlayer","refused","refused")
		return false,"refused"
	end
	traced("OpenPlayer",outcome)
	return true
end

_G.WowPvpHistoryAPI={
	version=CONTRACT_VERSION,
	MatchAt=matchAt,
	OpenMatch=openMatch,
	PlayerNote=playerNote,
	OpenPlayer=openPlayer,
}

local function newestWritten()
	local db=A.db()
	local notes=type(db)=="table"and db.notes or nil
	if type(notes)~="table"then
		return nil
	end
	local best,bestEpoch
	for guid,entry in pairs(notes)do
		if type(guid)=="string"and A.writtenAbout(entry)then
			local epoch=type(entry.updatedEpoch)=="number"and entry.updatedEpoch or 0
			if best==nil or epoch>bestEpoch or(epoch==bestEpoch and guid<best)then
				best,bestEpoch=guid,epoch
			end
		end
	end
	return best
end

local function counted(list,one,many)
	local n=type(list)=="table"and#list or 0
	return("%d %s"):format(n,n==1 and one or many)
end

function A.publishedReadout()
	local guid=newestWritten()
	if guid==nil then
		A.say("published: nobody is written about here, so nothing was asked")
		return
	end
	local api=rawget(_G,"WowPvpHistoryAPI")
	local note,why=api.PlayerNote(guid)
	if type(note)~="table"then
		A.say(("published: PlayerNote answered nothing (%s)"):format(tostring(why)))
	else
		A.say(("published: PlayerNote answered a note %s, skill %s, attitude %s, %s and %s"):format(
			note.note~=nil and"yes"or"no",tostring(note.rating or"none"),
			tostring(note.attitude or"none"),counted(note.tags,"tag","tags"),
			counted(note.comments,"comment","comments")))
	end
	local opened,refusal=api.OpenPlayer(guid)
	A.say(("published: OpenPlayer answered %s%s"):format(tostring(opened),
		refusal~=nil and(" ("..tostring(refusal)..")")or""))
end
