-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
local FOLDER=type(CONFIG.folder)=="string"and CONFIG.folder or"UnnamedAddon"

local FIRST={"General","Appearance","Alerts"}
local LAST={"Recording","Data and backups"}

local FIELDS={}
for _,field in ipairs({"key","section","label","tooltip","kind","default","get","set","choices","min","max",
	"step","unit","offAt","text","click","needs","shared","card","tabOnly","beside"})do
	FIELDS[field]=true
end

local KINDS={check=true,list=true,number=true,action=true,text=true}

local SHARED={
	minimapShown={
		section="General",kind="check",label="Show the minimap button",default=true,
		tooltip="Show the addon's button on the minimap.",
		get=function()return A.minimapShown()end,
		set=function(value)return A.setMinimapShown(value)end,
	},
	minimapReset={
		section="General",kind="action",label="Minimap button position",text="Reset",
		tooltip="Put the minimap button back at its first place on the minimap's edge, and show it where it is hidden.",
		click=function()return A.resetMinimap()end,
	},
	minimapGroup={
		section="General",kind="check",label="Group minimap buttons",default=true,
		tooltip="Fold the minimap buttons of every addon that shares this one into a single button with a menu. "
			.."Applies while two or more of them are loaded.",
		get=function()return not A.minimapSeparate()end,
		set=function(value)return A.setMinimapSeparate(not value)end,
	},
	loginLine={
		section="General",kind="check",label="Print a line at login",
		tooltip="Print one line in chat each time a character logs in.",
	},
	chatWindow={
		section="General",kind="list",label="Messages print in",
		tooltip="The chat window the addon's lines print in.",
	},
	rememberTab={
		section="General",kind="check",label="Remember the selected tab",
		tooltip="Open the window on the tab it last showed.",
	},
	rememberFilters={
		section="General",kind="check",label="Remember the search and filters",
		tooltip="Open the window with the search and the filters it last had.",
	},
	windowReset={
		section="General",kind="action",label="Window position and size",text="Reset",
		tooltip="Put the addon's windows back in the middle of the screen at the size they first had.",
		click=function()return A.resetWindowGeometry()end,
	},
	theme={
		section="Appearance",kind="list",label="Look",default="blizzard",
		tooltip="What the addon's windows and buttons are drawn in: the game's own frames, or a flat dark panel.",
		choices=function()return A.themeChoices()end,
		get=function()return A.storedTheme()end,
		set=function(value)
			A.setTheme(value)
			return A.storedTheme()==value
		end,
	},
	windowScale={
		section="Appearance",kind="number",label="Window scale",default=100,min=70,max=150,step=5,
		unit="%",tooltip="How large the addon's windows are drawn.",
		get=function()return A.windowScale()end,
		set=function(value)return A.setWindowScale(value)end,
	},
	largeText={
		section="Appearance",kind="check",label="Large text",default=false,
		tooltip="Draw words and figures one size larger.",
		get=function()return A.largeText()end,
		set=function(value)
			A.setLargeText(value,"settings")
			return A.largeText()==value
		end,
	},
	denseRows={
		section="Appearance",kind="check",label="Dense rows",default=false,
		tooltip="Draw a list's rows closer together, so more of them fit.",
		get=function()return A.denseRows()end,
		set=function(value)
			A.setDenseRows(value,"settings")
			return A.denseRows()==value
		end,
	},
	clock={
		section="Appearance",kind="list",label="Clock",
		tooltip="Which clock the addon's times are written in.",
	},
	recorded={
		section="Recording",kind="check",label="Record on this character",
		tooltip="Record on the character you are logged in on. Off stops new records on this character alone, "
			.."and those already stored stay.",
	},
}

local OVER_SHARED={shared=true,tooltip=true,needs=true,card=true,tabOnly=true,beside=true}
local OVER_UNOWNED={default=true,get=true,set=true,choices=true}

local rows,byKey,handed={},{},false

local changing=nil

local function drop(reason,err)
	if type(A.drop)=="function"then
		pcall(A.drop,reason,err)
	end
end

local function trace(event,fields)
	if type(A.trace)=="function"then
		pcall(A.trace,event,fields,"ui")
	end
end

local function sectionOrder()
	local out,taken={},{}
	for _,list in ipairs({FIRST,type(CONFIG.sections)=="table"and CONFIG.sections or{},LAST})do
		for _,name in ipairs(list)do
			if type(name)~="string"or taken[name]then
				error("A.UI_CONFIG.sections: the section "..tostring(name).." is no name or is named twice",0)
			end
			taken[name]=true
			out[#out+1]=name
		end
	end
	return out,taken
end

local function laidOut(handedRow,refuse)
	local row={}
	local shared=handedRow.shared
	if shared~=nil then
		local base=SHARED[shared]
		if not base then
			refuse("names the shared row "..tostring(shared)..", which the kit lacks")
		end
		local owned=base.get~=nil or base.click~=nil
		for field in pairs(handedRow)do
			if not(OVER_SHARED[field]or(OVER_UNOWNED[field]and not owned))then
				refuse("sets "..tostring(field)..", which the shared row settles")
			end
		end
		row.key=shared
		for field,value in pairs(base)do
			row[field]=value
		end
	end
	for field,value in pairs(handedRow)do
		row[field]=value
	end
	return row
end

local function whole(value)
	return type(value)=="number"and value%1==0
end

local ASKS={
	check=function(row)
		return type(row.default)~="boolean"and"needs a default of true or false"or nil
	end,
	list=function(row)
		return(type(row.choices)~="function"and"needs a choices function")or(row.default==nil and"needs a default")or nil
	end,
	number=function(row)
		if not(whole(row.min)and whole(row.max)and whole(row.step)and row.step>0 and row.max>row.min)then
			return"needs a whole min, max and step"
		elseif row.default==nil then
			return"needs a default"
		end
		return nil
	end,
	action=function(row)
		return(type(row.text)~="string"or type(row.click)~="function")and"needs a button's text and its click"or nil
	end,
	text=function(row)
		return type(row.default)~="string"and"needs a default string"or nil
	end,
}

local function check(row,sections,refuse)
	for field in pairs(row)do
		if not FIELDS[field]then
			refuse("carries the unknown field "..tostring(field))
		end
	end
	if not KINDS[row.kind]then
		refuse("is of the unknown kind "..tostring(row.kind))
	elseif not sections[row.section]then
		refuse("names the unknown section "..tostring(row.section))
	elseif type(row.key)~="string"or byKey[row.key]then
		refuse("has no key of its own")
	elseif type(row.label)~="string"or type(row.tooltip)~="string"then
		refuse("needs a label and a tooltip")
	elseif(row.get==nil)~=(row.set==nil)then
		refuse("needs both get and set, or neither")
	end
	local wrong=ASKS[row.kind](row)
	if wrong then
		refuse(wrong)
	end
	local beside=row.beside
	if beside~=nil and not(type(beside)=="table"and type(beside.text)=="string"and type(beside.click)=="function")then
		refuse("needs a text and a click in beside")
	end
end

function A.settingRows(list)
	if handed then
		error("A.settingRows: the rows are handed over once",2)
	end
	handed=true
	local order,sections=sectionOrder()
	local bySection={}
	for i,handedRow in ipairs(list)do
		local function refuse(why)
			error(("A.settingRows: row %d, %s, %s"):format(i,tostring(handedRow.key or handedRow.shared),why),0)
		end
		local row=laidOut(handedRow,refuse)
		check(row,sections,refuse)
		row.tabOnly=row.tabOnly or row.kind=="text"
		byKey[row.key]=row
		bySection[row.section]=bySection[row.section]or{}
		table.insert(bySection[row.section],row)
	end
	for _,name in ipairs(order)do
		local held=bySection[name]or{}
		for _,row in ipairs(held)do
			local parent=row.needs~=nil and byKey[row.needs]
			if row.needs==nil then
				rows[#rows+1]=row
				for _,child in ipairs(held)do
					if child.needs==row.key then
						rows[#rows+1]=child
					end
				end
			elseif not(parent and parent.needs==nil and parent.section==name
				and(parent.kind=="check"or parent.offAt~=nil))then
				error(("A.settingRows: %s needs %s, which is no switch in its section"):format(row.key,tostring(row.needs)),0)
			end
		end
	end
end

function A.settingList()
	return rows
end

function A.settingSections()
	return(sectionOrder())
end

local function store(create)
	if type(CONFIG.settings)~="function"then
		return nil
	end
	local ok,held=pcall(CONFIG.settings,create)
	return ok and type(held)=="table"and held or nil
end

local function choicesOf(row)
	local ok,held=pcall(row.choices)
	if not ok then
		drop("setting:choices",held)
	end
	return ok and type(held)=="table"and held or{}
end

function A.settingChoices(key)
	local row=byKey[key]
	return row and row.kind=="list"and choicesOf(row)or{}
end

local function valid(row,value)
	if row.kind=="list"then
		for _,choice in ipairs(choicesOf(row))do
			if choice.value==value then
				return true
			end
		end
		return false
	elseif row.kind=="number"then
		if row.offAt~=nil and value==row.offAt then
			return true
		end
		return type(value)=="number"and value>=row.min and value<=row.max
	end
	return type(value)==type(row.default)
end

function A.setting(key)
	local row=byKey[key]
	if not row or row.kind=="action"then
		return nil
	end
	local held
	if row.get then
		local ok,answer=pcall(row.get)
		if not ok then
			drop("setting:get",answer)
		end
		held=ok and answer or nil
		if ok and answer==false then
			held=false
		end
	else
		local settings=store()
		held=settings and settings[key]
	end
	if held~=nil and valid(row,held)then
		return held
	end
	return row.default
end

function A.settingOff(key)
	local row,value=byKey[key],A.setting(key)
	return value==false or(row~=nil and row.offAt~=nil and value==row.offAt)
end

function A.settingFigure(key)
	local value=A.setting(key)
	return A.settingOff(key)and byKey[key].min or value
end

function A.settingUnit(row)
	if row.unit==nil then
		return""
	end
	return row.unit=="%"and"%"or" "..row.unit
end

function A.settingShown(key,value)
	local row=byKey[key]
	if not row then
		return nil
	elseif row.kind=="action"then
		return row.text
	end
	if value==nil then
		value=A.setting(key)
	end
	if row.kind=="check"then
		return value and"On"or"Off"
	elseif row.kind=="number"then
		if row.offAt~=nil and(value==row.offAt or value==row.min)then
			return"Off"
		end
		return("%d%s"):format(math.floor(value+0.5),A.settingUnit(row))
	elseif row.kind=="list"then
		for _,choice in ipairs(choicesOf(row))do
			if choice.value==value then
				return tostring(choice.label)
			end
		end
	end
	return tostring(value)
end

function A.changeSetting(key,value)
	local row=byKey[key]
	if not row or row.kind=="action"or value==nil or not valid(row,value)then
		trace("setting",{setting=row and key or"unknown",state="refused"})
		return false
	end
	if row.offAt~=nil and value==row.min then
		value=row.offAt
	end
	local took
	if row.set then
		changing=key
		local ok,answer=pcall(row.set,value)
		changing=nil
		if not ok then
			drop("setting:set",answer)
		end
		took=ok and answer~=false
	else
		local settings=store(true)
		took=settings~=nil
		if settings then
			settings[key]=value
		end
	end
	trace("setting",{setting=key,value=value,state=took and"changed"or"refused"})
	A.notifySettingsPage(key)
	return took
end

function A.runSetting(key)
	local row=byKey[key]
	if not row or row.kind~="action"then
		trace("setting",{setting=row and key or"unknown",state="refused"})
		return false
	end
	local ok,answer=pcall(row.click)
	if not ok then
		drop("setting:click",answer)
	end
	local took=ok and answer~=false
	trace("setting",{setting=key,state=took and"ran"or"refused"})
	A.notifySettingsPage()
	return took
end

local page="waiting"

local drawn={}

function A.settingsPageState()
	return page
end

function A.settingsPageRows()
	local out={}
	for i,held in ipairs(drawn)do
		local row=held.row
		local entry={key=row.key,section=row.section,label=row.label,control=held.control,read=true}
		if held.setting then
			local ok,value=pcall(held.setting.GetValue,held.setting)
			entry.read=ok
			entry.value=ok and value or nil
		end
		out[i]=entry
	end
	return out
end

local function variable(key)
	return FOLDER.."_"..key
end

local function tellPage(key)
	if page~="built"then
		return
	end
	for _,held in ipairs(drawn)do
		if held.setting and(key==nil or held.row.key==key)then
			local ok,err=pcall(Settings.NotifyUpdate,variable(held.row.key))
			if not ok then
				drop("notify:settings",err)
			end
		end
	end
end

local function repaintTab()
	if type(A.settingsPaint)=="function"then
		A.settingsPaint()
	end
end

function A.notifySettingsPage(key)
	tellPage(key)
	repaintTab()
end

function A.settingsMoved(...)
	if changing then
		return
	end
	for i=1,select("#",...)do
		local key=select(i,...)
		if byKey[key]then
			tellPage(key)
		end
	end
	repaintTab()
end

local function asked(name,fn,...)
	local ok,answer
	if type(fn)=="function"then
		ok,answer=pcall(fn,...)
	else
		ok,answer=false,"this client has no "..name
	end
	if not ok then
		drop("settings:"..name,answer)
	end
	return ok,answer
end

local function options(row)
	return function()
		local container=Settings.CreateControlTextContainer()
		for _,choice in ipairs(choicesOf(row))do
			container:Add(choice.value,choice.label,choice.tooltip)
		end
		return container:GetData()
	end
end

local function sliderOptions(row)
	local ok,held=asked("CreateSliderOptions",Settings.CreateSliderOptions,row.min,row.max,row.step)
	if not ok then
		return nil
	end
	asked("SetLabelFormatter",function()
		held:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,function(value)
			return A.settingShown(row.key,value)
		end)
	end)
	return held
end

local function stop(row,value)
	return math.min(row.max,row.min+math.floor((value-row.min)/row.step+0.5)*row.step)
end

local function register(category,row)
	local key=row.key
	local number=row.kind=="number"
	local default=row.default
	if number and row.offAt~=nil and default==row.offAt then
		default=row.min
	end
	return asked("RegisterProxySetting",Settings.RegisterProxySetting,category,variable(key),type(default),row.label,
		default,function()return number and A.settingFigure(key)or A.setting(key)end,
		function(value)A.changeSetting(key,number and stop(row,value)or value)end)
end

local CONTROLS={
	check={"checkbox",function(category,_,row)
		local ok,setting=register(category,row)
		return ok and asked("CreateCheckbox",Settings.CreateCheckbox,category,setting,row.tooltip),setting
	end},
	list={"dropdown",function(category,_,row)
		local ok,setting=register(category,row)
		return ok and asked("CreateDropdown",Settings.CreateDropdown,category,setting,options(row),row.tooltip),setting
	end},
	number={"slider",function(category,_,row)
		local range=sliderOptions(row)
		if not range then
			return false
		end
		local ok,setting=register(category,row)
		return ok and asked("CreateSlider",Settings.CreateSlider,category,setting,range,row.tooltip),setting
	end},
	action={"button",function(_,layout,row)
		local addSearchTags=true
		local ok,button=asked("CreateSettingsButtonInitializer",CreateSettingsButtonInitializer,row.label,row.text,
			function()A.runSetting(row.key)end,row.tooltip,addSearchTags)
		return ok and asked("AddInitializer",function()layout:AddInitializer(button)end)
	end},
}

local function build()
	local category,layout=Settings.RegisterVerticalLayoutCategory(A.displayName())
	local section
	for _,row in ipairs(rows)do
		if not row.tabOnly then
			if row.section~=section then
				section=row.section
				local ok,header=asked("CreateSettingsListSectionHeaderInitializer",
					CreateSettingsListSectionHeaderInitializer,section)
				if ok then
					asked("AddInitializer",function()layout:AddInitializer(header)end)
				end
			end
			local control=CONTROLS[row.kind]
			local took,setting=control[2](category,layout,row)
			if took then
				drawn[#drawn+1]={row=row,control=control[1],setting=setting}
			end
		end
	end
	Settings.RegisterAddOnCategory(category)
end

function A.buildSettings()
	if page~="waiting"then
		return
	end
	if type(Settings)~="table"or type(Settings.RegisterProxySetting)~="function"then
		page="absent"
	else
		local ok,err=pcall(function()
			if#rows==0 then
				error("no rows were handed to A.settingRows",0)
			end
			build()
		end)
		page=ok and"built"or"failed"
		if not ok then
			drop("build:settings",err)
		end
	end
	trace("settings-page",{state=page,n=#drawn})
end
