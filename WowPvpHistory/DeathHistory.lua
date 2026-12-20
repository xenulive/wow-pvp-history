-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONTRACT_VERSION=1

local function reasonWord(reason)
	if type(reason)~="string"then
		return"unreadable"
	end
	local word=reason:lower():gsub("[^%w%-]",""):sub(1,24)
	return word~=""and word or"unreadable"
end

local function remote(name)
	local api=_G.DeathHistoryAPI
	local fn=type(api)=="table"and api[name]or nil
	return type(fn)=="function"and fn or nil
end

function A.deathsOf(record)
	if type(record)~="table"then
		return{state="refused",reason="no-record"}
	end
	if A.sandboxed()then
		return{state="refused",reason="sandbox"}
	end
	if A.isFixtureRecord(record)then
		return{state="refused",reason="fixture"}
	end
	local fn=remote("DeathsBetween")
	if fn==nil then
		return{state="absent"}
	end
	local guid=record.character
	if type(guid)~="string"or guid==""then
		return{state="refused",reason="no-character"}
	end
	local from,to=record.openedEpoch,record.completedEpoch
	if type(from)~="number"or type(to)~="number"or to<from then
		return{state="refused",reason="no-span"}
	end

	local ok,list,reason=pcall(fn,guid,from,to)
	if not ok then
		return{state="threw"}
	end
	if type(list)~="table"then
		return{state="refused",reason=reasonWord(reason)}
	end
	if#list==0 then
		return{state="none"}
	end
	return{state="listed",deaths=list}
end

function A.deathCount(record)
	if type(record)~="table"or record.format=="duel"then
		return nil
	end
	local found=A.deathsOf(record)
	if found.state=="listed"then
		return#found.deaths
	end
	return nil
end

local function clockText(at,opened)
	local span=(type(at)=="number"and type(opened)=="number")and(at-opened)or 0
	if span<0 then
		span=0
	end
	span=math.floor(span)
	return("%d:%02d"):format(math.floor(span/60),span%60)
end

local function roundWord(record,at)
	local format=record.format
	if type(format)~="string"or format:sub(1,7)~="shuffle"or type(at)~="number"then
		return nil
	end
	local rounds=A.roundList(record)
	if rounds==nil then
		return nil
	end
	for i=1,#rounds do
		local ended=type(rounds[i])=="table"and rounds[i].endedEpoch or nil
		if type(ended)=="number"and ended>=at then
			return"R"..i
		end
	end
	return nil
end

local function killerText(killer)
	if type(killer)~="table"then
		return"killer not recorded"
	end
	if type(killer.name)=="string"and killer.name~=""then
		local token=type(killer.class)=="string"and killer.class or nil
		if token~=nil then
			local r,g,b=A.classColor(token)
			return A.channelEscape(r,g,b)..killer.name.."|r"
		end
		return killer.name
	end
	if type(killer.environment)=="string"and killer.environment~=""then
		return killer.environment
	end
	return"killer not recorded"
end

local function spellText(killer)
	local id=type(killer)=="table"and killer.spellId or nil
	if type(id)~="number"or type(C_Spell)~="table"or type(C_Spell.GetSpellName)~="function"then
		return nil
	end
	local ok,name=pcall(C_Spell.GetSpellName,id)
	if ok and type(name)=="string"and name~=""then
		return name
	end
	return nil
end

function A.deathLines(record,found)
	local out={}
	if type(found)~="table"or found.state~="listed"then
		return out
	end
	out[1]={text="Your deaths"}
	for i=1,#found.deaths do
		local death=found.deaths[i]
		if type(death)=="table"then
			local words={clockText(death.at,record.openedEpoch)}
			local round=roundWord(record,death.at)
			if round~=nil then
				words[#words+1]=round
			end
			words[#words+1]=killerText(death.killer)
			local spell=spellText(death.killer)
			if spell~=nil then
				words[#words+1]=spell
			end
			out[#out+1]={text=table.concat(words,"  "),id=death.id}
		end
	end
	if#out==1 then
		return{}
	end
	return out
end

function A.deathSection(record)
	if type(record)~="table"or record.format=="duel"then
		return{}
	end
	local found=A.deathsOf(record)
	local lines=A.deathLines(record,found)
	A.trace("deathhistory",{
		kind=record.format=="world"and"world"or"match",
		id=record.id,
		state=found.state,
		reason=found.reason,
		n=math.max(#lines-1,0),
	},"ui")
	return lines
end

function A.openDeath(id)
	local fn=remote("OpenDeath")
	local opened,reason=false,"absent"
	if fn~=nil then
		local ok,answer,why=pcall(fn,id)
		opened=ok and answer==true
		reason=(not ok and"threw")or(not opened and reasonWord(why))or""
	end
	A.trace("deathhistory-open",{id=id,opened=opened,reason=reason~=""and reason or nil},
		"ui")
	return opened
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
	if type(guid)~="string"or guid==""or type(epoch)~="number"then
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
	if kind~="match"and kind~="world"then
		return false,"args"
	end
	if id==nil then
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

_G.WowPvpHistoryAPI={
	version=CONTRACT_VERSION,
	MatchAt=matchAt,
	OpenMatch=openMatch,
}
