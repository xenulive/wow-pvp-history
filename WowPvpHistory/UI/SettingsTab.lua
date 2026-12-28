-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local body

local ownCards={}

local chosenPage
local findText=""
local scrollTop=false

local outcomeText,outcomeRefused

local function drop(reason,err)
	if type(A.drop)=="function"then
		pcall(A.drop,reason,err)
	end
end

local function plain(text)
	return(tostring(text or""):lower():gsub("[%s%p]+"," "):gsub("^ ",""):gsub(" $",""))
end

local function found(text)
	return findText==""or(" "..plain(text)):find(" "..findText,1,true)~=nil
end

local function wordsOf(row)
	return table.concat({row.label,row.tooltip,row.text or"",row.beside and row.beside.text or""}," ")
end

local function kept()
	local out={}
	for _,row in ipairs(A.settingList())do
		if found(wordsOf(row))then
			out[row.key]=true
			if row.needs then
				out[row.needs]=true
			end
		end
	end
	return out
end

function A.settingsOutcome(text,refused)
	outcomeText=type(text)=="string"and text~=""and text or nil
	outcomeRefused=outcomeText~=nil and refused==true
	A.settingsPaint()
end

local function change(row,value)
	outcomeText,outcomeRefused=nil,false
	if not A.changeSetting(row.key,value)and outcomeText==nil then
		A.settingsOutcome(row.label.." could not be changed",true)
	end
end

local function run(row,word,fn)
	outcomeText,outcomeRefused=nil,false
	local took=fn()
	if outcomeText==nil then
		A.settingsOutcome(("%s: %s %s"):format(row.label,word,took and"done"or"refused"),not took)
	end
end

local function hover(control,text)
	control:HookScript("OnEnter",function(self)
		A.hoverLine(self,text)
	end)
	control:HookScript("OnLeave",function()
		A.hideTooltip()
	end)
end

local function atRight(line,control)
	control:SetPoint("RIGHT",line,"RIGHT",-A.metric("setCardPad"),0)
end

local KINDS={
	check={
		control="switch",
		build=function(line,row)
			local toggle=A.toggle(line)
			toggle:SetScript("OnClick",function(self)
				change(row,self:GetChecked()and true or false)
			end)
			hover(toggle,row.tooltip)
			return toggle,toggle.word
		end,
		paint=function(toggle,row)toggle:SetChecked(A.setting(row.key)==true)end,
		shown=function(toggle)return toggle.word:GetText()end,
	},
	list={
		control="dropdown",
		build=function(line,row)
			local menu=A.dropdown(line,A.settingChoices(row.key),function(value)change(row,value)end,body)
			hover(menu,row.tooltip)
			return menu,menu
		end,
		paint=function(menu,row)A.setDropdownChoices(menu,A.settingChoices(row.key),A.setting(row.key))end,
		shown=function(menu)return menu.label:GetText()end,
	},
	number={
		control="stepper",
		build=function(line,row)
			local stepper=A.stepper(line,function()return A.settingFigure(row.key)end,
				function(value)change(row,value)end,
				function()return row.min,row.max,row.step end,A.settingUnit(row),row.offAt~=nil)
			hover(stepper.minus,row.tooltip)
			hover(stepper.plus,row.tooltip)
			return stepper,stepper
		end,
		paint=A.refreshStepper,
		shown=function(stepper)return stepper.figure:GetText()end,
		live=function(stepper,on)A.setStepperInert(stepper,not on)end,
	},
	action={
		control="button",
		build=function(line,row)
			local button=A.pill(line,row.text,function()
				run(row,row.text,function()return A.runSetting(row.key)end)
			end,A.metric("actionMin"))
			hover(button,row.tooltip)
			return button,button
		end,
		shown=function(button)return button:GetText()end,
	},
	text={
		control="entry",
		build=function(line,row)
			local box=A.entry(line)
			box:SetSize(A.metric("entryWidth"),A.metric("controlHeight"))
			box:HookScript("OnEditFocusLost",function(self)
				local typed=self:GetText()or""
				if typed~=A.setting(row.key)then
					change(row,typed)
				end
			end)
			box:SetScript("OnEnterPressed",function(self)self:ClearFocus()end)
			box:SetScript("OnEscapePressed",function(self)
				self:SetText(A.setting(row.key))
				self:ClearFocus()
			end)
			hover(box,row.tooltip)
			return box,box
		end,
		paint=function(box,row)
			if not box:HasFocus()then
				box:SetText(A.setting(row.key))
			end
		end,
		shown=function(box)return box:GetText()end,
	},
}

local function buildLine(card,row)
	local line=CreateFrame("Frame",nil,card)
	local kind=KINDS[row.kind]
	line.row,line.kind=row,kind
	line:SetHeight(A.metric("cardRow"))
	line:EnableMouse(true)
	line:SetScript("OnEnter",function(self)A.hoverLine(self,row.tooltip)end)
	line:SetScript("OnLeave",function()A.hideTooltip()end)

	line.foot=line:CreateTexture(nil,"BORDER")
	line.foot:SetPoint("BOTTOMLEFT",line,"BOTTOMLEFT",0,0)
	line.foot:SetPoint("BOTTOMRIGHT",line,"BOTTOMRIGHT",0,0)
	line.foot:SetHeight(1)

	local pad=A.metric("setCardPad")
	local lead
	line.control,lead=kind.build(line,row)
	atRight(line,line.control)
	if row.beside then
		line.beside=A.pill(line,row.beside.text,function()
			run(row,row.beside.text,function()
				local ok,answer=pcall(row.beside.click)
				if not ok then
					drop("setting:beside",answer)
				end
				A.notifySettingsPage(row.key)
				return ok and answer~=false
			end)
		end,A.metric("actionMin"))
		line.beside:SetPoint("RIGHT",lead,"LEFT",-A.metric("pillGap"),0)
		hover(line.beside,row.tooltip)
		lead=line.beside
	end

	line.label=A.lineText(line,row.needs and"cardLabel"or"cardText")
	line.label:SetText(row.label)
	line.label:SetPoint("LEFT",line,"LEFT",pad+(row.needs and A.metric("cardIndent")or 0),0)
	line.label:SetPoint("RIGHT",lead,"LEFT",-A.metric("pillGap"),0)
	if row.needs then
		line.child=line:CreateTexture(nil,"ARTWORK")
		line.child:SetWidth(A.metric("cardRule"))
		line.child:SetPoint("TOPLEFT",line,"TOPLEFT",pad,0)
		line.child:SetPoint("BOTTOMLEFT",line,"BOTTOMLEFT",pad,0)
	end
	return line
end

local function buildCard(pane,page,title)
	local card=CreateFrame("Frame",nil,pane)
	card.page,card.title,card.lines=page,title,{}
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	card.edges=A.hairlineEdges(card)
	local head=A.metric("cardHead")
	card.heading=A.lineText(card,"cardHead")
	card.heading:SetPoint("LEFT",card,"TOPLEFT",A.metric("setCardPad"),-head/2)
	card.heading:SetText(title)
	card.headRule=card:CreateTexture(nil,"BORDER")
	card.headRule:SetPoint("TOPLEFT",card,"TOPLEFT",0,-head)
	card.headRule:SetPoint("TOPRIGHT",card,"TOPRIGHT",0,-head)
	card.headRule:SetHeight(1)
	return card
end

local function buildOwn(pane,page,spec)
	local card=buildCard(pane,page,spec.title)
	card.spec=spec
	card.host=CreateFrame("Frame",nil,card)
	card.host:SetPoint("TOPLEFT",card,"TOPLEFT",0,-A.metric("cardHead"))
	card.host:SetPoint("BOTTOMRIGHT",card,"BOTTOMRIGHT",0,0)
	local ok,err=pcall(spec.build,card.host)
	if not ok then
		drop("build:settings-card",err)
	end
	return card
end

local function buildPages(f)
	local pages={}
	for _,section in ipairs(A.settingSections())do
		local byTitle={}
		local first=#f.cards+1
		local titles={}
		for _,row in ipairs(A.settingList())do
			if row.section==section then
				local title=row.needs and titles[row.needs]or row.card or section
				titles[row.key]=title
				local card=byTitle[title]
				if not card then
					card=buildCard(f.pane,section,title)
					byTitle[title]=card
					f.cards[#f.cards+1]=card
				end
				card.lines[#card.lines+1]=buildLine(card,row)
			end
		end
		for _,spec in ipairs(ownCards[section]or{})do
			f.cards[#f.cards+1]=buildOwn(f.pane,section,spec)
		end
		if#f.cards>=first then
			pages[#pages+1]={value=section,label=section}
		end
	end
	return pages
end

local function closeLists()
	for _,card in ipairs(body and body.cards or{})do
		for _,line in ipairs(card.lines)do
			if line.control.closeDropdown then
				line.control.closeDropdown()
			end
		end
	end
end

local function build(f)
	local pad,findHeight=A.metric("setTabPad"),A.metric("setFindHeight")
	f.cards={}

	f.scroll=CreateFrame("ScrollFrame",nil,f,"ScrollFrameTemplate")
	if type(f.scroll.ScrollBar)=="table"and type(f.scroll.ScrollBar.SetHideIfUnscrollable)=="function"then
		pcall(f.scroll.ScrollBar.SetHideIfUnscrollable,f.scroll.ScrollBar,true)
	end
	f.pane=CreateFrame("Frame",nil,f.scroll)
	f.scroll:SetScrollChild(f.pane)
	f.scroll:HookScript("OnVerticalScroll",closeLists)
	f.pages=buildPages(f)

	f.list=A.sectionList(f,f.pages,function(page)A.settingsShow(page)end)
	f.list:SetPoint("TOPLEFT",f,"TOPLEFT",pad,-(pad+findHeight+A.metric("setFindGap")))

	f.find=A.entry(f)
	f.find:SetSize(f.list:GetWidth(),findHeight)
	f.find:SetPoint("TOPLEFT",f,"TOPLEFT",pad,-pad)
	f.find:SetScript("OnTextChanged",function(self)
		if plain(self:GetText())~=findText then
			A.settingsFind(self:GetText())
		end
	end)
	f.find:SetScript("OnEnterPressed",function(self)self:ClearFocus()end)
	f.find:SetScript("OnEscapePressed",function(self)
		A.settingsFind("")
		self:ClearFocus()
	end)
	A.entryPlaceholder(f.find,"find a setting")

	f.left=pad+f.list:GetWidth()+A.metric("setTabGap")
	f.heading=A.lineText(f,"headingLarge")
	f.heading:SetPoint("LEFT",f,"TOPLEFT",f.left,-(pad+A.metric("setHeadHeight")/2))
	f.outcomeMark=f:CreateTexture(nil,"ARTWORK")
	f.outcomeMark:SetSize(A.metric("setOutcomeMark"),A.metric("setOutcomeMark"))
	f.outcomeMark:SetPoint("LEFT",f,"TOPLEFT",f.left,-(pad+A.metric("setHeadHeight")+A.metric("setOutcomeHeight")/2))
	f.outcome=A.lineText(f,"bodyText")
	f.top=pad+A.metric("setHeadHeight")+A.metric("setOutcomeHeight")
	f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",f.left,-f.top)
	f.scroll:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-(pad+A.metric("setBarRoom")),pad)

	f:SetScript("OnShow",function()A.settingsPaint()end)
	f:SetScript("OnSizeChanged",function()A.settingsPaint()end)
	f:SetScript("OnHide",closeLists)
end

local function paintLine(line)
	local row,kind=line.row,line.kind
	local live=not(row.needs and A.settingOff(row.needs))
	line.inert=not live
	if kind.paint then
		kind.paint(line.control,row)
	end
	if kind.live then
		kind.live(line.control,live)
	elseif live then
		line.control:Enable()
	else
		line.control:Disable()
	end
	if line.beside then
		if live then
			line.beside:Enable()
		else
			line.beside:Disable()
		end
	end
	local tone=row.needs and"dim"or"text"
	A.style(line.label,row.needs and"cardLabel"or"cardText",live and tone or"dimmer")
	line.foot:SetColorTexture(A.color("divider"))
	if line.child then
		line.child:SetColorTexture(A.color("hairline"))
	end
end

local function layCard(card,keep,width)
	local y,shown=A.metric("cardHead"),0
	for _,line in ipairs(card.lines)do
		if keep[line.row.key]then
			paintLine(line)
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT",card,"TOPLEFT",0,-y)
			line:SetPoint("TOPRIGHT",card,"TOPRIGHT",0,-y)
			line:Show()
			y=y+A.metric("cardRow")
			shown=shown+1
		else
			line:Hide()
		end
	end
	local spec=card.spec
	if spec and found(spec.title)then
		local height=spec.height
		if type(height)=="function"then
			local ok,answer=pcall(height,card.host,width)
			height=ok and answer or 0
		end
		y=y+(type(height)=="number"and height or 0)
		if spec.paint then
			local ok,err=pcall(spec.paint,card.host)
			if not ok then
				drop("paint:settings-card",err)
			end
		end
	elseif shown==0 then
		return nil,0
	end
	A.style(card.heading,"cardHead","cardTitle")
	card.ground:SetColorTexture(A.color("inset"))
	card.headRule:SetColorTexture(A.color("hairline"))
	for _,edge in ipairs(card.edges)do
		edge:SetColorTexture(A.color("insetEdge"))
	end
	return y,shown
end

local function layList(f,pagesKept)
	local y=0
	for _,child in ipairs(f.list.children)do
		local on=findText==""or pagesKept[child.segmentValue]==true
		child:SetShown(on)
		if on then
			child:ClearAllPoints()
			child:SetPoint("TOPLEFT",f.list,"TOPLEFT",0,-y)
			child:SetPoint("TOPRIGHT",f.list,"TOPRIGHT",0,-y)
			y=y+A.metric("optionsRow")
		end
	end
	f.list:SetHeight(math.max(y,1))
	A.setSegmentChosen(f.list,findText==""and chosenPage or nil)
end

local function paint(f)
	local width=math.max((f:GetWidth()or 0)-f.left-A.metric("setTabPad")-A.metric("setBarRoom"),1)
	f.pane:SetWidth(width)
	local keep,pagesKept=kept(),{}
	local y,rows=0,0
	for _,card in ipairs(f.cards)do
		local height,shown=nil,0
		if findText~=""or card.page==chosenPage then
			height,shown=layCard(card,keep,width)
		end
		card:SetShown(height~=nil)
		if height then
			if y>0 then
				y=y+A.metric("setCardGap")
			end
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT",f.pane,"TOPLEFT",0,-y)
			card:SetPoint("TOPRIGHT",f.pane,"TOPRIGHT",0,-y)
			card:SetHeight(height)
			y=y+height
			rows=rows+shown
			pagesKept[card.page]=true
		end
	end
	f.pane:SetHeight(math.max(y,1))
	layList(f,pagesKept)

	A.style(f.heading,"headingLarge","text")
	f.heading:SetText(findText==""and chosenPage or"Find")
	A.style(f.outcome,"bodyText","dim")
	f.outcome:SetText(outcomeText or"")
	f.outcomeMark:SetColorTexture(A.color("fault"))
	f.outcomeMark:SetShown(outcomeRefused==true)
	local lead=outcomeRefused and A.metric("setOutcomeMark")+A.metric("pillGap")or 0
	f.outcome:ClearAllPoints()
	f.outcome:SetPoint("LEFT",f,"TOPLEFT",f.left+lead,-(f.top-A.metric("setOutcomeHeight")/2))

	pcall(f.scroll.UpdateScrollChildRect,f.scroll)
	if scrollTop then
		scrollTop=false
		pcall(f.scroll.SetVerticalScroll,f.scroll,0)
	end
	return rows
end

function A.settingsPaint()
	if not body or not body:IsVisible()then
		return nil
	end
	local ok,rows=pcall(paint,body)
	if not ok then
		drop("paint:settings-tab",rows)
		return nil
	end
	return rows
end

local function picked()
	closeLists()
	scrollTop=true
	outcomeText,outcomeRefused=nil,false
	local rows=A.settingsPaint()
	if type(A.trace)=="function"then
		pcall(A.trace,"settings-tab",{key=findText==""and chosenPage or"find",n=rows,
			state=rows and"painted"or"waiting"},"ui")
	end
end

function A.settingsCard(page,spec)
	local known=false
	for _,section in ipairs(A.settingSections())do
		known=known or section==page
	end
	if body or not known then
		error("A.settingsCard: "..(body and"the tab is already built"or"no section is named "..tostring(page)),2)
	elseif type(spec)~="table"or type(spec.title)~="string"or type(spec.build)~="function"then
		error("A.settingsCard: a card needs a title and a build function",2)
	end
	ownCards[page]=ownCards[page]or{}
	table.insert(ownCards[page],spec)
end

function A.settingsBody(parent)
	if body then
		return body
	end
	local f=CreateFrame("Frame",nil,parent)
	body=f
	local ok,err=pcall(build,f)
	if not ok then
		body=nil
		f:Hide()
		drop("build:settings-tab",err)
		return nil
	end
	local held=false
	for _,page in ipairs(f.pages)do
		held=held or page.value==chosenPage
	end
	if not held then
		chosenPage=f.pages[1]and f.pages[1].value
	end
	f.find:SetText(findText)
	return f
end

function A.settingsShow(page)
	local wanted,match=plain(page),nil
	local names={}
	for _,name in ipairs(body and body.pages or A.settingSections())do
		names[#names+1]=type(name)=="table"and name.value or name
	end
	for _,name in ipairs(names)do
		if plain(name)==wanted then
			match=name
		end
	end
	for _,name in ipairs(names)do
		if not match and plain(name):match("^%S+")==wanted then
			match=name
		end
	end
	if not match then
		return nil
	end
	chosenPage,findText=match,""
	if body then
		body.find:SetText("")
	end
	picked()
	return match
end

function A.settingsFind(text)
	findText=plain(text)
	if body and plain(body.find:GetText())~=findText then
		body.find:SetText(findText)
	end
	picked()
end

function A.settingsState()
	if not body then
		return nil
	end
	local state={page=findText==""and chosenPage or nil,find=findText,listed=0,rows={},outcome=outcomeText}
	local keep=kept()
	for _,row in ipairs(A.settingList())do
		if keep[row.key]and(findText~=""or row.section==chosenPage)then
			state.listed=state.listed+1
		end
	end
	for _,card in ipairs(body.cards)do
		for _,line in ipairs(card.lines)do
			if line:IsVisible()then
				state.rows[#state.rows+1]={key=line.row.key,label=line.label:GetText(),
					control=line.kind.control,value=line.kind.shown(line.control),inert=line.inert}
			end
		end
	end
	return state
end
