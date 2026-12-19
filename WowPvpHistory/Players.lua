-- WowPvpHistory 0.75.101
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

A.indexVersion=9

local function newEntry()
	return{
		names={},
		matches=0,
		formats={},
		with={count=0,wins=0,decided=0,manualDecided=0,draws=0},
		against={count=0,wins=0,decided=0,manualDecided=0,draws=0},
		undetermined=0,
		ratings={},
		firstRatings={},
		fixture=0,
	}
end

local function traceRepair(field,found)
	A.trace("repair",{field=field,foundType=type(found)})
end

local ENTRY_TABLES={"names","formats","ratings","firstRatings"}
local ENTRY_SIDES={"with","against"}
local SIDE_COUNTS={"count","wins","decided","manualDecided","draws"}
local ENTRY_COUNTS={"matches","undetermined","fixture"}
local ENTRY_EPOCHS={"firstEpoch","lastEpoch"}

local function numberField(holder,key,field,fallback)
	local value=holder[key]
	if type(value)=="number"then
		return
	end
	if value~=nil then
		traceRepair(field,value)
	end
	holder[key]=fallback
end

local function shapedEntry(entry)
	for i=1,#ENTRY_TABLES do
		local key=ENTRY_TABLES[i]
		if type(entry[key])~="table"then
			if entry[key]~=nil then
				traceRepair("players."..key,entry[key])
			end
			entry[key]={}
		end
	end
	for i=1,#ENTRY_SIDES do
		local key=ENTRY_SIDES[i]
		local bucket=entry[key]
		if type(bucket)~="table"then
			if bucket~=nil then
				traceRepair("players."..key,bucket)
			end
			bucket={}
			entry[key]=bucket
		end
		for j=1,#SIDE_COUNTS do
			numberField(bucket,SIDE_COUNTS[j],"players."..key.."."..SIDE_COUNTS[j],0)
		end
	end
	for i=1,#ENTRY_COUNTS do
		numberField(entry,ENTRY_COUNTS[i],"players."..ENTRY_COUNTS[i],0)
	end
	for i=1,#ENTRY_EPOCHS do
		numberField(entry,ENTRY_EPOCHS[i],"players."..ENTRY_EPOCHS[i],nil)
	end
	return entry
end

local function ratingReading(participant)
	local rating=type(participant.rating)=="number"and participant.rating or 0
	local change=type(participant.ratingChange)=="number"and participant.ratingChange or 0
	local mmrPre=type(participant.mmrPre)=="number"and participant.mmrPre or 0
	local mmrPost=type(participant.mmrPost)=="number"and participant.mmrPost or 0

	if rating==0 and change==0 and mmrPre==0 and mmrPost==0 then
		return nil
	end

	local out=type(participant.ratingChange)=="number"and type(participant.rating)=="number"
		and rating+change or nil
	local mmr=mmrPost~=0 and mmrPost or nil
	if out==nil and mmr==nil then
		return nil
	end
	return{
		rating=out,
		mmr=mmr,
	}
end

local function noteRating(entry,record,participant,format)
	if format==nil then
		return
	end

	local reading=ratingReading(participant)
	if not reading then
		return
	end

	local epoch=record.completedEpoch
	local stamp=record.completedAt or record.openedAt
	if type(epoch)~="number"then
		epoch=record.openedEpoch
	end
	if type(epoch)~="number"then
		return
	end

	local ratings=entry.ratings
	if type(ratings)~="table"then
		ratings={}
		entry.ratings=ratings
	end

	if type(reading.rating)=="number"then
		local firsts=entry.firstRatings
		if type(firsts)~="table"then
			firsts={}
			entry.firstRatings=firsts
		end
		local first=firsts[format]
		if type(first)~="table"or type(first.epoch)~="number"or epoch<first.epoch then
			firsts[format]={rating=reading.rating,epoch=epoch}
		end
	end

	local held=ratings[format]
	if type(held)=="table"and type(held.epoch)=="number"and held.epoch>epoch then
		return
	end

	ratings[format]={
		rating=reading.rating,
		mmr=reading.mmr,
		at=stamp,
		epoch=epoch,
	}
end

function A.playerTrend(entry,only)
	if type(entry)~="table"or type(entry.firstRatings)~="table"or type(entry.ratings)~="table"then
		return nil
	end
	local formats=type(entry.formats)=="table"and entry.formats or{}
	local best,bestCount
	for format,first in pairs(entry.firstRatings)do
		local newest=entry.ratings[format]
		if type(format)=="string"and(only==nil or format==only)
			and type(first)=="table"and type(newest)=="table"
			and type(first.rating)=="number"and type(newest.rating)=="number"
			and type(first.epoch)=="number"and type(newest.epoch)=="number"
			and newest.epoch>first.epoch
		then
			local count=tonumber(formats[format])or 0
			if best==nil or count>bestCount or(count==bestCount and format<best)then
				best,bestCount=format,count
			end
		end
	end
	if best==nil then
		return nil
	end
	local from,to=entry.firstRatings[best].rating,entry.ratings[best].rating
	return{change=to-from,from=from,to=to,format=best}
end

local function noteName(entry,name)
	if type(name)~="string"or name==""then
		return
	end

	local names=entry.names
	if names[1]==name then
		return
	end

	for i=#names,1,-1 do
		if names[i]==name then
			table.remove(names,i)
		end
	end
	table.insert(names,1,name)
end

local function noteSeen(entry,record)
	local epoch=record.openedEpoch
	local stamp=record.openedAt
	if type(epoch)~="number"then
		epoch=record.completedEpoch
		stamp=stamp or record.completedAt
	end

	if type(epoch)~="number"then
		if entry.firstEpoch==nil and entry.firstSeen==nil then
			entry.firstSeen=stamp
		end
		if entry.lastEpoch==nil and entry.lastSeen==nil then
			entry.lastSeen=stamp
		end
		return
	end

	if entry.firstEpoch==nil or epoch<entry.firstEpoch then
		entry.firstEpoch=epoch
		entry.firstSeen=stamp
	end
	if entry.lastEpoch==nil or epoch>=entry.lastEpoch then
		entry.lastEpoch=epoch
		entry.lastSeen=stamp
	end
end

local WITH,AGAINST="with","against"

local function side(selfFaction,participant)
	local explicit=participant.side
	if explicit==WITH or explicit==AGAINST then
		return explicit
	end

	if selfFaction==nil or participant.faction==nil
		or(selfFaction~=0 and selfFaction~=1)or(participant.faction~=0 and participant.faction~=1)then
		return nil
	end
	if participant.faction==selfFaction then
		return WITH
	end
	return AGAINST
end

local NO_MATCH_SIDE={shuffle=true,["shuffle-unrated"]=true}

local function recordSelfFaction(record)
	if NO_MATCH_SIDE[record.format]then
		return nil
	end
	local selfRow=record.character~=nil and record.participants[record.character]or nil
	return type(selfRow)=="table"and selfRow.faction or nil
end

function A.matchSide(record,guid)
	if type(record)~="table"or type(record.participants)~="table"then
		return nil
	end
	local participant=record.participants[guid]
	if type(participant)~="table"then
		return nil
	end
	return side(recordSelfFaction(record),participant)
end

function A.bareName(name)
	if type(name)~="string"or name==""then
		return nil
	end
	local at=name:find("-",1,true)
	if not at then
		return name
	end
	if at<=1 then
		return nil
	end
	return name:sub(1,at-1)
end

function A.namedNote(key,note)
	return type(key)=="string"and key~=""and type(note)=="table"and note.name==key
end

function A.playerNameIndex(ordered)
	local byGuid,byName={},{}
	local index,yielded={},{}
	local count=0

	local function claim(name,key,named)
		if name==nil or name==""then
			return
		end
		local held=named and byName or byGuid
		local was=held[name]
		if was==nil then
			held[name]=key
		elseif was~=key then
			held[name]=false
		end

		local guid=byGuid[name]
		if guid~=nil then
			index[name]=guid
		else
			index[name]=byName[name]
		end

		local yields=type(guid)=="string"and byName[name]~=nil
		if yields~=(yielded[name]==true)then
			yielded[name]=yields or nil
			count=count+(yields and 1 or-1)
		end
	end

	local function walk(key,entry)
		local names=type(entry)=="table"and entry.names or nil
		if type(key)~="string"or type(names)~="table"then
			return
		end
		local named=names[1]==key
		for i=1,#names do
			local name=names[i]
			if type(name)=="string"and name~=""then
				claim(name,key,named)
				local bare=A.bareName(name)
				if bare~=name then
					claim(bare,key,named)
				end
			end
		end
	end

	if type(ordered)=="table"then
		for i=1,#ordered do
			local pair=ordered[i]
			if type(pair)=="table"then
				walk(pair[1],pair[2])
			end
		end
	else
		local db=A.db()
		local players=(db and type(db.players)=="table")and db.players or{}
		for key,entry in pairs(players)do
			walk(key,entry)
		end
		local notes=(db and type(db.notes)=="table")and db.notes or{}
		for key,note in pairs(notes)do
			if A.namedNote(key,note)and players[key]==nil then
				walk(key,{names={key}})
			end
		end
	end

	return index,count
end

function A.playerByName(index,name)
	local held=index[name]
	if held then
		return held
	end
	if held==false then
		return nil
	end

	local bare=A.bareName(name)
	if bare==nil or bare==name then
		return nil
	end
	return index[bare]or nil
end

local function placeholder()
	return A.readableString(UNKNOWNOBJECT)
end

local function usableName(name)
	if not A.readableString(name)then
		return false
	end
	return name~=placeholder()
end

function A.unitNames(token)
	local names={}
	if type(UnitName)~="function"then
		return names
	end

	local ok,bare,realm=pcall(UnitName,token)
	if not(ok and usableName(bare))then
		return names
	end
	names[1]=bare
	names[2]=A.qualifiedName(bare,realm)
	return names
end

function A.unitNameFromGuid(guid)
	if type(UnitNameFromGUID)~="function"or type(guid)~="string"or not A.canRead(guid)then
		return nil
	end
	local ok,bare,realm=pcall(UnitNameFromGUID,guid)
	if not(ok and usableName(bare))then
		return nil
	end
	if type(realm)=="nil"then
		return bare
	end
	if type(realm)~="string"or not A.canRead(realm)then
		return nil
	end
	if A.surnameClient()then
		return A.fullName(bare,realm)
	end
	realm=(realm:gsub("%s",""))
	if realm==""or realm==A.ownRealm()then
		return bare
	end
	return bare.."-"..realm
end

function A.nameplateTokens()
	local plates=C_NamePlate and C_NamePlate.GetNamePlates
	if type(plates)~="function"then
		return{}
	end

	local ok,list=pcall(plates)
	if not(ok and type(list)=="table")then
		return{}
	end

	local tokens={}
	for i=1,#list do
		local plate=list[i]
		if type(plate)=="table"then
			local token=A.readableString(plate.namePlateUnitToken)
			if not token then
				local unitFrame=plate.UnitFrame
				token=type(unitFrame)=="table"and A.readableString(unitFrame.unit)or nil
			end
			if token then
				tokens[#tokens+1]=token
			end
		end
	end
	return tokens
end

function A.indexMatch(record,db)
	db=db or A.db()
	if not(db and type(db.players)=="table"and type(record)=="table")then
		return 0
	end

	local participants=record.participants
	if type(participants)~="table"then
		return 0
	end

	local players=db.players
	local selfFaction=recordSelfFaction(record)

	local outcome,byHand=A.effectiveResult(record)

	local decided=(outcome~=nil)and 1 or 0
	local manualDecided=byHand and 1 or 0
	local won=(outcome=="win")and 1 or 0
	local drawn=(outcome=="draw")and 1 or 0

	local format=record.format~=nil and tostring(record.format)or nil

	local generated=A.isFixtureRecord(record)

	local counted=0
	for guid,participant in pairs(participants)do
		if type(guid)=="string"and type(participant)=="table"then
			local entry=players[guid]
			if type(entry)~="table"then
				if entry~=nil then
					traceRepair("players",entry)
				end
				entry=newEntry()
				players[guid]=entry
			else
				shapedEntry(entry)
			end

			entry.matches=(entry.matches or 0)+1
			if generated then
				entry.fixture=(entry.fixture or 0)+1
			end
			noteName(entry,participant.name)
			noteSeen(entry,record)

			if format then
				entry.formats[format]=(entry.formats[format]or 0)+1
				noteRating(entry,record,participant,format)
			end

			local which=side(selfFaction,participant)
			if which==nil then
				entry.undetermined=(entry.undetermined or 0)+1
			else
				local bucket=entry[which]
				bucket.count=bucket.count+1
				bucket.decided=bucket.decided+decided
				bucket.wins=bucket.wins+won
				bucket.manualDecided=(bucket.manualDecided or 0)+manualDecided
				bucket.draws=(bucket.draws or 0)+drawn
			end

			counted=counted+1
		end
	end

	return counted
end

function A.repairDuelRecord(record)
	if type(record)~="table"or record.format~="duel"then
		return false
	end
	local name=record.opponentName
	if type(name)~="string"or name==""then
		return false
	end
	local participants=record.participants
	if type(participants)~="table"then
		return false
	end
	local rows=0
	for _,participant in pairs(participants)do
		if type(participant)=="table"then
			if participant.side=="against"then
				return false
			end
			rows=rows+1
		end
	end

	participants[name]={name=name,side="against"}
	local stored=tonumber(record.participantCount)
	if stored==nil then
		traceRepair("participantCount",record.participantCount)
	end
	record.participantCount=(stored or rows)+1
	return true
end

function A.indexCensus(db)
	db=db or A.db()
	local out={players=0,encounters=0,version=nil}
	if type(db)~="table"or type(db.players)~="table"then
		return out
	end

	for _,entry in pairs(db.players)do
		out.players=out.players+1
		if type(entry)=="table"and type(entry.matches)=="number"then
			out.encounters=out.encounters+entry.matches
		end
	end
	out.version=db.playerIndexVersion
	return out
end

function A.indexReading(db,census)
	db=db or A.db()
	if type(db)~="table"then
		return"no database, so there is no index to read"
	end

	census=type(census)=="table"and census or A.indexCensus(db)
	local held=("%d %s"):format(census.encounters,
		census.encounters==1 and"encounter"or"encounters")

	local stamped=census.version
	if type(stamped)~="number"then
		return("not stamped, %s, so it rebuilds at the next login"):format(held)
	end
	if stamped<A.indexVersion then
		return("v%d against v%d, %s, so it rebuilds at the next login")
			:format(stamped,A.indexVersion,held)
	end
	return("v%d, stamped, %s"):format(stamped,held)
end

function A.reportRebuild()
	local said,say=A.chatCollector()

	local walked=A.rebuildIndex()
	if not walked then
		say("no database. nothing was rebuilt")
		return said
	end

	local line=("rebuilt the player index from %d stored %s: %d players, %d encounters")
		:format(walked.matches,walked.matches==1 and"match"or"matches",
			walked.players,walked.encounters)
	if walked.stored~=walked.encounters then
		line=line..(", against %d participants counted on the records"):format(walked.stored)
	end
	say(line)

	if walked.matches==0 then
		say("nothing is stored, so the index version stays unstamped and this runs again at login")
	end

	if type(A.storeWindowShown)=="function"and A.storeWindowShown()then
		local repainted,err=pcall(A.refreshStoreWindow)
		if not repainted then
			A.noteError(err,"rebuild.store")
		end
	end

	return said
end

local function guidKeyed(key,participant)
	return type(key)=="string"and key~=""and key~=participant.name
end

local function nameHeldElsewhere(players,name,guid,skip)
	for key,other in pairs(players)do
		if key~=skip and key~=guid and type(other)=="table"and type(other.names)=="table"then
			for i=1,#other.names do
				if other.names[i]==name then
					return true
				end
			end
		end
	end
	return false
end

local function namedEntryFor(players,name,guid)
	if type(name)~="string"or name==""then
		return nil,"no-name"
	end
	local entry=players[name]
	if type(entry)~="table"or type(entry.names)~="table"or entry.names[1]~=name then
		return nil,"no-entry"
	end

	if nameHeldElsewhere(players,name,guid,name)then
		return nil,"ambiguous"
	end

	return name
end

local function retargetRefusal(matches,nameKey,guid,character)
	local bare=not nameKey:find("-",1,true)
	for i=1,#matches do
		local record=matches[i]
		if type(record)=="table"and type(record.participants)=="table"
			and type(record.participants[nameKey])=="table"
		then
			if type(record.participants[guid])=="table"then
				return"same-record"
			end
			if bare and record.character~=character then
				return"other-recorder"
			end
		end
	end
	return nil
end

local function retarget(matches,nameKey,guid)
	local moved=0
	for i=1,#matches do
		local record=matches[i]
		if type(record)=="table"and type(record.participants)=="table"then
			local participants=record.participants
			local row=participants[nameKey]
			if type(row)=="table"then
				participants[nameKey]=nil
				if type(participants[guid])=="table"then
					if type(record.participantCount)=="number"then
						record.participantCount=record.participantCount-1
					end
				else
					participants[guid]=row
				end
				moved=moved+1
			end
		end
	end
	return moved
end

local MERGED_OPINIONS={"rating","attitude","text"}

local function mergeNotes(notes,nameKey,guid)
	local from=notes[nameKey]
	if type(from)~="table"then
		return false
	end
	notes[nameKey]=nil

	local into=notes[guid]
	if type(into)~="table"then
		notes[guid]=from
		if type(A.dropTagVocabulary)=="function"then
			A.dropTagVocabulary()
		end
		return true
	end

	local kept={name=nameKey}
	local keeping=false

	for _,key in ipairs(MERGED_OPINIONS)do
		if from[key]~=nil then
			if into[key]==nil then
				into[key]=from[key]
			else
				kept[key]=from[key]
				keeping=true
			end
		end
	end

	if type(from.tags)=="table"and#from.tags>0 then
		local tags=type(into.tags)=="table"and into.tags or{}
		local held={}
		for i=1,#tags do
			held[tags[i]]=true
		end
		for i=1,#from.tags do
			local tag=from.tags[i]
			if not held[tag]then
				held[tag]=true
				if#tags<A.PLAYER_MAX_TAGS then
					tags[#tags+1]=tag
				else
					kept.tags=kept.tags or{}
					kept.tags[#kept.tags+1]=tag
					keeping=true
				end
			end
		end
		into.tags=tags
		if type(A.dropTagVocabulary)=="function"then
			A.dropTagVocabulary()
		end
	end

	if type(from.comments)=="table"and#from.comments>0 then
		local comments=type(into.comments)=="table"and into.comments or{}
		for i=1,#from.comments do
			comments[#comments+1]=from.comments[i]
		end
		table.sort(comments,function(a,b)
			return(tonumber(a.epoch)or 0)<(tonumber(b.epoch)or 0)
		end)
		into.comments=comments
	end

	if type(from.imported)=="table"then
		local imported=type(into.imported)=="table"and into.imported or{}
		for source,epoch in pairs(from.imported)do
			if imported[source]==nil then
				imported[source]=epoch
			end
		end
		into.imported=imported
	end

	if keeping then
		into.merged=type(into.merged)=="table"and into.merged or{}
		into.merged[#into.merged+1]=kept
	end

	return true
end

local function holdsNamedEntry(players)
	for key,entry in pairs(players)do
		if type(entry)=="table"and type(entry.names)=="table"and entry.names[1]==key then
			return true
		end
	end
	return false
end

local function holdsNamedNote(notes)
	if type(notes)~="table"then
		return false
	end
	for key,note in pairs(notes)do
		if A.namedNote(key,note)then
			return true
		end
	end
	return false
end

local function namedNoteFor(db,name,guid)
	local notes=db.notes
	if type(notes)~="table"or name==guid or not A.namedNote(name,notes[name])then
		return nil,"no-entry"
	end
	if nameHeldElsewhere(db.players,name,guid,nil)then
		return nil,"ambiguous"
	end
	return name
end

local function foldRecord(db,record)
	local participants=type(record)=="table"and record.participants or nil
	if type(participants)~="table"then
		return 0
	end

	local players=db.players
	local matches=type(db.matches)=="table"and db.matches or{}
	local merged=0

	for key,participant in pairs(participants)do
		if type(participant)=="table"and guidKeyed(key,participant)and key~=record.character
			and type(participant.name)=="string"and participant.name~=""
		then
			local nameKey,missed=namedEntryFor(players,participant.name,key)
			local refused=missed=="ambiguous"and missed or nil
			if nameKey~=nil then
				refused=retargetRefusal(matches,nameKey,key,record.character)
			end
			if refused then
				A.trace("merge",{state="refused",reason=refused,id=record.id},"data")
			elseif nameKey~=nil and nameKey~=key then
				local moved=retarget(matches,nameKey,key)
				if type(db.notes)=="table"then
					mergeNotes(db.notes,nameKey,key)
				end
				players[nameKey]=nil
				if moved>0 then
					merged=merged+1
				end
			elseif missed=="no-entry"then
				local noteKey,noteMissed=namedNoteFor(db,participant.name,key)
				if noteKey~=nil then
					mergeNotes(db.notes,noteKey,key)
					A.trace("merge",{state="note",id=record.id},"data")
				elseif noteMissed=="ambiguous"then
					A.trace("merge",{state="refused",reason="ambiguous-note",id=record.id},"data")
				end
			end
		end
	end

	return merged
end

function A.mergeNamedPlayers(record,db)
	db=db or A.db()
	if not(db and type(db.players)=="table"and type(record)=="table")then
		return 0
	end

	local merged=foldRecord(db,record)
	if merged>0 then
		A.rebuildIndex(db)
		A.trace("merge",{n=merged,id=record.id},"data")
	end

	return merged
end

function A.playerHistories(entry)
	local held=type(entry)=="table"and entry.merged or nil
	if type(held)~="table"then
		return 0
	end
	return#held
end

function A.rebuildIndex(db)
	db=db or A.db()
	if not db then
		return nil
	end

	db.playerIndexVersion=nil

	if type(A.dropNotesIndex)=="function"then
		pcall(A.dropNotesIndex)
	end
	local list=db.matches or{}
	local carried={}
	for guid,entry in pairs(type(db.players)=="table"and db.players or{})do
		if type(entry)=="table"and entry.carried==true then
			carried[guid]=entry
		end
	end
	local walked,stored,repaired
	local function walk()
		db.players={}
		walked,stored,repaired=0,0,0
		for i=1,#list do
			local record=list[i]
			if type(record)=="table"then
				walked=walked+1
				if A.repairDuelRecord(record)then
					repaired=repaired+1
				end
				if not record.worldOpen then
					A.indexMatch(record,db)
					if type(record.participantCount)=="number"then
						stored=stored+record.participantCount
					end
				end
			end
		end
	end
	walk()

	local folded=0
	if holdsNamedEntry(db.players)or holdsNamedNote(db.notes)then
		for i=1,#list do
			folded=folded+foldRecord(db,list[i])
		end
		if folded>0 then
			local firstRepaired=repaired
			walk()
			repaired=firstRepaired
		end
	end

	local kept=0
	for guid,entry in pairs(carried)do
		if db.players[guid]==nil then
			db.players[guid]=entry
			kept=kept+1
		end
	end
	if type(A.dropHeldStoredSize)=="function"then
		pcall(A.dropHeldStoredSize)
	end

	local census=A.indexCensus(db)
	local people,encounters=census.players,census.encounters

	if walked>0 then
		db.playerIndexVersion=A.indexVersion
	end

	A.trace("rebuild",{n=people,rows=walked,repaired=repaired>0 and repaired or nil,
		folded=folded>0 and folded or nil,carried=kept>0 and kept or nil},"data")

	return{
		matches=walked,
		players=people,
		encounters=encounters,
		stored=stored,
		repaired=repaired,
		folded=folded,
		carried=kept,
	}
end

A.TIDY_AGE=365*86400

function A.tidyCandidates(now,total)
	local reading={guids={},count=0,bytes=0,total=0,share=0}
	local db=A.db()
	if not(db and type(db.players)=="table")then
		reading.reason="no-database"
		return reading
	end
	now=type(now)=="number"and now or time()
	local cutoff=now-A.TIDY_AGE
	for guid,entry in pairs(db.players)do
		if type(guid)=="string"and type(entry)=="table"and entry.matches==1 and entry.carried~=true
			and type(entry.lastEpoch)=="number"and entry.lastEpoch<cutoff
			and A.noteFor(guid)==nil and not A.isOwnCharacter(guid)
		then
			reading.guids[#reading.guids+1]=guid
			reading.bytes=reading.bytes+A.indexEntryBytes(guid,entry)
		end
	end
	table.sort(reading.guids)
	reading.count=#reading.guids
	if type(total)~="number"then
		total=A.storedSize().total
	end
	reading.total=total
	reading.share=total>0 and math.floor(reading.bytes*100/total)or 0
	return reading
end

local function traceTidy(state,reading,reason)
	A.trace("tidy",{
		state=state,
		count=reading and reading.count or nil,
		share=reading and reading.share or nil,
		reason=reason or"none",
	},"data")
end

local tidySeen

function A.tidyDryRun(total)
	local reading=A.tidyCandidates(nil,total)
	if reading.reason then
		traceTidy("refused",nil,reading.reason)
	else
		tidySeen=reading.count
		traceTidy("dry",reading)
	end
	return reading
end

function A.tidySeenCount()
	return tidySeen
end

function A.tidyDrop(expected)
	local reading=A.tidyCandidates()
	if reading.reason then
		traceTidy("refused",nil,reading.reason)
		return false,reading.reason,reading
	end
	if reading.count==0 then
		traceTidy("refused",reading,"nothing")
		return false,"nothing",reading
	end
	if type(expected)=="number"and expected~=reading.count then
		traceTidy("refused",reading,"moved")
		return false,"moved",reading
	end

	local ran,backup=pcall(A.takeBackup)
	if not ran then
		A.noteError(backup,"tidy.backup")
		backup={ok=false,reason="error"}
	end

	local db=A.db()
	local players=db.players
	for i=1,#reading.guids do
		players[reading.guids[i]]=nil
	end
	local noted,err=pcall(A.notePrune,"tidy",#db.matches)
	if not noted then
		A.noteError(err,"tidy.prune")
	end
	A.storeReplaced()
	traceTidy("dropped",reading)
	return true,nil,reading,backup
end

function A.tidySentences(reading)
	if type(reading)~="table"or reading.reason then
		return{"No database, so there is nothing to tidy"}
	end
	local n=reading.count
	if n==0 then
		return{"No player was met once, over a year ago, with nothing written",
			"Rebuild the index brings back any player a tidy dropped"}
	end
	return{
		("%d %s met once, over a year ago, with nothing written"):format(n,n==1 and"player"or"players"),
		("Dropping them frees about %d%% of the file. Their matches keep them"):format(reading.share),
		"Rebuild the index brings them back",
	}
end

function A.tidyLine(reading)
	local sentences=A.tidySentences(reading)
	local line=table.concat(sentences,". ")
	return line:sub(1,1):lower()..line:sub(2)
end

local function withoutRealmString(name)
	local bare,last=name:match("^(.-) (%S+)$")
	if bare and bare~=""and A.realmRuleset(last)then
		return bare
	end
	return nil
end

function A.repairSurnameNames(db)
	db=db or A.db()
	if not(type(db)=="table"and A.surnameClient())then
		return nil,nil
	end

	local changed,read=0,0
	for _,entry in pairs(type(db.players)=="table"and db.players or{})do
		local names=type(entry)=="table"and entry.names
		if type(names)=="table"then
			for i=1,#names do
				if type(names[i])=="string"then
					read=read+1
					local fixed=withoutRealmString(names[i])
					if fixed then
						names[i]=fixed
						changed=changed+1
					end
				end
			end
		end
	end
	for _,note in pairs(type(db.notes)=="table"and db.notes or{})do
		if type(note)=="table"and type(note.name)=="string"then
			read=read+1
			local fixed=withoutRealmString(note.name)
			if fixed then
				note.name=fixed
				changed=changed+1
			end
		end
	end

	A.trace("names",{repaired=changed,n=read},"data")
	return changed,read
end

local function backfill()
	local db=A.db()
	if not db then
		A.trace("rebuild",{state="refused",reason="no-database",source="login"},"data")
		return
	end

	A.repairSurnameNames(db)

	local stamped=db.playerIndexVersion
	if type(stamped)=="number"and stamped>=A.indexVersion then
		A.trace("rebuild",{state="skipped",reason="current",source="login"},"data")
		return
	end

	local walked=A.rebuildIndex()
	if walked and walked.matches>0 then
		A.say(("built the player index from %d stored %s: %d players, %d encounters")
			:format(walked.matches,walked.matches==1 and"match"or"matches",
				walked.players,walked.encounters))
	end
end

A.on("PLAYER_LOGIN",backfill)
