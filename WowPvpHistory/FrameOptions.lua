-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local FRAME_NAME="WowPvpHistoryOptionsFrame"

local window

local restoreSlot="current"
local restoreRead=nil

local tidyArmed

local PAGE_WORDS={
	["General"]="general",
	["Appearance"]="appearance",
	["Alerts"]="alerts",
	["After a match"]="aftermatch",
	["Notes and players"]="notes",
	["Skill and attitude"]="skill",
	["Recording"]="recording",
	["Data and backups"]="data",
}

local ALIASES={
	window="general",
	minimap="general",
	history="recording",
	storage="data",
	diagnostic="data",
	all="general",
}

local chosenPage="general"

local function pageOrder()
	local out={}
	for i,section in ipairs(A.settingSections())do
		out[i]=PAGE_WORDS[section]
	end
	return out
end

local function sectionOf(word)
	for section,held in pairs(PAGE_WORDS)do
		if held==word then
			return section
		end
	end
	return nil
end

local function currentPage()
	local state=A.settingsState()
	if state and state.page then
		chosenPage=PAGE_WORDS[state.page]or chosenPage
	end
	return chosenPage
end

function A.optionsPageFor(word,target)
	if type(word)~="string"then
		return nil
	end
	if word=="all"and target~=nil and target~="all"then
		return A.optionsPageFor(target,nil)
	end
	return sectionOf(word)and word or ALIASES[word]
end

function A.optionsSections()
	local out=pageOrder()
	for _,word in ipairs({"diagnostic","all","window","minimap","history","storage"})do
		out[#out+1]=word
	end
	return out
end

local function counted(n,one,many)
	return("%d %s"):format(n,n==1 and one or many)
end

function A.restoreSlotName(slot)
	return slot=="pinned"and"Pinned"or"Latest"
end

function A.restoreSlotText(slot)
	local held=A.backupStore()
	local entry=held and held[slot]
	local name=A.restoreSlotName(slot)

	if type(entry)~="table"or type(entry.matches)~="number"then
		if slot=="pinned"then
			return name,"Nothing pinned"
		end
		return name,"No backup has been written on this character yet."
	end

	return("%s (%d)"):format(name,entry.matches),
		("%s, written %s."):format(counted(entry.matches,"match","matches"),tostring(entry.at)),
		entry.matches,entry.at
end

local function holdRestoreRead(slot)
	local _,_,matches,at=A.restoreSlotText(slot)
	local held=A.backupStore()
	restoreRead={slot=slot,at=at,matches=matches,entry=held and held[slot]or nil,
		replace=A.restorePreview(slot,true)~=nil}
end

local function restoreArmedNow()
	local read=restoreRead
	if read==nil or read.slot~=restoreSlot then
		return false
	end
	local _,_,matches,at=A.restoreSlotText(restoreSlot)
	local held=A.backupStore()
	if at==nil or at~=read.at or matches~=read.matches or(held and held[restoreSlot])~=read.entry then
		restoreRead=nil
		return false
	end
	return true
end

local function buildButton(parent,text,onClick)
	return A.pill(parent,text,onClick,A.metric("actionMin"))
end

local function textOn(host,role,justify)
	return A.lineText(host,role,justify,"dim")
end

local function place(region,host,point,x,y)
	region:ClearAllPoints()
	region:SetPoint(point,host,point=="RIGHT"and"TOPRIGHT"or point=="LEFT"and"TOPLEFT"or point,x,-y)
end

local function drawnHeight(where,draw)
	return function(host,width)
		A.containedPaint(where,function()
			host.laid=draw(host,width)
		end)
		return host.laid or 0
	end
end

local function dropSize(host)
	host.size,host.room=nil,nil
end

local function buildMeter(host)
	window.meter=host
	host.figure=textOn(host,"numberHuge")
	host.word=textOn(host,"cardLabel")
	host.word:SetText("of the file's room used")
	host.roomText=textOn(host,"cardLabel","RIGHT")
	host.track=host:CreateTexture(nil,"ARTWORK")
	host.track:SetHeight(A.metric("meterBar"))
	host.fill=host:CreateTexture(nil,"OVERLAY")
	host.fill:SetHeight(A.metric("meterBar"))
	host.used=textOn(host,"cardLabel")
	host.stored=textOn(host,"cardLabel","RIGHT")
	host.byteRows={}
	for i=1,3 do
		local reading={key=textOn(host,"label"),clause=textOn(host,"note")}
		reading.key:SetWidth(A.metric("optionsReadingKey"))
		host.byteRows[i]=reading
	end

	host.roomRows={}
	for i,keep in ipairs(A.ROOM_KEEPS)do
		local row={keep=keep,label=textOn(host,"cardLabel")}
		row.button=buildButton(host,"Keep "..counted(keep,"season","seasons"),function()
			local ok,lines=A.openRoomMove(keep)
			A.optionsOutcome(lines,not ok)
		end)
		host.roomRows[i]=row
	end
	host.roomNote=textOn(host,"cardLabel")
	host.roomNote:SetText("They go into a text copy first. Players and notes stay.")

	host:HookScript("OnHide",dropSize)
end

local function drawRoom(host,y)
	local pad=A.metric("setCardPad")
	local offer=host.room and host.room.offer or nil
	local held=type(offer)=="table"and offer.rows or{}
	local showing=#held>0
	host.roomShown=showing
	for i,row in ipairs(host.roomRows)do
		row.label:SetShown(showing)
		row.button:SetShown(showing)
		if showing then
			local middle=y+A.metric("cardRow")/2
			row.label:SetText(A.roomRowText(held[i]))
			A.style(row.label,"cardLabel","dim")
			place(row.button,host,"RIGHT",-pad,middle)
			place(row.label,host,"LEFT",pad,middle)
			row.label:SetPoint("RIGHT",row.button,"LEFT",-A.metric("pillGap"),0)
			row.button:SetEnabled(held[i]~=nil and(held[i].n or 0)+(held[i].leftEarly or 0)>0)
			y=y+A.metric("cardRow")
		end
	end
	host.roomNote:SetShown(showing)
	if showing then
		A.style(host.roomNote,"cardLabel","dim")
		place(host.roomNote,host,"LEFT",pad,y+A.metric("cardRow")/2)
		y=y+A.metric("cardRow")
	end
	return y
end

local function drawMeter(host,width)
	if host.size==nil then
		host.size=A.storedSize()
		A.noteSize(host.size)
		host.room={offer=A.roomOffer(host.size)}
	end
	local pad,note=A.metric("setCardPad"),A.metric("optionsNote")
	local byKey,readings={},A.sizeReadings(host.size)
	for _,reading in ipairs(readings)do
		byKey[reading.key]=reading.clause
	end
	local figure,share=A.sizeShare(host.size)
	local band=A.sizeBand(host.size)
	host.figureText,host.band=figure,band

	host.figure:SetText(figure)
	A.style(host.figure,"numberHuge",band)
	A.style(host.word,"cardLabel","dim")
	host.roomText:SetText(byKey.ROOM or"")
	A.style(host.roomText,"cardLabel","dim")
	host.track:SetColorTexture(A.color("divider"))
	host.fill:SetColorTexture(A.color(band))
	host.used:SetText(byKey.USED or"")
	A.style(host.used,"cardLabel","dim")
	host.stored:SetText(byKey.STORED or"")
	A.style(host.stored,"cardLabel","dim")

	local y=pad
	place(host.figure,host,"TOPLEFT",pad,y)
	host.word:ClearAllPoints()
	host.word:SetPoint("BOTTOMLEFT",host.figure,"BOTTOMRIGHT",pad,0)
	local under=false
	host.roomPlace=nil
	if(byKey.ROOM or"")~=""then
		under=A.textRoom(host.figure,figure)+A.textRoom(host.word,host.word:GetText())+pad*2
			+A.textRoom(host.roomText,byKey.ROOM)>width-pad*2
		host.roomPlace=under and"under"or"row"
	end
	y=y+A.fontSize("numberHuge")
	if not under then
		host.roomText:ClearAllPoints()
		host.roomText:SetPoint("BOTTOMRIGHT",host,"TOPRIGHT",-pad,-y)
	end
	y=y+A.metric("setCardGap")
	place(host.track,host,"TOPLEFT",pad,y)
	host.track:SetPoint("TOPRIGHT",host,"TOPRIGHT",-pad,-y)
	host.fill:ClearAllPoints()
	host.fill:SetPoint("TOPLEFT",host.track,"TOPLEFT",0,0)
	host.fill:SetWidth(math.max(math.floor(math.max(width-pad*2,0)*(share or 0)+0.5),1))
	y=y+A.metric("meterBar")+A.metric("setCardGap")
	place(host.used,host,"TOPLEFT",pad,y)
	place(host.stored,host,"TOPRIGHT",-pad,y)
	y=y+note
	if under then
		place(host.roomText,host,"TOPRIGHT",-pad,y)
		y=y+note
	end

	local above,filled={ROOM=true,USED=true,STORED=true},0
	for _,reading in ipairs(readings)do
		local row=not above[reading.key]and host.byteRows[filled+1]or nil
		if row then
			filled=filled+1
			row.key:SetText(reading.key)
			row.clause:SetText(reading.clause)
			A.style(row.key,"label","dim")
			A.style(row.clause,"note","text")
			place(row.key,host,"TOPLEFT",pad,y)
			row.clause:ClearAllPoints()
			row.clause:SetPoint("TOPLEFT",row.key,"TOPRIGHT",0,0)
			row.clause:SetPoint("RIGHT",host,"RIGHT",-pad,0)
			y=y+note
		end
	end
	for i,row in ipairs(host.byteRows)do
		row.key:SetShown(i<=filled)
		row.clause:SetShown(i<=filled)
	end
	return drawRoom(host,y)+pad
end

local function writtenText(at)
	local day,clock=A.shortDayText(at),A.clockWords(at)
	if day and clock then
		return("%s, %s"):format(day,clock)
	end
	return tostring(at)
end

local function buildSlotCard(parent,slot)
	local card=CreateFrame("Button",nil,parent)
	local pad=A.metric("setCardPad")
	card.slot=slot
	card:SetHeight(A.metric("slotCard"))
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	card.edges=A.hairlineEdges(card)
	card.name=textOn(card,"cardText")
	card.name:SetPoint("TOPLEFT",card,"TOPLEFT",pad,-pad/2-2)
	card.name:SetText(A.restoreSlotName(slot))
	card.dot=card:CreateTexture(nil,"ARTWORK")
	card.dot:SetSize(A.metric("optionsDot"),A.metric("optionsDot"))
	card.dot:SetPoint("TOPRIGHT",card,"TOPRIGHT",-pad,-pad/2-4)
	card.count=textOn(card,"numberSmall")
	card.count:SetPoint("TOPLEFT",card.name,"BOTTOMLEFT",0,-2)
	card.count:SetPoint("RIGHT",card,"RIGHT",-pad,0)
	card.written=textOn(card,"cardLabel")
	card.written:SetPoint("TOPLEFT",card.count,"BOTTOMLEFT",0,-2)
	card.written:SetPoint("RIGHT",card,"RIGHT",-pad,0)
	card:SetScript("OnClick",function(self)A.optionsChooseSlot(self.slot)end)
	return card
end

local function backUpNow()
	local result=A.takeBackup()
	local line
	if result.ok then
		line=("backup written: %s, %d bytes encoded"):format(counted(result.matches,"match","matches"),result.bytes)
		if result.replaced then
			line=line..(", replacing one holding %d"):format(result.replaced)
		end
		A.dropHeldStoredSize()
	elseif result.reason=="smaller"then
		line=("backup refused: %s stored against %d in the backup, which is not overwritten")
			:format(counted(result.matches,"match","matches"),result.held)
	elseif result.reason=="no-codec"then
		line="this client provides no encoding surface, so nothing can be backed up"
	elseif result.reason=="newer-store"or result.reason=="lost"then
		line="backup refused: "..A.refusalText(result.reason)
	else
		line=("backup did not run: %s"):format(tostring(result.reason))
	end
	A.say(line)
	A.optionsOutcome({line},not result.ok)
end

local function buildCopies(host)
	window.copies=host
	host.last=textOn(host,"cardLabel")
	host.backup=buildButton(host,"Back up now",backUpNow)
	host.slots={}
	for i,slot in ipairs({"current","pinned"})do
		host.slots[i]=buildSlotCard(host,slot)
	end
	host.readCopy=buildButton(host,"Read the chosen copy",function()
		local _,lines,readable=A.openRestore(restoreSlot,false)
		restoreRead=nil
		if readable==true then
			holdRestoreRead(restoreSlot)
		end
		A.optionsOutcome(lines,readable~=true)
	end)
	local function restoreButton(label,replace)
		return buildButton(host,label,function()
			if not restoreArmedNow()then
				A.refreshOptionsWindow()
				return
			end
			restoreRead=nil
			local restored,lines=A.openRestore(restoreSlot,true,replace)
			A.optionsOutcome(lines,not restored)
		end)
	end
	host.restoreCopy=restoreButton("Add matches",false)
	host.replaceCopy=restoreButton("Replace all",true)
end

local function drawCopies(host,width)
	local pad,gap,control=A.metric("setCardPad"),A.metric("setCardGap"),A.metric("controlHeight")
	local _,_,_,at=A.restoreSlotText("current")
	host.last:SetText(at and("Last copy written "..writtenText(at))or"No copy written yet")
	A.style(host.last,"cardLabel","dim")
	local y=pad
	place(host.backup,host,"TOPRIGHT",-pad,y)
	place(host.last,host,"LEFT",pad,y+control/2)
	y=y+control+gap

	local slotWidth=math.max(math.floor((width-pad*2-gap)/2),1)
	for i,card in ipairs(host.slots)do
		local _,sentence,matches,written=A.restoreSlotText(card.slot)
		local chosen=card.slot==restoreSlot
		card.chosen=chosen
		A.style(card.name,"cardText","bright")
		card.count:SetText(matches and counted(matches,"match","matches")or sentence)
		card.written:SetText(matches and"written "..writtenText(written)or"")
		A.style(card.count,"numberSmall","text")
		A.style(card.written,"cardLabel","dim")
		card.ground:SetColorTexture(A.color(chosen and"selection"or"panelDeep"))
		for _,edge in ipairs(card.edges)do
			edge:SetColorTexture(A.color(chosen and"accent"or"hairline"))
		end
		card.dot:SetColorTexture(A.color(chosen and"accent"or"dimmer"))
		place(card,host,"TOPLEFT",pad+(i-1)*(slotWidth+gap),y)
		card:SetWidth(slotWidth)
	end
	y=y+A.metric("slotCard")+gap

	local armed=restoreArmedNow()
	host.restoreCopy:SetEnabled(armed)
	host.replaceCopy:SetEnabled(armed and restoreRead~=nil and restoreRead.replace)
	place(host.restoreCopy,host,"TOPRIGHT",-pad,y)
	host.replaceCopy:ClearAllPoints()
	host.replaceCopy:SetPoint("RIGHT",host.restoreCopy,"LEFT",-A.metric("pillGap"),0)
	host.readCopy:ClearAllPoints()
	host.readCopy:SetPoint("RIGHT",host.replaceCopy,"LEFT",-A.metric("pillGap"),0)
	return y+control+pad
end

local function dropTidy(host)
	local held=host.held
	if not(held and not held.reason and held.count>0)then
		return
	end
	if tidyArmed~=held.count then
		tidyArmed=held.count
		A.optionsOutcome({("click Drop %d again to drop them from the players list"):format(held.count)})
		return
	end
	tidyArmed=nil
	local ok,why,reading,backup=A.tidyDrop(held.count)
	host.held=nil
	if ok then
		local lines={("dropped %s from the players list, about %d%% of the file. Their matches keep them, and "
			.."Rebuild the index brings them back"):format(counted(reading.count,"player","players"),reading.share)}
		A.say(lines[1])
		if type(backup)=="table"and not backup.ok then
			lines[2]=("the backup before it did not run: %s"):format(tostring(backup.reason))
		end
		A.dropHeldStoredSize()
		A.optionsOutcome(lines)
	elseif why=="moved"then
		A.optionsOutcome({"the count moved since the card drew it, so nothing was dropped. It reads again now"},true)
	else
		A.optionsOutcome({A.tidyLine(reading)},true)
	end
end

local function buildTidy(host)
	window.tidy=host
	host.drop=buildButton(host,"Drop",function()dropTidy(host)end)
	host.show=buildButton(host,"Show them",function()
		local held=host.held
		if held and not held.reason and held.count>0 and type(A.showNotesForTidy)=="function"then
			A.showNotesForTidy(held.guids)
		end
	end)
	host.lines={textOn(host,"cardLabel"),textOn(host,"cardLabel"),textOn(host,"cardLabel")}
	host:HookScript("OnHide",function(self)
		self.held=nil
		tidyArmed=nil
	end)
end

local function drawTidy(host)
	local pad=A.metric("setCardPad")
	if host.held==nil then
		local size=window.meter and window.meter.size
		host.held=A.tidyDryRun(size and size.total or nil)
	end
	local held=host.held
	local live=not held.reason and held.count>0
	if tidyArmed~=nil and tidyArmed~=(live and held.count or nil)then
		tidyArmed=nil
	end
	host.drop:SetText(live and("Drop %d"):format(held.count)or"Drop")
	A.fitControl(host.drop,A.metric("actionMin"))
	host.drop:SetEnabled(live)
	host.show:SetEnabled(live)

	local sentences,y=A.tidySentences(held),pad
	for i,line in ipairs(host.lines)do
		line:SetText(sentences[i]and sentences[i].."."or"")
		A.style(line,"cardLabel",i==1 and"dim"or"dimmer")
		place(line,host,"TOPLEFT",pad,y)
		line:SetPoint("RIGHT",host.show,"LEFT",-A.metric("pillGap"),0)
		y=y+A.fontSize("cardLabel")+2
	end
	place(host.drop,host,"RIGHT",-pad,(pad+y)/2)
	host.show:ClearAllPoints()
	host.show:SetPoint("RIGHT",host.drop,"LEFT",-A.metric("pillGap"),0)
	return y+pad
end

local function buildPause(host)
	window.pause=host
	host.line=textOn(host,"cardText")
	host.button=buildButton(host,"Pause an hour",function()
		if A.pausedUntil()~=nil then
			A.resumeRecording()
			A.optionsOutcome({"recording resumed"})
			return
		end
		local at=A.setPause()
		if at then
			A.optionsOutcome({("recording is paused until %s. A match already running is still recorded")
				:format(A.pauseClock(at))})
		else
			A.optionsOutcome({"no database, so the pause could not be stored"},true)
		end
	end)
	host:EnableMouse(true)
	host:SetScript("OnEnter",function(self)
		A.hoverLine(self,"Stop recording matches, duels and World PvP for an hour, on every character. A match "
			.."already running is still recorded, and the pause ends by itself.")
	end)
	host:SetScript("OnLeave",function()A.hideTooltip()end)
end

local function drawPause(host)
	local at=A.pausedUntil()
	host.line:SetText(at and("Paused until %s"):format(A.pauseClock(at))or"Pause recording")
	A.style(host.line,"cardText","text")
	host.button:SetText(at and"Resume"or"Pause an hour")
	A.fitControl(host.button,A.metric("actionMin"))
	local middle=A.metric("cardRow")/2
	place(host.line,host,"LEFT",A.metric("setCardPad"),middle)
	place(host.button,host,"RIGHT",-A.metric("setCardPad"),middle)
	return A.metric("cardRow")
end

local function buildPicture(host)
	window.picture=host
	host.picture=CreateFrame("Frame",nil,host)
	host.picture:SetSize(A.metric("announceCardPreviewW"),A.metric("announceCardPreviewH"))
	host.picture:SetPoint("CENTER",host,"CENTER",0,0)
	host.picture:EnableMouse(false)
end

local function drawPicture(host)
	A.announceCardPreview(host.picture)
	host.picture:SetAlpha(A.settingOff("announce")and 0.4 or 1)
	return A.metric("announceCardPreviewH")+A.metric("setCardPad")*2
end

local OWN_CARDS={
	{page="Alerts",title="HOW IT LOOKS",after="AT THE GATES",build=buildPicture,
		height=drawnHeight("options/gate-preview",drawPicture)},
	{page="Notes and players",title="TIDY",after="NOTE TEMPLATES",build=buildTidy,
		height=drawnHeight("options/tidy",drawTidy)},
	{page="Recording",title="PAUSE",after="WHAT IS RECORDED",build=buildPause,
		height=drawnHeight("options/pause",drawPause)},
	{page="Data and backups",title="STORED HISTORY",build=buildMeter,
		height=drawnHeight("options/meter",drawMeter)},
	{page="Data and backups",title="BACK UP AND RESTORE",after="STORED HISTORY",build=buildCopies,
		height=drawnHeight("options/backup",drawCopies)},
}
for _,own in ipairs(OWN_CARDS)do
	A.settingsCard(own.page,{title=own.title,build=own.build,height=own.height})
end

local function cardAt(cards,page,title)
	for i,card in ipairs(cards)do
		if card.page==page and(title==nil or card.title==title)then
			return i
		end
	end
	return nil
end

local function orderCards(cards)
	for _,own in ipairs(OWN_CARDS)do
		local card=table.remove(cards,cardAt(cards,own.page,own.title))
		local at=cardAt(cards,own.page,own.after)
		table.insert(cards,own.after and at+1 or at,card)
	end
end

local function lineOf(word)
	for _,card in ipairs(window.body.cards)do
		for _,line in ipairs(card.lines)do
			if line.row.key:lower()==word:lower()then
				return line
			end
		end
	end
	return nil
end

local function countsText()
	local parts={}
	for _,section in ipairs(A.settingSections())do
		local on,total=0,0
		for _,row in ipairs(A.settingList())do
			if row.section==section and row.kind=="check"then
				total=total+1
				on=on+(A.setting(row.key)and 1 or 0)
			end
		end
		if total>0 then
			parts[#parts+1]=("%s %d/%d"):format(PAGE_WORDS[section],on,total)
		end
	end
	return table.concat(parts,", ")
end

local function paneFigures()
	return A.unitFigure(window.body.pane:GetHeight()),A.unitFigure(window.body.scroll:GetHeight())
end

local function tracePaint()
	local state=A.settingsState()
	local inert={}
	for _,row in ipairs(state.rows)do
		if row.inert then
			inert[#inert+1]=row.key
		end
	end
	local onMeter=window.meter:GetParent():IsVisible()
	local content,room=paneFigures()
	A.trace("options",{
		section=currentPage(),
		counts=countsText(),
		find=state.find~=""and"typed"or nil,
		rows=#state.rows,
		total=state.listed,
		inert=#inert>0 and table.concat(inert,",")or nil,
		content=content,
		room=room,
		meter=onMeter and window.meter.figureText or nil,
		band=onMeter and window.meter.band or nil,
		meterRoom=onMeter and window.meter.roomPlace or nil,
		roomCard=(onMeter or nil)and window.meter.roomShown==true,
		slot=onMeter and restoreSlot or nil,
		outcome=(state.outcome~=nil)or nil,
	},"ui")
end

local function buildBody(host)
	local frame=CreateFrame("Frame",FRAME_NAME,host)
	frame:SetAllPoints(host)
	frame:Show()
	frame.host=host
	window=frame

	local body=A.settingsBody(frame)
	if not body then
		error("the settings tab did not build",0)
	end
	frame.body=body
	local inset=A.metric("setTabPad")
	body:SetPoint("TOPLEFT",frame,"TOPLEFT",-inset,inset)
	body:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",inset,-inset)
	body:Show()
	orderCards(body.cards)
	A.setControlTone(lineOf("erase").control,"loss")
	body:HookScript("OnShow",function()
		frame.fresh=true
		tracePaint()
	end)

	local function refreshPlates(cause)
		if type(A.announcePlateRefresh)=="function"then
			A.announcePlateRefresh(cause)
		end
		if type(A.tallyPlateRefresh)=="function"then
			A.tallyPlateRefresh(cause)
		end
	end
	local function gone()
		refreshPlates("window-hidden")
	end
	local function came()
		refreshPlates("window-shown")
	end
	host:HookScript("OnHide",gone)
	host:HookScript("OnShow",came)
	local history=host.GetParent and host:GetParent()or nil
	if type(history)=="table"and type(history.HookScript)=="function"then
		history:HookScript("OnHide",gone)
		history:HookScript("OnShow",came)
	end

	local lines=0
	for _,card in ipairs(body.cards)do
		lines=lines+#card.lines
	end
	A.trace("build",{kind="settings",state="built",panes=#body.pages,checks=lines},"ui")
	return frame
end

local function windowOrNil()
	if window then
		return window
	end
	if type(CreateFrame)~="function"then
		return nil
	end
	local host=type(A.windowPageHost)=="function"and A.windowPageHost("settings")or nil
	if not host then
		return nil
	end
	local built=A.buildWindowOnce("settings",buildBody,host)
	window=built or nil
	return window
end

local function windowShown()
	if not window then
		return false
	end
	return type(A.windowBodyShown)=="function"and A.windowBodyShown()=="settings"
end

function A.refreshOptionsWindow(walk)
	if not windowShown()then
		return false
	end
	if walk then
		A.dropHeldStoredSize()
	end
	if A.settingsPaint()==nil then
		return false
	end
	tracePaint()
	return true
end

function A.optionsChooseSlot(slot)
	if slot~="current"and slot~="pinned"then
		return false
	end
	if restoreSlot~=slot then
		restoreSlot=slot
		restoreRead=nil
	end
	A.refreshOptionsWindow()
	return true
end

function A.optionsFind(text)
	currentPage()
	A.settingsFind(type(text)=="string"and text or"")
	if not A.refreshOptionsWindow()then
		return nil
	end
	return#A.settingsState().rows
end

function A.optionsState()
	local state=A.settingsState()
	return state and state.find or"",restoreSlot,restoreArmedNow(),currentPage()
end

function A.paintPageBody(page,width,height)
	if page=="about"then
		return type(A.paintAboutBody)=="function"and A.paintAboutBody(width,height)or false
	end
	if page~="settings"or not window then
		return false
	end
	if window.fresh then
		window.fresh=nil
		return true
	end
	return A.refreshOptionsWindow()
end

function A.dropHeldStoredSize()
	if window and window.meter then
		dropSize(window.meter)
	end
	if window and window.tidy then
		window.tidy.held=nil
	end
	tidyArmed=nil
end

local function traceOpen(word)
	local db=A.db()
	local column,viewport=paneFigures()
	A.trace("open",{source="options",n=db and#db.matches or nil,section=currentPage(),word=word,
		viewport=viewport,column=column,theme=A.theme()},"ui")
end

function A.showOptionsWindow(word)
	if not windowOrNil()then
		return false
	end
	local shown=type(A.showWindowBody)=="function"and A.showWindowBody("settings")or false
	traceOpen(word)
	return shown
end

function A.showOptionsSection(word,target)
	local page=A.optionsPageFor(word,target)
	if page==nil then
		return false
	end
	local typed=word
	if word=="all"and target~=nil then
		typed="all "..tostring(target)
	end
	if windowShown()then
		A.timedSwitch("section",currentPage(),function()
			local started=A.switchClock()
			A.settingsShow(sectionOf(page))
			A.switchPhase("options",started)
		end,currentPage)
		tracePaint()
		traceOpen(typed)
		return true
	end
	chosenPage=page
	A.settingsShow(sectionOf(page))
	return A.showOptionsWindow(typed)
end

function A.settingsRefused()
	local where=A.optionsDirections()
	return"the settings could not be opened. "..(where and("The game's Options holds the same switches: "
		..where..". ")or"").."/pvph alert and /pvph minimap set the same switches"
end

function A.openSettings()
	if A.showOptionsWindow()then
		return"window"
	end
	A.trace("fallback",{source="settings",state=A.optionsDirections()and"directions"or"refused"},"ui")
	return nil
end

function A.hideOptionsWindow()
	if not windowShown()then
		return false
	end
	return type(A.hideWindow)=="function"and A.hideWindow()or false
end

function A.optionsWindowShown()
	return windowShown()
end

function A.toggleOptionsWindow()
	if windowShown()then
		return A.hideOptionsWindow()
	end
	return A.showOptionsWindow()
end

function A.toggleSettings()
	if windowShown()then
		A.toggleOptionsWindow()
		return"closed"
	end
	return A.openSettings()
end

local CLICKS={
	erase={row="erase"},
	store={row="store"},
	paste={row="settingsString"},
	backup={card="copies",field="backup"},
	readcopy={card="copies",field="readCopy"},
}

local hoveredRow

local function bodyRefusal()
	return"refused",window==nil and"not-built"or"closed"
end

function A.optionsClick(word)
	if not windowShown()then
		return bodyRefusal()
	end
	local at=CLICKS[word]
	if at==nil then
		return"refused","unknown"
	end
	return A.clickControl(at.row and lineOf(at.row).control or window[at.card][at.field])
end

function A.optionsSwitch(word,state)
	if not windowShown()then
		return bodyRefusal()
	end
	local line=lineOf(word)
	if line==nil or line.row.kind~="check"then
		return"refused","unknown"
	end
	local key,toggle=line.row.key,line.control
	local db=A.db()
	local ui=type(db)=="table"and type(db.ui)=="table"and db.ui or nil
	local held=ui and ui.switchPutBack or nil
	local wanted
	if state=="back"then
		if type(held)~="table"or held[key]==nil then
			return"refused","nothing-held"
		end
		wanted=held[key]
	else
		wanted=state=="on"
	end
	if not(toggle:IsVisible()and toggle:IsEnabled())then
		return A.clickControl(toggle)
	end
	local before=A.setting(key)
	toggle:SetChecked(wanted)
	local clicked,reason=A.clickControl(toggle)
	if clicked~="clicked"then
		return clicked,reason
	end
	db=A.db()
	db.ui=db.ui or{}
	if state=="back"then
		db.ui.switchPutBack[key]=nil
		if next(db.ui.switchPutBack)==nil then
			db.ui.switchPutBack=nil
		end
	else
		db.ui.switchPutBack=db.ui.switchPutBack or{}
		if db.ui.switchPutBack[key]==nil then
			db.ui.switchPutBack[key]=before
		end
	end
	return"clicked",A.setting(key)and"on"or"off"
end

function A.optionsHover(word)
	if word==nil then
		if hoveredRow~=nil then
			hoveredRow:GetScript("OnLeave")(hoveredRow)
			hoveredRow=nil
		end
		return"hidden"
	end
	if not windowShown()then
		return bodyRefusal()
	end
	local line=lineOf(word)
	if line==nil then
		return"refused","unknown"
	elseif not line:IsVisible()then
		return"refused","not-drawn"
	end
	line:GetScript("OnEnter")(line)
	hoveredRow=line
	return"shown"
end

function A.optionsScroll(notches)
	if not windowShown()then
		return bodyRefusal()
	end
	local scroll=window.body.scroll
	local wheel=scroll:GetScript("OnMouseWheel")
	if wheel==nil then
		return"refused","no-wheel"
	end
	if type(notches)=="number"then
		for _=1,math.abs(notches)do
			wheel(scroll,notches>0 and-1 or 1)
		end
	else
		for _=1,200 do
			local before=scroll:GetVerticalScroll()
			wheel(scroll,notches=="top"and 1 or-1)
			if scroll:GetVerticalScroll()==before then
				break
			end
		end
	end
	return"scrolled",scroll:GetVerticalScroll(),scroll:GetVerticalScrollRange()
end

function A.optionsStep(key,which)
	if not windowShown()then
		local _,reason=bodyRefusal()
		return reason
	end
	local line=lineOf(key)
	local button=line and line.row.kind=="number"and(which=="plus"or which=="minus")
		and line.control[which]or nil
	local clicked,reason=A.clickControl(button)
	if reason=="not-drawn"then
		return reason
	end
	return clicked,reason
end

local function valueText(key,value)
	return tostring(A.settingShown(key,value))
end

function A.optionsReadLines()
	local lines,apart,drawn={},0,{}
	for _,held in ipairs(A.settingsPageRows())do
		drawn[held.key]=true
		if held.control=="button"then
			lines[#lines+1]=("%s: %s, button, %s"):format(held.section,held.label,A.settingShown(held.key))
		else
			local reads,stored=held.read and valueText(held.key,held.value)or"unread",valueText(held.key)
			apart=apart+(reads~=stored and 1 or 0)
			lines[#lines+1]=("%s: %s, %s, reads %s, stored %s"):format(held.section,held.label,held.control,reads,
				stored)
		end
	end
	local missing=0
	for _,row in ipairs(A.settingList())do
		if not row.tabOnly and not drawn[row.key]then
			missing=missing+1
			lines[#lines+1]=("%s: %s is not on the page"):format(row.section,row.label)
		end
	end
	local state=windowShown()and A.settingsState()or nil
	if state then
		lines[#lines+1]=("tab: %s, %d of %d rows drawn"):format(state.page or"a find",#state.rows,state.listed)
		for _,held in ipairs(state.rows)do
			local shown=held.control=="entry"and((held.value or"")~=""and"words"or"nothing")or held.value
			lines[#lines+1]=("tab: %s, %s, shows %s%s"):format(held.label,held.control,shown or"nothing",
				held.inert and", inert"or"")
		end
	end
	return lines,apart,missing
end
