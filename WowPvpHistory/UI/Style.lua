-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}

local function configTable(key)
	local held=CONFIG[key]
	return type(held)=="table"and held or{}
end

local function configFunction(key)
	local held=CONFIG[key]
	return type(held)=="function"and held or nil
end

local FOLDER=type(CONFIG.folder)=="string"and CONFIG.folder or"UnnamedAddon"
local ADDON_PATH="Interface\\AddOns\\"..FOLDER.."\\"
local DISPLAY_NAME=type(CONFIG.name)=="string"and CONFIG.name or FOLDER
local OBJECT_PREFIX=type(CONFIG.prefix)=="string"and CONFIG.prefix or FOLDER

local function trace(event,fields,category)
	if type(A.trace)=="function"then
		pcall(A.trace,event,fields,category)
	end
end

local FLAT={
	panel={0.090,0.102,0.122},
	panelDeep={0.071,0.082,0.102},
	titleBar={0.118,0.133,0.161},
	field={0.059,0.071,0.086},
	hairline={1,1,1,0.09},
	divider={1,1,1,0.05},

	bright={0.953,0.961,0.969},
	text={0.902,0.910,0.925},
	dim={0.541,0.573,0.612},
	dimmer={0.357,0.384,0.420},
	faint={0.239,0.263,0.290},

	accent={1,0.820,0},
	ok={0.373,0.812,0.502},

	selection={1,0.820,0,0.16},
	hover={1,1,1,0.055},

	inset={0.071,0.082,0.102},
	insetEdge={1,1,1,0.09},
	insetDeep={0,0,0,0},
	listGround={0,0,0,0},
	listEdge={0,0,0,0},
	label={0.541,0.573,0.612},
	labelMuted={0.541,0.573,0.612},
	cardTitle={0.788,0.635,0.153},

	menuGround={0.071,0.082,0.102,1},

	tooltipGround={0.09,0.09,0.19},

	minimapGround={0,0,0,0.6},

	fault={1,0.353,0.353},

	credit={0.788,0.690,0.431},

	chat="00ff00",
	link="ffd100",
}

local BLIZZARD_OVER={
	panel={0,0,0,0},
	panelDeep={0,0,0,0.25},
	titleBar={0,0,0,0},
	field={0,0,0,0.45},
	hairline={1,1,1,0.12},
	divider={1,1,1,0.07},
	selection={1,0.820,0,0.20},
	hover={1,1,1,0.10},

	inset={0,0,0,0.38},
	insetEdge={1,0.820,0,0.22},
	insetDeep={0,0,0,0.18},
	listGround={0,0,0,0.38},
	listEdge={1,0.820,0,0.22},
	label={1,0.820,0},
	labelMuted={0.702,0.604,0.180},
	cardTitle={1,0.820,0},

	chat="00ff00",
}

do
	local extra=configTable("palette")
	for name,value in pairs(type(extra.flat)=="table"and extra.flat or{})do
		FLAT[name]=value
	end
end

local BLIZZARD={}
for name,value in pairs(FLAT)do
	BLIZZARD[name]=value
end
for name,value in pairs(BLIZZARD_OVER)do
	BLIZZARD[name]=value
end
do
	local extra=configTable("palette")
	for name,value in pairs(type(extra.blizzard)=="table"and extra.blizzard or{})do
		BLIZZARD[name]=value
	end
end

local PALETTES={flat=FLAT,blizzard=BLIZZARD}
local DEFAULT_THEME="blizzard"

local NO_OVERLAY="none"

local builtPalettes={flat={},blizzard={}}

local function uiTable()
	local fn=configFunction("ui")
	if not fn then
		return nil
	end
	local ok,ui=pcall(fn)
	return ok and type(ui)=="table"and ui or nil
end

local function storedChoice(key,known,default)
	local ui=uiTable()
	local stored=ui and ui[key]or nil
	if type(stored)=="string"and known[stored]then
		return stored
	end
	return default
end

local function overlayNow()
	local fn=configFunction("overlay")
	if not fn then
		return NO_OVERLAY,nil
	end
	local ok,key,entries=pcall(fn)
	if ok and type(key)=="string"and type(entries)=="table"then
		return key,entries
	end
	return NO_OVERLAY,nil
end

local function builtPalette(theme,key,entries)
	local held=builtPalettes[theme][key]
	if held==nil then
		held={}
		for name,value in pairs(PALETTES[theme])do
			held[name]=value
		end
		for name,value in pairs(entries or{})do
			held[name]=value
		end
		builtPalettes[theme][key]=held
	end
	return held
end

local heldTheme

local function storedThemeName()
	return storedChoice("theme",PALETTES,DEFAULT_THEME)
end

function A.theme()
	if heldTheme~=nil then
		return heldTheme
	end
	return storedThemeName()
end

local lockedTheme

local function unlockTheme(before,ok,...)
	lockedTheme=before
	if not ok then
		error((...),0)
	end
	return...
end

function A.withTheme(theme,fn,...)
	local before=lockedTheme
	lockedTheme=PALETTES[theme]and theme or nil
	return unlockTheme(before,pcall(fn,...))
end

function A.palette()
	local theme=lockedTheme or A.theme()
	local key,entries=overlayNow()
	return builtPalette(PALETTES[theme]and theme or DEFAULT_THEME,key,entries)
end

function A.color(name)
	local p=A.palette()
	local c=p[name]or FLAT[name]or FLAT.text
	return c[1],c[2],c[3],c[4]
end

local function channelByte(value)
	return math.floor(value*255+0.5)
end

function A.colorHex(r,g,b,a)
	local function byte(value,fallback)
		return channelByte(type(value)=="number"and value or fallback)
	end
	return("%02x%02x%02x%02x"):format(byte(r,0),byte(g,0),byte(b,0),byte(a,1))
end

function A.channelEscape(r,g,b)
	return("|cff%02x%02x%02x"):format(channelByte(r or 1),channelByte(g or 1),channelByte(b or 1))
end

function A.colorEscape(name)
	local r,g,b=A.color(name)
	return A.channelEscape(r or 1,g or 1,b or 1)
end

function A.classColor(token)
	local palette=type(RAID_CLASS_COLORS)=="table"and RAID_CLASS_COLORS or nil
	local rc=palette and token and palette[token]or nil
	if type(rc)=="table"and type(rc.r)=="number"then
		return rc.r,rc.g,rc.b,1
	end
	return A.color("dimmer")
end

function A.chatColor()
	return A.palette().chat or FLAT.chat
end

function A.linkColor()
	return A.palette().link or FLAT.link
end

function A.displayName()
	return DISPLAY_NAME
end

function A.chatPrefix()
	return"|cff"..A.chatColor()..DISPLAY_NAME..":|r "
end

function A.repaintTheme(notify)
	pcall(function()
		if A.applyChrome then
			A.applyChrome()
		end
		if A.applyControls then
			A.applyControls()
		end
		if A.refreshWindow then
			A.refreshWindow()
		end
	end)
	if A.repaintMinimapFrames then
		pcall(A.repaintMinimapFrames)
	end
	local repaint=configFunction("repaint")
	if repaint then
		pcall(repaint)
	end
	pcall(function()
		local told=notify or A.notifyThemeSetting
		if told then
			told()
		end
	end)
	if A.settingsMoved then
		pcall(A.settingsMoved,"theme","largeText","denseRows")
	end
end

function A.setTheme(name)
	if not PALETTES[name]then
		return false
	end

	local ui=uiTable()
	if not ui then
		return false
	end

	local released=heldTheme~=nil
	heldTheme=nil

	local function traced(moved)
		trace("view",{source="set-appearance",theme=name,state=moved and"moved"or"drawn"},"ui")
		return moved
	end

	if A.theme()==name then
		if released then
			A.repaintTheme()
		end
		return traced(released)
	end

	if name==DEFAULT_THEME then
		ui.theme=nil
	else
		ui.theme=name
	end

	A.repaintTheme()
	return traced(true)
end

function A.holdTheme(name)
	if name~=nil and not PALETTES[name]then
		return false
	end
	heldTheme=name
	A.repaintTheme()
	trace("view",{source="typed-appearance",theme=A.theme(),state=A.storedTheme()},"ui")
	return true
end

function A.heldTheme()
	return heldTheme
end

function A.storedTheme()
	return storedThemeName()
end

function A.themeChoices()
	return{
		{value="blizzard",label="Match the game",tooltip="Keep the client's frame art and colors."},
		{value="flat",label="Dark panel",tooltip="The addon's own flat dark window."},
	}
end

local SIZES={
	huge={size=34,flags=""},
	large={size=19,flags=""},
	medium={size=15,flags=""},
	body={size=12,flags=""},
	section={size=13,flags=""},
	windowTitle={size=12,flags=""},
	label={size=11,flags=""},
	cardText={size=14,flags=""},
	cardLabel={size=13,flags=""},
	stripLabel={size=12,flags=""},
	stripFigure={size=26,flags=""},
	tiny={size=10,flags="OUTLINE"},
	micro={size=9,flags="OUTLINE"},
}

local ROLES={
	number={file="IBMPlexMono-SemiBold.ttf",scale="large",fallback="GameFontNormalLarge"},
	numberHuge={file="IBMPlexMono-SemiBold.ttf",scale="huge",fallback="GameFontNormalHuge"},
	numberSmall={file="IBMPlexMono-Regular.ttf",scale="body",fallback="GameFontHighlightSmall"},
	numberMicro={file="IBMPlexMono-Regular.ttf",scale="micro",fallback="GameFontDisableSmall"},
	label={file="IBMPlexMono-SemiBold.ttf",scale="label",fallback="GameFontDisableSmall"},
	heading={file="BarlowSemiCondensed-SemiBold.ttf",scale="medium",fallback="GameFontNormal"},
	section={file="BarlowSemiCondensed-SemiBold.ttf",scale="section",fallback="GameFontNormal"},
	windowTitle={file="BarlowSemiCondensed-SemiBold.ttf",scale="windowTitle",fallback="GameFontNormal",
		clientSize=true},
	headingLarge={file="BarlowSemiCondensed-SemiBold.ttf",scale="large",fallback="GameFontNormalLarge"},
	bodyText={file="BarlowSemiCondensed-Regular.ttf",scale="body",fallback="GameFontHighlightSmall"},
	bodyMedium={file="BarlowSemiCondensed-Medium.ttf",scale="body",fallback="GameFontHighlight"},
	bodyItalic={file="BarlowSemiCondensed-Italic.ttf",scale="body",fallback="GameFontHighlightSmall"},
	headingItalic={file="BarlowSemiCondensed-Italic.ttf",scale="large",fallback="GameFontNormalLarge"},
	cardHead={file="BarlowSemiCondensed-SemiBold.ttf",scale="body",fallback="GameFontHighlightSmall"},
	cardText={file="BarlowSemiCondensed-Regular.ttf",scale="cardText",fallback="GameFontHighlight"},
	cardLabel={file="BarlowSemiCondensed-Regular.ttf",scale="cardLabel",fallback="GameFontHighlightSmall"},
	stripLabel={file="BarlowSemiCondensed-SemiBold.ttf",scale="stripLabel",fallback="GameFontDisableSmall"},
	stripFigure={file="IBMPlexMono-SemiBold.ttf",scale="stripFigure",fallback="GameFontNormalHuge"},
	note={file="BarlowSemiCondensed-Regular.ttf",scale="tiny",fallback="GameFontDisableSmall"},
	rowClock={file="IBMPlexMono-Regular.ttf",scale="micro",flags="",
		fallback="GameFontDisableSmall"},
	rowNote={file="BarlowSemiCondensed-Regular.ttf",scale="tiny",flags="",
		fallback="GameFontDisableSmall"},
	nameText={file="BarlowSemiCondensed-Regular.ttf",scale="body",fallback="GameFontHighlightSmall",
		names=true},
	nameMedium={file="BarlowSemiCondensed-Medium.ttf",scale="body",fallback="GameFontHighlight",
		names=true},
	nameNote={file="BarlowSemiCondensed-Regular.ttf",scale="tiny",flags="",
		fallback="GameFontDisableSmall",names=true},
	nameHeading={file="BarlowSemiCondensed-SemiBold.ttf",scale="medium",fallback="GameFontNormal",
		names=true},
}

for name,spec in pairs(configTable("sizes"))do
	SIZES[name]=spec
end
for name,spec in pairs(configTable("roles"))do
	ROLES[name]=spec
end

local NAME_ALPHABETS={"roman","russian","korean","simplifiedchinese","traditionalchinese"}

local ALPHABET_SOURCE="GameFontNormal"

local FAMILY_CALL="CreateFontFamily"

local DEFAULT_FALLBACK="GameFontHighlightSmall"

local SCRIPT_GATE={
	ruRU={"BarlowSemiCondensed"},
	koKR={"BarlowSemiCondensed","IBMPlexMono"},
	zhCN={"BarlowSemiCondensed","IBMPlexMono"},
	zhTW={"BarlowSemiCondensed","IBMPlexMono"},
}

local FAMILIES={"BarlowSemiCondensed","IBMPlexMono"}

local fonts={}
local shipped=nil

local locale=nil

local function clientLocale()
	if locale==nil then
		locale=false
		if type(GetLocale)=="function"then
			local ok,value=pcall(GetLocale)
			if ok and type(value)=="string"and value~=""then
				locale=value
			end
		end
	end
	return locale or nil
end

local function gatedFace(spec)
	local here=clientLocale()
	local families=here and SCRIPT_GATE[here]or nil
	if type(families)~="table"then
		return false
	end
	for i=1,#families do
		if spec.file:find(families[i],1,true)==1 then
			return true
		end
	end
	return false
end

local function roleFlags(spec)
	if spec.flags~=nil then
		return spec.flags
	end
	return(SIZES[spec.scale]or SIZES.body).flags
end

local function build(role,spec,key)
	if type(CreateFont)~="function"then
		return _G[spec.fallback]
	end

	local object=CreateFont(OBJECT_PREFIX.."Font_"..(key or role))
	if type(object)~="table"then
		return _G[spec.fallback]
	end

	local flags=roleFlags(spec)
	local size=A.fontSize(role)
	local ok=pcall(function()
		object:SetFont(ADDON_PATH.."fonts\\"..spec.file,size,flags)
	end)

	local path=ok and object.GetFont and object:GetFont()or nil
	if type(path)~="string"or path==""then
		shipped=false
		return _G[spec.fallback]
	end

	if shipped==nil then
		shipped=true
	end
	return object
end

local familyBuilds={}

local function alphabetFile(alphabet)
	local source=_G[ALPHABET_SOURCE]
	if type(source)~="table"or type(source.GetFontObjectForAlphabet)~="function"then
		return nil
	end
	local ok,object=pcall(source.GetFontObjectForAlphabet,source,alphabet)
	if not ok or type(object)~="table"or type(object.GetFont)~="function"then
		return nil
	end
	local read,file=pcall(object.GetFont,object)
	if read and type(file)=="string"and file~=""then
		return file
	end
	return nil
end

local function buildFamily(role,spec,key)
	local held={created=false,game={},own={}}
	familyBuilds[key]=held

	local face
	if gatedFace(spec)then
		face=_G[spec.fallback]
		held.reason="gated"
	else
		face=build(role,spec,key)or _G[spec.fallback]
		if face==_G[spec.fallback]then
			held.reason="face-fallback"
		end
	end

	local createFamily=_G[FAMILY_CALL]
	if held.reason==nil and type(createFamily)~="function"then
		held.reason="no-api"
	end

	local object=face
	if held.reason==nil then
		local size=A.fontSize(role)
		local flags=roleFlags(spec)
		local own=ADDON_PATH.."fonts\\"..spec.file
		local members={}
		for i=1,#NAME_ALPHABETS do
			local alphabet=NAME_ALPHABETS[i]
			local file=alphabet~="roman"and alphabetFile(alphabet)or nil
			if file then
				held.game[#held.game+1]=alphabet
			else
				file=own
				if alphabet~="roman"then
					held.own[#held.own+1]=alphabet
				end
			end
			members[i]={alphabet=alphabet,file=file,height=size,flags=flags}
		end

		local ok,family=pcall(createFamily,OBJECT_PREFIX.."Family_"..(key or role),members)
		local path=nil
		if ok and type(family)=="table"and type(family.GetFont)=="function"then
			local read,file=pcall(family.GetFont,family)
			path=read and file or nil
		end
		if not ok then
			held.reason="threw"
		elseif type(path)~="string"or path==""then
			held.reason="unread"
		else
			held.reason="built"
			held.created=true
			object=family
		end
	end

	trace("fontFamily",{
		fontRole=role,
		reason=held.reason,
		created=held.created,
		gameFaces=#held.game>0 and table.concat(held.game,",")or nil,
		ownFaces=#held.own>0 and table.concat(held.own,",")or nil,
	},"ui")
	return object
end

function A.font(role)
	local spec=ROLES[role]
	if not spec then
		return _G[DEFAULT_FALLBACK]
	end
	local key=A.fontRaised(role)and(role.."Large")or role
	if fonts[key]==nil then
		if spec.names then
			fonts[key]=buildFamily(role,spec,key)or _G[spec.fallback]
		elseif gatedFace(spec)then
			fonts[key]=_G[spec.fallback]
		else
			fonts[key]=build(role,spec,key)or _G[spec.fallback]
		end
	end
	return fonts[key]
end

function A.fontFamily(role)
	local held=familyBuilds[role]
	if held==nil then
		return nil
	end
	local game,own={},{}
	for i=1,#held.game do
		game[i]=held.game[i]
	end
	for i=1,#held.own do
		own[i]=held.own[i]
	end
	return{created=held.created,reason=held.reason,game=game,own=own}
end

function A.fontShipped(role)
	local spec=ROLES[role]
	return spec~=nil and A.font(role)~=_G[spec.fallback]
end

function A.fontsLoaded()
	return shipped
end

function A.fontsGated()
	local here=clientLocale()
	local families=here and SCRIPT_GATE[here]or nil
	if type(families)~="table"then
		return nil
	end
	return here,#families>=#FAMILIES
end

local clientTitle=nil

local TITLE_SOURCE="GameFontNormal"

function A.clientTitleSize(fallback)
	if clientTitle==nil then
		local object=_G[TITLE_SOURCE]
		local ok,_,size=pcall(function()
			return object:GetFont()
		end)
		if ok and type(size)=="number"and size>=8 and size<=24 then
			clientTitle=size
		else
			return fallback
		end
	end
	return clientTitle
end

function A.labelRoom(text)
	if type(text)~="string"or text==""then
		return 0
	end
	return math.ceil(#text*A.metric("labelAdvance"))
end

function A.textRoom(fontString,text)
	if type(text)~="string"or text==""then
		return 0
	end
	return A.clientTextWidth(fontString,text)or A.labelRoom(text)
end

function A.clientTextWidth(fontString,text)
	if fontString==nil or type(text)~="string"or text==""then
		return nil
	end
	local ok,width=pcall(function()
		return fontString:GetUnboundedStringWidthForText(text)
	end)
	if ok and type(width)=="number"and width>0 then
		return math.ceil(width)
	end
	return nil
end

local repaintMode="lean"

function A.repaintMode()
	return repaintMode
end

function A.setRepaintMode(mode)
	if mode~="lean"and mode~="full"then
		return false
	end
	repaintMode=mode
	return true
end

local styleCounts

function A.countStyles(on)
	if on then
		styleCounts={skipped=0,applied=0}
		return true
	end
	local held=styleCounts
	styleCounts=nil
	if not held then
		return nil,nil
	end
	return held.skipped,held.applied
end

function A.style(fontString,role,colorName)
	if type(fontString)~="table"then
		return false
	end
	local object=A.font(role)
	if object and fontString.SetFontObject then
		local same=false
		if repaintMode=="lean"and fontString.GetFontObject then
			local ok,current=pcall(fontString.GetFontObject,fontString)
			same=ok and current==object
		end
		if same then
			if styleCounts then
				styleCounts.skipped=styleCounts.skipped+1
			end
		else
			pcall(fontString.SetFontObject,fontString,object)
			if styleCounts then
				styleCounts.applied=styleCounts.applied+1
			end
		end
	end
	if colorName and fontString.SetTextColor then
		fontString:SetTextColor(A.color(colorName))
	end
	return true
end

function A.lineText(parent,role,justify,colorName)
	local fs=parent:CreateFontString(nil,"OVERLAY")
	A.style(fs,role,colorName)
	fs:SetJustifyH(justify or"LEFT")
	fs:SetWordWrap(false)
	return fs
end

function A.text(colorName,text)
	return A.colorEscape(colorName)..tostring(text).."|r"
end

A.GRIP_ART={
	up="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up",
	hover="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight",
	down="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down",
}

function A.gripTint(state,theme)
	if state=="hover"and theme=="flat"then
		local r,g,b=A.color("bright")
		return true,r,g,b
	end
	return false,1,1,1
end

A.MINIMAP_ART={
	ground="Interface\\Minimap\\UI-Minimap-Background",
	border="Interface\\Minimap\\MiniMap-TrackingBorder",
	highlight="Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight",
	group=ADDON_PATH.."Media\\MinimapGroup.tga",
}

local METRICS={
	minimapButton=31,
	minimapIcon=19,
	minimapGround=20,
	minimapBorder=52,
	minimapPadding=5,
	minimapFallback=140,

	groupRow=22,
	groupIcon=16,
	groupGap=6,
	groupPad=4,
	groupWidthMin=120,

	dropdownWidth=150,
	dropdownWidthMax=320,
	dropdownRow=18,
	dropdownRows=8,
	dropdownPad=3,
	dropdownCaret=6,

	gripSize=16,
	gripInset=2,
	gripIdleAlpha=0.7,

	filterHeight=22,

	labelAdvance=7,

	tooltipMeasure=480,

	controlHeight=20,

	entryInsetX=6,
	entryInsetY=2,

	optionsRow=24,
	sectionIndent=10,

	pillPad=20,
	pillMin=48,

	pillGap=4,

	toggleWidth=32,
	toggleHeight=18,
	toggleKnob=14,

	tabUnderline=2,

	tabMin=56,

	panelTabHeight=32,
	panelTabPad=20,
	panelTabOverlap=2,

	segmentHeight=16,
	segmentTrackPad=2,
	segmentGap=2,

	segmentPad=18,
	segmentMin=36,

	titleInset=56,

	titleBarTop={blizzard=1,flat=0},
	titleBarBottom={blizzard=21,flat=24},

	stepMin=26,
	stepFigure=44,

	cardRow=28,
	cardHead=30,
	setCardPad=12,
	setCardGap=8,
	cardIndent=16,
	cardRule=2,
	actionMin=80,
	entryWidth=150,

	setTabPad=8,
	setTabGap=12,
	setFindHeight=20,
	setFindGap=6,
	setHeadHeight=26,
	setOutcomeHeight=18,
	setOutcomeMark=6,
	setBarRoom=16,
}

for name,value in pairs(configTable("metrics"))do
	METRICS[name]=value
end

local LARGE_ROLES={
	bodyText=true,bodyMedium=true,nameText=true,nameMedium=true,rowClock=true,
	rowNote=true,number=true,numberSmall=true,label=true,
}
for role,on in pairs(configTable("largeRoles"))do
	LARGE_ROLES[role]=on==true or nil
end

local LARGE_STEP=1

local ROW_LINES=configTable("rows")

local DENSE_MARKS=configTable("denseMarks")

local DENSE_FACTOR=2/3
local DENSE_PAD=4

local function lookStored(key)
	local ui=uiTable()
	return ui~=nil and ui[key]==true
end

local heldLarge

local function largeOn()
	if heldLarge~=nil then
		return heldLarge
	end
	return lookStored("largeText")
end

function A.largeText()
	return largeOn()
end

function A.denseRows()
	return lookStored("denseRows")
end

function A.fontRaised(role)
	return LARGE_ROLES[role]==true and largeOn()
end

function A.largeTextRoles()
	local out={}
	for role in pairs(LARGE_ROLES)do
		out[#out+1]=role
	end
	table.sort(out)
	return out
end

function A.denseFloor(name)
	local spec=ROW_LINES[name]
	if spec~=nil then
		local block=spec.gap*(#spec.lines-1)+DENSE_PAD
		for i=1,#spec.lines do
			block=block+A.fontSize(spec.lines[i])
		end
		return block
	end
	local mark=DENSE_MARKS[name]
	if mark==nil then
		return nil
	end
	return mark==true and 1 or(A.fontSize(mark)+DENSE_PAD)
end

local function lookMetric(name,value)
	local spec=ROW_LINES[name]
	if spec~=nil and largeOn()then
		for i=1,#spec.lines do
			if LARGE_ROLES[spec.lines[i]]then
				value=value+LARGE_STEP
			end
		end
	end
	if lookStored("denseRows")then
		value=math.max(math.floor(value*DENSE_FACTOR+0.5),A.denseFloor(name))
	end
	return value
end

local function tracePalette(via,moved)
	local fields={largeText=A.largeText(),dense=A.denseRows(),via=via or"call",
		state=moved and"moved"or"drawn"}
	local key=overlayNow()
	if key~=NO_OVERLAY then
		fields[type(CONFIG.overlayName)=="string"and CONFIG.overlayName or"overlay"]=key
	end
	trace("palette",fields,"ui")
end

local function setLook(key,on,via,notify)
	local ui=uiTable()
	if not ui then
		return false
	end
	local moved=lookStored(key)~=(on==true)
	if moved then
		ui[key]=on==true or nil
		A.repaintTheme(notify)
	end
	tracePalette(via,moved)
	return moved
end

function A.setLargeText(on,via)
	local before=largeOn()
	heldLarge=nil
	local moved=setLook("largeText",on,via,A.notifyLargeTextSetting)
	local after=largeOn()
	if after~=before and not moved then
		A.repaintTheme(A.notifyLargeTextSetting)
	end
	return after~=before
end

function A.tryLargeText(on)
	local before=largeOn()
	if on==nil then
		heldLarge=nil
	else
		heldLarge=on==true
	end
	local moved=largeOn()~=before
	if moved then
		A.repaintTheme(A.notifyLargeTextSetting)
	end
	tracePalette("try",moved)
	return moved
end

function A.setDenseRows(on,via)
	return setLook("denseRows",on,via,A.notifyDenseRowsSetting)
end

function A.metric(name)
	local computed=configFunction("metric")
	if computed then
		local ok,value=pcall(computed,name)
		if ok and type(value)=="number"then
			return value
		end
	end
	local value=A.themeMetric(name,lockedTheme or A.theme())
	if ROW_LINES[name]~=nil or DENSE_MARKS[name]~=nil then
		return lookMetric(name,value)
	end
	return value
end

function A.themeMetric(name,theme)
	local value=METRICS[name]
	if type(value)=="table"then
		local held=value[theme]
		if type(held)~="number"then
			held=value[DEFAULT_THEME]
		end
		value=held
	end
	if type(value)~="number"then
		return 0
	end
	return value
end

function A.metricThemed(name)
	return type(METRICS[name])=="table"
end

function A.fontSize(role)
	local spec=ROLES[role]
	local scale=spec and SIZES[spec.scale]
	if not scale then
		return SIZES.body.size
	end
	if spec.clientSize then
		return A.clientTitleSize(scale.size)
	end
	if A.fontRaised(role)then
		return scale.size+LARGE_STEP
	end
	return scale.size
end

function A.unitFigure(value)
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then
		return nil
	end
	local scaled=value*100
	if scaled==math.huge or scaled==-math.huge then
		return nil
	end
	local rounded
	if scaled<0 then
		rounded=-math.floor(-scaled+0.5)/100
	else
		rounded=math.floor(scaled+0.5)/100
	end
	if rounded==0 then
		return 0
	end
	return rounded
end

local KEY_HINT_ROLE="rowClock"

function A.keyHintRole()
	return KEY_HINT_ROLE
end

function A.keyHintLine(entries)
	local arrows=A.fontShipped(KEY_HINT_ROLE)
	local parts={}
	for i=1,#(type(entries)=="table"and entries or{})do
		local entry=entries[i]
		local keys=arrows and entry.glyphs or entry.words
		parts[#parts+1]=tostring(keys or"").." "..tostring(entry.action or"")
	end
	return table.concat(parts,arrows and" \194\183 "or", "),arrows and"arrows"or"words"
end

local TEMPLATE_ART={
	"TopLeftCorner","TopRightCorner","TopBorder",
	"BotLeftCorner","BotRightCorner","BottomBorder","LeftBorder","RightBorder",
	"Bg","TitleBg","TopTileStreaks",
	"InsetBg",
	"InsetBorderTopLeft","InsetBorderTopRight","InsetBorderBottomLeft","InsetBorderBottomRight",
	"InsetBorderTop","InsetBorderBottom","InsetBorderLeft","InsetBorderRight",
}

local TITLE_SUBLEVEL=7

local chromed={}

function A.hairlineEdges(host)
	local edges={}
	for _,side in ipairs({"TOP","BOTTOM"})do
		local edge=host:CreateTexture(nil,"BORDER")
		edge:SetPoint(side.."LEFT",host,side.."LEFT",0,0)
		edge:SetPoint(side.."RIGHT",host,side.."RIGHT",0,0)
		edge:SetHeight(1)
		edges[#edges+1]=edge
	end
	for _,side in ipairs({"LEFT","RIGHT"})do
		local edge=host:CreateTexture(nil,"BORDER")
		edge:SetPoint("TOP"..side,host,"TOP"..side,0,0)
		edge:SetPoint("BOTTOM"..side,host,"BOTTOM"..side,0,0)
		edge:SetWidth(1)
		edges[#edges+1]=edge
	end
	return edges
end

function A.titleBarSpan()
	local top,bottom=A.metric("titleBarTop"),A.metric("titleBarBottom")
	return top,bottom,(top+bottom)/2
end

function A.seatWindowTitle(frame)
	local title=type(frame)=="table"and frame.windowTitleText or nil
	if type(title)~="table"then
		return false
	end
	local _,_,middle=A.titleBarSpan()
	local inset=A.metric("titleInset")
	title:ClearAllPoints()
	title:SetPoint("LEFT",frame,"TOPLEFT",inset,-middle)
	title:SetPoint("RIGHT",frame,"TOPRIGHT",-inset,-middle)
	if type(A.afterTitleSeat)=="function"then
		pcall(A.afterTitleSeat,frame)
	end
	return true
end

local function regionFigure(region,method)
	local ok,value=pcall(region[method],region)
	if not ok or(type(canaccessvalue)=="function"and not canaccessvalue(value))
		or type(value)~="number"then
		return nil
	end
	return A.unitFigure(value)
end

function A.traceWindowTitle(frame)
	local title=type(frame)=="table"and frame.windowTitleText or nil
	if type(title)~="table"then
		return false
	end
	local top,bottom=A.titleBarSpan()
	local frameTop=regionFigure(frame,"GetTop")
	local barTop=frameTop and A.unitFigure(frameTop-top)or nil
	local barBottom=frameTop and A.unitFigure(frameTop-bottom)or nil
	local boxTop,boxBottom=regionFigure(title,"GetTop"),regionFigure(title,"GetBottom")
	local above=boxTop and barTop and A.unitFigure(barTop-boxTop)or nil
	local below=boxBottom and barBottom and A.unitFigure(boxBottom-barBottom)or nil
	local measured=above~=nil and below~=nil and bottom-top>0 and boxTop>boxBottom
	trace("title",{
		kind=frame.windowName or(frame.GetName and frame:GetName())or"window",theme=A.theme(),
		titleSize=A.fontSize("windowTitle"),titleBoxTop=boxTop,titleBoxBottom=boxBottom,
		barTop=barTop,barBottom=barBottom,clearAbove=above,clearBelow=below,
		titleMeasured=measured,titleFit=measured and above>=0 and below>=0,
	},"ui")
	return measured
end

function A.setWindowTitle(frame,text)
	local title=type(frame)=="table"and frame.windowTitleText or nil
	if type(title)~="table"then
		return false
	end
	title:SetText(text)
	if frame:IsShown()then
		A.traceWindowTitle(frame)
	end
	return true
end

function A.windowTitle(frame)
	local title=frame:CreateFontString(nil,"OVERLAY")
	title:SetDrawLayer("OVERLAY",TITLE_SUBLEVEL)
	title:SetJustifyH("CENTER")
	title:SetWordWrap(false)
	A.style(title,"windowTitle","bright")
	frame.windowTitleText=title
	A.seatWindowTitle(frame)
	frame:HookScript("OnShow",A.traceWindowTitle)
	return title
end

local function ensureTextures(frame)
	if frame.styleBg then
		return
	end
	frame.styleBg=frame:CreateTexture(nil,"BACKGROUND",nil,-7)
	frame.styleBg:SetAllPoints(frame)
	frame.styleTitle=frame:CreateTexture(nil,"BACKGROUND",nil,-6)
	frame.styleTitle:SetPoint("TOPLEFT",frame,"TOPLEFT",0,0)
	frame.styleTitle:SetPoint("TOPRIGHT",frame,"TOPRIGHT",0,0)
	frame.styleTitle:SetHeight(A.themeMetric("titleBarBottom","flat"))
	frame.styleEdges=A.hairlineEdges(frame)
end

local function chromeOne(frame)
	ensureTextures(frame)
	local flat=A.theme()=="flat"
	for i=1,#TEMPLATE_ART do
		local region=rawget(frame,TEMPLATE_ART[i])
		if type(region)=="table"and region.SetShown then
			region:SetShown(not flat)
		end
	end
	frame.styleBg:SetShown(flat)
	frame.styleTitle:SetShown(flat)
	for i=1,#frame.styleEdges do
		frame.styleEdges[i]:SetShown(flat)
	end
	if flat then
		frame.styleBg:SetColorTexture(A.color("panel"))
		frame.styleTitle:SetColorTexture(A.color("titleBar"))
		local r,g,b,a=A.color("hairline")
		for i=1,#frame.styleEdges do
			frame.styleEdges[i]:SetColorTexture(r,g,b,a)
		end
	end
	A.seatWindowTitle(frame)
end

function A.applyChrome()
	if#chromed==0 then
		return false
	end
	local painted=0
	for index=1,#chromed do
		local ok,err=pcall(chromeOne,chromed[index])
		if ok then
			painted=painted+1
		else
			trace("chrome",{state="refused",reason=tostring(err)},"ui")
		end
	end
	return painted==#chromed
end

function A.registerChrome(frame)
	if type(frame)~="table"then
		return false
	end
	for i=1,#chromed do
		if chromed[i]==frame then
			A.applyChrome()
			return false
		end
	end
	chromed[#chromed+1]=frame
	A.applyChrome()
	return true
end

local FACTION_ATLAS={
	Alliance="questlog-questtypeicon-alliance",
	Horde="questlog-questtypeicon-horde",
}

local FOREVER_CEILING=20000

function A.clientFlavor()
	if type(GetBuildInfo)~="function"then
		return"retail"
	end
	local ok,_,_,_,interface=pcall(GetBuildInfo)
	if ok and type(interface)=="number"and interface<FOREVER_CEILING then
		return"forever"
	end
	return"retail"
end

function A.authorCharacter()
	local held=configTable("author")[A.clientFlavor()]
	if type(held)~="table"or type(held.name)~="string"then
		return nil
	end
	return{name=held.name,note=held.note,faction=held.faction,class=held.class}
end

function A.authorCredit()
	local credit=configTable("author").credit
	return type(credit)=="string"and credit or nil
end

function A.footCredit(version)
	local line=DISPLAY_NAME.." "..tostring(version or"unknown")
	local credit=A.authorCredit()
	if credit then
		line=line.." by "..A.text("credit",credit)
	end
	return line
end

function A.factionAtlas(faction)
	return FACTION_ATLAS[faction]
end

function A.atlasEscape(atlas,size)
	if type(atlas)~="string"then
		return""
	end
	local units=tonumber(size)or 14
	return("|A:%s:%d:%d|a"):format(atlas,units,units)
end

function A.authorLine(size)
	local who=A.authorCharacter()
	if not who then
		return""
	end
	local crest=A.atlasEscape(A.factionAtlas(who.faction),size)
	local name=A.channelEscape(A.classColor(who.class))..who.name.."|r"
	local note=type(who.note)=="string"and(" "..A.text("dim","("..who.note..")"))or""
	return(crest~=""and(crest.." ")or"")..name..note
end
