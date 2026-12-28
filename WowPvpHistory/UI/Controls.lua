-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local function trace(event,fields,category)
	if type(A.trace)=="function"then
		pcall(A.trace,event,fields,category)
	end
end

local function canRead(value)
	if type(A.canRead)=="function"then
		return A.canRead(value)
	end
	if type(value)=="nil"then
		return false
	end
	if type(canaccessvalue)=="function"then
		local ok,res=pcall(canaccessvalue,value)
		return ok and res==true
	end
	if type(issecretvalue)=="function"then
		local ok,res=pcall(issecretvalue,value)
		return ok and res~=true
	end
	return true
end

local function paintFinished(where,ok,...)
	if not ok and type(A.noteError)=="function"then
		local err=...
		pcall(A.noteError,("%s did not paint: %s"):format(where,
			err~=nil and tostring(err)or"the client gave no message"),where)
	end
	return ok,...
end

function A.containedPaint(where,fn,...)
	return paintFinished(where,pcall(fn,...))
end

local controls={}

local function isOff(button)
	if button.IsEnabled then
		local ok,enabled=pcall(button.IsEnabled,button)
		if ok then
			return not enabled
		end
	end
	return false
end

local function paintSurface(button,off)
	button.bg:SetColorTexture(A.color("panelDeep"))
	for i=1,#button.edges do
		button.edges[i]:SetColorTexture(A.color("hairline"))
	end

	button.wash:SetColorTexture(A.color("hover"))
	if off then
		button.wash:Hide()
	end

	if button.controlDown and not off then
		button.bg:SetColorTexture(A.color("field"))
	end

	local selected=button.controlSelected==true and not off
	if selected then
		button.bg:SetColorTexture(A.color("field"))
	end
	if selected and button.foot==nil then
		button.foot=button:CreateTexture(nil,"OVERLAY")
		button.foot:SetPoint("BOTTOMLEFT",button,"BOTTOMLEFT",0,0)
		button.foot:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",0,0)
		button.foot:SetHeight(2)
	end
	if button.foot~=nil then
		button.foot:SetColorTexture(A.color("accent"))
		button.foot:SetShown(selected)
	end
end

local function fontOf(fontString)
	if fontString==nil or fontString.GetFontObject==nil then
		return nil
	end
	local ok,object=pcall(fontString.GetFontObject,fontString)
	return ok and object or nil
end

local function paintPill(button)
	local off=isOff(button)

	paintSurface(button,off)

	local label=button.controlLabel
	local tone=off and"dimmer"or(button.controlOver and"bright"or"text")
	if not off and not button.controlOver and button.controlTone then
		tone=button.controlTone
	end
	if not off and button.controlSelected then
		tone="bright"
	end
	local before=fontOf(label)
	A.style(label,button.controlRole or"bodyMedium",tone)
	if button.controlFitted and fontOf(label)~=before then
		A.fitControl(button,button.controlFitMin,button.controlFitPad)
	end
end

local function paintTab(button)
	local chosen=button.tabSelected and true or false

	button.rule:SetColorTexture(A.color("accent"))
	button.rule:SetShown(chosen)

	button.wash:SetColorTexture(A.color("hover"))
	if chosen then
		button.wash:Hide()
	end

	local role=chosen and"bodyMedium"or"bodyText"
	local tone=chosen and"bright"or(button.controlOver and"text"or"dim")
	A.style(button.controlLabel,role,tone)
end

local PANEL_TAB_IDLE={"Left","Middle","Right"}
local PANEL_TAB_ACTIVE={"LeftActive","MiddleActive","RightActive"}
local PANEL_TAB_HOVER={"LeftHighlight","MiddleHighlight","RightHighlight"}

local function showArt(button,keys,shown)
	for i=1,#keys do
		local region=rawget(button,keys[i])
		if type(region)=="table"and region.SetShown then
			region:SetShown(shown)
		end
	end
end

local function paintPanelTab(button)
	local chosen=button.tabSelected and true or false
	local flat=A.theme()=="flat"

	showArt(button,PANEL_TAB_IDLE,not flat and not chosen)
	showArt(button,PANEL_TAB_ACTIVE,not flat and chosen)
	showArt(button,PANEL_TAB_HOVER,not flat)
	button.Text:SetShown(not flat)
	button.Text:ClearAllPoints()
	button.Text:SetPoint("CENTER",button,"CENTER",0,chosen and-3 or 2)

	local top=chosen and 0 or-A.metric("panelTabOverlap")
	button.flatBg:ClearAllPoints()
	button.flatBg:SetPoint("TOPLEFT",button,"TOPLEFT",0,top)
	button.flatBg:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",0,0)
	button.flatBg:SetColorTexture(A.color(chosen and"panel"or"panelDeep"))
	button.flatBg:SetShown(flat)

	button.flatWash:SetColorTexture(A.color("hover"))
	button.flatWash:SetShown(flat and not chosen and button.controlOver and true or false)

	local e=button.flatEdges
	e[1]:ClearAllPoints()
	e[1]:SetPoint("TOPLEFT",button,"TOPLEFT",0,top)
	e[1]:SetPoint("BOTTOMLEFT",button,"BOTTOMLEFT",0,0)
	e[2]:ClearAllPoints()
	e[2]:SetPoint("TOPRIGHT",button,"TOPRIGHT",0,top)
	e[2]:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",0,0)
	for i=1,#e do
		e[i]:SetColorTexture(A.color("hairline"))
		e[i]:SetShown(flat)
	end

	button.flatLabel:SetShown(flat)
	button.flatLabel:ClearAllPoints()
	button.flatLabel:SetPoint("CENTER",button,"CENTER",0,top/2)
	A.style(button.flatLabel,chosen and"bodyMedium"or"bodyText",
		chosen and"bright"or(button.controlOver and"text"or"dim"))
end

local function paintSegmentTrack(track)
	track.bg:SetColorTexture(A.color("panelDeep"))
end

local function paintSegment(button)
	local chosen=button.segmentChosen and true or false

	button.bg:SetColorTexture(A.color("selection"))
	button.bg:SetShown(chosen)

	button.rule:SetColorTexture(A.color("accent"))
	button.rule:SetShown(chosen)

	button.wash:SetColorTexture(A.color("hover"))
	if chosen then
		button.wash:Hide()
	end

	local tone=chosen and"bright"or(button.controlOver and"text"or"dim")
	A.style(button.controlLabel,"label",tone)
end

local function paintEntry(box)
	box.bg:SetColorTexture(A.color("field"))

	local edge=box.controlFocused and"accent"or"hairline"
	for i=1,#box.edges do
		box.edges[i]:SetColorTexture(A.color(edge))
	end

	A.style(box,"nameText","text")

	if box.controlPlaceholder then
		local ok,held=pcall(box.GetText,box)
		local empty=not(ok and type(held)=="string"and held~="")
		box.controlPlaceholder:SetShown(empty and not box.controlFocused)
		A.style(box.controlPlaceholder,"bodyText","dimmer")
	end
end

local function paintDropdown(button)
	local off=isOff(button)
	paintSurface(button,off)

	local tone="text"
	if off then
		tone="dimmer"
	elseif button.controlOver then
		tone="bright"
	end
	local role=button.controlRole or"bodyText"
	A.style(button.label,role,tone)
	button.caret:SetColorTexture(A.color(off and"dimmer"or"dim"))

	if button.panel then
		button.panel.bg:SetColorTexture(A.color("menuGround"))
		for i=1,#button.panel.edges do
			button.panel.edges[i]:SetColorTexture(A.color("hairline"))
		end
		for i=1,#button.rows do
			local row=button.rows[i]
			row.bg:SetColorTexture(A.color("selection"))
			row.wash:SetColorTexture(A.color("hover"))
			A.style(row.label,role,row.dropdownChosen and"bright"or"text")
			if row.count then
				A.style(row.count,"numberSmall","dim")
			end
		end
	end
end

local function gripState(grip)
	if grip.gripDown then
		return"down"
	end
	return grip.gripHot and"hover"or"up"
end

local function highestLevel(frame,skip)
	local top
	local ok,children=pcall(function()return{frame:GetChildren()}end)
	if not ok then
		return nil
	end
	for i=1,#children do
		local child=children[i]
		if child~=skip then
			local read,level=pcall(child.GetFrameLevel,child)
			if read and type(level)=="number"and(top==nil or level>top)then
				top=level
			end
			local below=highestLevel(child,skip)
			if below~=nil and(top==nil or below>top)then
				top=below
			end
		end
	end
	return top
end

function A.gripLevelAbove(grip)
	local parent=grip and grip.window
	if not parent then
		return false
	end
	local top=highestLevel(parent,grip)
	local ok,level=pcall(grip.GetFrameLevel,grip)
	if not(ok and type(level)=="number")then
		return false
	end
	return top==nil or level>top
end

local GRIP_LIFT=100
function A.raiseGrip(grip)
	local parent=grip and grip.window
	if not parent then
		return nil
	end
	local ok,own=pcall(parent.GetFrameLevel,parent)
	own=ok and type(own)=="number"and own or 0
	local top=highestLevel(parent,grip)or own
	local level=math.max(top+1,own+GRIP_LIFT)
	if not pcall(grip.SetFrameLevel,grip,level)then
		return nil
	end
	return level
end

local function ringPath(path)
	if type(path)~="string"then
		return path
	end
	return(path:gsub("%-","_"))
end

local function traceGrip(grip,state)
	if type(A.trace)~="function"or(type(A.debugEnabled)=="function"and not A.debugEnabled())then
		return
	end
	local read,file=pcall(grip.art.GetTexture,grip.art)
	local answered=nil
	if read and(type(file)=="number"or type(file)=="string")and canRead(file)then
		answered=ringPath(file)
	end
	local okAlpha,alpha=pcall(grip.art.GetAlpha,grip.art)
	local okLevel,level=pcall(grip.GetFrameLevel,grip)
	local okPoint,_,_,_,x,y=pcall(grip.GetPoint,grip,1)
	trace("grip",{
		kind=grip.windowKind,
		state=state,
		art=ringPath(A.GRIP_ART[state]),
		textureRead=answered,
		alpha=okAlpha and type(alpha)=="number"and A.unitFigure(alpha)or nil,
		level=okLevel and type(level)=="number"and level or nil,
		levelAbove=A.gripLevelAbove(grip),
		cursorSet=grip.gripCursor,
		theme=grip.gripTheme,
		tinted=grip.gripTinted,
		gripSeat=grip.gripSeat,
		gripX=okPoint and type(x)=="number"and A.unitFigure(x)or nil,
		gripY=okPoint and type(y)=="number"and A.unitFigure(y)or nil,
	},"ui")
end

local function paintGrip(button)
	local state=gripState(button)
	local theme=A.theme()
	local tinted,r,g,b=A.gripTint(state,theme)
	button.art:SetTexture(A.GRIP_ART[state])
	button.art:SetAlpha(state=="up"and A.metric("gripIdleAlpha")or 1)
	button.art:SetDesaturated(tinted)
	button.art:SetVertexColor(r,g,b)
	button.art:Show()
	button.gripTinted=tinted
	local themeBefore=button.gripTheme
	button.gripTheme=theme
	local themeMoved=themeBefore~=nil and themeBefore~=theme
	if themeMoved and type(A.seatGripPoint)=="function"then
		A.seatGripPoint(button)
	end
	local before=button.gripDrawn
	button.gripDrawn=state
	if(before~=nil and before~=state)or themeMoved then
		traceGrip(button,state)
	end
end

local function paintToggle(toggle)
	local on=toggle:GetChecked()and true or false
	local inset=(A.metric("toggleHeight")-A.metric("toggleKnob"))/2
	toggle.track:SetColorTexture(A.color(on and"accent"or"faint"))
	local r,g,b=A.color(on and"panelDeep"or"dim")
	toggle.knob:SetColorTexture(r,g,b,1)
	toggle.knob:ClearAllPoints()
	if on then
		toggle.knob:SetPoint("RIGHT",toggle,"RIGHT",-inset,0)
	else
		toggle.knob:SetPoint("LEFT",toggle,"LEFT",inset,0)
	end
	A.style(toggle.word,"numberSmall",on and"accent"or"dim")
	local wordRoom=math.max(A.textRoom(toggle.word,"On"),A.textRoom(toggle.word,"Off"))
	toggle.word:SetWidth(wordRoom)
	toggle.wordRoom=wordRoom+A.metric("pillGap")
	toggle.word:SetText(on and"On"or"Off")
	toggle:SetAlpha(toggle:IsEnabled()and 1 or 0.4)
end

local function paintByKind(button)
	local kind=button.controlKind
	if kind=="tab"then
		paintTab(button)
	elseif kind=="panelTab"then
		paintPanelTab(button)
	elseif kind=="segment"then
		paintSegment(button)
	elseif kind=="segmentTrack"then
		paintSegmentTrack(button)
	elseif kind=="entry"then
		paintEntry(button)
	elseif kind=="grip"then
		paintGrip(button)
	elseif kind=="dropdown"then
		paintDropdown(button)
	elseif kind=="toggle"then
		paintToggle(button)
	elseif kind=="stepper"then
		A.refreshStepper(button)
	else
		paintPill(button)
	end
end

local function paint(button)
	if button.themeLock then
		return A.withTheme(button.themeLock,A.containedPaint,"controls/paint",paintByKind,button)
	end
	return A.containedPaint("controls/paint",paintByKind,button)
end

function A.registerControl(button)
	if type(button)~="table"or not button.controlKind then
		return false
	end

	for i=1,#controls do
		if controls[i]==button then
			paint(button)
			return false
		end
	end

	controls[#controls+1]=button
	paint(button)
	return true
end

function A.applyControls()
	if#controls==0 then
		return false
	end

	local painted=0
	for i=1,#controls do
		if paint(controls[i])then
			painted=painted+1
		end
	end
	return painted==#controls
end

local function attachLabel(button)
	local label=button:CreateFontString(nil,"OVERLAY")
	label:SetPoint("CENTER",button,"CENTER",0,0)
	label:SetJustifyH("CENTER")
	label:SetWordWrap(false)
	button:SetFontString(label)
	button.controlLabel=label
	return label
end

local function attachSurface(button,plain)
	button.bg=button:CreateTexture(nil,"BACKGROUND")
	button.bg:SetAllPoints(button)

	button.edges={}
	for i=1,4 do
		button.edges[i]=button:CreateTexture(nil,"BORDER")
	end
	local e=button.edges
	e[1]:SetPoint("TOPLEFT")
	e[1]:SetPoint("TOPRIGHT")
	e[1]:SetHeight(1)
	e[2]:SetPoint("BOTTOMLEFT")
	e[2]:SetPoint("BOTTOMRIGHT")
	e[2]:SetHeight(1)
	e[3]:SetPoint("TOPLEFT")
	e[3]:SetPoint("BOTTOMLEFT")
	e[3]:SetWidth(1)
	e[4]:SetPoint("TOPRIGHT")
	e[4]:SetPoint("BOTTOMRIGHT")
	e[4]:SetWidth(1)

	if plain then
		return
	end

	button.wash=button:CreateTexture(nil,"ARTWORK")
	button.wash:SetAllPoints(button)
	button.wash:Hide()
end

local function attachStates(button)
	button:SetScript("OnEnter",function(self)
		self.controlOver=true
		if not isOff(self)then
			self.wash:Show()
		end
		paint(self)
	end)
	button:SetScript("OnLeave",function(self)
		self.controlOver=false
		self.wash:Hide()
		paint(self)
	end)
	button:SetScript("OnMouseDown",function(self)
		self.controlDown=true
		paint(self)
	end)
	button:SetScript("OnMouseUp",function(self)
		self.controlDown=false
		paint(self)
	end)
	button:SetScript("OnEnable",paint)
	button:SetScript("OnDisable",paint)
end

local function attachAction(button,text,onClick)
	attachStates(button)

	if text then
		button:SetText(text)
	end
	if onClick then
		button:SetScript("OnClick",onClick)
	end

	A.registerControl(button)
end

local function stringWidth(fontString)
	if type(fontString)~="table"or not fontString.GetStringWidth then
		return 0
	end
	local ok,width=pcall(fontString.GetStringWidth,fontString)
	if not ok or type(width)~="number"or width<0 then
		return 0
	end
	return width
end

function A.fitControl(button,minWidth,padding)
	button.controlFitted,button.controlFitMin,button.controlFitPad=true,minWidth,padding
	local pad=padding or A.metric("pillPad")
	local floor=minWidth or A.metric("pillMin")
	local text=0
	if button.GetTextWidth then
		local ok,width=pcall(button.GetTextWidth,button)
		if ok and type(width)=="number"then
			text=width
		end
	end
	button:SetWidth(math.max(floor,text+pad))
	return button:GetWidth()or floor
end

function A.clickControl(button)
	if button==nil or not button:IsVisible()then
		return"refused","not-drawn"
	end
	if not button:IsEnabled()then
		return"refused","disabled"
	end
	button:GetScript("OnClick")(button,"LeftButton")
	return"clicked"
end

function A.pill(parent,text,onClick,minWidth)
	local button=CreateFrame("Button",nil,parent)
	button.controlKind="pill"
	button:SetHeight(A.metric("controlHeight"))

	attachSurface(button)
	attachLabel(button)
	attachAction(button,text,onClick)
	A.fitControl(button,minWidth)
	return button
end

function A.setControlTone(button,tone)
	if type(button)~="table"or not button.controlKind then
		return false
	end
	button.controlTone=tone
	paint(button)
	return true
end

function A.setPillSelected(button,selected)
	if type(button)~="table"or not button.controlKind then
		return false
	end
	button.controlSelected=selected and true or false
	paint(button)
	return true
end

function A.setPillText(button,text)
	if type(button)~="table"or button.controlKind~="pill"then
		return false
	end
	button:SetText(text)
	A.fitControl(button,button.controlFitMin,button.controlFitPad)
	return true
end

function A.toggle(parent)
	local toggle=CreateFrame("CheckButton",nil,parent)
	toggle.controlKind="toggle"
	toggle:SetSize(A.metric("toggleWidth"),A.metric("toggleHeight"))
	toggle.track=toggle:CreateTexture(nil,"ARTWORK")
	toggle.track:SetAllPoints(toggle)
	toggle.knob=toggle:CreateTexture(nil,"OVERLAY")
	toggle.knob:SetSize(A.metric("toggleKnob"),A.metric("toggleKnob"))
	toggle.word=toggle:CreateFontString(nil,"OVERLAY")
	toggle.word:SetJustifyH("RIGHT")
	toggle.word:SetWordWrap(false)
	toggle.word:SetPoint("RIGHT",toggle,"LEFT",-A.metric("pillGap"),0)
	for _,method in ipairs({"SetChecked","Enable","Disable"})do
		local base=toggle[method]
		toggle[method]=function(self,...)
			base(self,...)
			paint(self)
		end
	end
	A.registerControl(toggle)
	return toggle
end

local function stepperFigureWidth(stepper)
	local min,max=stepper.range()
	local suffix=stepper.suffix
	local width=math.max(A.metric("stepFigure"),
		A.textRoom(stepper.figure,("%d%s"):format(min,suffix)),
		A.textRoom(stepper.figure,("%d%s"):format(max,suffix)))
	if stepper.offAtFloor then
		width=math.max(width,A.textRoom(stepper.figure,"Off"))
	end
	return width
end

function A.refreshStepper(stepper)
	if type(stepper)~="table"or stepper.controlKind~="stepper"then
		return false
	end
	local min,max=stepper.range()
	local at=stepper.getter()or min
	A.style(stepper.figure,"numberSmall",stepper.inert and"dimmer"or"text")
	stepper.figure:SetWidth(stepperFigureWidth(stepper))
	stepper.figure:SetText(stepper.offAtFloor and at<=min and"Off"or("%d%s"):format(at,stepper.suffix))
	if not stepper.inert then
		pcall(at<=min and stepper.minus.Disable or stepper.minus.Enable,stepper.minus)
		pcall(at>=max and stepper.plus.Disable or stepper.plus.Enable,stepper.plus)
	end
	local gap=A.metric("pillGap")
	stepper:SetWidth(stepper.minus:GetWidth()+gap+stepper.figure:GetWidth()+gap+stepper.plus:GetWidth())
	return true
end

function A.setStepperInert(stepper,inert)
	if type(stepper)~="table"or stepper.controlKind~="stepper"then
		return false
	end
	stepper.inert=inert and true or false
	if stepper.inert then
		pcall(stepper.minus.Disable,stepper.minus)
		pcall(stepper.plus.Disable,stepper.plus)
	end
	return A.refreshStepper(stepper)
end

function A.stepper(parent,getter,setter,range,suffix,offAtFloor)
	local stepper=CreateFrame("Frame",nil,parent)
	stepper.controlKind="stepper"
	stepper.getter,stepper.setter,stepper.range=getter,setter,range
	stepper.suffix=suffix or""
	stepper.offAtFloor=offAtFloor and true or false
	stepper:SetHeight(A.metric("controlHeight"))

	local function step(by)
		if stepper.inert then
			return
		end
		local min,max,size=stepper.range()
		local want=(stepper.getter()or min)+by*size
		if want<min or want>max then
			return
		end
		stepper.setter(want)
		A.refreshStepper(stepper)
	end

	stepper.minus=A.pill(stepper,"-",function()step(-1)end,A.metric("stepMin"))
	stepper.minus:SetPoint("LEFT",stepper,"LEFT",0,0)
	stepper.figure=stepper:CreateFontString(nil,"OVERLAY")
	stepper.figure:SetJustifyH("CENTER")
	stepper.figure:SetWordWrap(false)
	stepper.figure:SetPoint("LEFT",stepper.minus,"RIGHT",A.metric("pillGap"),0)
	stepper.plus=A.pill(stepper,"+",function()step(1)end,A.metric("stepMin"))
	stepper.plus:SetPoint("LEFT",stepper.figure,"RIGHT",A.metric("pillGap"),0)

	A.registerControl(stepper)
	return stepper
end

function A.entry(parent)
	local box=CreateFrame("EditBox",nil,parent)
	box.controlKind="entry"

	box:SetAutoFocus(false)
	box:SetTextInsets(A.metric("entryInsetX"),A.metric("entryInsetX"),
		A.metric("entryInsetY"),A.metric("entryInsetY"))

	attachSurface(box,true)

	box:SetScript("OnEditFocusGained",function(self)
		self.controlFocused=true
		paint(self)
	end)
	box:SetScript("OnEditFocusLost",function(self)
		self.controlFocused=false
		paint(self)
	end)

	A.registerControl(box)
	return box
end

function A.entryPlaceholder(box,text)
	if not box or type(text)~="string"then
		return false
	end

	box.controlPlaceholder=box.controlPlaceholder
		or box:CreateFontString(nil,"ARTWORK","GameFontDisableSmall")
	box.controlPlaceholder:ClearAllPoints()
	box.controlPlaceholder:SetPoint("LEFT",box,"LEFT",A.metric("entryInsetX"),0)
	box.controlPlaceholder:SetPoint("RIGHT",box,"RIGHT",-A.metric("entryInsetX"),0)
	box.controlPlaceholder:SetJustifyH("LEFT")
	box.controlPlaceholder:SetWordWrap(false)
	box.controlPlaceholder:SetText(text)

	pcall(box.HookScript,box,"OnTextChanged",function(self)
		paint(self)
	end)
	paint(box)
	return true
end

A.SEARCH_PAINT=type(A.UI_CONFIG)=="table"and tonumber(A.UI_CONFIG.searchPaint)or 0.15

local awaited={}

function A.afterTyping(key,seconds,fn)
	awaited[key]=nil
	if fn==nil then
		return
	end
	if not(C_Timer and type(C_Timer.After)=="function")then
		A.containedPaint(key,fn)
		return
	end
	local mine={}
	awaited[key]=mine
	C_Timer.After(seconds,function()
		if awaited[key]==mine then
			awaited[key]=nil
			A.containedPaint(key,fn)
		end
	end)
end

function A.tab(parent,text,onClick,minWidth,pad)
	local button=CreateFrame("Button",nil,parent)
	button.controlKind="tab"
	button:SetHeight(A.metric("filterHeight"))

	button.wash=button:CreateTexture(nil,"BACKGROUND")
	button.wash:SetPoint("TOPLEFT")
	button.wash:SetPoint("TOPRIGHT")
	button.wash:SetPoint("BOTTOM",button,"BOTTOM",0,A.metric("tabUnderline"))
	button.wash:Hide()

	button.rule=button:CreateTexture(nil,"ARTWORK")
	button.rule:SetPoint("BOTTOMLEFT")
	button.rule:SetPoint("BOTTOMRIGHT")
	button.rule:SetHeight(A.metric("tabUnderline"))
	button.rule:Hide()

	local label=attachLabel(button)
	label:ClearAllPoints()
	label:SetPoint("CENTER",button,"CENTER",0,A.metric("tabUnderline"))

	button.tabMin,button.tabPad=minWidth or A.metric("tabMin"),pad
	attachAction(button,text,onClick)
	A.fitControl(button,button.tabMin,button.tabPad)
	return button
end

local function setChosenTab(button,kind,selected)
	if type(button)~="table"or button.controlKind~=kind then
		return false
	end

	button.tabSelected=selected and true or false
	if button.tabSelected then
		pcall(button.Disable,button)
	else
		pcall(button.Enable,button)
	end
	paint(button)
	return true
end

function A.setTabSelected(button,selected)
	return setChosenTab(button,"tab",selected)
end

local function fitTab(button)
	A.fitControl(button,button.tabMin,button.tabPad)
	button:SetWidth(button:GetWidth()+(button.tabLead or 0)+(button.tabTrail or 0))
end

function A.setTab(button,text,chosen)
	if type(button)~="table"or button.controlKind~="tab"then
		return false
	end
	button.tabSelected=chosen and true or false
	button:SetText(text)
	paint(button)
	fitTab(button)
	return true
end

function A.tabRoom(button,lead,trail,pad)
	if type(button)~="table"or button.controlKind~="tab"then
		return false
	end
	button.tabLead,button.tabTrail=lead or 0,trail or 0
	button.tabPad=pad or button.tabPad
	local label=button.controlLabel
	label:ClearAllPoints()
	label:SetPoint("CENTER",button,"CENTER",(button.tabLead-button.tabTrail)/2,A.metric("tabUnderline"))
	fitTab(button)
	return true
end

function A.tabLead(button,room)
	return A.tabRoom(button,room,type(button)=="table"and button.tabTrail or 0)
end

local function panelTabFloor(button)
	local left,right=rawget(button,"Left"),rawget(button,"Right")
	if type(left)~="table"or type(right)~="table"or not left.GetWidth or not right.GetWidth then
		return nil
	end
	local okLeft,leftWidth=pcall(left.GetWidth,left)
	local okRight,rightWidth=pcall(right.GetWidth,right)
	if not(okLeft and okRight and type(leftWidth)=="number"and type(rightWidth)=="number")then
		return nil
	end
	return leftWidth+rightWidth
end

local function panelTabLabel(button)
	if type(button.Text)~="table"or not button.Text.GetText then
		return nil
	end
	local ok,text=pcall(button.Text.GetText,button.Text)
	return ok and type(text)=="string"and text or nil
end

function A.fitPanelTab(button)
	local asked=math.max(stringWidth(button.Text),stringWidth(button.flatLabel))+A.metric("panelTabPad")
	local floor=panelTabFloor(button)
	button:SetWidth(math.max(asked,floor or 0))
	local width=button:GetWidth()
	trace("paneltab",{
		tabLabel=panelTabLabel(button),
		tabAsked=A.unitFigure(asked),
		tabFloor=A.unitFigure(floor),
		tabWidth=A.unitFigure(width),
	},"ui")
	return width
end

function A.panelTab(parent,text,onClick)
	local built,button=pcall(CreateFrame,"Button",nil,parent,"PanelTabButtonTemplate")
	if not built or type(button)~="table"then
		button=CreateFrame("Button",nil,parent)
	end
	button.controlKind="panelTab"
	button:SetHeight(A.metric("panelTabHeight"))

	if type(rawget(button,"Text"))~="table"then
		button.Text=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
	end
	button.Text:SetText(text)

	button.flatBg=button:CreateTexture(nil,"BACKGROUND")
	button.flatWash=button:CreateTexture(nil,"ARTWORK")
	button.flatWash:SetAllPoints(button.flatBg)
	button.flatEdges={}
	for i=1,3 do
		button.flatEdges[i]=button:CreateTexture(nil,"BORDER")
	end
	button.flatEdges[1]:SetWidth(1)
	button.flatEdges[2]:SetWidth(1)
	button.flatEdges[3]:SetPoint("BOTTOMLEFT")
	button.flatEdges[3]:SetPoint("BOTTOMRIGHT")
	button.flatEdges[3]:SetHeight(1)

	button.flatLabel=button:CreateFontString(nil,"OVERLAY")
	button.flatLabel:SetJustifyH("CENTER")
	button.flatLabel:SetWordWrap(false)
	A.style(button.flatLabel,"bodyText","dim")
	button.flatLabel:SetText(text)

	local function hook(which,fn)
		if button.HookScript then
			button:HookScript(which,fn)
		else
			button:SetScript(which,fn)
		end
	end
	hook("OnEnter",function(self)
		self.controlOver=true
		paint(self)
	end)
	hook("OnLeave",function(self)
		self.controlOver=false
		paint(self)
	end)
	hook("OnShow",function(self)
		A.fitPanelTab(self)
	end)
	button:SetScript("OnEnable",paint)
	button:SetScript("OnDisable",paint)
	if onClick then
		button:SetScript("OnClick",onClick)
	end

	A.registerControl(button)
	A.fitPanelTab(button)
	return button
end

function A.setPanelTabSelected(button,selected)
	return setChosenTab(button,"panelTab",selected)
end

function A.segment(parent,choices,onPick)
	local pad=A.metric("segmentTrackPad")

	local track=CreateFrame("Frame",nil,parent)
	track.controlKind="segmentTrack"
	track:SetHeight(A.metric("segmentHeight")+pad*2)

	track.bg=track:CreateTexture(nil,"BACKGROUND")
	track.bg:SetAllPoints(track)

	A.registerControl(track)

	track.children={}
	local x=pad
	for i=1,#choices do
		local choice=choices[i]

		local chip=CreateFrame("Button",nil,track)
		chip.controlKind="segment"
		chip.segmentIndex=i
		chip.segmentValue=choice.value
		chip:SetHeight(A.metric("segmentHeight"))

		chip.bg=chip:CreateTexture(nil,"BACKGROUND")
		chip.bg:SetAllPoints(chip)
		chip.bg:Hide()

		chip.wash=chip:CreateTexture(nil,"ARTWORK")
		chip.wash:SetAllPoints(chip)
		chip.wash:Hide()

		chip.rule=chip:CreateTexture(nil,"OVERLAY")
		chip.rule:SetPoint("BOTTOMLEFT",chip,"BOTTOMLEFT",0,0)
		chip.rule:SetPoint("BOTTOMRIGHT",chip,"BOTTOMRIGHT",0,0)
		chip.rule:SetHeight(A.metric("tabUnderline"))
		chip.rule:Hide()

		attachLabel(chip)
		attachStates(chip)
		chip:SetText(choice.label)

		if onPick then
			chip:SetScript("OnClick",function(self)
				onPick(self.segmentValue,self.segmentIndex)
			end)
		end

		A.registerControl(chip)
		A.fitControl(chip,A.metric("segmentMin"),A.metric("segmentPad"))

		chip:SetPoint("TOPLEFT",track,"TOPLEFT",x,-pad)
		x=x+(chip:GetWidth()or A.metric("segmentMin"))+A.metric("segmentGap")

		track.children[i]=chip
	end

	track:SetWidth(math.max(x-A.metric("segmentGap")+pad,pad*2))
	return track
end

function A.sectionList(parent,choices,onPick)
	local list=CreateFrame("Frame",nil,parent)
	list.controlKind="sectionList"
	local row=A.metric("optionsRow")
	local indent=A.metric("sectionIndent")

	local widest=0
	for i=1,#choices do
		local room=A.labelRoom(choices[i].label)
		if room>widest then
			widest=room
		end
	end
	list:SetWidth(widest+indent*2)
	list:SetHeight(row*#choices)

	list.rule=list:CreateTexture(nil,"ARTWORK")
	list.rule:SetPoint("TOPRIGHT",list,"TOPRIGHT",0,0)
	list.rule:SetPoint("BOTTOMRIGHT",list,"BOTTOMRIGHT",0,0)
	list.rule:SetWidth(1)

	list.children={}
	for i=1,#choices do
		local choice=choices[i]

		local button=CreateFrame("Button",nil,list)
		button.controlKind="segment"
		button.segmentIndex=i
		button.segmentValue=choice.value
		button:SetHeight(row)
		button:SetPoint("TOPLEFT",list,"TOPLEFT",0,-(i-1)*row)
		button:SetPoint("TOPRIGHT",list,"TOPRIGHT",0,-(i-1)*row)

		button.bg=button:CreateTexture(nil,"BACKGROUND")
		button.bg:SetAllPoints(button)
		button.bg:Hide()

		button.wash=button:CreateTexture(nil,"ARTWORK")
		button.wash:SetAllPoints(button)
		button.wash:Hide()

		button.rule=button:CreateTexture(nil,"OVERLAY")
		button.rule:SetPoint("TOPLEFT",button,"TOPLEFT",0,0)
		button.rule:SetPoint("BOTTOMLEFT",button,"BOTTOMLEFT",0,0)
		button.rule:SetWidth(A.metric("tabUnderline"))
		button.rule:Hide()

		attachLabel(button)
		attachStates(button)
		button:SetText(choice.label)
		button.controlLabel:ClearAllPoints()
		button.controlLabel:SetPoint("LEFT",button,"LEFT",indent,0)
		button.controlLabel:SetJustifyH("LEFT")

		if onPick then
			button:SetScript("OnClick",function(self)
				onPick(self.segmentValue,self.segmentIndex)
			end)
		end

		A.registerControl(button)
		list.children[i]=button
	end

	return list
end

local openDropdown=nil

function A.dropdown(parent,choices,onPick,host)
	local width=A.metric("dropdownWidth")
	local rowHeight=A.metric("dropdownRow")
	local pad=A.metric("dropdownPad")

	local button=CreateFrame("Button",nil,parent)
	button.controlKind="dropdown"
	button:SetSize(width,A.metric("controlHeight"))
	attachSurface(button)
	attachStates(button)

	button.label=button:CreateFontString(nil,"OVERLAY")
	button.label:SetPoint("LEFT",button,"LEFT",pad*2,0)
	button.label:SetPoint("RIGHT",button,"RIGHT",-pad*2-A.metric("dropdownCaret"),0)
	button.label:SetJustifyH("LEFT")
	button.label:SetWordWrap(false)

	button.caret=button:CreateTexture(nil,"OVERLAY")
	button.caret:SetSize(A.metric("dropdownCaret"),A.metric("dropdownCaret"))
	button.caret:SetPoint("RIGHT",button,"RIGHT",-pad*2,0)

	local panel=CreateFrame("Frame",nil,host or parent)
	panel:SetWidth(width)
	panel:SetFrameStrata("DIALOG")
	panel:SetPoint("TOPLEFT",button,"BOTTOMLEFT",0,-1)
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true)
	panel:Hide()
	attachSurface(panel,true)
	button.panel=panel

	button.choices=choices or{}
	button.offset=0
	button.rows={}
	button.countMeasure=button:CreateFontString(nil,"OVERLAY")
	button.countMeasure:Hide()
	button.countRoom=0

	local function close()
		panel:Hide()
		for i=1,#button.rows do
			if button.rows[i].wash then
				button.rows[i].wash:Hide()
			end
		end
		if openDropdown==button then
			openDropdown=nil
		end
	end
	button.closeDropdown=close
	button:SetScript("OnHide",close)

	local function sizeToChoices()
		A.style(button.label,button.controlRole or"bodyText")
		local widest=0
		for i=1,#button.choices do
			local room=A.textRoom(button.label,tostring(button.choices[i].label or""))
			if type(room)=="number"and room>widest then
				widest=room
			end
		end
		local counted=0
		A.style(button.countMeasure,"numberSmall")
		for i=1,#button.choices do
			local count=button.choices[i].count
			if count~=nil then
				counted=math.max(counted,A.textRoom(button.countMeasure,tostring(count)))
			end
		end
		button.countRoom=counted>0 and counted+pad*2 or 0

		local want=widest+button.countRoom+pad*4+A.metric("dropdownCaret")
		if want<width then
			want=width
		end
		local most=A.metric("dropdownWidthMax")
		local need=nil
		if most>0 and want>most then
			need=want
			want=most
		end
		if need~=button.cutNeed then
			button.cutNeed=need
			if need~=nil then
				trace("dropdown-cut",{need=A.unitFigure(need),width=A.unitFigure(most),
					n=#button.choices},"ui")
			end
		end

		button:SetWidth(want)
		panel:SetWidth(want)
	end

	local function fill(scrolled)
		local visible=math.min(#button.choices,A.metric("dropdownRows"))
		panel:SetHeight(math.max(visible*rowHeight+pad*2,rowHeight))
		if not scrolled then
			sizeToChoices()
		end

		local most=math.max(#button.choices-visible,0)
		if button.offset>most then
			button.offset=most
		end
		if button.offset<0 then
			button.offset=0
		end

		for i=1,visible do
			local row=button.rows[i]
			if not row then
				row=CreateFrame("Button",nil,panel)
				row:SetHeight(rowHeight)
				row:SetPoint("TOPLEFT",panel,"TOPLEFT",pad,-pad-(i-1)*rowHeight)
				row:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-pad,-pad-(i-1)*rowHeight)

				row.bg=row:CreateTexture(nil,"BACKGROUND")
				row.bg:SetAllPoints(row)
				row.bg:Hide()
				row.wash=row:CreateTexture(nil,"ARTWORK")
				row.wash:SetAllPoints(row)
				row.wash:Hide()

				row.label=row:CreateFontString(nil,"OVERLAY")
				row.label:SetPoint("LEFT",row,"LEFT",pad,0)
				row.label:SetPoint("RIGHT",row,"RIGHT",-pad,0)
				row.label:SetJustifyH("LEFT")
				row.label:SetWordWrap(false)
				A.style(row.label,button.controlRole or"bodyText","text")
				row.count=row:CreateFontString(nil,"OVERLAY")
				row.count:SetPoint("RIGHT",row,"RIGHT",-pad,0)
				row.count:SetJustifyH("RIGHT")
				row.count:SetWordWrap(false)
				A.style(row.count,"numberSmall","dim")

				row:SetScript("OnEnter",function(self)
					self.wash:Show()
				end)
				row:SetScript("OnLeave",function(self)
					self.wash:Hide()
				end)
				row:SetScript("OnClick",function(self)
					close()
					if onPick and self.dropdownFilled then
						onPick(self.dropdownValue,self.dropdownIndex)
					end
				end)
				button.rows[i]=row
			end

			local choice=button.choices[i+button.offset]
			if choice then
				row.dropdownValue=choice.value
				row.dropdownIndex=i+button.offset
				row.dropdownFilled=true
				row.dropdownChosen=choice.value==button.chosen
				row.label:SetText(tostring(choice.label or""))
				row.label:SetPoint("RIGHT",row,"RIGHT",-pad-button.countRoom,0)
				row.count:SetText(choice.count~=nil and tostring(choice.count)or"")
				row.bg:SetShown(row.dropdownChosen)
				row:Show()
			else
				row.dropdownFilled=false
				row:Hide()
			end
		end
		for i=visible+1,#button.rows do
			local row=button.rows[i]
			row.dropdownFilled=false
			row:Hide()
		end
		paint(button)
	end
	button.fillDropdown=fill

	panel:SetScript("OnMouseWheel",function(_,delta)
		button.offset=button.offset-(type(delta)=="number"and delta or 0)
		fill(true)
	end)

	local function open()
		if openDropdown~=nil and openDropdown~=button and openDropdown.closeDropdown then
			openDropdown.closeDropdown()
		end
		fill()
		panel:Show()
		openDropdown=button
	end
	button.openDropdown=open

	button:SetScript("OnClick",function()
		if panel:IsShown()then
			close()
			return
		end
		open()
	end)

	A.registerControl(button)
	fill()
	return button
end

function A.setDropdownChoices(button,choices,chosen)
	if type(button)~="table"or button.controlKind~="dropdown"then
		return false
	end

	button.choices=type(choices)=="table"and choices or{}
	button.chosen=chosen

	local found,label=false,nil
	for i=1,#button.choices do
		local choice=button.choices[i]
		if choice.value==chosen then
			found=true
			label=choice.label
		end
	end
	if not found and#button.choices>0 then
		label=button.choices[1].label
	end
	button.label:SetText(tostring(label or""))

	if button.fillDropdown then
		button.fillDropdown()
	end
	return found
end

function A.grip(parent,onStop,onPress,onStarted)
	local size=A.metric("gripSize")

	local grip=CreateFrame("Frame",nil,parent)
	grip.controlKind="grip"
	grip.window=parent
	grip:SetSize(size,size)
	grip:EnableMouse(true)

	grip.art=grip:CreateTexture(nil,"ARTWORK")
	grip.art:SetAllPoints(grip)

	grip:SetScript("OnEnter",function(self)
		self.gripHot=true
		self.gripCursor=type(SetCursor)=="function"and pcall(SetCursor,"UI_RESIZE_CURSOR")or false
		paint(self)
	end)
	grip:SetScript("OnLeave",function(self)
		self.gripHot=false
		self.gripCursor=type(ResetCursor)=="function"and pcall(ResetCursor)or false
		paint(self)
	end)

	grip:SetScript("OnMouseDown",function(self)
		self.gripDown=true
		paint(self)
		if onPress then
			pcall(onPress)
		end
		local alwaysStartFromMouse=true
		pcall(parent.StartSizing,parent,"BOTTOMRIGHT",alwaysStartFromMouse)
		if onStarted then
			pcall(onStarted)
		end
	end)
	grip:SetScript("OnMouseUp",function(self)
		if type(A.stopDrag)=="function"then
			A.stopDrag(parent)
		else
			pcall(parent.StopMovingOrSizing,parent)
		end
		local read,over=pcall(self.IsMouseOver,self)
		if read and type(over)=="boolean"then
			self.gripHot=over
		end
		self.gripDown=false
		paint(self)
		if onStop then
			pcall(onStop)
		end
	end)

	grip:SetScript("OnHide",function(self)
		self.gripDown=false
		self.gripHot=false
		paint(self)
	end)

	paintGrip(grip)
	A.registerControl(grip)
	return grip
end

function A.setSegmentChosen(track,value)
	if type(track)~="table"
		or(track.controlKind~="segmentTrack"and track.controlKind~="sectionList")
		or type(track.children)~="table"then
		return false
	end

	local found=false
	for i=1,#track.children do
		local chip=track.children[i]
		local chosen=chip.segmentValue==value
		chip.segmentChosen=chosen
		found=found or chosen

		if chosen then
			pcall(chip.Disable,chip)
		else
			pcall(chip.Enable,chip)
		end
		paint(chip)
	end
	return found
end

function A.segmentChosen(track)
	for _,chip in ipairs(type(track)=="table"and track.children or{})do
		if chip.segmentChosen then
			return chip.segmentValue
		end
	end
	return nil
end

local ANCHORS={
	TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,
	BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true,
}

local function uiTable()
	local config=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
	if type(config.ui)~="function"then
		return nil
	end
	local ok,ui=pcall(config.ui)
	return ok and type(ui)=="table"and ui or nil
end

local function positionEntry(key,create)
	local ui=uiTable()
	if not ui then
		return nil
	end
	if create and type(ui.positions)~="table"then
		ui.positions={}
	end
	local all=type(ui.positions)=="table"and ui.positions or nil
	if not all then
		return nil
	end
	if create and type(all[key])~="table"then
		all[key]={}
	end
	return type(all[key])=="table"and all[key]or nil
end

local function finiteFigure(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local function storedPosition(key)
	local held=positionEntry(key,false)
	if not held then
		return nil
	end
	local x,y=tonumber(held.x),tonumber(held.y)
	if not(ANCHORS[held.point]and finiteFigure(x)and finiteFigure(y))then
		return nil
	end
	return held.point,ANCHORS[held.relPoint]and held.relPoint or held.point,x,y
end

function A.placeMovable(frame)
	local spec=type(frame)=="table"and frame.movableSpec or nil
	if not spec then
		return false
	end
	return(pcall(function()
		local point,relPoint,x,y=storedPosition(spec.key)
		if not point then
			local default=spec.default
			point,relPoint,x,y=default.point,default.relPoint or default.point,default.x,default.y
		end
		frame:ClearAllPoints()
		frame:SetPoint(point,UIParent,relPoint,x,y)
	end))
end

function A.movableLocked(frame)
	local spec=type(frame)=="table"and frame.movableSpec or nil
	local held=spec and positionEntry(spec.key,false)
	return not(held and held.unlocked==true)
end

function A.setMovableLocked(frame,locked)
	local spec=type(frame)=="table"and frame.movableSpec or nil
	local held=spec and positionEntry(spec.key,not locked)
	if not spec or not(held or locked and uiTable())then
		return false
	end
	if held then
		held.unlocked=(not locked)or nil
	end
	if spec.clickThrough then
		pcall(frame.EnableMouse,frame,not locked)
	end
	trace("ui/movable",{key=spec.key,state=locked and"locked"or"unlocked"},"ui")
	return true
end

function A.resetMovable(frame)
	local spec=type(frame)=="table"and frame.movableSpec or nil
	if not(spec and uiTable())then
		return false
	end
	local held=positionEntry(spec.key,false)
	if held then
		held.point,held.relPoint,held.x,held.y=nil,nil,nil,nil
	end
	A.placeMovable(frame)
	trace("ui/movable",{key=spec.key,state="reset"},"ui")
	return true
end

local function storeDragged(frame)
	local spec=frame.movableSpec
	local point,relative,relPoint,x,y=frame:GetPoint(1)
	if(relative~=nil and relative~=UIParent)or not(ANCHORS[point]and finiteFigure(x)and finiteFigure(y))then
		trace("ui/movable",{key=spec.key,state="unstored"},"ui")
		return false
	end
	local held=positionEntry(spec.key,true)
	if not held then
		return false
	end
	held.point,held.relPoint,held.x,held.y=point,ANCHORS[relPoint]and relPoint or point,x,y
	trace("ui/movable",{key=spec.key,state="stored",point=point,x=x,y=y},"ui")
	return true
end

function A.movable(frame,key,default,clickThrough)
	frame.movableSpec={
		key=key,
		default=type(default)=="table"and default or{point="CENTER",x=0,y=0},
		clickThrough=clickThrough and true or nil,
	}
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:RegisterForDrag("LeftButton")
	frame:EnableMouse(not(clickThrough and A.movableLocked(frame)))
	frame:SetScript("OnDragStart",function(self)
		if not A.movableLocked(self)then
			self.movableDragging=true
			self:StartMoving()
		end
	end)
	frame:SetScript("OnDragStop",function(self)
		if not self.movableDragging then
			return
		end
		self.movableDragging=nil
		self:StopMovingOrSizing()
		storeDragged(self)
	end)
	A.placeMovable(frame)
	return frame
end

local function positionSaid(row,text,tone)
	if type(row.positionSpec.say)=="function"then
		pcall(row.positionSpec.say,text,tone)
		return
	end
	print(A.chatPrefix()..text)
end

function A.refreshPositionRow(row)
	if type(row)~="table"or not row.positionSpec then
		return false
	end
	row.lock:SetChecked(A.movableLocked(row.positionFrame))
	local shown=type(row.positionSpec.previewShown)=="function"and row.positionSpec.previewShown()==true
	A.setPillText(row.preview,shown and"End preview"or"Preview")
	return true
end

function A.positionRow(parent,frame,spec)
	spec=type(spec)=="table"and spec or{}
	local name=type(spec.name)=="string"and spec.name or"the frame"
	local row=CreateFrame("Frame",nil,parent)
	row.positionSpec,row.positionFrame=spec,frame
	row:SetHeight(A.metric("controlHeight"))

	row.label=A.lineText(row,"cardLabel","LEFT","dim")
	row.label:SetPoint("LEFT",row,"LEFT",0,0)
	row.label:SetText("Position")

	row.reset=A.pill(row,"Reset",function()
		if A.resetMovable(frame)then
			positionSaid(row,("%s is back at its first position"):format(name))
		else
			positionSaid(row,"saved data is not loaded, so the position could not be cleared","fault")
		end
	end)
	row.reset:SetPoint("RIGHT",row,"RIGHT",0,0)

	row.preview=A.pill(row,"Preview",function()
		local toggled=type(spec.preview)=="function"and spec.preview()or nil
		if toggled=="shown"then
			positionSaid(row,("%s is drawn where it draws; drag it, and Preview puts it away"):format(name))
		elseif toggled=="ended"then
			positionSaid(row,"the preview is put away and the position kept")
		else
			positionSaid(row,("%s could not be drawn on this client"):format(name),"fault")
		end
		A.refreshPositionRow(row)
	end)
	row.preview:SetPoint("RIGHT",row.reset,"LEFT",-A.metric("pillGap"),0)

	row.lock=A.toggle(row)
	row.lock:SetPoint("RIGHT",row.preview,"LEFT",-A.metric("pillGap")*2,0)
	row.lockLabel=A.lineText(row,"cardLabel","RIGHT","dim")
	row.lockLabel:SetPoint("RIGHT",row.lock.word,"LEFT",-A.metric("pillGap"),0)
	row.lockLabel:SetText("Lock")
	row.lock:SetScript("OnClick",function(self)
		local locked=self:GetChecked()and true or false
		if A.setMovableLocked(frame,locked)then
			positionSaid(row,locked and("%s is fixed where it is"):format(name)
				or("%s can be dragged"):format(name))
		else
			positionSaid(row,"saved data is not loaded, so the setting could not be stored","fault")
		end
		A.refreshPositionRow(row)
	end)

	A.refreshPositionRow(row)
	return row
end
