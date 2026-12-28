-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
local SETUP=type(CONFIG.minimap)=="table"and CONFIG.minimap or{}

local DEFAULT_ANGLE=205

local BUTTON_NAME=(type(CONFIG.prefix)=="string"and CONFIG.prefix
	or type(CONFIG.folder)=="string"and CONFIG.folder or"UnnamedAddon").."MinimapButton"

local button

local folded=false

local function trace(event,fields)
	if type(A.trace)=="function"then
		pcall(A.trace,event,fields,"ui")
	end
end

local function say(text)
	print(A.chatPrefix()..text)
end

local function tellGroup(name,...)
	local fn=A[name]
	if type(fn)=="function"then
		pcall(fn,...)
	end
end

local function uiState()
	local reader=CONFIG.ui
	if type(reader)~="function"then
		return nil
	end
	local ok,ui=pcall(reader)
	return ok and type(ui)=="table"and ui or nil
end

local function finite(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local function storedAngle()
	local ui=uiState()
	local angle=ui and tonumber(ui.minimapAngle)
	if not finite(angle)then
		return DEFAULT_ANGLE
	end
	return angle%360
end

local function storedFree()
	local ui=uiState()
	local held=ui and ui.minimapFree
	if type(held)~="table"then
		return nil
	end
	local x,y=tonumber(held.x),tonumber(held.y)
	if not(finite(x)and finite(y))then
		return nil
	end
	return x,y
end

local function storedShown()
	local ui=uiState()
	return not(ui and ui.minimapShown==false)
end

local DEGREE_SIGN="\194\176"

function A.minimapAngleText(angle)
	if not finite(angle)then
		return nil
	end
	return("%d%s"):format(math.floor(angle+0.5)%360,DEGREE_SIGN)
end

local function seat(frame,angle,x,y)
	frame:ClearAllPoints()
	if x and UIParent then
		frame:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
		return
	end
	local fallback=A.metric("minimapFallback")
	local width=Minimap:GetWidth()or fallback
	local height=Minimap:GetHeight()or fallback
	local radius=math.min(width,height)*0.5+A.metric("minimapPadding")
	local radians=math.rad(angle)
	frame:SetPoint("CENTER",Minimap,"CENTER",math.cos(radians)*radius,math.sin(radians)*radius)
end

function A.placeMinimapFrame(frame,angle,x,y)
	if not(frame and Minimap)then
		return false
	end
	return(pcall(seat,frame,angle,x,y))
end

local function place()
	return A.placeMinimapFrame(button,storedAngle(),storedFree())
end

local function cursor()
	local scale=Minimap:GetEffectiveScale()or 1
	if scale==0 then
		return nil
	end
	local x,y=GetCursorPosition()
	if not(finite(x)and finite(y))then
		return nil
	end
	return x/scale,y/scale
end

local function shiftHeld()
	if type(IsShiftKeyDown)~="function"then
		return false
	end
	local ok,held=pcall(IsShiftKeyDown)
	return ok and held==true
end

local function dragStep(self)
	local x,y=cursor()
	if not x then
		return
	end
	if self.dragFree then
		self.dragMoved(nil,x,y)
		return
	end
	local centerX,centerY=Minimap:GetCenter()
	if finite(centerX)and finite(centerY)then
		self.dragMoved(math.deg(math.atan2(y-centerY,x-centerX))%360)
	end
end

local function dragUpdate(self)
	pcall(dragStep,self)
end

function A.minimapDrag(frame,moved,ended)
	frame.dragMoved=moved
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart",function(self)
		self.dragFree=shiftHeld()or nil
		self:SetScript("OnUpdate",dragUpdate)
	end)
	frame:SetScript("OnDragStop",function(self)
		local free=self.dragFree
		self.dragFree=nil
		self:SetScript("OnUpdate",nil)
		ended(free==true)
	end)
	frame:SetScript("OnHide",function(self)
		self.dragFree=nil
		self:SetScript("OnUpdate",nil)
	end)
end

local function movedOwn(angle,x,y)
	local ui=uiState()
	if not ui then
		return
	end
	if angle then
		ui.minimapFree,ui.minimapAngle=nil,angle
	else
		ui.minimapFree={x=x,y=y}
	end
	place()
end

local function menuEntries()
	local held=SETUP.menu
	if type(held)=="function"then
		local ok,built=pcall(held)
		held=ok and built or nil
	end
	local own=type(held)=="table"and held or{}
	local adds=A.minimapGroupEntries
	if type(adds)~="function"then
		return own
	end
	local ok,more=pcall(adds,#own>0)
	if not ok or type(more)~="table"or#more==0 then
		return own
	end
	local all={}
	for _,entry in ipairs(own)do
		all[#all+1]=entry
	end
	for _,entry in ipairs(more)do
		all[#all+1]=entry
	end
	return all
end

local function rightFigure(text)
	return function(row)
		pcall(function()
			local right=row:AttachFontString()
			right:SetPoint("RIGHT",row,"RIGHT",0,0)
			right:SetJustifyH("RIGHT")
			right:SetText(text)
			right:SetTextColor(A.color("dimmer"))
		end)
	end
end

local function buildRows(root,entries)
	local built={}
	local canDivide=type(root.CreateDivider)=="function"
	for _,entry in ipairs(entries)do
		if entry.kind=="title"then
			root:CreateTitle(entry.text)
			built[#built+1]=entry.text
		elseif entry.kind=="divider"then
			if canDivide then
				root:CreateDivider()
				built[#built+1]="-"
			end
		elseif type(entry.text)=="string"and type(entry.run)=="function"then
			local description=root:CreateButton(entry.text,entry.run)
			built[#built+1]=entry.text
			if entry.count~=nil and type(description)=="table"
				and type(description.AddInitializer)=="function"then
				description:AddInitializer(rightFigure(tostring(entry.count)))
			end
		end
	end
	return built
end

local function openMenu(owner,entries)
	if#entries==0 then
		return false,"no-entries"
	end
	if type(MenuUtil)~="table"or type(MenuUtil.CreateContextMenu)~="function"then
		return false,"no-menuutil"
	end
	local read,visible
	if type(owner)=="table"then
		read,visible=pcall(owner.IsVisible,owner)
	end
	local anchored=read and visible==true
	local built
	local ok,menu=pcall(MenuUtil.CreateContextMenu,anchored and owner or nil,function(_,root)
		built=buildRows(root,entries)
	end)
	if ok and menu~=nil then
		return true,nil,built,anchored and"button"or"screen"
	end
	return false,"no-menu",built
end

function A.openMinimapMenu(owner,entries)
	local opened,refused,built,anchor=openMenu(owner,type(entries)=="table"and entries or{})
	trace("minimap/menu",{state=opened and"opened"or"fallback",reason=refused,
		entries=built and table.concat(built,"+")or nil,anchor=anchor})
	return opened
end

local function lineColor(held,fallback)
	if type(held)=="string"then
		return A.color(held)
	end
	if type(held)=="table"and type(held[1])=="number"then
		return held[1],held[2],held[3]
	end
	return A.color(fallback)
end

function A.drawTooltipLines(tooltip,lines)
	local drawn=0
	for _,held in ipairs(type(lines)=="table"and lines or{})do
		if type(held)=="table"and held.left~=nil then
			local lr,lg,lb=lineColor(held.leftColor,"text")
			if held.right~=nil then
				local rr,rg,rb=lineColor(held.rightColor or held.leftColor,"text")
				tooltip:AddDoubleLine(tostring(held.left),tostring(held.right),lr,lg,lb,rr,rg,rb)
			else
				tooltip:AddLine(tostring(held.left),lr,lg,lb)
			end
			drawn=drawn+1
		end
	end
	return drawn
end

function A.minimapLines()
	local lines={{left=A.displayName(),leftColor="accent"}}
	local reader=SETUP.lines
	if type(reader)~="function"then
		return lines,"none"
	end
	local ok,held,beside=pcall(reader)
	if not ok or type(held)~="table"then
		return lines,"refused"
	end
	if type(beside)=="table"and beside.right~=nil then
		lines[1].right=beside.right
		lines[1].rightColor=beside.rightColor or"dim"
	end
	for _,line in ipairs(held)do
		lines[#lines+1]=line
	end
	return lines,"drawn"
end

function A.styleMinimapTooltip()
	if SETUP.styleTooltip~=false and type(A.styleTooltip)=="function"then
		A.styleTooltip(GameTooltip)
	end
end

local function showTooltip(owner)
	GameTooltip:SetOwner(owner,"ANCHOR_LEFT")
	GameTooltip:ClearLines()
	local lines,state=A.minimapLines()
	local drawn=A.drawTooltipLines(GameTooltip,lines)
	A.styleMinimapTooltip()
	GameTooltip:Show()
	trace("minimap/tooltip",{state=state,lines=drawn})
end

local function click(region,mouseButton)
	if mouseButton~="RightButton"then
		if type(SETUP.click)=="function"then
			SETUP.click(mouseButton)
		end
		return
	end
	if A.openMinimapMenu(region,menuEntries())then
		return
	end
	if type(SETUP.fallback)=="function"then
		SETUP.fallback()
		return
	end
	say("no menu on this client")
end

local function enter(region)
	if not GameTooltip then
		return
	end
	local ok,err=pcall(showTooltip,region)
	if not ok then
		trace("minimap/tooltip",{state="error",err=tostring(err)})
	end
end

local function leave(region)
	A.hideOwnedTooltip(region)
end

function A.minimapEntry()
	return{
		name=A.displayName(),
		icon=SETUP.icon,
		shown=storedShown,
		click=click,
		enter=enter,
		leave=leave,
	}
end

local built={}

function A.repaintMinimapFrames()
	local painted=0
	for _,made in ipairs(built)do
		if pcall(made.ground.SetVertexColor,made.ground,A.color("minimapGround"))then
			painted=painted+1
		end
	end
	return painted
end

function A.minimapFrame(name,icon)
	local made=CreateFrame("Button",name,Minimap)
	local side=A.metric("minimapButton")
	made:SetSize(side,side)
	made:SetFrameStrata("MEDIUM")
	made:SetFrameLevel((Minimap:GetFrameLevel()or 1)+8)
	made:RegisterForClicks("LeftButtonUp","RightButtonUp")
	made:SetClampedToScreen(true)

	local ground=made:CreateTexture(nil,"BACKGROUND")
	ground:SetSize(A.metric("minimapGround"),A.metric("minimapGround"))
	ground:SetPoint("CENTER")
	ground:SetTexture(A.MINIMAP_ART.ground)
	ground:SetVertexColor(A.color("minimapGround"))
	made.ground=ground

	local art=made:CreateTexture(nil,"ARTWORK")
	art:SetSize(A.metric("minimapIcon"),A.metric("minimapIcon"))
	art:SetPoint("CENTER")
	if type(icon)=="string"or type(icon)=="number"then
		art:SetTexture(icon)
	end
	made.icon=art

	local border=made:CreateTexture(nil,"OVERLAY")
	border:SetSize(A.metric("minimapBorder"),A.metric("minimapBorder"))
	border:SetPoint("TOPLEFT")
	border:SetTexture(A.MINIMAP_ART.border)
	made.border=border

	made:SetHighlightTexture(A.MINIMAP_ART.highlight)
	built[#built+1]=made
	return made
end

local function buildButton()
	local made=A.minimapFrame(BUTTON_NAME,SETUP.icon)
	made:SetScript("OnClick",click)
	A.minimapDrag(made,movedOwn,function(free)
		local x,y=storedFree()
		trace("minimap/drag",free and{state="free",x=x,y=y}
			or{state="circle",angle=storedAngle()})
	end)
	made:SetScript("OnEnter",enter)
	made:SetScript("OnLeave",leave)
	return made
end

function A.minimapButton()
	if button then
		return button
	end
	if not Minimap then
		return nil
	end
	local ok,made=pcall(buildButton)
	if not ok or not made then
		trace("minimap",{state="unbuilt",err=not ok and tostring(made)or nil})
		return nil
	end
	button=made
	place()
	if folded or not storedShown()then
		pcall(button.Hide,button)
	end
	return button
end

local function reachable()
	if folded then
		return nil,"grouped"
	end
	if button==nil or not button:IsVisible()then
		return nil,"not-drawn"
	end
	return button
end

function A.hoverMinimapButton(off)
	local made,why=reachable()
	if not made then
		return"refused",why
	end
	made:GetScript(off and"OnLeave"or"OnEnter")(made)
	return off and"hidden"or"shown"
end

function A.clickMinimapButton(right)
	local made,why=reachable()
	if not made then
		return"refused",why
	end
	made:GetScript("OnClick")(made,right and"RightButton"or"LeftButton")
	return"clicked"
end

local function showPlaced()
	if not A.minimapButton()then
		return false
	end
	place()
	return(pcall(button.Show,button))
end

local function applyOwn()
	if folded or not storedShown()then
		if button then
			return(pcall(button.Hide,button))
		end
		return true
	end
	return showPlaced()
end

function A.foldMinimapButton(on)
	folded=on==true
	return applyOwn()
end

function A.setMinimapShown(shown)
	local ui=uiState()
	if not ui then
		return false
	end
	if shown then
		ui.minimapShown=nil
	else
		ui.minimapShown=false
	end
	tellGroup("announceMinimapGroup","shown")
	return applyOwn()
end

function A.minimapShown()
	return storedShown()
end

function A.resetMinimap()
	local ui=uiState()
	if not ui then
		return false
	end
	ui.minimapAngle,ui.minimapFree,ui.minimapShown=nil,nil,nil
	tellGroup("resetMinimapGroup")
	return applyOwn()
end

function A.applyMinimapState()
	tellGroup("joinMinimapGroup")
	return applyOwn()
end

function A.minimapAvailable()
	return Minimap~=nil
end

function A.minimapState()
	local x,y=storedFree()
	return{
		shown=storedShown(),
		angle=storedAngle(),
		free=x and{x=x,y=y}or nil,
		built=button~=nil,
		available=A.minimapAvailable(),
		grouped=folded,
	}
end
