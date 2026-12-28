-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local DEATHS_BETWEEN={
	peer="DeathHistoryAPI",version=1,call="DeathsBetween",list=true,
	fields={"id","at",killer={"name","class","spellId","environment"}},
}

local DEATHS_COUNTED={
	peer="DeathHistoryAPI",version=1,call="DeathsBetween",list=true,quiet=true,
	fields={"id"},
}

local OPEN_DEATH={peer="DeathHistoryAPI",version=1,call="OpenDeath"}

function A.deathsOf(record,how)
	if type(record)~="table"then
		return{state="refused",reason="no-record"}
	end
	if A.sandboxed()then
		return{state="refused",reason="sandbox"}
	end
	if A.isFixtureRecord(record)then
		return{state="refused",reason="fixture"}
	end
	local guid=record.character
	if type(guid)~="string"or guid==""then
		return{state="refused",reason="no-character"}
	end
	local from,to=record.openedEpoch,record.completedEpoch
	if type(from)~="number"or type(to)~="number"or to<from then
		return{state="refused",reason="no-span"}
	end

	local state,deaths,reason=A.lookUp(how or DEATHS_BETWEEN,guid,from,to)
	if state=="answered"then
		return{state="listed",deaths=deaths}
	end
	return{state=state,reason=state=="refused"and reason or nil}
end

function A.deathCount(record)
	if type(record)~="table"or record.format=="duel"then
		return nil
	end
	local found=A.deathsOf(record,DEATHS_COUNTED)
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
	local state,_,why=A.lookUp(OPEN_DEATH,id)
	local opened=state=="answered"
	local reason=nil
	if state=="refused"then
		reason=why
	elseif not opened then
		reason=state
	end
	A.trace("deathhistory-open",{id=id,opened=opened,reason=reason},"ui")
	return opened
end
