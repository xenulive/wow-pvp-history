-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}

local specs={}
local order={}

local typedSize={}

local cutSize={}

local pooledKinds=setmetatable({},{__mode="k"})

local SIZE_STEPS=8

local function tell(event,fields,frame)
	if type(CONFIG.windowEvent)=="function"then
		pcall(CONFIG.windowEvent,event,fields,frame)
	end
end

local function trace(event,fields)
	if type(CONFIG.windowEvent)~="function"and type(A.trace)=="function"then
		pcall(A.trace,event,fields,"ui")
	end
end

local function uiTable(create)
	if type(CONFIG.ui)~="function"then
		return nil
	end
	local ok,ui=pcall(CONFIG.ui,create)
	return ok and type(ui)=="table"and ui or nil
end

local function finite(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local function whole(value)
	return finite(value)and math.floor(value+0.5)or nil
end

function A.registerWindowKind(kind,spec)
	if type(kind)~="string"or kind==""or type(spec)~="table"then
		return false
	end
	if specs[kind]then
		return false
	end
	if type(spec.authored)~="function"or type(spec.floor)~="function"then
		return false
	end
	specs[kind]={
		label=type(spec.label)=="string"and spec.label or kind,
		authored=spec.authored,
		floor=spec.floor,
		pooled=spec.pooled==true or nil,
		newest=type(spec.newest)=="function"and spec.newest or nil,
		sized=type(spec.sized)=="function"and spec.sized or nil,
		keepsPlace=spec.keepsPlace==true or spec.pooled==true,
		shares=type(spec.shares)=="string"and spec.shares~=kind and spec.shares or nil,
		fits=spec.fits==true or nil,
		point=type(spec.point)=="string"and spec.point or"CENTER",
		x=finite(spec.x)and spec.x or 0,
		y=finite(spec.y)and spec.y or 0,
	}
	order[#order+1]=kind
	return true
end

local configured={}
for kind,spec in pairs(type(CONFIG.windows)=="table"and CONFIG.windows or{})do
	if type(kind)=="string"and type(spec)=="table"and finite(spec.width)and finite(spec.height)then
		configured[#configured+1]=kind
	end
end
table.sort(configured)
for _,kind in ipairs(configured)do
	local spec=CONFIG.windows[kind]
	local width,height=spec.width,spec.height
	local floorW=finite(spec.floorW)and spec.floorW or width
	local floorH=finite(spec.floorH)and spec.floorH or height
	A.registerWindowKind(kind,{
		label=spec.label,
		authored=function()return width,height end,
		floor=function()return floorW,floorH end,
		keepsPlace=spec.keepsPlace,pooled=spec.pooled,shares=spec.shares,fits=spec.fits,
		newest=spec.newest,sized=spec.sized,
		point=spec.point,x=spec.x,y=spec.y,
	})
end

function A.geometryKinds()
	local out={}
	for i=1,#order do
		out[i]=order[i]
	end
	return out
end

local function ownerOf(kind)
	local spec=specs[kind]
	if spec and spec.shares and specs[spec.shares]then
		return spec.shares
	end
	return kind
end

local function groupOf(kind)
	local owner=ownerOf(kind)
	local out={owner}
	for i=1,#order do
		local other=order[i]
		if other~=owner and ownerOf(other)==owner then
			out[#out+1]=other
		end
	end
	return out
end

function A.windowShares(kind)
	local owner=ownerOf(kind)
	if owner==kind then
		return nil
	end
	return owner
end

function A.windowGroup(kind)
	return specs[kind]and groupOf(kind)or nil
end

function A.windowPooled(kind)
	local spec=specs[kind]
	return spec~=nil and spec.pooled==true
end

function A.windowLabel(kind)
	local spec=specs[kind]
	return spec and spec.label or nil
end

function A.windowFrameOf(kind)
	local spec=specs[kind]
	if not spec then
		return nil
	end
	if spec.pooled then
		if not spec.newest then
			return nil
		end
		local ok,frame=pcall(spec.newest)
		return ok and type(frame)=="table"and frame or nil
	end
	return spec.frame
end

function A.authoredGeometry(kind)
	local spec=specs[kind]
	if not spec then
		return nil
	end
	local owner=ownerOf(kind)
	if owner~=kind then
		return A.authoredGeometry(owner)
	end
	local ok,width,height=pcall(spec.authored)
	if not(ok and finite(width)and finite(height))then
		return nil
	end
	return width,height,spec.point,spec.x,spec.y
end

function A.windowOwnFloor(kind)
	if not specs[kind]then
		return nil
	end
	local ok,width,height=pcall(specs[kind].floor)
	if ok and finite(width)and finite(height)then
		return width,height
	end
	return A.authoredGeometry(kind)
end

function A.windowFloor(kind)
	if not specs[kind]then
		return nil
	end
	local width,height
	local group=groupOf(kind)
	for i=1,#group do
		local w,h=A.windowOwnFloor(group[i])
		if type(w)=="number"and(width==nil or w>width)then
			width=w
		end
		if type(h)=="number"and(height==nil or h>height)then
			height=h
		end
	end
	if width==nil or height==nil then
		return nil
	end
	return width,height
end

local function screenAxis(getter)
	if type(getter)~="function"then
		return nil
	end
	local ok,value=pcall(getter)
	return ok and finite(value)and value>0 and value or nil
end

local function screenSize()
	return screenAxis(GetScreenWidth),screenAxis(GetScreenHeight)
end

A.screenSize=screenSize

local SCALE_MIN,SCALE_MAX,SCALE_STEP,SCALE_DEFAULT=70,150,5,100

local scaledWindows={}

local sessionScale=nil

local storedPlaces={}

function A.registerStoredPlace(convert)
	if type(convert)~="function"then
		return false
	end
	storedPlaces[#storedPlaces+1]=convert
	return true
end

local function scaleStep(value)
	local number=tonumber(value)
	if not finite(number)then
		return nil
	end
	local stepped=math.floor(number/SCALE_STEP+0.5)*SCALE_STEP
	return math.max(SCALE_MIN,math.min(SCALE_MAX,stepped))
end

function A.windowScale()
	local ui=uiTable()
	return ui and scaleStep(ui.windowScale)or SCALE_DEFAULT
end

function A.windowScaleRange()
	return SCALE_MIN,SCALE_MAX,SCALE_STEP,SCALE_DEFAULT
end

function A.windowScaleApplied()
	return sessionScale or A.windowScale()
end

local function scaleFactor()
	return A.windowScaleApplied()/100
end

function A.sessionToStoredRatio()
	if sessionScale==nil then
		return 1
	end
	return sessionScale/A.windowScale()
end

function A.screenSizeFor(frame)
	local width,height=screenSize()
	local scale=nil
	if type(frame)=="table"and type(frame.GetScale)=="function"then
		local ok,read=pcall(frame.GetScale,frame)
		if ok and type(read)=="number"and read>0 then
			scale=read
		end
	end
	scale=scale or scaleFactor()
	return width and width/scale or nil,height and height/scale or nil
end

function A.stopDrag(frame)
	frame.dragging=nil
	pcall(frame.StopMovingOrSizing,frame)
	pcall(frame.SetUserPlaced,frame,false)
end

function A.startDrag(frame)
	frame.dragging=pcall(frame.StartMoving,frame)or nil
end

function A.stopDragOnHide(frame,stop,label)
	frame:HookScript("OnHide",function(self)
		if not self.dragging then
			return
		end
		local dropped=stop~=nil and pcall(stop,self)
		if self.dragging then
			A.stopDrag(self)
		end
		tell("drag-hide",{state=dropped and"dropped"or"stopped",kind=label or self.windowName},self)
	end)
end

function A.standMovableWindow(frame)
	frame:SetFrameStrata("MEDIUM")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart",A.startDrag)
	A.stopDragOnHide(frame,function(self)
		local drop=self:GetScript("OnDragStop")
		if drop then
			drop(self)
		end
	end)
end

function A.placeWindowHeading(frame)
	frame.heading=A.windowTitle(frame)
end

function A.closeOnEscape(name)
	if type(UISpecialFrames)~="table"or type(name)~="string"then
		return false
	end
	for i=1,#UISpecialFrames do
		if UISpecialFrames[i]==name then
			return true
		end
	end
	UISpecialFrames[#UISpecialFrames+1]=name
	return true
end

local function fit(value,floor,ceiling)
	if not finite(value)then
		value=floor
	end
	if type(ceiling)=="number"and value>ceiling then
		value=ceiling
	end
	if value<floor then
		value=floor
	end
	return value
end

function A.clampGeometry(kind,geometry)
	local floorW,floorH=A.windowFloor(kind)
	if not floorW or type(geometry)~="table"then
		return nil
	end

	local screenW,screenH=A.screenSizeFor(specs[kind]and specs[kind].frame or nil)
	local out={
		width=fit(geometry.width,floorW,screenW),
		height=fit(geometry.height,floorH,screenH),
	}
	if type(geometry.point)=="string"then
		out.point=geometry.point
		out.x=finite(geometry.x)and geometry.x or 0
		out.y=finite(geometry.y)and geometry.y or 0
	end
	return out
end

local function boundResize(frame,kind)
	local floorW,floorH=A.windowFloor(kind)
	if not(floorW and pcall(frame.SetResizable,frame,true))then
		return false
	end
	local screenW,screenH=A.screenSizeFor(frame)
	pcall(frame.SetResizeBounds,frame,floorW,floorH,
		screenW and math.max(screenW,floorW),screenH and math.max(screenH,floorH))
	return true
end

local function placeKept(kind)
	return specs[kind].keepsPlace or specs[ownerOf(kind)].keepsPlace
end

function A.storedGeometry(kind)
	if not specs[kind]then
		return nil
	end
	local ui=uiTable()
	local held=ui and ui.geometry
	local entry=type(held)=="table"and held[ownerOf(kind)]
	if type(entry)~="table"then
		return nil
	end
	local width,height=whole(entry.width),whole(entry.height)
	if not(width and height)then
		return nil
	end

	local out={width=width,height=height}
	if specs[kind].fits then
		if entry.sized~=nil then
			out.sized=entry.sized==true
		else
			local _,authoredH=A.authoredGeometry(kind)
			out.sized=authoredH~=nil and math.abs(height-authoredH)>1
		end
	end
	if type(entry.point)=="string"and placeKept(kind)then
		out.point=entry.point
		out.x=finite(entry.x)and entry.x or 0
		out.y=finite(entry.y)and entry.y or 0
	end
	return out
end

local function isAuthored(kind,geometry)
	local width,height,point,x,y=A.authoredGeometry(kind)
	if not width or math.abs(geometry.width-width)>1 or math.abs(geometry.height-height)>1 then
		return false
	end
	if geometry.point==nil then
		return true
	end
	return geometry.point==point and math.abs(geometry.x-x)<=1 and math.abs(geometry.y-y)<=1
end

function A.setStoredGeometry(kind,geometry)
	local spec=specs[kind]
	if not spec then
		return"refused"
	end
	if geometry~=nil and not(type(geometry)=="table"and finite(geometry.width)and finite(geometry.height))then
		return"refused"
	end
	local ui=uiTable(true)
	if not ui then
		return"refused"
	end
	local key=ownerOf(kind)

	local want=nil
	if geometry~=nil then
		want={width=whole(geometry.width),height=whole(geometry.height)}
		if placeKept(kind)and type(geometry.point)=="string"then
			want.point=geometry.point
			want.x=finite(geometry.x)and geometry.x or 0
			want.y=finite(geometry.y)and geometry.y or 0
		end
	end

	local fits=specs[key].fits or spec.fits
	local cleared=want==nil or(isAuthored(kind,want)and not(fits and geometry.sized==true))
	if cleared then
		local held=ui.geometry
		if type(held)=="table"then
			held[key]=nil
			if next(held)==nil then
				ui.geometry=nil
			end
		end
	else
		if fits then
			want.sized=geometry.sized==true
		end
		if type(ui.geometry)~="table"then
			ui.geometry={}
		end
		ui.geometry[key]=want
	end

	local state=cleared and"cleared"or"stored"
	tell("stored",{kind=kind,state=state,width=want and want.width,height=want and want.height})
	return state
end

function A.frameGeometry(frame)
	if type(frame)~="table"then
		return nil
	end
	local okW,width=pcall(frame.GetWidth,frame)
	local okH,height=pcall(frame.GetHeight,frame)
	if not(okW and okH and finite(width)and finite(height))then
		return nil
	end

	local out={width=width,height=height}
	local ok,point,relativeTo,_,x,y=pcall(frame.GetPoint,frame,1)
	if ok and type(point)=="string"and(relativeTo==nil or relativeTo==UIParent)then
		out.point=point
		out.x=type(x)=="number"and x or 0
		out.y=type(y)=="number"and y or 0
	end
	return out
end

local function place(frame,geometry)
	local ok=pcall(frame.SetSize,frame,geometry.width,geometry.height)
	if geometry.point then
		pcall(frame.ClearAllPoints,frame)
		pcall(frame.SetPoint,frame,geometry.point,UIParent,geometry.point,geometry.x,geometry.y)
	end
	return ok
end

local function convertAnchors(frame,ratio)
	local okCount,count=pcall(frame.GetNumPoints,frame)
	if not okCount or type(count)~="number"or count<1 then
		return false
	end
	local points,onRoot={},false
	for i=1,count do
		local ok,point,relativeTo,relativePoint,x,y=pcall(frame.GetPoint,frame,i)
		if not ok or type(point)~="string"then
			return false
		end
		local root=relativeTo==nil or relativeTo==UIParent
		onRoot=onRoot or root
		points[i]={point,relativeTo or UIParent,relativePoint or point,
			(finite(x)and x or 0)*(root and ratio or 1),
			(finite(y)and y or 0)*(root and ratio or 1)}
	end
	if not onRoot then
		return false
	end
	pcall(frame.ClearAllPoints,frame)
	for i=1,#points do
		pcall(frame.SetPoint,frame,unpack(points[i]))
	end
	return true
end

local function rescale(frame)
	local new=scaleFactor()
	local okOld,old=pcall(frame.GetScale,frame)
	old=okOld and finite(old)and old>0 and old or 1
	if not pcall(frame.SetScale,frame,new)then
		return false,false
	end
	return true,math.abs(old-new)>0.0001 and convertAnchors(frame,old/new)
end

local function heldSmaller(held,want)
	return want.width-held.width>1 or want.height-held.height>1
end

local function openingGeometry(kind)
	local stored=A.storedGeometry(kind)
	if stored then
		return stored
	end
	local width,height=A.authoredGeometry(kind)
	return width and{width=width,height=height}or nil
end

function A.applyStoredGeometry(kind)
	local spec=specs[kind]
	local frame=spec and spec.frame
	if not frame then
		return nil
	end
	rescale(frame)
	boundResize(frame,kind)
	local owner=ownerOf(kind)
	local typed=typedSize[owner]==frame and A.frameGeometry(frame)or nil
	local want=typed and{width=typed.width,height=typed.height}or openingGeometry(kind)
	local held=want and A.clampGeometry(kind,want)
	if not held then
		return nil
	end
	if held.point then
		local ratio=A.sessionToStoredRatio()
		held.x,held.y=held.x/ratio,held.y/ratio
	end
	if not typed then
		cutSize[owner]=heldSmaller(held,want)or nil
	end
	return place(frame,held)and held or nil
end

function A.windowSizeTyped(kind)
	local owner=ownerOf(kind)
	return typedSize[owner]~=nil or cutSize[owner]==true
end

function A.applyWindowGeometry()
	for i=1,#order do
		local kind=order[i]
		local frame=specs[kind].frame
		local width,height,point,x,y=A.authoredGeometry(kind)
		local want={width=width,height=height,point=point,x=x,y=y}
		local held=frame and width and A.clampGeometry(kind,want)
		if held then
			place(frame,held)
			local owner=ownerOf(kind)
			typedSize[owner],cutSize[owner]=nil,heldSmaller(held,want)or nil
		end
	end
	return true
end

function A.resetWindowGeometry()
	if not uiTable(true)then
		return false
	end
	for i=1,#order do
		if ownerOf(order[i])==order[i]then
			A.setStoredGeometry(order[i],nil)
		end
	end
	A.applyWindowGeometry()
	return true
end

function A.dropSessionSize(kind)
	typedSize[ownerOf(kind)]=nil
	return A.applyStoredGeometry(kind)
end

function A.resetWindowSize(kind)
	local held=A.storedGeometry(kind)
	local kept=nil
	if held and held.point then
		local width,height=A.authoredGeometry(kind)
		kept=width and{width=width,height=height,point=held.point,x=held.x,y=held.y}or nil
	end
	local state=A.setStoredGeometry(kind,kept)
	return A.dropSessionSize(kind),state
end

function A.registerScaledWindow(frame,onScaled)
	if type(frame)~="table"then
		return false
	end
	for i=1,#scaledWindows do
		if scaledWindows[i].frame==frame then
			return false
		end
	end
	scaledWindows[#scaledWindows+1]={
		frame=frame,
		onScaled=type(onScaled)=="function"and onScaled or nil,
	}
	pcall(frame.SetScale,frame,scaleFactor())
	return true
end

function A.scaledWindows()
	local out={}
	for i=1,#scaledWindows do
		out[i]=scaledWindows[i].frame
	end
	return out,sessionScale
end

local function kindOf(frame)
	if pooledKinds[frame]then
		return pooledKinds[frame],true
	end
	for i=1,#order do
		if specs[order[i]].frame==frame then
			return order[i],false
		end
	end
	return nil,false
end

local function refit(frame,kind,pooled)
	local live=A.frameGeometry(frame)
	if not live then
		return
	end
	local floorW,floorH
	if kind then
		floorW,floorH=A.windowFloor(kind)
	end
	floorW,floorH=floorW or 0,floorH or 0
	local wantW,wantH=live.width,live.height
	local owner=kind and ownerOf(kind)
	local own=owner and not pooled and typedSize[owner]~=frame
	if own and cutSize[owner]then
		local want=openingGeometry(kind)
		if want and not(specs[kind].fits and not want.sized)then
			wantW,wantH=math.max(want.width,floorW),math.max(want.height,floorH)
			cutSize[owner]=nil
		end
	end
	local screenW,screenH=A.screenSizeFor(frame)
	local width=screenW and math.min(wantW,math.max(screenW,floorW))or wantW
	local height=screenH and math.min(wantH,math.max(screenH,floorH))or wantH
	if width~=live.width or height~=live.height then
		pcall(frame.SetSize,frame,width,height)
	end
	if own and(wantW-width>1 or wantH-height>1)then
		cutSize[owner]=true
	end
end

function A.applyWindowScale(from,stored,session)
	local scaled,refused,moved=0,0,0
	for i=1,#scaledWindows do
		local held=scaledWindows[i]
		local frame=held.frame
		local took,shifted=rescale(frame)
		scaled,refused=scaled+(took and 1 or 0),refused+(took and 0 or 1)
		moved=moved+(shifted and 1 or 0)
		local kind,pooled=kindOf(frame)
		if kind then
			boundResize(frame,kind)
		end
		refit(frame,kind,pooled)
		if held.onScaled then
			pcall(held.onScaled,frame,type(stored)=="number"and stored or nil)
		end
	end
	for k=1,#order do
		local kind=order[k]
		if ownerOf(kind)==kind and type(stored)=="number"then
			local entry=A.storedGeometry(kind)
			if entry and entry.point then
				entry.x,entry.y=entry.x*stored,entry.y*stored
				A.setStoredGeometry(kind,entry)
			end
		elseif ownerOf(kind)==kind and stored=="restore"then
			typedSize[kind]=nil
			for _,member in ipairs(groupOf(kind))do
				A.applyStoredGeometry(member)
			end
		end
	end
	if type(stored)=="number"then
		for i=1,#storedPlaces do
			pcall(storedPlaces[i],stored)
		end
	end
	tell("scale",{
		windowScale=A.windowScaleApplied(),
		scaleFrom=from,
		scaled=scaled,
		scaleRefused=refused,
		anchorsMoved=moved,
		placesStored=type(stored)=="number"and"converted"or stored=="restore"and"restored"or"kept",
		session=session,
	})
	return scaled,refused
end

function A.setWindowScale(value,from)
	local want=scaleStep(value)
	local ui=want and uiTable(true)
	if not ui then
		return false
	end
	local before=A.windowScale()
	ui.windowScale=want~=SCALE_DEFAULT and want or nil
	sessionScale=nil
	A.applyWindowScale(type(from)=="string"and from or"setting",before/want)
	trace("ui/scale",{windowScale=want})
	if type(A.notifyWindowScaleSetting)=="function"then
		pcall(A.notifyWindowScaleSetting)
	end
	if type(A.settingsMoved)=="function"then
		pcall(A.settingsMoved,"windowScale")
	end
	return true
end

function A.setSessionWindowScale(value,from)
	local restore=nil
	if value==nil then
		restore=sessionScale~=nil and"restore"or nil
		sessionScale=nil
	else
		local want=scaleStep(value)
		if want==nil then
			return nil
		end
		sessionScale=want
	end
	A.applyWindowScale(from or"command",restore,true)
	return A.windowScaleApplied()
end

function A.seatGripPoint(grip)
	local frame=type(grip)=="table"and grip.window or nil
	if type(frame)~="table"then
		return false
	end
	local inset=A.metric("gripInset")
	local panel=rawget(frame,"InsetBg")
	local to,seat=frame,"frame"
	if A.theme()=="blizzard"and type(panel)=="table"then
		to,seat=panel,"inset"
	end
	grip:ClearAllPoints()
	grip:SetPoint("BOTTOMRIGHT",to,"BOTTOMRIGHT",-inset,inset)
	grip.gripSeat=seat
	return seat
end

local function seatGrip(frame,kind,grip)
	frame.grip=grip
	grip.windowKind=kind
	A.seatGripPoint(grip)
	A.raiseGrip(grip)
	pcall(frame.HookScript,frame,"OnShow",function()
		A.raiseGrip(grip)
	end)
	pcall(frame.HookScript,frame,"OnHide",function()
		if grip.typedPress then
			A.gripRelease(kind)
		end
	end)
end

local function leftButtonUp(frame)
	if type(IsMouseButtonDown)~="function"or(frame.grip and frame.grip.typedPress)then
		return false
	end
	local read,down=pcall(IsMouseButtonDown,"LeftButton")
	return read and down==false
end

function A.attachResize(frame,kind,onResize)
	local spec=specs[kind]
	if not(spec and type(frame)=="table")or spec.pooled or spec.frame then
		return false
	end
	A.registerScaledWindow(frame)
	if not boundResize(frame,kind)then
		return false
	end
	spec.frame=frame

	local pressed,steps,resizedInPress,before=false,0,false,nil
	local queued=false

	local function fireRepaint()
		queued=false
		if not onResize then
			return
		end
		local ok,err=pcall(onResize)
		if not ok then
			tell("repaint-refused",{kind=kind,reason=tostring(err)},frame)
			trace("ui/resize",{kind=kind,state="refused",reason=tostring(err)})
		end
	end

	local function queueRepaint()
		if queued then
			return
		end
		queued=true
		local after=C_Timer and C_Timer.After
		if type(after)~="function"or not pcall(after,0,fireRepaint)then
			fireRepaint()
		end
	end

	frame:HookScript("OnSizeChanged",function()
		if pressed and leftButtonUp(frame)then
			pressed,before,resizedInPress=false,nil,false
		end
		if pressed then
			steps=steps+1
			if steps<=SIZE_STEPS then
				tell("grip-size",{kind=kind,step=steps},frame)
			end
			resizedInPress=true
			return
		end
		queueRepaint()
	end)

	local function remember(resized)
		local geometry=A.frameGeometry(frame)
		if not geometry then
			return"refused",nil
		end
		local ratio=A.sessionToStoredRatio()
		local owner=ownerOf(kind)
		if resized then
			typedSize[owner],cutSize[owner]=nil,nil
		end
		local set=A.windowSizeTyped(kind)
		local keepSize=not resized and(ratio~=1 or set)
		if spec.fits then
			local held=A.storedGeometry(kind)
			geometry.sized=resized==true or(held~=nil and held.sized==true)
		end
		if ratio~=1 and geometry.point then
			geometry.x,geometry.y=geometry.x*ratio,geometry.y*ratio
		end
		local keptFrom="stored"
		if keepSize then
			local held=A.storedGeometry(kind)
			local width,height
			if held then
				width,height=held.width,held.height
			else
				width,height=A.authoredGeometry(kind)
				keptFrom="authored"
			end
			if width then
				geometry.width,geometry.height=width,height
			end
		end
		local state=A.setStoredGeometry(kind,geometry)
		tell("place-stored",{
			kind=kind,
			windowScale=A.windowScaleApplied(),
			placesStored=ratio~=1 and"converted"or"as-read",
			sizeFrom=resized and"drag"or keepSize and((set and ratio==1)and"typed-kept"or keptFrom)
				or"frame",
		})
		return state,geometry
	end
	spec.remember=remember

	if type(A.grip)=="function"then
		local function released()
			local live=A.frameGeometry(frame)
			local resized=before==nil or resizedInPress
				or(live~=nil and(live.width~=before.width or live.height~=before.height))
			pressed,before,resizedInPress=false,nil,false
			tell("grip-release",{kind=kind,total=steps,repaint=tostring(resized)},frame)
			steps=0
			local state,geometry=remember(resized)
			trace("ui/resize",{kind=kind,state=state,width=geometry and whole(geometry.width),
				height=geometry and whole(geometry.height)})
			if resized then
				queueRepaint()
			end
		end
		local function pressedDown()
			steps,resizedInPress=0,false
			before=A.frameGeometry(frame)
			tell("grip-press",{kind=kind},frame)
			pressed=true
		end
		local function sizingStarted()
			tell("grip-started",{kind=kind},frame)
		end
		local built,grip=pcall(A.grip,frame,released,pressedDown,sizingStarted)
		if built and grip then
			seatGrip(frame,kind,grip)
		end
	end

	A.applyStoredGeometry(kind)
	return true
end

function A.sizeWindow(kind,width,height)
	local target=A.windowFrameOf(kind)
	if not target then
		return nil
	end
	local clamped=A.clampGeometry(kind,{width=width,height=height})
	if not clamped then
		return nil
	end
	local spec=specs[kind]
	if spec.pooled and spec.sized then
		pcall(spec.sized,target,clamped)
	elseif not pcall(target.SetSize,target,clamped.width,clamped.height)then
		return nil
	elseif not spec.pooled then
		typedSize[ownerOf(kind)]=target
	end
	tell("typed-size",{kind=kind},target)
	return A.frameGeometry(target)
end

function A.rememberWindow(kind)
	local spec=specs[kind]
	if not(spec and spec.remember)then
		return false
	end
	spec.remember()
	return true
end

function A.attachPooledResize(frame,kind,hooks)
	local spec=specs[kind]
	if not(spec and spec.pooled and type(frame)=="table"and type(hooks)=="table")then
		return false
	end
	A.registerScaledWindow(frame)
	if not boundResize(frame,kind)then
		return false
	end
	pooledKinds[frame]=kind

	local pressed,steps,resized,before=false,0,false,nil
	frame:SetScript("OnSizeChanged",function()
		if pressed and leftButtonUp(frame)then
			pressed=false
		end
		if not pressed then
			return
		end
		steps=steps+1
		if steps<=SIZE_STEPS then
			tell("grip-size",{kind=kind,step=steps},frame)
		end
		resized=true
	end)

	local function paintNow()
		pcall(hooks.repaint,frame)
	end

	local function repaint()
		if type(hooks.repaint)~="function"then
			return
		end
		local after=C_Timer and C_Timer.After
		if type(after)~="function"then
			paintNow()
			return
		end
		after(0,paintNow)
	end

	local function released()
		pressed=false
		local stored
		if type(hooks.release)=="function"then
			local ok,held=pcall(hooks.release,frame,before)
			stored=ok and tostring(held==true)or"unread"
		end
		tell("grip-release",{kind=kind,total=steps,repaint=tostring(resized),releaseStored=stored},frame)
		if resized then
			resized=false
			repaint()
		end
	end
	local function pressedDown()
		steps=0
		resized=false
		before=A.frameGeometry(frame)
		tell("grip-press",{kind=kind},frame)
		pressed=true
	end
	local function sizingStarted()
		tell("grip-started",{kind=kind},frame)
	end

	if type(A.grip)~="function"then
		return false
	end
	local built,grip=pcall(A.grip,frame,released,pressedDown,sizingStarted)
	if not(built and grip)then
		return false
	end
	seatGrip(frame,kind,grip)
	return true
end

function A.pooledOpenSize(kind)
	local stored=A.storedGeometry(kind)
	if not stored then
		return nil
	end
	return A.clampGeometry(kind,{width=stored.width,height=stored.height})
end

function A.pooledOpenPoint(kind)
	local stored=A.storedGeometry(kind)
	if not(stored and stored.point)then
		return nil
	end
	local ratio=A.sessionToStoredRatio()
	return stored.point,stored.x/ratio,stored.y/ratio
end

function A.storePooledSize(kind,width,height)
	local held=A.storedGeometry(kind)
	return A.setStoredGeometry(kind,{width=width,height=height,
		point=held and held.point or nil,x=held and held.x or nil,y=held and held.y or nil})
end

function A.rememberPooledPoint(frame,kind)
	local spec=specs[kind]
	local live=spec and spec.pooled and A.frameGeometry(frame)or nil
	local point,x,y,stored=nil,nil,nil,false
	if live and live.point then
		local cascade=finite(frame.cascadeStep)and finite(frame.cascadeRoom)
			and frame.cascadeStep*frame.cascadeRoom or 0
		local ratio=A.sessionToStoredRatio()
		point,x,y=live.point,(live.x-cascade)*ratio,(live.y+cascade)*ratio
		local held=A.storedGeometry(kind)
		local width,height
		if held then
			width,height=held.width,held.height
		else
			width,height=A.authoredGeometry(kind)
		end
		if type(width)=="number"and A.setStoredGeometry(kind,{width=width,height=height,
			sized=held and held.sized or nil,point=point,x=x,y=y})~="refused"then
			local after=A.storedGeometry(kind)
			stored=after~=nil and after.point==point
		end
	end
	tell("window-moved",{kind=kind,point=point,x=x,y=y,pointStored=stored},frame)
	return stored
end

function A.clearPooledPoints()
	local cleared=0
	for i=1,#order do
		local kind=order[i]
		local held=specs[kind].pooled and ownerOf(kind)==kind and A.storedGeometry(kind)or nil
		if held and held.point then
			A.setStoredGeometry(kind,{width=held.width,height=held.height,sized=held.sized})
			cleared=cleared+1
		end
	end
	return cleared
end

local TYPED_PRESS_SECONDS=5

local function nextFrame(fn)
	local after=C_Timer and C_Timer.After
	if type(after)~="function"or not pcall(after,0,fn)then
		fn()
	end
end

local function shownWindow(kind)
	local frame=A.windowFrameOf(kind)
	if not(frame and frame:IsVisible())then
		return nil,"hidden"
	end
	return frame
end

local function gameMenuShown()
	return type(GameMenuFrame)=="table"and GameMenuFrame:IsShown()==true
end

function A.pressEscape(kind,report)
	local frame,why=shownWindow(kind)
	if not frame then
		return false,why
	elseif gameMenuShown()then
		return false,"menu-open"
	elseif type(ToggleGameMenu)~="function"then
		return false,"no-call"
	end
	pcall(ToggleGameMenu)
	nextFrame(function()
		local read={windowShown=frame:IsShown()==true,gameMenuShown=gameMenuShown(),gameMenuHidden=false}
		if read.gameMenuShown and type(HideUIPanel)=="function"then
			pcall(HideUIPanel,GameMenuFrame)
			read.gameMenuHidden=not gameMenuShown()
		end
		report(read)
	end)
	return true
end

local blockedEar
local blockedHeard=false

local function hearBlocked()
	blockedHeard=false
	if not blockedEar then
		blockedEar=CreateFrame("Frame")
		blockedEar:SetScript("OnEvent",function(_,_,addon)
			if addon==CONFIG.folder then
				blockedHeard=true
			end
		end)
	end
	blockedEar:RegisterEvent("ADDON_ACTION_BLOCKED")
	blockedEar:RegisterEvent("ADDON_ACTION_FORBIDDEN")
end

local function stopHearing()
	if blockedEar then
		blockedEar:UnregisterEvent("ADDON_ACTION_BLOCKED")
		blockedEar:UnregisterEvent("ADDON_ACTION_FORBIDDEN")
	end
end

function A.gripPress(kind,report)
	local frame,why=shownWindow(kind)
	local grip=frame and frame.grip
	if not(frame and grip)then
		return false,why or"no-grip"
	elseif grip.typedPress then
		return false,"pressed"
	end
	local before=A.frameGeometry(frame)or{}
	local press={}
	grip.typedPress=press
	hearBlocked()
	grip:GetScript("OnMouseDown")(grip,"LeftButton")
	nextFrame(function()
		stopHearing()
		local after=A.frameGeometry(frame)or{}
		local read={width=before.width,height=before.height,nextWidth=after.width,nextHeight=after.height,
			refused=blockedHeard}
		local ok,minWidth,minHeight,maxWidth,maxHeight=pcall(frame.GetResizeBounds,frame)
		if ok then
			read.minWidth,read.minHeight,read.maxWidth,read.maxHeight=minWidth,minHeight,maxWidth,maxHeight
		end
		report(read)
	end)
	if C_Timer and type(C_Timer.After)=="function"then
		pcall(C_Timer.After,TYPED_PRESS_SECONDS,function()
			if grip.typedPress==press then
				A.gripRelease(kind)
			end
		end)
	end
	return true
end

function A.gripRelease(kind)
	local frame=A.windowFrameOf(kind)
	local grip=frame and frame.grip
	if not(grip and grip.typedPress)then
		return nil,"not-pressed"
	end
	grip:GetScript("OnMouseUp")(grip,"LeftButton")
	grip.typedPress=nil
	return A.frameGeometry(frame)or{}
end

local STRATA={BACKGROUND=1,LOW=2,MEDIUM=3,HIGH=4,DIALOG=5,FULLSCREEN=6,FULLSCREEN_DIALOG=7,TOOLTIP=8}

local function screenRect(frame,insets)
	local ok,left,bottom,width,height=pcall(frame.GetRect,frame)
	local read,scale=pcall(frame.GetEffectiveScale,frame)
	if not(ok and read and finite(left)and finite(bottom)and finite(width)and finite(height)and finite(scale))then
		return nil
	end
	local inset=insets or{0,0,0,0}
	return(left+inset[1])*scale,(bottom+inset[4])*scale,(left+width-inset[2])*scale,
		(bottom+height-inset[3])*scale
end

local function drawsOver(frame,other)
	local a,b=STRATA[frame:GetFrameStrata()]or 0,STRATA[other:GetFrameStrata()]or 0
	return a>b or(a==b and frame:GetFrameLevel()>=other:GetFrameLevel())
end

local function coveredBy(parent,grip,left,bottom,right,top)
	for _,child in ipairs({parent:GetChildren()})do
		if child~=grip and child:IsVisible()then
			local l,b,r,t=screenRect(child)
			if l and l<right and r>left and b<top and t>bottom and drawsOver(child,grip)then
				return child
			end
			local below=coveredBy(child,grip,left,bottom,right,top)
			if below then
				return below
			end
		end
	end
	return nil
end

function A.gripReach(kind)
	local frame,why=shownWindow(kind)
	local grip=frame and frame.grip
	if not(frame and grip)then
		return nil,why or"no-grip"
	end
	local insets={0,0,0,0}
	local ok,a,b,c,d=pcall(grip.GetHitRectInsets,grip)
	if ok and finite(a)and finite(b)and finite(c)and finite(d)then
		insets={a,b,c,d}
	end
	local left,bottom,right,top=screenRect(grip,insets)
	local wLeft,wBottom,wRight,wTop=screenRect(frame)
	if not(left and wLeft)then
		return nil,"no-rect"
	end
	local slack,unit=0.5,grip:GetEffectiveScale()
	local size=A.metric("gripSize")*unit
	return{
		left=left,bottom=bottom,width=right-left,height=top-bottom,unit=unit,
		inside=left>=wLeft-slack and right<=wRight+slack and bottom>=wBottom-slack and top<=wTop+slack,
		covered=coveredBy(frame,grip,left,bottom,right,top)~=nil,
		level=grip:GetFrameLevel(),
		insets=insets,
		whole=right-left>=size-slack and top-bottom>=size-slack,
	}
end
