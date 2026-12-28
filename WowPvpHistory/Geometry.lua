-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local placedWindows={}

local buildFailed={}

function A.buildWindowOnce(kind,build,...)
	if buildFailed[kind]~=nil then
		buildFailed[kind]=buildFailed[kind]+1
		A.trace("build",{kind=kind,state="held",n=buildFailed[kind]},"ui")
		return nil
	end
	local ok,built=pcall(build,...)
	if ok and built then
		return built
	end
	buildFailed[kind]=0
	A.trace("build",{kind=kind,state="failed",err=not ok and built or nil},"ui")
	return nil,not ok and tostring(built)or nil
end

local function globalName(frame)
	local okName,given=pcall(frame.GetName,frame)
	if okName and type(given)=="string"and given~=""then
		return given
	end
	return nil
end

function A.registerPlacedWindow(frame,point,x,y,onScaled,hooks)
	if type(frame)~="table"or type(point)~="string"or point==""then
		return false
	end
	for i=1,#placedWindows do
		if placedWindows[i].frame==frame then
			return false
		end
	end
	local name=globalName(frame)

	placedWindows[#placedWindows+1]={
		frame=frame,
		point=point,
		x=type(x)=="number"and x or 0,
		y=type(y)=="number"and y or 0,
		name=name,
		announcement=type(hooks)=="table"and hooks.announcement==true,
		place=type(hooks)=="table"and type(hooks.place)=="function"and hooks.place or nil,
		stored=type(hooks)=="table"and type(hooks.stored)=="function"and hooks.stored or nil,
	}
	A.registerScaledWindow(frame,onScaled)
	return true
end

function A.placedWindows()
	local out={}
	for i=1,#placedWindows do
		local held=placedWindows[i]
		local stored=nil
		if held.stored then
			local ok,point,x,y=pcall(held.stored)
			if ok and type(point)=="string"then
				stored={point=point,x=x,y=y}
			end
		end
		out[i]={frame=held.frame,point=held.point,x=held.x,y=held.y,name=held.name,
			stored=stored}
	end
	return out
end

function A.replacePlacedWindows()
	local names,refused={},0
	for i=1,#placedWindows do
		local held=placedWindows[i]
		if not held.announcement then
			local point,x,y=held.point,held.x,held.y
			if held.place then
				local okPlace,p,px,py=pcall(held.place)
				if okPlace and type(p)=="string"and type(px)=="number"and type(py)=="number"then
					point,x,y=p,px,py
				end
			end
			local ok=pcall(held.frame.ClearAllPoints,held.frame)
			if ok then
				ok=pcall(held.frame.SetPoint,held.frame,point,UIParent,point,x,y)
			end
			if ok then
				names[#names+1]=held.name or("window "..i)
			else
				refused=refused+1
			end
		end
	end
	return names,refused
end

function A.shownRegion(region)
	if not region then
		return nil
	end
	local ok,visible=pcall(region.IsVisible,region)
	if not ok or not visible then
		return nil
	end
	return region
end

function A.frameFigure(frame,getter)
	local fn=frame[getter]
	if type(fn)~="function"then
		return nil
	end
	local ok,value=pcall(fn,frame)
	if not ok or(issecretvalue and issecretvalue(value))or type(value)~="number"then
		return nil
	end
	return value
end

local function sizeState(geometry)
	local width,height=A.unitFigure(geometry.width),A.unitFigure(geometry.height)
	if width==nil or height==nil then
		return nil
	end
	return A.ringNumber(width).."x"..A.ringNumber(height)
end

function A.retireSharedGeometry()
	local db=A.db()
	local ui=db and type(db.ui)=="table"and db.ui or nil
	local held=ui and ui.geometry
	if not ui or type(held)~="table"then
		return 0
	end
	local removed=0
	for _,kind in ipairs(A.geometryKinds())do
		local entry=held[kind]
		if entry~=nil and A.windowShares(kind)then
			held[kind]=nil
			removed=removed+1
			local size
			if type(entry)=="table"and type(entry.width)=="number"and type(entry.height)=="number"then
				size=sizeState(entry)
			end
			A.trace("window/retire",{kind=kind,state=size or"unsized"},"ui")
		end
	end
	if removed>0 and next(held)==nil then
		ui.geometry=nil
	end
	return removed
end

A.on("PLAYER_LOGIN",function()
	pcall(A.retireSharedGeometry)
end)

local ROOM_BRANCHES={
	["absent"]=true,
	["invalid-rect"]=true,
	["no-value"]=true,
	["read"]=true,
}

function A.roomBranchKnown(branch)
	return type(branch)=="string"and ROOM_BRANCHES[branch]==true
end

function A.rectUnresolved(frame)
	if type(frame)~="table"or type(frame.IsRectValid)~="function"then
		return false
	end
	local asked,valid=pcall(frame.IsRectValid,frame)
	return asked and valid==false
end

function A.roomBelow(region,host)
	if type(region)~="table"or type(host)~="table"then
		return nil,"absent"
	end
	for _,frame in ipairs({region,host})do
		if A.rectUnresolved(frame)then
			return nil,"invalid-rect"
		end
	end
	local okR,lower=pcall(region.GetBottom,region)
	local okH,floor=pcall(host.GetBottom,host)
	if not okR or not okH or type(lower)~="number"or type(floor)~="number"then
		return nil,"no-value"
	end
	local room=A.unitFigure(lower-floor)
	if room==nil then
		return nil,"no-value"
	end
	if room<0 then
		room=0
	end
	return room,"read"
end
function A.bandHeight(frame)
	if not frame then
		return nil,"absent"
	end
	if A.rectUnresolved(frame)then
		return nil,"invalid-rect"
	end
	local ok,height=pcall(frame.GetHeight,frame)
	if not ok or type(height)~="number"or height<0 then
		return nil,"no-value"
	end
	return height,"read"
end

function A.roomsAgree(composed,rect)
	if type(composed)~="number"or type(rect)~="number"then
		return false
	end
	local gap=A.unitFigure((A.unitFigure(composed)or composed)-(A.unitFigure(rect)or rect))or 0
	if gap<0 then
		gap=-gap
	end
	return gap<1
end

local roomReads={}

function A.noteRoomRead(name,branch,room,region,host,less)
	if type(name)~="string"or name==""then
		return false
	end
	local stampOk,stamped=pcall(A.stamp)
	roomReads[name]={
		branch=A.roomBranchKnown(branch)and branch or"absent",
		room=type(room)=="number"and room or nil,
		at=stampOk and stamped or nil,
		region=type(region)=="table"and region or nil,
		host=type(host)=="table"and host or nil,
		less=type(less)=="number"and less or 0,
	}
	return true
end

function A.roomReadNow(name)
	local held=type(name)=="string"and roomReads[name]or nil
	if not held or not held.region or not held.host then
		return nil
	end
	for _,frame in ipairs({held.region,held.host})do
		if type(frame.IsVisible)=="function"then
			local ok,up=pcall(frame.IsVisible,frame)
			if ok and up==false then
				return"unshown",nil
			end
		end
	end
	local room,branch=A.roomBelow(held.region,held.host)
	if type(room)=="number"then
		room=room-held.less
		if room<0 then
			room=0
		end
	end
	return branch,room
end

function A.lastRoomRead(name)
	local held=type(name)=="string"and roomReads[name]or nil
	if not held then
		return nil
	end
	return held.branch,held.room,held.at
end

function A.replaceOtherWindows()
	local names,refused=A.replacePlacedWindows()
	pcall(A.resetFinderPosition)
	pcall(A.clearPooledPoints)
	local records={}
	if type(A.recascadeMatchWindows)=="function"then
		local ok,moved=pcall(A.recascadeMatchWindows)
		if ok and type(moved)=="table"then
			records=moved
		end
	end

	if type(A.trace)=="function"then
		local anchors,keys={},{}
		for i=1,#records do
			keys[#keys+1]=records[i].key or"?"
			if records[i].frame then
				local state=A.anchorState(records[i].frame)
				anchors[#anchors+1]=(records[i].key or"?").."="..(state or"unread")
			end
		end
		A.trace("window/replace",{
			windowsReset=#names>0 and table.concat(names,"+")or nil,
			refusals=refused,
			records=#keys>0 and table.concat(keys,"+")or nil,
			anchors=#anchors>0 and table.concat(anchors," ")or nil,
		},"ui")
	end

	return names,refused,records
end

function A.resetGeometryLines()
	local held,pooled=0,{}
	for _,kind in ipairs(A.geometryKinds())do
		if not A.windowShares(kind)and A.storedGeometry(kind)~=nil then
			if A.windowPooled(kind)then
				pooled[#pooled+1]=A.windowLabel(kind)
			else
				held=held+1
			end
		end
	end

	if not A.resetWindowGeometry()then
		return{"nothing is stored, so no window geometry could be forgotten"}
	end

	local out={}
	local back=held==0 and"no window was put back"
		or("%d window%s back at %s authored size"):format(held,held==1 and" is"or"s are",
			held==1 and"its"or"their")
	if held==0 and#pooled==0 then
		out[1]="no window geometry was stored, so every window is already at its authored size"
	elseif#pooled==0 then
		out[1]=back.." and nothing is stored for any window"
	else
		out[1]=("%s, the size every %s opens at is forgotten while the ones open keep theirs, and "
			.."nothing is stored for any window"):format(back,table.concat(pooled," and "))
	end

	local names,refused,records=A.replaceOtherWindows()
	local clauses={}
	if#names>0 then
		clauses[#clauses+1]=("%d other window%s put back"):format(#names,#names==1 and""or"s")
	end
	if#records>0 then
		clauses[#clauses+1]=("%d match window%s re-cascaded")
			:format(#records,#records==1 and""or"s")
	end
	if refused>0 then
		clauses[#clauses+1]=("%d refused"):format(refused)
	end

	if#clauses>0 then
		out[#out+1]=table.concat(clauses,", ")
	else
		out[#out+1]="no other window was open, so there was nothing else to put back"
	end
	return out
end

local ANNOUNCEMENTS={
	{name="banner",label="the roster banner",
		position=function()return A.announcePosition()end,
		reset=function()return A.resetAnnouncePosition()end,
		frame=function()return A.announceFrame()end},
	{name="tally",label="the round tally",
		position=function()return A.tallyPosition()end,
		reset=function()return A.resetTallyPosition()end,
		frame=function()return A.tallyFrame()end},
	{name="card",label="the result card",
		position=function()return A.toastPosition()end,
		reset=function()return A.resetToastPosition()end,
		frame=function()return(A.toastFrame())end},
	{name="bar",label="the results bar",
		position=function()return A.overlayPosition()end,
		reset=function()return A.resetOverlayPosition()end,
		frame=function()return A.overlayFrame()end},
}

local function joined(words)
	if#words<=1 then
		return words[1]or""
	end
	return table.concat(words,", ",1,#words-1).." and "..words[#words]
end

function A.replaceAnnouncements()
	local heldLabels,builtLabels,names,anchors,reached={},{},{},{},false
	for _,entry in ipairs(ANNOUNCEMENTS)do
		local okHad,position=pcall(entry.position)
		local had=okHad and position~=nil
		local ok,stored=pcall(entry.reset)
		if ok then
			names[#names+1]=entry.name
			reached=reached or stored==true
			if had then
				heldLabels[#heldLabels+1]=entry.label
			end
			local okBuilt,built=pcall(entry.frame)
			if okBuilt and built then
				builtLabels[#builtLabels+1]=entry.label
				anchors[#anchors+1]=entry.name.."="..(A.anchorState(built)or"unread")
			end
		end
	end

	A.trace("announce/replace",{
		announcementsReset=#names>0 and table.concat(names,"+")or nil,
		storedBefore=#heldLabels,
		anchors=#anchors>0 and table.concat(anchors," ")or nil,
	},"ui")
	return heldLabels,builtLabels,names,reached
end

function A.resetAnnouncementLines()
	local heldLabels,builtLabels,_,reached=A.replaceAnnouncements()
	if not reached then
		return{"nothing is stored, so no announcement place could be forgotten"}
	end
	local out={}
	if#heldLabels>0 then
		out[#out+1]=("the stored place of %s %s forgotten"):format(joined(heldLabels),
			#heldLabels==1 and"is"or"are")
	end
	if#builtLabels>0 then
		out[#out+1]=("%s %s back at the default place"):format(joined(builtLabels),
			#builtLabels==1 and"is"or"are")
	end
	if#out==0 then
		out[1]="no announcement had a stored place and none is drawn, so there was nothing to put back"
	end
	return out
end

local function anchorPoints(frame)
	local okN,count=pcall(frame.GetNumPoints,frame)
	if not okN or type(count)~="number"then
		return nil,nil
	end
	if count==0 then
		return nil,0
	end
	local names={}
	for i=1,count do
		local ok,point,_,_,x,y=pcall(frame.GetPoint,frame,i)
		if ok and type(point)=="string"then
			local atX,atY=A.unitFigure(x),A.unitFigure(y)
			if atX and atY then
				names[#names+1]=point.."@"..A.ringNumber(atX)..","..A.ringNumber(atY)
			else
				names[#names+1]=point
			end
		else
			names[#names+1]="unread"
		end
	end
	return names,count
end

function A.anchorState(frame)
	local names,count=anchorPoints(frame)
	if not names then
		return nil,count
	end
	return table.concat(names,"+"),count
end

local function rectState(frame)
	local ok,left,bottom,width,height=pcall(frame.GetRect,frame)
	if not ok then
		return nil
	end
	local atL,atB=A.unitFigure(left),A.unitFigure(bottom)
	local size=sizeState({width=width,height=height})
	if atL==nil or atB==nil or size==nil then
		return nil
	end
	return A.ringNumber(atL)..","..A.ringNumber(atB)..","..size
end

local function givenState(frame)
	local okW,width=pcall(frame.GetWidth,frame,true)
	local okH,height=pcall(frame.GetHeight,frame,true)
	if not okW or not okH then
		return nil
	end
	return sizeState({width=width,height=height})
end

local function boundsState(frame)
	local ok,minW,minH,maxW,maxH=pcall(frame.GetResizeBounds,frame)
	if not ok then
		return nil
	end
	local low=sizeState({width=minW,height=minH})
	local high=sizeState({width=maxW,height=maxH})
	if not(low and high)then
		return nil
	end
	return low.."-"..high
end

local function screenState(frame)
	local width,height=A.screenSizeFor(frame)
	return sizeState({width=width,height=height})
end

local function cursorState()
	if type(GetCursorPosition)~="function"then
		return nil
	end
	local ok,x,y=pcall(GetCursorPosition)
	if not ok then
		return nil
	end
	local scale=1
	if UIParent and type(UIParent.GetEffectiveScale)=="function"then
		local okS,value=pcall(UIParent.GetEffectiveScale,UIParent)
		if okS and type(value)=="number"and value>0 then
			scale=value
		end
	end
	local atX,atY=A.unitFigure(x/scale),A.unitFigure(y/scale)
	if atX==nil or atY==nil then
		return nil
	end
	return A.ringNumber(atX)..","..A.ringNumber(atY)
end

local function placedState(frame)
	if type(frame.IsUserPlaced)~="function"then
		return nil
	end
	local ok,placed=pcall(frame.IsUserPlaced,frame)
	if not ok or type(placed)~="boolean"then
		return nil
	end
	return tostring(placed)
end

local function traceGrip(source,fields,frame)
	local live=A.frameGeometry(frame)
	local names,count=A.anchorState(frame)
	A.trace("view",{
		source=source,
		state=live and sizeState(live)or nil,
		n=count,
		anchors=names,
		rect=rectState(frame),
		given=givenState(frame),
		bounds=boundsState(frame),
		screen=screenState(frame),
		placed=placedState(frame),
		cursor=cursorState(),
		step=fields.step,
		total=fields.total,
		repaint=fields.repaint,
		releaseStored=fields.releaseStored,
		kind=fields.kind,
	},"ui")
end

local WRITERS={
	["stored"]=function(_,fields)
		A.trace("view",{
			source="geometry",
			state=fields.state=="cleared"and"cleared"or sizeState(fields),
			kind=fields.kind,
		},"ui")
	end,
	["typed-size"]=function(source,fields,frame)
		local applied=A.frameGeometry(frame)
		A.trace("view",{source=source,state=applied and sizeState(applied)or nil,kind=fields.kind},"ui")
	end,
	["drag-hide"]=function(source,fields)
		A.trace("view",{source=source,state=fields.state,kind=fields.kind},"ui")
	end,
	["scale"]=function(_,fields)
		A.trace("scale",{
			windowScale=fields.windowScale,
			scaleFrom=fields.scaleFrom,
			scaled=fields.scaled,
			scaleRefused=fields.scaleRefused,
			anchorsMoved=fields.anchorsMoved,
			placesStored=fields.placesStored,
		},"ui")
		if fields.session and type(A.refreshOptionsWindow)=="function"then
			pcall(A.refreshOptionsWindow)
		end
	end,
	["place-stored"]=function(_,fields)
		A.trace("place-stored",{
			kind=fields.kind,
			windowScale=fields.windowScale,
			placesStored=fields.placesStored,
			sizeFrom=fields.sizeFrom,
		},"ui")
	end,
	["window-moved"]=function(_,fields)
		A.trace("window-moved",{kind=fields.kind,point=fields.point,x=A.unitFigure(fields.x),
			y=A.unitFigure(fields.y),pointStored=fields.pointStored},"ui")
	end,
	["repaint-refused"]=function(source,fields)
		A.trace("view",{source=source,state="refused",err=fields.reason,kind=fields.kind},"ui")
	end,
	["grip-press"]=traceGrip,
	["grip-started"]=traceGrip,
	["grip-size"]=traceGrip,
	["grip-release"]=traceGrip,
}

function A.windowEvent(event,fields,frame)
	local write=WRITERS[event]
	if write then
		write(event,fields,frame)
	end
end

local function sizeFigure(kind,word,axis,current,frame)
	local number=type(word)=="string"and(word:match("^%-?%d+%.?%d*$")or word:match("^%-?%.%d+$"))and tonumber(word)or nil
	if number then
		if number==math.huge or number==-math.huge then
			return nil
		end
		return number
	end
	local floorW,floorH=A.windowFloor(kind)
	local authoredW,authoredH=A.authoredGeometry(kind)
	if word=="min"then
		return axis=="width"and floorW or floorH
	elseif word=="authored"then
		return axis=="width"and authoredW or authoredH
	elseif word=="same"then
		return current
	elseif word=="max"then
		local screenW,screenH=A.screenSizeFor(frame)
		if axis=="height"then
			return screenH
		end
		return screenW
	end
	return nil
end

function A.typeWindowSize(kind,widthWord,heightWord)
	if not A.windowLabel(kind)then
		return nil,"kind"
	end
	local target=A.windowFrameOf(kind)
	if not target then
		return nil,"not built"
	end
	local live=A.frameGeometry(target)
	if not live then
		return nil,"unread"
	end
	local width=sizeFigure(kind,widthWord,"width",live.width,target)
	if width==nil then
		return nil,"width"
	end
	local height=sizeFigure(kind,heightWord or widthWord,"height",live.height,target)
	if height==nil then
		return nil,"height"
	end
	local applied=A.sizeWindow(kind,width,height)
	if not applied then
		return nil,"unread"
	end
	return applied
end

local HALVES={"matches","players","stats"}
local RIGHT_HALVES={"settings","about"}
local HALF_WORDS={matches="History",stats="Stats",players="Players",settings="Settings",
	about="About"}
local OTHER_HALF={matches="players",players="matches"}

local lastHalf=nil

local switchingHalf=false

function A.closeWithMainEnabled()
	local db=A.db()
	if not db or type(db.ui)~="table"then
		return true
	end
	return db.ui.closeWithMain~=false
end

function A.setCloseWithMain(on)
	local db=A.db()
	if not db then
		return false
	end
	if type(db.ui)~="table"then
		db.ui={}
	end
	if on then
		db.ui.closeWithMain=nil
	else
		db.ui.closeWithMain=false
	end
	if A.notifyCloseWithMainSetting then
		A.notifyCloseWithMainSetting()
	end
	return true
end

function A.mainWindowHidden(half)
	if switchingHalf then
		return nil
	end
	if not A.closeWithMainEnabled()then
		A.trace("close-with",{source=half,state="off"},"ui")
		return nil
	end
	local matches=type(A.closeMatchWindows)=="function"and A.closeMatchWindows()or nil
	local players=type(A.closePlayerWindows)=="function"and A.closePlayerWindows()or nil
	A.trace("close-with",{source=half,state="on",matches=matches,players=players},"ui")
	return matches,players
end

function A.reportCloseAll(word)
	if word=="on"or word=="off"then
		local wanted=word=="on"
		if not A.setCloseWithMain(wanted)then
			A.say("no database, so the setting could not be stored")
			return
		end
		A.say("match and player windows close with the main window "..(wanted and"on"or"off"))
		return
	end

	if word then
		A.say(("unknown closeall command %q. on or off"):format(word))
		return
	end

	local matches=type(A.matchWindowsOpen)=="function"and#A.matchWindowsOpen()or nil
	local players=type(A.playerWindowsOpen)=="function"and#A.playerWindowsOpen()or nil
	A.say(("match and player windows close with the main window %s, %s match %s and %s player %s open")
		:format(A.closeWithMainEnabled()and"on"or"off",
			tostring(matches),matches==1 and"window"or"windows",
			tostring(players),players==1 and"window"or"windows"))
end

function A.shareCorner(from,kind)
	local source,target=A.windowFrameOf(from),A.windowFrameOf(kind)
	if type(source)~="table"or type(target)~="table"or type(UIParent)~="table"then
		return false,false
	end
	local ok,left,bottom,width,height=pcall(source.GetRect,source)
	local _,parentHeight=A.screenSizeFor(target)
	if not ok or type(left)~="number"or type(bottom)~="number"or type(height)~="number"
		or type(parentHeight)~="number"
	then
		return false,false
	end
	local sized=false
	if type(width)=="number"then
		sized=pcall(target.SetSize,target,width,height)
	end
	pcall(target.ClearAllPoints,target)
	pcall(target.SetPoint,target,"TOPLEFT",UIParent,"TOPLEFT",left,bottom+height-parentHeight)
	return true,sized,rectState(source)
end

local function carryHidden(from,kind)
	local source,target=A.windowFrameOf(from),A.windowFrameOf(kind)
	if type(source)~="table"or type(target)~="table"then
		return false
	end
	local geometry=A.frameGeometry(source)
	if not geometry then
		return false
	end
	local sized=pcall(target.SetSize,target,geometry.width,geometry.height)
	if geometry.point then
		pcall(target.ClearAllPoints,target)
		pcall(target.SetPoint,target,geometry.point,UIParent,geometry.point,geometry.x,geometry.y)
	end
	return sized
end

function A.takeHalf(kind)
	local other=OTHER_HALF[kind]
	local from=other and A.windowFrameOf(other)
	if type(from)~="table"then
		if other then
			lastHalf=kind
		end
		return false
	end
	local ok,shown=pcall(from.IsShown,from)
	if not(ok and shown)then
		if lastHalf==other then
			local carried=carryHidden(other,kind)
			A.trace("half",{source=kind,format=other,state=carried and"carried"or"uncarried"},
				"ui")
		end
		lastHalf=kind
		return false
	end
	local cornered,sized,rect=A.shareCorner(other,kind)
	switchingHalf=true
	pcall(from.Hide,from)
	switchingHalf=false
	local state="unmoved"
	if cornered then
		state=sized and"moved"or"cornered"
	end
	A.trace("half",{source=kind,format=other,state=state,rect=rect},"ui")
	lastHalf=kind
	return true
end

function A.openHalf(kind)
	if kind=="players"then
		return A.showNotes and A.showNotes()or false
	end
	if kind=="settings"then
		local where=A.openSettings()
		if not where and type(A.settingsRefused)=="function"then
			A.say(A.settingsRefused())
		end
		return where~=nil
	end
	if kind=="about"then
		return A.showAboutBody and A.showAboutBody()or false
	end
	if type(A.showWindowBody)=="function"then
		return A.showWindowBody(kind=="stats"and"stats"or"history")
	end
	return A.showWindow and A.showWindow()or false
end

function A.setHalfTabsChosen(tabs,chosen)
	if type(tabs)~="table"then
		return false
	end
	local held=false
	for i=1,#tabs do
		local tab=tabs[i]
		if type(tab)=="table"then
			A.setPanelTabSelected(tab,tab.halfKind==chosen)
			held=held or tab.halfKind==chosen
		end
	end
	return held
end

function A.clickHalfTab(kind)
	if HALF_WORDS[kind]==nil then
		return"refused","unknown"
	end
	local shown=nil
	for _,which in ipairs({"matches","players"})do
		local frame=A.windowFrameOf(which)
		if frame~=nil and frame:IsShown()then
			shown=frame
		end
	end
	if shown==nil then
		return"refused","closed"
	end
	for _,tab in ipairs(shown.halfTabs or{})do
		if tab.halfKind==kind then
			if not tab:IsEnabled()then
				return"refused","chosen"
			end
			tab:GetScript("OnClick")(tab,"LeftButton")
			return"clicked"
		end
	end
	return"refused","not-drawn"
end

function A.halfTabs(frame,chosen)
	local tabs={}
	local function build(kind)
		local tab=A.panelTab(frame,HALF_WORDS[kind],function()
			if kind=="stats"and type(A.dropGraphHold)=="function"then
				A.dropGraphHold()
			end
			A.openHalf(kind)
		end)
		tab.halfKind=kind
		A.setPanelTabSelected(tab,kind==chosen)
		tab:Show()
		return tab
	end

	for i=1,#HALVES do
		local tab=build(HALVES[i])
		if i==1 then
			tab:SetPoint("TOPLEFT",frame,"BOTTOMLEFT",A.metric("panelTabInset"),
				A.metric("panelTabOverlap"))
		else
			tab:SetPoint("TOPLEFT",tabs[i-1],"TOPRIGHT",A.metric("panelTabGap"),0)
		end
		tabs[i]=tab
	end

	local right={}
	for i=1,#RIGHT_HALVES do
		local tab=build(RIGHT_HALVES[i])
		if i==1 then
			tab:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-A.metric("panelTabInset"),
				A.metric("panelTabOverlap"))
		else
			tab:SetPoint("TOPRIGHT",right[i-1],"TOPLEFT",-A.metric("panelTabGap"),0)
		end
		right[i]=tab
	end
	for i=#right,1,-1 do
		tabs[#tabs+1]=right[i]
	end
	return tabs
end

local function figure(value)
	local rounded=A.unitFigure(value)
	if not rounded then
		return"unknown"
	end
	return("%.2f"):format(rounded)
end

local function anchorClause(frame)
	local names,count=anchorPoints(frame)
	if type(count)~="number"then
		return"anchors unread"
	end
	if count==0 or not names then
		return"on no point"
	end
	local bare={}
	for i=1,#names do
		bare[i]=names[i]:match("^([^@]+)")or names[i]
	end
	if count==1 then
		return"on one point, "..bare[1]
	end
	return("on %d points, %s"):format(count,table.concat(bare," and "))
end

function A.windowScaleLines()
	local out={}
	local scaled,typed=A.scaledWindows()
	out[1]=("window scale %d%% stored, %s this session, %d%% applied"):format(A.windowScale(),
		typed and(typed.."%")or"none typed",A.windowScaleApplied())
	if#scaled==0 then
		out[2]="no window is built yet, so none has taken the scale"
		return out
	end
	for i=1,#scaled do
		local frame=scaled[i]
		local okScale,effective=pcall(frame.GetEffectiveScale,frame)
		local okShown,shown=pcall(frame.IsShown,frame)
		local percent=okScale and A.unitFigure(effective)or nil
		out[#out+1]=("  %s  effective %s, %s"):format(globalName(frame)or("window "..i),
			percent and("%.2f"):format(percent)or"unread",okShown and(shown and"shown"or"hidden")or"unread")
	end
	return out
end

function A.geometryLines()
	local out={}
	for _,kind in ipairs(A.geometryKinds())do
		local label,pooled=A.windowLabel(kind),A.windowPooled(kind)
		local width,height=A.authoredGeometry(kind)
		local floorW,floorH=A.windowFloor(kind)

		out[#out+1]=("%s  authored %sx%s, smallest %sx%s, largest the screen")
			:format(label,figure(width),figure(height),figure(floorW),figure(floorH))

		local ownW=A.windowOwnFloor(kind)
		local binder
		local ownAt,floorAt=A.unitFigure(ownW),A.unitFigure(floorW)
		if ownAt~=nil and floorAt~=nil and ownAt<floorAt then
			local group=A.windowGroup(kind)
			for g=1,#group do
				if group[g]~=kind and A.windowOwnFloor(group[g])==floorW then
					binder=group[g]
					break
				end
			end
		end
		local why=type(A.matchFloorReason)=="function"and kind=="matches"and A.matchFloorReason()
			or nil
		if binder and why then
			out[#out+1]=("    smallest because the %s half needs it; alone this stops at %s because %s")
				:format(A.windowLabel(binder)or binder,figure(ownW),why)
		elseif binder then
			out[#out+1]=("    smallest because the %s half needs it; alone this stops at %s")
				:format(A.windowLabel(binder)or binder,figure(ownW))
		elseif why then
			out[#out+1]="    smallest because "..why
		end

		local shares=A.windowShares(kind)
		if shares then
			out[#out+1]=("    one size and place with the %s, stored under its entry")
				:format(A.windowLabel(shares)or shares)
		end

		local stored=A.storedGeometry(kind)
		if stored then
			local where=stored.point
				and(" at %s %s, %s"):format(stored.point,figure(stored.x),figure(stored.y))
				or", no stored position"
			out[#out+1]=("    stored %sx%s%s"):format(figure(stored.width),figure(stored.height),where)
		else
			local opens=not pooled and A.clampGeometry(kind,{width=width,height=height})or nil
			if opens and(width-opens.width>1 or height-opens.height>1)then
				out[#out+1]=("    stored nothing, so it opens at %sx%s, the authored size held to the screen")
					:format(figure(opens.width),figure(opens.height))
			else
				out[#out+1]="    stored nothing, so it opens at the authored size"
			end
		end

		local shown=A.windowFrameOf(kind)
		local live=shown and A.frameGeometry(shown)or nil
		if shown and live then
			local okW,givenW=pcall(shown.GetWidth,shown,true)
			local okH,givenH=pcall(shown.GetHeight,shown,true)
			local given=(okW and okH and type(givenW)=="number"and type(givenH)=="number")
				and(", given %sx%s"):format(figure(givenW),figure(givenH))or", given size unread"
			out[#out+1]=("    applied %sx%s %s%s%s"):format(figure(live.width),figure(live.height),
				anchorClause(shown),given,pooled and", on the newest one open"or"")
			if not pooled and A.windowSizeTyped(kind)then
				out[#out+1]="    the applied size was typed this session, so a move stores the stored size beside it"
			end
		elseif pooled then
			out[#out+1]=("    applied nothing, no %s being open"):format(label)
		else
			out[#out+1]="    applied nothing, the window not having been built this session"
		end
	end

	local rows=A.placedWindows()
	if#rows>0 then
		out[#out+1]=("%d window%s %s one authored place")
			:format(#rows,#rows==1 and""or"s",#rows==1 and"carries"or"carry")
		for i=1,#rows do
			local row=rows[i]
			local live=row.frame and A.frameGeometry(row.frame)or nil
			local size=live and("applied %sx%s"):format(figure(live.width),figure(live.height))
				or"size unread"
			local held=row.stored and("stored at %s %s"):format(row.stored.point,
				figure(row.stored.x)..", "..figure(row.stored.y))or"stores nothing"
			out[#out+1]=("    %s  authored at %s %s, %s, %s, %s")
				:format(row.name or("window "..i),row.point,figure(row.x)..", "..figure(row.y),
					held,size,row.frame and anchorClause(row.frame)or"anchors unread")
		end
	else
		out[#out+1]="no window with one authored place has been built this session"
	end
	return out
end
