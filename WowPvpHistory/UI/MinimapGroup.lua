-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

if type(A.minimapEntry)~="function"then
	return
end

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
local FOLDER=type(CONFIG.folder)=="string"and CONFIG.folder or"UnnamedAddon"
local PREFIX=type(CONFIG.prefix)=="string"and CONFIG.prefix or FOLDER

local VERSION=1

local BUTTON_NAME=PREFIX.."MinimapGroupButton"
local MENU_NAME=PREFIX.."MinimapGroupMenu"

if SharedUIMinimapGroup==nil then
	SharedUIMinimapGroup={version=VERSION,members={}}
end

local own=A.minimapEntry()

local entered,joined=false,false

local groupButton,menu

local dragAt={}

local announcing

local closing

local faulted,lastSaid={},nil

local function trace(event,fields)
	if type(A.trace)=="function"then
		pcall(A.trace,event,fields,"ui")
	end
end

local function say(text)
	print(A.chatPrefix()..text)
end

local function finite(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local function before(a,b)
	for i=1,math.min(#a,#b)do
		local x,y=a:byte(i),b:byte(i)
		if x~=y then
			return x<y
		end
	end
	return#a<#b
end

local function shared()
	local held=SharedUIMinimapGroup
	if type(held)=="table"and held.version==VERSION and type(held.members)=="table"then
		return held
	end
	return nil
end

local function members()
	local held=joined and shared()or nil
	if held then
		return held.members
	end
	return{[FOLDER]=own}
end

local function fault(folder,name,err)
	if faulted[folder]then
		return
	end
	faulted[folder]=true
	trace("minimap/group",{state="raised",reason=("%s:%s"):format(tostring(folder),name),err=tostring(err)})
end

local function ask(folder,entry,name,...)
	local fn=type(entry)=="table"and entry[name]or nil
	if type(fn)~="function"then
		fault(folder,name,"no such function")
		return false
	end
	local ok,answer=pcall(fn,...)
	if not ok then
		fault(folder,name,answer)
		return false
	end
	return true,answer
end

local function roster()
	local list={}
	for folder,entry in pairs(members())do
		if type(folder)=="string"then
			local ok,on=ask(folder,entry,"shown")
			if ok and on==true then
				list[#list+1]={folder=folder,entry=entry}
			end
		end
	end
	table.sort(list,function(a,b)
		return before(a.folder,b.folder)
	end)
	return list
end

local function uiState()
	local reader=CONFIG.ui
	if type(reader)~="function"then
		return nil
	end
	local ok,ui=pcall(reader)
	return ok and type(ui)=="table"and ui or nil
end

local function sound(held)
	if type(held)~="table"then
		return nil
	end
	local out={}
	if held.separate==true then
		out.separate=true
	end
	local angle=tonumber(held.angle)
	if finite(angle)then
		out.angle=angle%360
	end
	if type(held.free)=="table"then
		local x,y=tonumber(held.free.x),tonumber(held.free.y)
		if finite(x)and finite(y)then
			out.free={x=x,y=y}
		end
	end
	if finite(held.at)then
		out.at=held.at
	end
	return out
end

local function stored()
	local ui=uiState()
	return ui and sound(ui.minimapGroup)or nil
end

local function store(choice)
	local ui=uiState()
	if not ui then
		return false
	end
	ui.minimapGroup=sound(choice)
	return true
end

local function chosen()
	local best,from,bestAt
	for folder,entry in pairs(members())do
		if type(folder)=="string"then
			local ok,held=ask(folder,entry,"read")
			local choice=ok and sound(held)or nil
			if choice then
				local at=choice.at or-math.huge
				if best==nil or at>bestAt or(at==bestAt and before(folder,from))then
					best,from,bestAt=choice,folder,at
				end
			end
		end
	end
	return best,from
end

local function reckon()
	local list=roster()
	local choice=chosen()
	local separate=choice~=nil and choice.separate==true
	local could=#list>=2 and list[1].entry.unable~=true
	return{
		list=list,
		choice=choice,
		separate=separate,
		host=#list>=2 and list[1].folder or nil,
		could=could,
		want=could and not separate,
	}
end

local function standing(now)
	return now.want and now.list[1].entry.drawn==true
end

local function clock()
	local ok,seconds=pcall(time)
	return ok and finite(seconds)and seconds or nil
end

local function announce(reason)
	if announcing then
		return
	end
	announcing=reason or"change"
	local ok,err=pcall(function()
		local all,folders=members(),{}
		for folder in pairs(all)do
			if type(folder)=="string"then
				folders[#folders+1]=folder
			end
		end
		table.sort(folders,before)
		for _,folder in ipairs(folders)do
			ask(folder,all[folder],"refresh")
		end
	end)
	announcing=nil
	if not ok then
		fault(FOLDER,"announce",err)
	end
end

local function commit(choice,reason)
	choice.at=clock()
	local plain=not(choice.separate or choice.angle or choice.free)
	if not plain or chosen()~=nil then
		for folder,entry in pairs(members())do
			if type(folder)=="string"then
				ask(folder,entry,"write",choice)
			end
		end
	end
	announce(reason)
end

local function base()
	return stored()or chosen()or{}
end

local function over(frame)
	local ok,is=pcall(frame.IsMouseOver,frame)
	return ok and is==true
end

local function closeMenu(via)
	if not(menu and menu:IsShown())then
		return"refused","not-open"
	end
	closing=via
	pcall(menu.Hide,menu)
	closing=nil
	return"closed"
end

local function rowClick(self,mouseButton)
	local member=self.member
	if not member then
		return
	end
	local region=self
	if mouseButton=="RightButton"then
		region=menu.holder
		region:ClearAllPoints()
		region:SetAllPoints(self)
	end
	ask(member.folder,member.entry,"click",region,mouseButton)
	closeMenu("row")
end

local function rowEnter(self)
	self.wash:Show()
	local member=self.member
	if member then
		ask(member.folder,member.entry,"enter",self)
	end
end

local function rowLeave(self)
	self.wash:Hide()
	local member=self.member
	if member then
		ask(member.folder,member.entry,"leave",self)
	end
end

local function buildRow(index)
	local pad,height,side=A.metric("groupPad"),A.metric("groupRow"),A.metric("groupIcon")
	local row=CreateFrame("Button",nil,menu)
	row:SetHeight(height)
	row:SetPoint("TOPLEFT",menu,"TOPLEFT",pad,-pad-(index-1)*height)
	row:SetPoint("RIGHT",menu,"RIGHT",-pad,0)
	row:RegisterForClicks("LeftButtonUp","RightButtonUp")

	row.wash=row:CreateTexture(nil,"BACKGROUND")
	row.wash:SetAllPoints(row)
	row.wash:Hide()

	row.icon=row:CreateTexture(nil,"ARTWORK")
	row.icon:SetSize(side,side)
	row.icon:SetPoint("LEFT",row,"LEFT",0,0)

	row.label=A.lineText(row,"bodyText","LEFT","text")
	row.label:SetPoint("LEFT",row,"LEFT",side+A.metric("groupGap"),0)
	row.label:SetPoint("RIGHT",row,"RIGHT",0,0)

	row:SetScript("OnClick",rowClick)
	row:SetScript("OnEnter",rowEnter)
	row:SetScript("OnLeave",rowLeave)
	return row
end

local function fillMenu(list)
	menu.ground:SetColorTexture(A.color("menuGround"))
	for _,edge in ipairs(menu.edges)do
		edge:SetColorTexture(A.color("hairline"))
	end
	local pad,side,gap=A.metric("groupPad"),A.metric("groupIcon"),A.metric("groupGap")
	local width=A.metric("groupWidthMin")
	for index,member in ipairs(list)do
		local row=menu.rows[index]
		if not row then
			row=buildRow(index)
			menu.rows[index]=row
		end
		row.member=member
		local name,icon=member.entry.name,member.entry.icon
		if type(name)~="string"then
			name=member.folder
		end
		row.wash:SetColorTexture(A.color("hover"))
		row.wash:Hide()
		if type(icon)=="string"or type(icon)=="number"then
			row.icon:SetTexture(icon)
			row.icon:Show()
		else
			row.icon:Hide()
		end
		A.style(row.label,"bodyText","text")
		row.label:SetText(name)
		width=math.max(width,side+gap+A.textRoom(row.label,name))
		row:Show()
	end
	for index=#list+1,#menu.rows do
		menu.rows[index].member=nil
		menu.rows[index]:Hide()
	end
	menu:SetSize(width+pad*2,#list*A.metric("groupRow")+pad*2)
end

local function corner(frame)
	local ok,right,top=pcall(function()
		local x,y=frame:GetCenter()
		local scale,screen=frame:GetEffectiveScale(),UIParent:GetEffectiveScale()
		return x*scale>=GetScreenWidth()*screen*0.5,y*scale>=GetScreenHeight()*screen*0.5
	end)
	if not ok then
		return true,true
	end
	return right,top
end

local function seatMenu()
	menu:ClearAllPoints()
	local read,visible=pcall(groupButton.IsVisible,groupButton)
	if read and visible==true then
		local right,top=corner(groupButton)
		local side=top and"TOP"or"BOTTOM"
		menu:SetPoint(side..(right and"RIGHT"or"LEFT"),groupButton,side..(right and"LEFT"or"RIGHT"),0,0)
		return"button"
	end
	local ok,x,y=pcall(GetCursorPosition)
	local scale=UIParent:GetEffectiveScale()or 1
	if ok and finite(x)and finite(y)and scale~=0 then
		menu:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale)
	else
		menu:SetPoint("CENTER",UIParent,"CENTER",0,0)
	end
	return"pointer"
end

local function buildMenu()
	local made=CreateFrame("Frame",MENU_NAME,UIParent)
	made:Hide()
	made:SetFrameStrata("DIALOG")
	made:SetClampedToScreen(true)
	made:EnableMouse(true)
	made.ground=made:CreateTexture(nil,"BACKGROUND")
	made.ground:SetAllPoints(made)
	made.edges=A.hairlineEdges(made)
	made.rows={}
	made.holder=CreateFrame("Frame",nil,UIParent)
	made.holder:SetFrameStrata("DIALOG")

	if type(UISpecialFrames)=="table"then
		local listed=false
		for i=1,#UISpecialFrames do
			listed=listed or UISpecialFrames[i]==MENU_NAME
		end
		if not listed then
			UISpecialFrames[#UISpecialFrames+1]=MENU_NAME
		end
	end

	made:SetScript("OnShow",function(self)
		pcall(self.RegisterEvent,self,"GLOBAL_MOUSE_DOWN")
	end)
	made:SetScript("OnEvent",function(self)
		if not(over(self)or over(groupButton))then
			closeMenu("outside")
		end
	end)
	made:SetScript("OnHide",function(self)
		pcall(self.UnregisterEvent,self,"GLOBAL_MOUSE_DOWN")
		for _,row in ipairs(self.rows)do
			if row.wash:IsShown()then
				rowLeave(row)
			end
		end
		trace("minimap/group-menu",{state="closed",via=closing or"client"})
	end)
	return made
end

local function openMenu(via)
	local now=reckon()
	local why=not standing(now)and"not-grouped"or(now.host~=FOLDER or not groupButton)and"not-host"or nil
	if why then
		trace("minimap/group-menu",{state="refused",via=via,reason=why})
		return"refused",why
	end
	local ok,anchor=pcall(function()
		menu=menu or buildMenu()
		fillMenu(now.list)
		local seat=seatMenu()
		menu:Show()
		return seat
	end)
	if not ok then
		trace("minimap/group-menu",{state="unbuilt",via=via,err=tostring(anchor)})
		if menu then
			pcall(menu.Hide,menu)
		end
		return"refused","no-menu"
	end
	trace("minimap/group-menu",{state="opened",via=via,anchor=anchor})
	return"opened"
end

local function groupEnter(self)
	if not GameTooltip then
		return
	end
	local ok,err=pcall(function()
		GameTooltip:SetOwner(self,"ANCHOR_LEFT")
		GameTooltip:ClearLines()
		local credit=A.authorCredit()
		local lines={{left=credit and("Addons by "..credit)or"Addons",leftColor="accent"}}
		for _,member in ipairs(roster())do
			local name=member.entry.name
			lines[#lines+1]={left=type(name)=="string"and name or member.folder}
		end
		lines[#lines+1]={left="Click to open. Right-click for options",leftColor="dim"}
		local drawn=A.drawTooltipLines(GameTooltip,lines)
		A.styleMinimapTooltip()
		GameTooltip:Show()
		trace("minimap/tooltip",{state="group",lines=drawn})
	end)
	if not ok then
		trace("minimap/tooltip",{state="error",err=tostring(err)})
	end
end

local function groupClick(self,mouseButton)
	if mouseButton~="RightButton"then
		if closeMenu("click")~="closed"then
			openMenu("click")
		end
		return
	end
	local opened=A.openMinimapMenu(self,{
		{kind="button",text="Show separate buttons",run=function()A.setMinimapSeparate(true)end},
		{kind="button",text="Reset button position",run=function()A.resetMinimapGroup()end},
	})
	if not opened then
		say("no menu on this client")
	end
end

local function groupMoved(angle,x,y)
	dragAt.angle,dragAt.x,dragAt.y=angle,x,y
	A.placeMinimapFrame(groupButton,angle,x,y)
end

local function groupDropped()
	local angle,x,y=dragAt.angle,dragAt.x,dragAt.y
	dragAt.angle,dragAt.x,dragAt.y=nil,nil,nil
	if not(angle or x)then
		return
	end
	local held=base()
	commit({
		separate=held.separate,
		angle=angle or held.angle,
		free=x and{x=x,y=y}or nil,
	},"drag")
end

local function buildGroupButton()
	local made=A.minimapFrame(BUTTON_NAME,A.MINIMAP_ART.group)
	made:SetScript("OnClick",groupClick)
	A.minimapDrag(made,groupMoved,groupDropped)
	made:SetScript("OnEnter",groupEnter)
	made:SetScript("OnLeave",function(self)
		A.hideOwnedTooltip(self)
	end)
	return made
end

local function drawGroup(choice)
	if own.unable then
		return false
	end
	local ok,err=pcall(function()
		groupButton=groupButton or buildGroupButton()
		local angle,free=choice and choice.angle,choice and choice.free
		if not(angle or free)then
			local held=A.minimapState()
			angle,free=held.angle,held.free
		end
		if not A.placeMinimapFrame(groupButton,angle,free and free.x,free and free.y)then
			error("the group button could not be placed",0)
		end
		groupButton:Show()
	end)
	if ok then
		return true
	end
	own.unable=true
	if groupButton then
		pcall(groupButton.Hide,groupButton)
	end
	trace("minimap/group",{state="unbuilt",err=tostring(err)})
	return false
end

local function refresh()
	local now=reckon()
	local hosting=now.want and now.host==FOLDER
	if hosting then
		own.drawn=drawGroup(now.choice)or nil
	else
		own.drawn=nil
		if groupButton then
			pcall(groupButton.Hide,groupButton)
		end
	end
	local stands,mine=standing(now),false
	for _,member in ipairs(now.list)do
		mine=mine or member.folder==FOLDER
	end
	A.foldMinimapButton(stands and mine)
	if menu and menu:IsShown()then
		if hosting and stands then
			fillMenu(now.list)
		else
			closeMenu("refresh")
		end
	end

	local state=stands and"grouped"or#now.list<2 and"alone"or now.separate and"separate"
		or now.list[1].entry.unable==true and"unable"or"undrawn"
	local said=("%s %s %d"):format(state,tostring(now.host),#now.list)
	if announcing or said~=lastSaid then
		lastSaid=said
		trace("minimap/group",{state=state,host=now.host,members=#now.list,reason=announcing})
	end
end

own.read=stored
own.write=store
own.refresh=refresh

function A.joinMinimapGroup()
	if entered then
		announce("apply")
		return joined
	end
	entered=true
	local held=shared()
	if not held then
		trace("minimap/group",{state="apart",reason="version"})
		announce("join")
		return false
	end
	held.members[FOLDER]=own
	joined=true
	local choice,from=chosen()
	if choice then
		for folder,entry in pairs(held.members)do
			if type(folder)=="string"and folder~=from then
				ask(folder,entry,"write",choice)
			end
		end
	end
	announce("join")
	return true
end

function A.announceMinimapGroup(reason)
	announce(reason)
end

function A.resetMinimapGroup()
	if not standing(reckon())then
		announce("reset")
		return false
	end
	commit({separate=base().separate},"reset")
	return true
end

function A.minimapGroupEntries(divide)
	local now=reckon()
	if standing(now)then
		return{{kind="button",text="Show separate buttons",run=function()A.setMinimapSeparate(true)end}}
	end
	if not(now.could and now.separate)then
		return{}
	end
	local entries={}
	if divide then
		entries[1]={kind="divider"}
	end
	entries[#entries+1]={kind="button",text="Group addon buttons",run=function()A.setMinimapSeparate(false)end}
	return entries
end

function A.setMinimapSeparate(on)
	if not uiState()then
		return false
	end
	local held=base()
	commit({separate=on and true or nil,angle=held.angle,free=held.free},"separate")
	return true
end

function A.setMinimapGroupPlace(angle,free)
	if not uiState()then
		return false
	end
	if angle~=nil and not(finite(angle)and angle>=0 and angle<=360)then
		return false
	end
	if free~=nil and not(type(free)=="table"and finite(free.x)and finite(free.y))then
		return false
	end
	if angle==nil and free==nil then
		return false
	end
	commit({separate=base().separate,angle=angle,free=free and{x=free.x,y=free.y}or nil},"place")
	return true
end

function A.minimapSeparate()
	local choice=chosen()
	return choice~=nil and choice.separate==true
end

function A.minimapGroupState()
	local now=reckon()
	local choice=now.choice or{}
	return{
		grouped=standing(now),
		host=now.host,
		members=#now.list,
		separate=now.separate,
		open=menu~=nil and menu:IsShown(),
		angle=choice.angle,
		free=choice.free,
	}
end

function A.openMinimapGroup()
	return openMenu("word")
end

function A.closeMinimapGroup()
	return closeMenu("word")
end

function A.minimapGroupMenu()
	return menu
end
