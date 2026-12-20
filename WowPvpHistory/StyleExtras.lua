-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local RESULT_PAIRS={
	green={
		win={0.310,0.780,0.470},
		loss={0.880,0.360,0.340},
		heatWin={0.310,0.780,0.471},
		heatLoss={0.878,0.361,0.341},
		underWin={0.310,0.780,0.470,0.30},
		underLoss={0.880,0.360,0.340,0.30},
	},
	blue={
		win={0.486,0.765,1.000},
		loss={0.851,0.400,0.102},
		heatWin={0.486,0.765,1.000},
		heatLoss={0.851,0.400,0.102},
		underWin={0.486,0.765,1.000,0.30},
		underLoss={0.851,0.400,0.102,0.30},
	},
	white={
		win={1,1,1},
		loss={0.451,0.478,0.518},
		heatWin={1,1,1},
		heatLoss={0.451,0.478,0.518},
		underWin={1,1,1,0.30},
		underLoss={0.451,0.478,0.518,0.30},
	},
}
local DEFAULT_PAIR="green"

local function storedPairName()
	local db=A.db and A.db()
	local ui=db and db.ui
	local stored=type(ui)=="table"and ui.resultPair or nil
	if type(stored)=="string"and RESULT_PAIRS[stored]then
		return stored
	end
	return DEFAULT_PAIR
end

function A.resultPairOverlay()
	local pair=storedPairName()
	return pair,RESULT_PAIRS[pair]
end

function A.resultPair()
	return storedPairName()
end

function A.resultPairChoices()
	return{
		{value="green",label="Green and red",tooltip="Wins in green, losses in red."},
		{value="blue",label="Blue and orange",tooltip="Wins in blue, losses in orange."},
		{value="white",label="White and gray",tooltip="Wins in white, losses in gray."},
	}
end

function A.resultPairColor(pair,entry)
	local held=RESULT_PAIRS[pair]
	local c=held and held[entry]
	if c==nil then
		return nil
	end
	return c[1],c[2],c[3],c[4]
end

function A.setResultPair(name,via)
	if type(name)~="string"or RESULT_PAIRS[name]==nil then
		return false
	end
	local db=A.db and A.db()
	if not(db and type(db.ui)=="table")then
		return false
	end

	local moved=storedPairName()~=name
	if moved then
		db.ui.resultPair=name~=DEFAULT_PAIR and name or nil
		A.repaintTheme(A.notifyResultPairSetting)
	end
	if type(A.trace)=="function"then
		A.trace("palette",{pair=name,largeText=A.largeText(),dense=A.denseRows(),via=via or"call",
			state=moved and"moved"or"drawn"},"ui")
	end
	return moved
end

A.REGISTERS={"fault","standing","event","routine"}

local REGISTER_TEXT={
	fault="fault",standing="standing",event="event",routine="routine",
}
local REGISTER_MARK={
	fault="fault",standing="standing",event="event",routine="ok",
}

function A.registerEscape(register)
	local name=REGISTER_TEXT[register]
	if not name then
		return nil
	end
	return A.colorEscape(name)
end

function A.registerMark(register)
	return REGISTER_MARK[register]
end

local specIcons=nil
local specIDs=nil
local specIconMissed={}

local SPEC_SHORT={
	[71]="Arms",
	[72]="Fury",
	[73]="Prot War",
	[65]="Holy Pal",
	[66]="Prot Pal",
	[70]="Ret",
	[253]="BM",
	[254]="MM",
	[255]="Surv",
	[259]="Sin",
	[260]="Outlaw",
	[261]="Sub",
	[256]="Disc",
	[257]="Holy Priest",
	[258]="Shadow",
	[250]="Blood",
	[251]="Frost DK",
	[252]="Unholy",
	[262]="Ele",
	[263]="Enh",
	[264]="Resto Shaman",
	[62]="Arcane",
	[63]="Fire",
	[64]="Frost Mage",
	[265]="Aff",
	[266]="Demo",
	[267]="Destro",
	[268]="Brew",
	[270]="MW",
	[269]="WW",
	[102]="Boomkin",
	[103]="Feral",
	[104]="Bear",
	[105]="Resto Druid",
	[577]="Havoc",
	[581]="Veng",
	[1480]="Devourer",
	[1467]="Dev",
	[1468]="Pres",
	[1473]="Aug",
}

local function buildSpecIcons()
	local out,ids={},{}
	local count=type(GetNumClasses)=="function"and GetNumClasses()or 0
	local specInfo=type(C_SpecializationInfo)=="table"and C_SpecializationInfo or nil
	local numSpecs=(specInfo and type(specInfo.GetNumSpecializationsForClassID)=="function"
		and specInfo.GetNumSpecializationsForClassID)or nil
	if type(GetClassInfo)~="function"or type(GetSpecializationInfoForClassID)~="function"
		or numSpecs==nil or type(count)~="number"then
		return out,ids
	end
	for classID=1,count do
		local okClass,_,token=pcall(GetClassInfo,classID)
		local okCount,specs=pcall(numSpecs,classID)
		if okClass and type(token)=="string"and okCount and type(specs)=="number"then
			local byName=out[token]or{}
			out[token]=byName
			local idByName=ids[token]or{}
			ids[token]=idByName
			for index=1,specs do
				for _,sex in ipairs({2,3})do
					local ok,id,name,_,icon=pcall(GetSpecializationInfoForClassID,classID,index,sex)
					if ok and type(name)=="string"and name~=""then
						if icon~=nil then
							byName[name]=icon
						end
						if type(id)=="number"then
							idByName[name]=id
						end
					end
				end
			end
		end
	end
	return out,ids
end

local function ensureSpecTables()
	if specIcons==nil or specIDs==nil then
		local ok,built,ids=pcall(buildSpecIcons)
		specIcons=ok and type(built)=="table"and built or{}
		specIDs=ok and type(ids)=="table"and ids or{}
	end
	return specIcons,specIDs
end

function A.specShortName(classToken,spec)
	local id=A.specID(classToken,spec)
	return id~=nil and SPEC_SHORT[id]or nil
end

local HEALER_SPECS={
	[65]=true,[256]=true,[257]=true,[264]=true,[270]=true,[105]=true,[1468]=true,
}

function A.specID(classToken,spec)
	if type(classToken)~="string"or type(spec)~="string"or spec==""then
		return nil
	end
	local _,ids=ensureSpecTables()
	local idByName=ids[classToken]
	local id=type(idByName)=="table"and idByName[spec]or nil
	return type(id)=="number"and id or nil
end

function A.specHealer(classToken,spec)
	local id=A.specID(classToken,spec)
	if id==nil then
		return nil
	end
	return HEALER_SPECS[id]==true
end

function A.chipShortText(cell)
	if type(cell)~="table"then
		return A.chipText(cell)
	end
	return A.specShortName(cell.classToken,cell.spec)or A.chipText(cell)
end

function A.chipFormText(member,form)
	local spelled={spec=member.spec,class=member.class,classToken=member.classToken}
	return form=="short"and A.chipShortText(spelled)or A.chipText(spelled)
end

function A.specIcon(classToken,spec)
	if type(classToken)~="string"or type(spec)~="string"or spec==""then
		return nil
	end
	local icons=ensureSpecTables()
	local byName=icons[classToken]
	local icon=type(byName)=="table"and byName[spec]or nil
	if icon==nil then
		local missKey=classToken.."/"..spec
		if not specIconMissed[missKey]then
			specIconMissed[missKey]=true
			if type(A.trace)=="function"then
				A.trace("specIcon",{spec=spec,class=classToken,
					reason=next(icons)==nil and"no-table"or"no-match"},"ui")
			end
		end
	end
	return icon
end

function A.classIconAtlas(classToken)
	if type(classToken)~="string"or classToken==""then
		return nil
	end
	local lookup=rawget(_G,"GetClassAtlas")
	if type(lookup)~="function"then
		return nil
	end
	local ok,atlas=pcall(lookup,classToken)
	if not ok or type(atlas)~="string"or atlas==""then
		return nil
	end
	if type(C_Texture)~="table"or type(C_Texture.GetAtlasInfo)~="function"then
		return nil
	end
	local known,info=pcall(C_Texture.GetAtlasInfo,atlas)
	if not known or type(info)~="table"then
		return nil
	end
	return atlas
end

function A.rosterIcon(classToken,spec)
	local icon=A.specIcon(classToken,spec)
	if icon~=nil then
		return"spec",icon
	end
	if type(classToken)~="string"or classToken==""then
		return"blank",nil
	end
	local atlas=A.classIconAtlas(classToken)
	if atlas~=nil then
		return"class",atlas
	end
	return"square",nil
end

function A.resetSpecIcons()
	specIcons=nil
	specIDs=nil
	specIconMissed={}
end

local specDraws={icons=0,squares=0}

function A.specDrawCounts()
	return specDraws.icons,specDraws.squares
end

function A.clearSpecDraws()
	specDraws.icons,specDraws.squares=0,0
end

function A.drawSpec(cell,classToken,spec,room,opts)
	opts=type(opts)=="table"and opts or{}
	if type(cell)~="table"or cell.icon==nil then
		return nil,0
	end
	local icon,name=cell.icon,cell.name
	local size=type(opts.size)=="number"and opts.size or A.metric("compSwatch")
	local alpha=opts.faint and 0.4 or 1
	local art=A.specIcon(classToken,spec)
	local kind
	if art~=nil then
		icon:SetTexture(art)
		kind="icon"
		specDraws.icons=specDraws.icons+1
	else
		icon:SetColorTexture(A.classColor(classToken))
		kind="square"
		specDraws.squares=specDraws.squares+1
	end
	icon:SetVertexColor(1,1,1,alpha)
	icon:SetSize(size,size)
	icon:Show()
	if name==nil then
		return kind,size
	end

	local gap=type(opts.gap)=="number"and opts.gap or A.metric("chipGap")
	local spelled={spec=spec,class=opts.class,name=opts.fallback,classToken=classToken}
	local text=opts.short and A.chipShortText(spelled)or A.chipText(spelled)
	A.style(name,opts.role or"bodyText",opts.faint and"underText"or"text")
	if not opts.faint then
		name:SetTextColor(A.classColor(classToken))
	end
	name:ClearAllPoints()
	name:SetPoint("LEFT",icon,"RIGHT",gap,0)
	name:SetText(text)
	local wide=A.textRoom(name,text)
	local nameRoom=type(room)=="number"and math.floor(room-size-gap)or wide
	if nameRoom<1 or wide<=0 then
		name:SetText("")
		name:SetWidth(0)
		name:Hide()
		return kind,size
	end
	local drawn=math.min(wide,nameRoom)
	name:SetWidth(wide>nameRoom and nameRoom or 0)
	name:Show()
	return kind,size+gap+drawn
end

function A.drawComp(cells,members,room,opts)
	if type(cells)~="table"then
		return 0
	end
	members=type(members)=="table"and members or{}
	local count=math.min(#members,#cells)
	local gap=opts and type(opts.between)=="number"and opts.between or A.metric("compChipGap")
	local each=nil
	if type(room)=="number"and count>0 then
		each=math.floor((room-gap*(count-1))/count)
	end
	local width,previous=0,nil
	for i=1,#cells do
		local cell,m=cells[i],members[i]
		if i<=count and type(m)=="table"then
			if previous~=nil then
				cell.icon:ClearAllPoints()
				cell.icon:SetPoint("LEFT",previous,"RIGHT",gap,0)
				width=width+gap
			end
			local pairOpts={faint=opts and opts.faint,role=opts and opts.role,class=m.class,
				size=opts and opts.size,gap=opts and opts.gap,short=opts and opts.short}
			local _,drawn=A.drawSpec(cell,m.classToken,m.spec,each,pairOpts)
			width=width+drawn
			previous=(cell.name~=nil and cell.name:IsShown())and cell.name or cell.icon
		else
			cell.icon:Hide()
			if cell.name~=nil then
				cell.name:Hide()
			end
		end
	end
	return width
end

function A.repaintOthers()
	if type(A.refreshNotes)=="function"then
		pcall(A.refreshNotes)
	end
	if type(A.refreshCompareWindow)=="function"and type(A.compareWindowShown)=="function"
		and A.compareWindowShown()then
		pcall(A.refreshCompareWindow)
	end
	if type(A.overlayRepaint)=="function"then
		pcall(A.overlayRepaint,"setting","palette")
	end
	if type(A.tallyPlateRefresh)=="function"then
		pcall(A.tallyPlateRefresh,"palette")
	end
end

function A.trackBase()
	return A.metric("rowBar")-A.metric("rowDamageValue")
end

function A.askCardHeight(captioned)
	local height=A.metric("cardPad")*2+A.fontSize("label")+A.metric("cardLabelGap")
		+A.fontSize("bodyText")
	if captioned==true then
		height=height+A.fontSize("note")+A.metric("cardCaptionGap")
	end
	return height
end

function A.askCardOverRoom(room)
	if type(room)~="number"then
		return 0
	end
	return math.max(0,math.floor(room))
end

local function positiveOrNought(value)
	return(type(value)=="number"and value>0)and value or 0
end

function A.askCardRow(parts,room)
	parts=type(parts)=="table"and parts or{}
	local held=(type(room)=="number"and room>0)and room or 0
	local function need(key)
		return positiveOrNought(parts[key])
	end

	local gap=A.metric("cardHeadGap")
	local out={rate=need("rate")>0,record=need("record")>0,over=need("over")>0}
	local function cluster()
		local wide,count=0,0
		for _,key in ipairs({"rate","record","over"})do
			if out[key]then
				wide=wide+need(key)
				count=count+1
			end
		end
		return wide+(count>1 and(count-1)*gap or 0)
	end

	for _,key in ipairs({"over","record"})do
		local wide=cluster()
		if wide==0 or need("name")+gap+wide<=held then
			break
		end
		out[key]=false
	end

	out.width=cluster()
	out.drop=A.metric("cardPad")+A.fontSize("label")+A.metric("cardLabelGap")
	out.under=A.metric("cardCaptionGap")
	return out
end

function A.cutTexts(fontStrings)
	local cut,shown,unread=0,0,0
	for _,text in ipairs(type(fontStrings)=="table"and fontStrings or{})do
		local okShown,isShown=pcall(text.IsShown,text)
		if okShown and type(isShown)~="nil"and not A.canRead(isShown)then
			unread=unread+1
		elseif okShown and isShown then
			shown=shown+1
			local ok,truncated=pcall(text.IsTruncated,text)
			if ok and A.canRead(truncated)and type(truncated)=="boolean"then
				cut=cut+(truncated and 1 or 0)
			else
				unread=unread+1
			end
		end
	end
	return unread==0 and cut or nil,shown
end

function A.fittedForm(fontString,room,forms)
	if type(forms)~="table"or#forms==0 then
		return nil,nil,false
	end
	room=A.unitFigure(room)
	if room==nil or room<=0 then
		return nil,nil,false
	end
	for i=1,#forms do
		local text=forms[i]
		if type(text)=="string"and text~=""and A.textRoom(fontString,text)<=room then
			return text,i,true
		end
	end
	return nil,nil,true
end

function A.metRowWidths(room,roundsNeed,whereNeed,whenNeed)
	local gap=A.metric("rowCellGap")
	local squares=(A.metric("rowPip")+A.metric("rowPipGap"))*6
	local function given(value)
		return type(value)=="number"and value>0 and value or nil
	end
	local widths={
		lead=gap,
		id=math.max(A.metric("rowColMatch"),A.headerFloor("MATCH")),
		when=math.max(given(whenNeed)or A.metric("rowColWhen"),A.headerFloor("WHEN")),
		squares=squares,
		rounds=given(roundsNeed)or A.labelRoom("6 of 6"),
		change=math.max(A.metric("metChange"),A.headerFloor("CHANGE")),
		rating=math.max(A.metric("metRating"),A.headerFloor("RATING")),
	}
	widths.rounds=math.max(widths.rounds,A.headerFloor("ROUNDS")-squares-gap)
	local fixed=widths.lead+widths.id+widths.when+widths.squares+widths.rounds+widths.change
		+widths.rating+gap*6
	local held=type(room)=="number"and room or 0
	widths.leftover=math.max(0,math.floor(held-fixed))
	widths.where=math.min(math.max(given(whereNeed)or 0,A.headerFloor("WHERE")),widths.leftover)
	local at={id=widths.lead}
	at.when=at.id+widths.id+gap
	at.where=at.when+widths.when+gap
	at.squares=at.where+widths.where+gap
	at.rounds=at.squares+widths.squares+gap
	at.change=at.rounds+widths.rounds+gap
	at.rating=at.change+widths.change+gap
	widths.at=at
	return widths,fixed<=held
end

function A.metGridWidths(room,byRound,foes)
	local gap=A.metric("rowCellGap")
	local widths={
		lead=gap,
		match=math.max(A.metric("rowColMatch"),A.headerFloor("MATCH")),
		round=byRound and A.headerFloor("ROUND")or 0,
		result=A.headerFloor("RESULT"),
	}
	local fixed=widths.lead+widths.match+widths.result+gap*2
		+(byRound and(widths.round+gap)or 0)
	widths.side=math.max(0,math.floor((type(room)=="number"and room or 0)-fixed))
	widths.foes=0
	if foes then
		local shared=math.max(0,widths.side-gap)
		widths.side=math.floor(shared/2)
		widths.foes=math.max(shared-widths.side,A.headerFloor("ENEMY COMP"))
	end
	widths.side=math.max(widths.side,A.headerFloor("YOUR SIDE"))
	return widths
end

function A.headerFloor(text)
	local room=A.labelRoom(text)
	if room<=0 then
		return 0
	end
	return math.ceil(room/A.metric("compHeadRoom"))
end

local LEAN_CUTS={"style","windows","choices","summary","tally"}

function A.leanCuts()
	local cuts={}
	for i=1,#LEAN_CUTS do
		cuts[i]=LEAN_CUTS[i]
	end
	return cuts
end

A.STAR_TEXTURE="Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"

local METRICS=A.UI_CONFIG.metrics

local heldWidth=nil

local widthPinned=false

function A.windowWidth()
	if heldWidth~=nil then
		return heldWidth
	end
	return METRICS.frameWidth
end

function A.withWindowWidth(frame,fn,...)
	if type(fn)~="function"then
		return nil
	end
	if widthPinned then
		return fn(...)
	end
	if type(frame)=="table"then
		local ok,width=pcall(frame.GetWidth,frame)
		if ok and type(width)=="number"and width>0 then
			heldWidth=width
		end
	end
	widthPinned=true
	local ok,first,second=pcall(fn,...)
	widthPinned=false
	if not ok then
		error(first,0)
	end
	return first,second
end

function A.bodyWidth(width)
	if type(width)~="number"or width<=0 then
		width=A.windowWidth()
	end
	return math.max(0,width-METRICS.margin*2-METRICS.paneRightPad)
end

function A.listSplitWidth()
	return METRICS.listWidth
end

function A.paneWidth()
	return A.bodyWidth()-METRICS.paneSplitGap-A.listSplitWidth()
end

function A.rosterRowWidth(look,objectives)
	local gap=METRICS.rowCellGap
	local left=METRICS.classEdge+METRICS.rowNamePad+METRICS.rowName
	local honor=gap+A.rosterHonorWidth()
	if look=="team"then
		local cells=type(objectives)=="number"and math.max(0,math.min(objectives,
			METRICS.rowObjectiveMax))or 0
		local right=honor+gap+METRICS.rowDispels+gap+METRICS.rowKb+gap+METRICS.rowHeal
			+gap+METRICS.rowHealBar+gap+METRICS.rowDamageValue+gap+METRICS.rowDamageBar
			+cells*(gap+METRICS.rowObjective)
			+gap+METRICS.rowRole+gap+METRICS.rowSpec
		return left+METRICS.rowIcon+METRICS.headCrestGap+gap+right
	end
	local right=honor+gap+METRICS.rowDispels
		+gap+METRICS.rowKb+gap+METRICS.rowHeal+gap+METRICS.rowBar
		+gap+METRICS.rowRole+gap+METRICS.rowSpec
	return left+gap+right
end

function A.rosterHonorWidth()
	local floor=A.headerFloor(A.honorHeader())
	local cell=A.metric("rowHonor")
	return floor>cell and floor or cell
end

function A.objectiveCellWidth(short)
	local floor=type(short)=="string"and A.headerFloor(short)or 0
	local cell=A.metric("rowObjective")
	return floor>cell and floor or cell
end

function A.askSplitWidth(width)
	return math.max(0,math.floor((A.bodyWidth(width)-METRICS.paneSplitGap)/2))
end

function A.askPaneWidth(width)
	if width==nil and((type(A.askAcross)=="function"and A.askAcross())
		or(type(A.specsShowing)=="function"and A.specsShowing())
		or(type(A.tableViewShowing)=="function"and A.tableViewShowing()~=nil))then
		return A.bodyWidth()
	end
	return math.max(0,A.bodyWidth(width)-METRICS.paneSplitGap-A.askSplitWidth(width))
end

function A.askTableWidth(width)
	return math.max(0,A.askPaneWidth(width)-METRICS.rowLabelPad)
end

local function columnFurniture(count)
	if type(count)~="number"or count<1 then
		return 0
	end
	return METRICS.rowLabelPad*2+METRICS.rowCellGap*(count-1)
end

function A.askColumnShares(room)
	if type(room)~="number"or room<=0 then
		room=A.askTableWidth()
	end
	local furniture=columnFurniture(4)
	local met=math.floor(room/10)
	local record=math.floor(room*2/5)
	local rate=math.floor(room/9)
	local metFloor,recordFloor,rateFloor=0,0,0
	if type(A.askColumnFloors)=="function"then
		metFloor,recordFloor,rateFloor=A.askColumnFloors()
	end
	met=math.max(met,metFloor)
	record=math.max(record,recordFloor)
	rate=math.max(rate,rateFloor)
	local name=math.max(0,room-furniture-met-record-rate)
	return name,met,record,rate,room
end

local ASK_SHARES={askName=1,askMet=2,askRecord=3,askRate=4}

function A.barSplit(bar,share)
	if type(bar)~="number"or bar<=0 or type(share)~="number"or share~=share then
		return nil,nil
	end
	if share>1 then
		share=1
	end
	local win=(share<=0)and 0 or math.max(1,math.floor(bar*share))
	if win>=bar and share<1 then
		win=bar-1
	end
	return win,bar-win
end

local DENSE_PAD=4

function A.listRowTwoLine()
	local line=A.fontSize("bodyText")+2
	return math.max(A.metric("rowListRow"),line*2+DENSE_PAD)
end

local function storeHeight()
	return A.metric("headerHeight")+A.metric("optionsRow")+4*A.metric("storeRow")+A.metric("margin")*2
end

local function compareFoot()
	return A.metric("controlHeight")+A.metric("paneGap")
end

local function compareFloorHeight()
	return A.metric("headerHeight")+A.metric("compareHead")+A.metric("paneGap")+compareFoot()
		+A.metric("margin")
end

local COMPUTED={
	storeHeight=storeHeight,
	compareFoot=compareFoot,
	compareFloorHeight=compareFloorHeight,
}

function A.computedMetric(name)
	local share=ASK_SHARES[name]
	if share~=nil then
		return(select(share,A.askColumnShares()))
	end
	local fn=COMPUTED[name]
	if fn then
		return fn()
	end
	return nil
end

function A.tileHeight()
	return A.metric("tilePad")*2
		+A.fontSize("label")+A.metric("tileLabelGap")
		+A.fontSize("number")
end

function A.noteRowHeight()
	return A.fontSize("note")+A.metric("plotNotePad")
end

function A.readingHeight(lines,collapsed)
	local count=type(lines)=="number"and lines or 0
	if count<0 then
		count=0
	end
	if count==0 or collapsed==true then
		return 0
	end
	return A.metric("readingPad")*2+count*A.metric("readingRow")+A.metric("readingGap")
end

function A.readingReserve()
	return A.readingHeight(4)
end

function A.readingRoom(headline)
	local room=A.summaryHeight(headline)-A.stripHeight(headline)-A.metric("stripGap")
		-A.noteRowHeight()
	if room<0 then
		room=0
	end
	return room
end

function A.plotFoot()
	return A.fontSize("note")+4
end

function A.plotFoldHeight()
	local row=A.metric("plotLabelDrop")
	local segment=A.metric("segmentHeight")
	if segment>row then
		row=segment
	end
	return row
end

function A.plotCeiling()
	return A.metric("plotHeight")+A.readingReserve()
end

function A.plotFloor()
	local face=A.fontSize("note")
	local stack=(A.metric("plotTickMax")+1)*face
	local curve=stack
	local curveMin=A.metric("plotCurveMin")
	if curve<curveMin then
		curve=curveMin
	end
	return A.metric("plotLabelDrop")+curve+A.plotFoot()
end

function A.plotTicks(height)
	if type(height)~="number"or height<A.plotFloor()then
		return nil,"floor"
	end
	local most=A.metric("plotTickMax")
	local box=height-A.metric("plotLabelDrop")-A.plotFoot()
	local inner=math.floor(box/A.fontSize("note"))+1-2
	if inner<most then
		return inner,"box"
	end
	return most,nil
end

local COMP_NOTE_LINES=2

function A.compPaneStack(opts)
	opts=type(opts)=="table"and opts or{}
	local drawsTable=opts.table~=false

	local out={}
	out.heading=2+A.fontSize("section")
	out.compHead=4+A.fontSize("label")+6
	out.note=6+(opts.note==false and 0 or COMP_NOTE_LINES*A.fontSize("note"))
	out.group=(drawsTable and opts.group==true)and(4+A.fontSize("label")+4)or 0
	out.paneHead=drawsTable and(A.metric("rowHeadRow")+(opts.group==true and 0 or 4))or 0
	out.row=drawsTable and A.metric("rowHeight")or 0

	out.above=out.heading+out.compHead+2
	out.below=out.note+out.group+out.paneHead+out.row
	return out
end

function A.compBandRoom(host,opts)
	opts=type(opts)=="table"and opts or{}
	local stack=A.compPaneStack(opts)
	local floor=A.metric("compRow")
	if type(host)~="number"or host<=0 then
		return floor,stack
	end
	host=A.unitFigure(host)or host
	local wanted=(type(opts.wanted)=="number"and opts.wanted>0)and opts.wanted or nil
	local below=stack.below
	if wanted~=nil and opts.table~=false then
		below=below-stack.row+wanted
	end
	local room=host-stack.above-below
	if opts.table~=false and wanted==nil then
		local share=math.floor(host*0.5)
		if share<room then
			room=share
		end
	end
	if room<floor then
		room=floor
	end
	return room,stack
end

function A.compColumnTop(parts)
	parts=type(parts)=="table"and parts or{}
	local band=positiveOrNought(parts.band)

	local noteTop
	local headingFoot=2+positiveOrNought(parts.heading)
	local anchorFoot,anchorDrop=headingFoot,4
	if parts.head~=nil then
		anchorFoot,anchorDrop=headingFoot+4+positiveOrNought(parts.head),2
	end
	if band>0 then
		noteTop=anchorFoot+anchorDrop+band+6
	elseif parts.heading==nil then
		noteTop=2
	else
		noteTop=anchorFoot+anchorDrop+6
	end
	local noteFoot=noteTop+positiveOrNought(parts.note)

	return noteFoot+8+positiveOrNought(parts.title),noteFoot
end

function A.specViewStack(parts)
	parts=type(parts)=="table"and parts or{}
	local foot=positiveOrNought(parts.foot)
	return 2+positiveOrNought(parts.heading),foot>0 and(foot+A.metric("paneGap"))or 0
end

function A.askPaneRoom(parts)
	parts=type(parts)=="table"and parts or{}
	if type(parts.host)~="number"then
		return nil
	end
	local room=parts.host-2-positiveOrNought(parts.heading)
		-(parts.noteOver and METRICS.paneGap or 4)-positiveOrNought(parts.head)
		-METRICS.paneGap-positiveOrNought(parts.note)-positiveOrNought(parts.band)
	if room<0 then
		room=0
	end
	return room
end

function A.askTableRow(key)
	return A.metric(key=="builds"and"rowListRow"or"rowHeight")
end

function A.askBandRoom(host,parts)
	parts=type(parts)=="table"and parts or{}
	local wanted=positiveOrNought(parts.wanted)
	if type(host)~="number"or host<=0 or wanted<=0 then
		return 0
	end
	host=A.unitFigure(host)or host

	local tableRow=positiveOrNought(parts.tableRow)>0 and parts.tableRow or METRICS.rowHeight
	local spare=host-2-positiveOrNought(parts.heading)-4-positiveOrNought(parts.head)
		-METRICS.paneGap-positiveOrNought(parts.note)-METRICS.paneGap-tableRow
	local room=wanted
	local share=math.floor(host*0.5)
	if share<room then
		room=share
	end
	if spare<room then
		room=spare
	end
	if room<METRICS.rowHeight then
		return 0
	end
	return room-room%METRICS.rowHeight
end

function A.windowFootBand()
	return METRICS.paneGap+A.fontSize("rowNote")
end

function A.windowFootRuleY()
	return METRICS.margin+A.fontSize("rowNote")+math.floor(METRICS.paneGap/2)
end

function A.bodyFloor()
	return METRICS.margin+A.windowFootBand()
end

function A.viewportRows(room,extent)
	if type(room)~="number"or type(extent)~="number"or extent<=0 or room<=0 then
		return 0,0
	end
	room=A.unitFigure(room)or room
	local rows=math.floor(room/extent)
	if rows<0 then
		rows=0
	end
	return rows,rows*extent
end

local EDGE_SLACK=0.5

local function rowTops(rows,base)
	local tops,held={},0
	for i=1,(type(rows)=="table"and#rows or 0)do
		tops[i]=held
		local height=type(rows[i])=="table"and rows[i].height or nil
		if type(height)~="number"or height<1 then
			height=base
		end
		held=held+height
	end
	return tops,held
end

local function rowDays(rows)
	local days,at={},nil
	for i=1,(type(rows)=="table"and#rows or 0)do
		local row=type(rows[i])=="table"and rows[i]or{}
		if row.separator and not row.names then
			at=i
			days[i]=i
		elseif row.noDay then
			at=nil
		else
			days[i]=at
		end
	end
	return days
end

local function landingTop(rows,tops,days,pin,i)
	if pin>0 and days[i]~=nil and days[i]~=i then
		if type(rows[i])=="table"and rows[i].names then
			return tops[days[i]]
		end
		local top=tops[i]-pin
		return top>0 and top or 0
	end
	return tops[i]
end

function A.rowEdges(rows,offset,visible,base,pin,cut)
	base=(type(base)=="number"and base>0)and base or 1
	pin=(type(pin)=="number"and pin>0)and pin or 0
	local tops,content=rowTops(rows,base)
	local days=rowDays(rows)
	local out={content=content,first=nil,last=nil,snap=0,range=0,atEnd=false,
		pinned=nil,pin=pin,cut=cut==true}
	if type(offset)~="number"or type(visible)~="number"or visible<=0 then
		return out
	end
	local range=content-visible
	if range<0 then
		range=0
	end
	out.range=range
	if offset<0 then
		offset=0
	end

	if range>0 then
		out.atEnd=offset>=range-EDGE_SLACK
		if out.atEnd then
			out.snap=range
		else
			local best,bestGap=0,math.huge
			for i=1,#tops do
				if tops[i]>range+pin+EDGE_SLACK then
					break
				end
				local at=landingTop(rows,tops,days,pin,i)
				if at<=range+EDGE_SLACK then
					local gap=math.abs(at-offset)
					if gap<bestGap then
						best,bestGap=at,gap
					end
				end
			end
			out.snap=best
		end
	end

	local topEdge=offset
	if pin>0 then
		local at,below=nil,nil
		for i=1,#tops do
			if at==nil and tops[i]>=offset-EDGE_SLACK then
				at=i
			end
			if below==nil and tops[i]>=offset+pin-EDGE_SLACK then
				below=i
			end
		end
		local atRow=(at and type(rows[at])=="table")and rows[at]or{}
		local belowRow=(below and type(rows[below])=="table")and rows[below]or{}
		local flush=below~=nil and math.abs(tops[below]-(offset+pin))<=EDGE_SLACK
		if at~=nil and(not atRow.separator or atRow.names)and flush and not belowRow.separator
			and days[below]~=nil and days[below]~=below then
			out.pinned=days[below]
			topEdge=offset+pin
		end
	end

	if out.cut then
		for i=1,#tops do
			local top=tops[i]
			local foot=(tops[i+1]or content)
			if foot>topEdge+EDGE_SLACK and top<offset+visible-EDGE_SLACK then
				out.first=out.first or i
				out.last=i
			elseif out.first then
				break
			end
		end
		return out
	end

	for i=1,#tops do
		local top=tops[i]
		local foot=(tops[i+1]or content)
		local startsInside=top>=topEdge-EDGE_SLACK
		local endsInside=foot<=offset+visible+EDGE_SLACK
		local tallAtTop=foot-top>(offset+visible-topEdge)
			and math.abs(top-topEdge)<=EDGE_SLACK
		if startsInside and(endsInside or tallAtTop)then
			out.first=out.first or i
			out.last=i
		elseif out.first then
			break
		end
	end

	while out.last~=nil and out.first~=nil and out.last>=out.first
		and type(rows[out.last])=="table"and rows[out.last].separator do
		out.last=out.last-1
		if out.last<out.first then
			out.first,out.last=nil,nil
		end
	end
	return out
end

function A.rowGap(rows,index,edges,base)
	base=(type(base)=="number"and base>0)and base or 1
	local tops,content=rowTops(rows,base)
	if type(index)~="number"or tops[index]==nil or type(edges)~="table"then
		return nil
	end
	if edges.first~=nil and edges.last~=nil and index>=edges.first and index<=edges.last then
		return"drawn",0,0
	end
	local offset=type(edges.offset)=="number"and edges.offset or 0
	local visible=type(edges.visible)=="number"and edges.visible or 0
	local top=offset+(edges.pinned~=nil and(edges.pin or 0)or 0)
	local below=tops[index+1]or content
	if(edges.first~=nil and index<edges.first)or(edges.first==nil and below<=top)then
		return"above",top-below,edges.first and(edges.first-index)or 0
	end
	return"below",tops[index]-(offset+visible),edges.last and(index-edges.last)or 0
end

function A.rowStep(rows,offset,visible,base,steps,pin)
	base=(type(base)=="number"and base>0)and base or 1
	pin=(type(pin)=="number"and pin>0)and pin or 0
	local tops,content=rowTops(rows,base)
	local days=rowDays(rows)
	if type(offset)~="number"or type(visible)~="number"or type(steps)~="number"then
		return 0
	end
	local range=content-visible
	if range<=0 or#tops==0 then
		return 0
	end

	local edges=A.rowEdges(rows,offset,visible,base,pin)
	local from=edges.first
	if from==nil then
		from=A.rowEdges(rows,offset,visible,base,pin,true).first or 1
		if steps<0 then
			from=from+1
		end
	end
	if offset<0 then
		offset=0
	end

	local sign=steps<0 and-1 or 1
	local index=from+steps
	while true do
		if index<1 then
			return 0
		end
		if tops[index]==nil then
			return range
		end
		local target=landingTop(rows,tops,days,pin,index)
		if target>range then
			target=range
		end
		if(sign>0 and target>offset+EDGE_SLACK)or(sign<0 and target<offset-EDGE_SLACK)then
			return target
		end
		index=index+sign
	end
end

function A.stripHeight(headline)
	if headline=="standing"then
		return A.metric("standingStrip")
	end
	local tiles=A.tileHeight()
	if headline==false then
		return tiles
	end
	local head=A.fontSize("numberHuge")+A.metric("headlineGap")
		+A.fontSize("numberSmall")+A.metric("stripPad")
	return head>tiles and head or tiles
end

function A.objectivesHeight()
	return A.metric("objectivesPad")*2
		+A.fontSize("section")+A.metric("objectivesGap")
		+(A.fontSize("numberSmall")+A.metric("objectivesGap"))*2
end

function A.objectiveCardsHeight()
	return A.metric("roundCardPad")*2+A.metric("roundCardEdge")
		+A.fontSize("label")+A.metric("roundCardLine")+A.fontSize("number")
end

function A.buildCardHeight()
	return A.metric("roundCardPad")*2+A.fontSize("label")+A.metric("roundCardLine")
		+math.max(A.metric("buildIcon"),A.fontSize("heading"),A.metric("controlHeight"))
end

function A.paceHeight(rounds)
	if type(rounds)~="number"or rounds<1 then
		return 0
	end
	return A.metric("objectivesPad")*2
		+A.fontSize("section")+A.metric("objectivesGap")
		+rounds*A.metric("paceRow")+(rounds-1)*A.metric("paceGap")
end

function A.objectiveCellRoom(stripWidth,count)
	if type(stripWidth)~="number"or type(count)~="number"or count<1 then
		return nil
	end

	local room=stripWidth-A.metric("objectivesPad")*2-A.metric("objectivesSide")
		-count*A.metric("objectivesGap")
	local each=math.floor(room/count)
	local floor=A.metric("objectivesCell")
	if each<floor then
		return floor
	end
	return each
end

function A.headHeight()
	local tallest=A.fontSize("heading")
	for _,role in ipairs({"headingLarge","number"})do
		local size=A.fontSize(role)
		if size>tallest then
			tallest=size
		end
	end
	return tallest+A.metric("headPad")*2
end

function A.headSubHeight()
	return A.fontSize("heading")+A.metric("headPad")*2
end

function A.afterTitleSeat(frame)
	return A.seatMatchSteps(frame)
end
