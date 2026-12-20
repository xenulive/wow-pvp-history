-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local BESTS={
	{key="damage",word="damage",head="DAMAGE"},
	{key="healing",word="healing",head="HEALING"},
	{key="rating",word="peak rating",head="PEAK RATING"},
	{key="mmr",word="peak MMR",head="PEAK MMR"},
	{key="fastest",word="fastest win",head="FASTEST WIN"},
}

local NEW_BEST_FLOOR=5

local function ownRow(record)
	local own=record.character and type(record.participants)=="table"
		and record.participants[record.character]or nil
	return type(own)=="table"and own or nil
end

local function botVenue(record)
	if type(record.participants)~="table"then
		return false
	end
	for guid in pairs(record.participants)do
		if A.isBotGuid(guid)then
			return true
		end
	end
	return false
end

local function capturedWin(record)
	local outcome,typed=A.recordVerdict(record)
	return outcome=="win"and not typed
end

function A.bestFigures(record,refused)
	local out={}
	if type(record)~="table"then
		return out
	end
	local own=ownRow(record)
	if own==nil then
		return out
	end
	if type(own.damage)=="number"then
		out.damage=own.damage
	end
	if type(own.healing)=="number"then
		out.healing=own.healing
	end
	if not A.ladderSilent(own)then
		if A.oneLadder(record.format)and A.movesRating(record.format)and A.recordOnLadder(record.format,record)
			and type(own.rating)=="number"and type(own.ratingChange)=="number"
			and not(type(refused)=="table"and refused[record]~=nil)then
			out.rating=own.rating+own.ratingChange
		end
		if type(own.mmrPost)=="number"and own.mmrPost>0 then
			out.mmr=own.mmrPost
		end
	end
	if capturedWin(record)and type(record.duration)=="number"and record.duration>0 then
		out.fastest=record.duration
	end
	return out
end

local function beats(key,value,held)
	if held==nil then
		return true
	end
	if key=="fastest"then
		return value<held
	end
	return value>held
end

function A.bestText(key,value)
	if type(value)~="number"then
		return nil
	end
	if key=="damage"or key=="healing"then
		return A.figureText(value)
	end
	if key=="fastest"then
		return A.lengthText(math.floor(value))
	end
	return("%d"):format(value)
end

local function openedKey(record)
	return type(record.openedState)=="string"and record.openedState or"none"
end

function A.bestsTally(format,season,character,bound)
	local rows,order={},{}
	local db=A.db()
	if not(db and type(db.matches)=="table")then
		return order,nil,0,false,false
	end

	local admitted,states={},{}
	local follow=A.paintFollowSet(format,season,character,bound)
	for i=1,#db.matches do
		local record=db.matches[i]
		if type(record)=="table"and(follow==nil or follow[record]==true)and A.recordInFormat(record,format)
			and A.bestsViewOffered(record.format)
			and(season==nil or A.recordInSeason(record,season))
			and A.recordedBy(record,character)and A.recordSince(record,bound)
			and ownRow(record)~=nil and not botVenue(record)then
			admitted[#admitted+1]=record
			local key=openedKey(record)
			states[key]=(states[key]or 0)+1
		end
	end
	local opened,openedCount=nil,0
	for key,count in pairs(states)do
		if count>openedCount or(count==openedCount and key<opened)then
			opened,openedCount=key,count
		end
	end

	local leftOut,anyRating,anyMmr=0,false,false
	local refused=A.ladderRefusals(format,season,character)
	for i=1,#admitted do
		local record=admitted[i]
		local own=ownRow(record)or{}
		local spec=type(own.spec)=="string"and own.spec or"?"
		local classToken=type(own.classToken)=="string"and own.classToken or nil
		local key=classToken and(spec.." "..classToken)or spec
		local row=rows[key]
		if not row then
			row={key=key,name=A.chipText({spec=spec,class=own.class}),
				spec=spec,classToken=classToken,class=own.class,matches=0,bests={}}
			rows[key]=row
			order[#order+1]=row
		end
		row.matches=row.matches+1
		local figures=A.bestFigures(record,refused)
		if figures.fastest~=nil and openedKey(record)~=opened then
			figures.fastest=nil
			leftOut=leftOut+1
			row.leftOut=(row.leftOut or 0)+1
		end
		for _,best in ipairs(BESTS)do
			local value=figures[best.key]
			local held=row.bests[best.key]
			if value~=nil and beats(best.key,value,held and held.value)then
				row.bests[best.key]={value=value,id=record.id,
					stamp=record.openedAt or record.completedAt or record.endedAt,
					map=type(record.map)=="table"and record.map.name or nil}
			end
		end
		anyRating=anyRating or figures.rating~=nil
		anyMmr=anyMmr or figures.mmr~=nil
	end

	for i=1,#order do
		local row=order[i]
		local ids,seen={},{}
		for _,best in ipairs(BESTS)do
			local held=row.bests[best.key]
			if held and held.id~=nil and not seen[held.id]then
				seen[held.id]=true
				ids[#ids+1]=held.id
			end
		end
		table.sort(ids,function(a,b)
			if type(a)~=type(b)then
				return type(a)=="number"
			end
			return a<b
		end)
		row.ids=ids
	end

	table.sort(order,function(a,b)
		return a.key<b.key
	end)
	return order,opened,leftOut,anyRating,anyMmr
end

function A.bestsColumns(anyRating,anyMmr)
	local figures={}
	for _,best in ipairs(BESTS)do
		if(best.key~="rating"or anyRating)and(best.key~="mmr"or anyMmr)then
			figures[#figures+1]=best
		end
	end
	return figures
end

local MEASURE_MARGIN=2

function A.bestsColumnSet(figures,needs)
	needs=type(needs)=="table"and needs or{}
	local function width(key,head)
		local need=type(needs[key])=="number"and needs[key]>0 and(math.ceil(needs[key])+MEASURE_MARGIN)or 0
		return math.max(A.headerFloor(head),need)
	end
	local head=A.specWord():upper()
	local columns={{key="name",name=head,metric="askName",width=width("name",head)}}
	for i=1,#figures do
		columns[#columns+1]={key=figures[i].key,name=figures[i].head,metric="askRate",
			align="RIGHT",width=width(figures[i].key,figures[i].head)}
	end
	return columns
end

local function cellText(row,key)
	local held=row.bests and row.bests[key]or nil
	return held and A.bestText(key,held.value)or"-"
end

function A.bestsAnswer(format,season,character,bound,measure)
	measure=type(measure)=="function"and measure or A.labelRoom
	local answer={key="bests",title="Bests",opens="BESTS SET IN",noun={"spec","specs"}}
	local ok,order,opened,leftOut,anyRating,anyMmr=pcall(A.bestsTally,format,season,character,bound)
	if not ok or type(order)~="table"then
		answer.reason,answer.rows,answer.under="this couldn't be read: try /reload",{},{}
		answer.columns=A.bestsColumnSet({})
		return answer
	end
	local figures=A.bestsColumns(anyRating,anyMmr)
	answer.bestKeys={}
	for i=1,#figures do
		answer.bestKeys[i]=figures[i].key
	end
	local rows={}
	local needs={}
	local function widen(key,wide)
		if type(wide)=="number"and wide>(needs[key]or 0)then
			needs[key]=wide
		end
	end
	for i=1,#order do
		local row=order[i]
		local out={key=row.key,name=row.name,spec=row.spec,classToken=row.classToken,
			class=row.class,met=row.matches,ids=row.ids,bests=row.bests,leftOut=row.leftOut}
		widen("name",measure(tostring(row.name))
			+(row.classToken~=nil and(A.metric("compSwatch")+A.metric("chipGap"))or 0))
		out.cellOpens={}
		for _,best in ipairs(BESTS)do
			out[best.key]=cellText(row,best.key)
			local held=row.bests[best.key]
			if held~=nil and held.id~=nil then
				out.cellOpens[best.key]=held.id
			end
		end
		for _,best in ipairs(figures)do
			widen(best.key,measure(out[best.key]))
		end
		rows[i]=out
	end
	answer.columns=A.bestsColumnSet(figures,needs)
	answer.rows,answer.under=rows,{}
	answer.group="YOUR BESTS, BY "..A.specWord():upper()
	answer.opened=opened
	answer.leftOut=leftOut
	if#rows==0 then
		answer.reason="no matches here yet"
	end
	return answer
end

function A.bestsLines(format,season,character,bound)
	local lines={}
	local order,opened,leftOut,anyRating,anyMmr=A.bestsTally(format,season,character,bound)
	local figures=A.bestsColumns(anyRating,anyMmr)
	for _,row in ipairs(order)do
		local parts={}
		for _,best in ipairs(figures)do
			local held=row.bests[best.key]
			if held then
				local where={}
				where[#where+1]=A.stampWords(held.stamp)
				where[#where+1]=held.map
				where[#where+1]=held.id~=nil and("#"..tostring(held.id))or nil
				parts[#parts+1]=("%s %s (%s)"):format(best.word,A.bestText(best.key,held.value),
					table.concat(where,", "))
			else
				parts[#parts+1]=best.word.." -"
			end
		end
		lines[#lines+1]=("%s, %d %s: %s"):format(row.name,row.matches,
			row.matches==1 and"match"or"matches",table.concat(parts,", "))
	end
	if(leftOut or 0)>0 then
		lines[#lines+1]=("fastest win reads matches opened in %s; %d %s opened elsewhere left out")
			:format(tostring(opened),leftOut,leftOut==1 and"win"or"wins")
	end
	return lines,#order
end

function A.bestsViewOffered(format)
	return format~="duel"and format~="world"
end

function A.newBests(record)
	local own=type(record)=="table"and ownRow(record)or nil
	if own==nil or botVenue(record)then
		return{},0,"unranked"
	end
	local spec=own.spec
	local db=A.db()
	if not(db and type(db.matches)=="table")then
		return{},0,"unranked"
	end
	local refused=A.ladderRefusals(record.format,nil,record.character)
	local mine=A.bestFigures(record,refused)
	local _,opened=A.bestsTally(record.format,nil,record.character,nil)
	if openedKey(record)~=opened then
		mine.fastest=nil
	end
	local held,earlier={},0
	for i=1,#db.matches do
		local other=db.matches[i]
		if type(other)=="table"and other~=record and other.format==record.format
			and A.recordedBy(other,record.character)and not botVenue(other)then
			local otherOwn=ownRow(other)
			if otherOwn~=nil and otherOwn.spec==spec then
				earlier=earlier+1
				local figures=A.bestFigures(other,refused)
				if figures.fastest~=nil and openedKey(other)~=opened then
					figures.fastest=nil
				end
				for _,best in ipairs(BESTS)do
					local value=figures[best.key]
					if value~=nil and beats(best.key,value,held[best.key])then
						held[best.key]=value
					end
				end
			end
		end
	end
	if earlier<NEW_BEST_FLOOR then
		return{},earlier,"early"
	end
	local set={}
	for _,best in ipairs(BESTS)do
		local value=mine[best.key]
		if value~=nil and held[best.key]~=nil and beats(best.key,value,held[best.key])then
			set[#set+1]={key=best.key,word=best.word,text=A.bestText(best.key,value)}
		end
	end
	return set,earlier,#set>0 and"set"or"none"
end

function A.newBestLine(set)
	if type(set)~="table"or#set==0 then
		return nil
	end
	local parts={}
	for i=1,#set do
		parts[i]=("%s %s"):format(set[i].word,tostring(set[i].text))
	end
	return"new best: "..table.concat(parts,", ")
end

local MILESTONE_COUNTS={[10]=true,[25]=true,[50]=true}

local MILESTONE_STREAK_FLOOR=3
local MILESTONE_COMP_FLOOR=2

local function roundCount(count)
	return MILESTONE_COUNTS[count]==true or(count>=100 and count%100==0)
end

local function milestoneResult(record)
	local outcome,typed,derived=A.recordVerdict(record)
	if typed then
		return"typed"
	end
	if outcome==nil then
		return"break"
	end
	if A.recordLevel(record,outcome,derived)then
		return"draw"
	end
	return(outcome=="win"or outcome=="loss")and outcome or"break"
end

local function addMilestone(out,kind,record,format,count,comp)
	local milestone={kind=kind,format=format,character=record.character,count=count,
		comp=comp,record=record,id=record.id,
		stamp=record.openedAt or record.completedAt or record.endedAt}
	out[#out+1]=milestone
	return milestone
end

local function countComp(out,state,record,format,result)
	local key,members=A.compKey(record)
	if key==nil then
		return
	end
	local comp=state.comps[key]
	if comp==nil then
		comp={losses=0}
		state.comps[key]=comp
	end
	if comp.settled then
		return
	end
	if result=="loss"then
		comp.losses=comp.losses+1
		return
	end
	comp.settled=true
	if result=="win"and comp.losses>=MILESTONE_COMP_FLOOR then
		addMilestone(out,"comp",record,format,comp.losses,A.compText(members))
	end
end

local function milestonesWalk(character,format)
	local out={}
	local db=A.db()
	if not(db and type(db.matches)=="table")then
		return out
	end
	local states={}
	for i=1,#db.matches do
		local record=db.matches[i]
		if type(record)=="table"and A.recordInFormat(record,format)and A.recordedBy(record,character)
			and A.bestsViewOffered(record.format)and not A.isFixtureRecord(record)and not botVenue(record)then
			local recordFormat=record.format or"unknown"
			local stateKey=tostring(record.character).."|"..recordFormat
			local state=states[stateKey]
			if state==nil then
				state={count=0,run=0,longest=0,comps={}}
				states[stateKey]=state
			end

			state.count=state.count+1
			if roundCount(state.count)then
				addMilestone(out,"count",record,recordFormat,state.count)
			end

			local result=milestoneResult(record)
			if result=="win"then
				state.run=state.run+1
			elseif result~="typed"then
				state.run=0
				state.runMilestone=nil
			end
			if result=="win"and state.run>state.longest then
				state.longest=state.run
				if state.run>=MILESTONE_STREAK_FLOOR then
					if state.runMilestone~=nil then
						state.runMilestone.superseded=true
					end
					state.runMilestone=addMilestone(out,"streak",record,recordFormat,state.run)
				end
			end

			if result~="typed"and result~="break"and A.compFormat(recordFormat)and not A.compRounds(recordFormat)then
				countComp(out,state,record,recordFormat,result)
			end
		end
	end
	local kept={}
	for i=1,#out do
		if not out[i].superseded then
			kept[#kept+1]=out[i]
		end
	end
	return kept
end

function A.milestones(character,format)
	return A.paintHeld("milestones",milestonesWalk,character,format)
end

function A.milestoneText(milestone)
	if type(milestone)~="table"then
		return nil
	end
	local label=A.formatLabel(milestone.format)
	if milestone.kind=="count"then
		return("%dth %s"):format(milestone.count,label)
	end
	if milestone.kind=="streak"then
		return("longest %s win streak: %d"):format(label,milestone.count)
	end
	return("first win against %s after %d losses"):format(tostring(milestone.comp),milestone.count)
end

function A.newMilestones(record)
	local set,kinds,count={},{},0
	if type(record)~="table"or not A.bestsViewOffered(record.format)or A.isFixtureRecord(record)then
		return set,count
	end
	local all=A.milestones(record.character,record.format or"unknown")
	for i=1,#all do
		if all[i].record==record then
			set[#set+1]=all[i]
			if not kinds[all[i].kind]then
				kinds[all[i].kind]=true
				count=count+1
			end
		end
	end
	return set,count
end

function A.milestoneLine(set)
	if type(set)~="table"or#set==0 then
		return nil
	end
	local parts={}
	for i=1,#set do
		parts[i]=A.milestoneText(set[i])
	end
	return"milestone: "..table.concat(parts,", ")
end

local function milestoneListText(milestone)
	return(A.stampWords(milestone.stamp)or"-").."  "..A.milestoneText(milestone)
end

function A.milestoneElements(character,format,room,height)
	local list=A.milestones(character,format)
	local out={{detail={kind="specMetHead",key="MILESTONES",
		text=#list>0 and tostring(#list)or"none yet",
		keyWidth=A.readingKeyColumn({"MILESTONES"})},height=height,room=room}}
	for i=#list,1,-1 do
		out[#out+1]={detail={kind="specMet",id=list[i].id,stay=true,
			text=milestoneListText(list[i])},height=height,room=room}
	end
	return out,#list
end

function A.milestoneLines(character,format)
	local list=A.milestones(character,format)
	local lines={}
	for i=#list,1,-1 do
		lines[#lines+1]=milestoneListText(list[i])
			..(list[i].id~=nil and(", #"..tostring(list[i].id))or"")
	end
	return lines
end

function A.reportMilestones(format)
	local character=A.windowCharacter()
	if A.refuseUnstoredFormat(format,character)then
		return
	end
	format=format or A.windowFormat()
	if format~=nil and not A.bestsViewOffered(format)then
		A.say(("%s keeps no milestones: its records carry no scoreboard row of yours")
			:format(A.formatLabel(format)))
		return
	end
	local ok,lines=pcall(A.milestoneLines,character,format)
	if not ok then
		A.say("the milestones could not be read: "..tostring(lines))
		return
	end
	A.say(("milestones on %s, all time: %d (left-early matches, generated records and matches against bots"
		.." count toward none)")
		:format(format and A.formatLabel(format)or"every format",#lines))
	for i=1,#lines do
		A.say("  "..lines[i])
	end
end

local MEDAL_FORMATS={bg=true,rbg=true,blitz=true,["blitz-unrated"]=true}

local NO_DEATHS_FLOOR=300

local MEDALS={
	{key="damage-lobby",field="damage",scope="lobby",name="Top damage",aside="in the lobby"},
	{key="damage-team",field="damage",scope="team",name="Top damage",aside="on your team"},
	{key="healing-lobby",field="healing",scope="lobby",name="Top healing",aside="in the lobby"},
	{key="healing-team",field="healing",scope="team",name="Top healing",aside="on your team"},
	{key="kb",field="killingBlows",scope="lobby",name="Most killing blows"},
	{key="hk",field="honorableKills",scope="lobby",name="Most honorable kills"},
	{key="no-deaths",field="deaths",scope="alive",name="No deaths"},
}

local function topOf(rows,own,field)
	local mine=own[field]
	if type(mine)~="number"or mine<=0 then
		return false,false
	end
	local shared=false
	for i=1,#rows do
		local value=rows[i][field]
		if rows[i]~=own and type(value)=="number"then
			if value>mine then
				return false,false
			end
			shared=shared or value==mine
		end
	end
	return true,shared
end

function A.battlegroundMedals(record)
	if type(record)~="table"or not MEDAL_FORMATS[record.format]then
		return nil,"format"
	end
	local own=ownRow(record)
	if own==nil then
		return nil,"no-row"
	end
	if botVenue(record)then
		return nil,"practice"
	end
	local lobby={}
	for guid,p in pairs(record.participants)do
		if type(guid)=="string"and type(p)=="table"then
			lobby[#lobby+1]=p
		end
	end
	local split,team=A.rosterSplit(record),nil
	if type(split)=="table"then
		team={}
		for _,entry in ipairs(split.own)do
			team[#team+1]=entry.p
		end
	end
	local seconds=A.recordSeconds(record)
	local out,lobbyTaken={},{}
	for _,medal in ipairs(MEDALS)do
		local taken,shared=false,false
		if medal.scope=="lobby"then
			taken,shared=topOf(lobby,own,medal.field)
			lobbyTaken[medal.field]=taken
		elseif medal.scope=="team"then
			if team~=nil and not lobbyTaken[medal.field]then
				taken,shared=topOf(team,own,medal.field)
			end
		else
			taken=own.deaths==0 and seconds~=nil and seconds>=NO_DEATHS_FLOOR
		end
		if taken then
			out[#out+1]={key=medal.key,name=medal.name,aside=medal.aside,shared=shared}
		end
	end
	return out
end

function A.medalText(medal)
	if type(medal)~="table"then
		return nil
	end
	return medal.aside and(medal.name.." "..medal.aside)or medal.name
end

function A.medalKeys(medals)
	local keys,ties={},{}
	for _,medal in ipairs(type(medals)=="table"and medals or{})do
		keys[#keys+1]=medal.key
		if medal.shared then
			ties[#ties+1]=medal.key
		end
	end
	return#keys>0 and table.concat(keys,",")or nil,#ties>0 and table.concat(ties,",")or nil
end

function A.medalClause(medals)
	if type(medals)~="table"or#medals==0 then
		return nil
	end
	local parts={}
	for i=1,#medals do
		parts[i]=A.medalText(medals[i]):lower()..(medals[i].shared and" (shared)"or"")
	end
	return(#medals==1 and"Medal: "or"Medals: ")..table.concat(parts,", ").."."
end

local function medalsWalk(character,format)
	local tally={battlegrounds=0,longEnough=0,rows={}}
	local taken={}
	local db=A.db()
	if db and type(db.matches)=="table"then
		for i=1,#db.matches do
			local record=db.matches[i]
			if type(record)=="table"and MEDAL_FORMATS[record.format]and A.recordInFormat(record,format)
				and A.recordedBy(record,character)then
				local medals=A.battlegroundMedals(record)
				if medals~=nil then
					tally.battlegrounds=tally.battlegrounds+1
					local seconds=A.recordSeconds(record)
					if seconds~=nil and seconds>=NO_DEATHS_FLOOR then
						tally.longEnough=tally.longEnough+1
					end
					for _,medal in ipairs(medals)do
						local held=taken[medal.key]or{count=0}
						held.count=held.count+1
						held.id=record.id
						held.stamp=record.openedAt or record.completedAt or record.endedAt
						taken[medal.key]=held
					end
				end
			end
		end
	end
	for _,medal in ipairs(MEDALS)do
		local held=taken[medal.key]
		local of=medal.scope=="alive"and tally.longEnough or tally.battlegrounds
		tally.rows[#tally.rows+1]={key=medal.key,text=A.medalText(medal),
			taken=held and held.count or 0,of=of,id=held and held.id or nil,
			stamp=held and held.stamp or nil}
	end
	return tally
end

function A.medalTally(character,format)
	return A.paintHeld("medals",medalsWalk,character,format)
end

local function medalRowText(row)
	if row.taken==0 then
		return row.text.."  none"
	end
	local share=row.of>0 and A.percentText(row.taken/row.of)or"-"
	return("%s  %d, %s, last %s"):format(row.text,row.taken,share,A.stampWords(row.stamp)or"-")
end

function A.medalElements(character,format,room,height)
	if format~=nil and not MEDAL_FORMATS[format]then
		return{},nil
	end
	local tally=A.medalTally(character,format)
	if format==nil and tally.battlegrounds==0 then
		return{},tally
	end
	local count=tally.battlegrounds
	local out={{detail={kind="specMetHead",key="MEDALS",
		text=("%d %s"):format(count,count==1 and"battleground"or"battlegrounds"),
		keyWidth=A.readingKeyColumn({"MEDALS"})},height=height,room=room}}
	for _,row in ipairs(tally.rows)do
		out[#out+1]={detail={kind="specMet",id=row.id,stay=true,text=medalRowText(row)},
			height=height,room=room}
	end
	return out,tally
end

function A.reportMedals(format)
	local character=A.windowCharacter()
	if A.refuseUnstoredFormat(format,character)then
		return
	end
	format=format or A.windowFormat()
	if format~=nil and not MEDAL_FORMATS[format]then
		A.say(("%s takes no medals: only a battleground does"):format(A.formatLabel(format)))
		return
	end
	local ok,tally=pcall(A.medalTally,character,format)
	if not ok then
		A.say("the medals could not be read: "..tostring(tally))
		return
	end
	A.say(("medals on %s, all time: %d battlegrounds, %d of them long enough for No deaths (matches against"
		.." bots count toward none)")
		:format(format and A.formatLabel(format)or"every format",tally.battlegrounds,tally.longEnough))
	for _,row in ipairs(tally.rows)do
		A.say("  "..medalRowText(row)..(row.id~=nil and(", #"..tostring(row.id))or""))
	end
end
