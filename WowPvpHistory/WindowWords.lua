-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local KIND="matches"

local function later(where,report)
	return function(read)
		A.attempt(where,report,read)
	end
end

local UNPRESSED={
	hidden="the history window is not on screen, so nothing was pressed. /pvph show opens it",
	["menu-open"]="the game menu is open already, so Escape was not pressed",
	["no-call"]="this client has no ToggleGameMenu, so Escape was not pressed",
	["no-grip"]="the history window has no grip on this client",
	pressed="the grip is already pressed. /pvph window grip release lets go of it",
	["not-pressed"]="the grip is not pressed. /pvph window grip press presses it",
	["no-rect"]="the client answered no place for the grip",
}

function A.windowEscapeWord()
	local ok,why=A.pressEscape(KIND,later("window-escape",function(read)
		A.trace("window-escape",{windowShown=read.windowShown,gameMenuShown=read.gameMenuShown},"ui")
		A.say(("window escape: the history window is %s, the game menu %s"):format(
			read.windowShown and"still shown"or"hidden",
			not read.gameMenuShown and"did not open"
				or read.gameMenuHidden and"opened and was hidden again"or"opened and could not be hidden"))
	end))
	if not ok then
		A.say("window escape: "..(UNPRESSED[why]or tostring(why)))
	end
end

local function sizeText(width,height)
	return width and height and("%s by %s"):format(A.unitFigure(width),A.unitFigure(height))or"unread"
end

local GRIP={}

function GRIP.press()
	local ok,why=A.gripPress(KIND,later("grip-press",function(read)
		A.trace("grip-typed",{state=read.refused and"refused"or"pressed",width=read.width,height=read.height,
			nextWidth=read.nextWidth,nextHeight=read.nextHeight},"ui")
		A.say(("grip press: %s before, %s on the next frame, %s, resizes from %s to %s"):format(
			sizeText(read.width,read.height),sizeText(read.nextWidth,read.nextHeight),
			read.refused and"refused by the client"or"not refused",
			sizeText(read.minWidth,read.minHeight),sizeText(read.maxWidth,read.maxHeight)))
	end))
	if not ok then
		A.say("grip press: "..(UNPRESSED[why]or tostring(why)))
	end
end

function GRIP.release()
	local held,why=A.gripRelease(KIND)
	if not held then
		A.say("grip release: "..(UNPRESSED[why]or tostring(why)))
		return
	end
	A.trace("grip-typed",{state="released",width=held.width,height=held.height},"ui")
	A.say("grip release: "..sizeText(held.width,held.height))
end

function GRIP.reach()
	local read,why=A.gripReach(KIND)
	if not read then
		A.say("grip reach: "..(UNPRESSED[why]or tostring(why)))
		return
	end
	A.trace("grip-typed",{state="reach",width=read.width,height=read.height,inside=read.inside,
		covered=read.covered},"ui")
	A.say(("grip reach: %s, %s, %s the window, %s"):format(sizeText(read.width,read.height),
		read.whole and"the grip's full size"or"short of the grip's full size",
		read.inside and"inside"or"reaching out of",
		read.covered and"covered by another part of it"or"nothing over it"))
end

function A.windowGripWord(which)
	local run=GRIP[which]
	if not run then
		return false
	end
	run()
	return true
end

function A.windowKeepWord()
	local db=A.db()
	if type(db)~="table"then
		return
	end
	db.ui=type(db.ui)=="table"and db.ui or{}
	if type(db.ui.windowPutBack)=="table"then
		A.trace("window-kept",{state="refused"},"ui")
		A.say("the history window's size and place are kept already. /pvph window back puts them back")
		return
	end
	local held=A.storedGeometry(KIND)
	db.ui.windowPutBack=held or{}
	A.trace("window-kept",{state="kept",width=held and held.width,height=held and held.height},"ui")
	A.say("the history window's size and place are kept. /pvph window back puts them back")
end

function A.windowBackWord()
	local db=A.db()
	local kept=type(db)=="table"and type(db.ui)=="table"and db.ui.windowPutBack or nil
	if type(kept)~="table"then
		A.trace("window-kept",{state="none"},"ui")
		A.say("no size or place is kept. /pvph window keep keeps them")
		return
	end
	db.ui.windowPutBack=nil
	local held=kept.width and kept.height and kept or nil
	A.setStoredGeometry(KIND,held)
	A.dropSessionSize(KIND)
	A.trace("window-kept",{state="back",width=held and held.width,height=held and held.height},"ui")
	A.say("the history window's size and place are back")
end

local openedAddons=false

function A.closeAddonsList()
	if not openedAddons then
		return false
	end
	openedAddons=false
	local ok,err=pcall(HideUIPanel,AddonList)
	A.say(ok and"the AddOns list is hidden"or"the game refused to hide the AddOns list: "..tostring(err))
	return true
end

local function scrollToAddon(list)
	local box=list.ScrollBox
	if type(box)~="table"or type(box.ScrollToElementDataByPredicate)~="function"then
		return nil,"the list cannot be scrolled"
	end
	local matched,count={},0
	local ok,err=pcall(box.ScrollToElementDataByPredicate,box,function(node)
		local data=type(node)=="table"and type(node.GetData)=="function"and node:GetData()or nil
		local index=type(data)=="table"and data.addonIndex or nil
		if type(index)~="number"or C_AddOns.GetAddOnInfo(index)~=A.name then
			return false
		end
		if not matched[node]then
			matched[node]=true
			count=count+1
		end
		return true
	end)
	if not ok then
		return nil,tostring(err)
	elseif count==0 then
		return nil,"the list has no row for it"
	end
	return count
end

function A.windowAddonsWord()
	local list=AddonList
	if type(list)~="table"or type(ShowUIPanel)~="function"or type(HideUIPanel)~="function"then
		A.trace("addons",{state="absent"},"ui")
		A.say("this client has no AddOns list to open")
		return
	end
	local search=list.SearchBox
	if type(search)=="table"and type(search.SetText)=="function"then
		pcall(search.SetText,search,"")
	end
	local wasShown=list:IsShown()
	local ok,err=pcall(ShowUIPanel,list)
	if not ok or not list:IsShown()then
		A.trace("addons",{state="refused"},"ui")
		A.say("the game refused to open the AddOns list"..(ok and""or": "..tostring(err)))
		return
	end
	openedAddons=openedAddons or not wasShown
	local rows,why=scrollToAddon(list)
	A.trace("addons",{state=rows and"in-view"or"not-in-view",n=rows or 0},"ui")
	A.say(rows and("the AddOns list is open with %s in view. /pvph window close hides it"):format(A.displayName())
		or("the AddOns list is open, and %s was not brought into view: %s"):format(A.displayName(),tostring(why)))
end

function A.windowFinderWord(how)
	if how~="open"and how~="close"then
		A.say("/pvph window finder open||close: the group finder on its Player vs. Player tab, or put away")
		return
	end
	if type(PVEFrame)~="table"or type(PVEFrame_ShowFrame)~="function"or type(HideUIPanel)~="function"then
		A.trace("finder-word",{state="absent"},"ui")
		A.say("this client has no group finder to open")
		return
	end
	if InCombatLockdown and InCombatLockdown()then
		A.trace("finder-word",{state="combat"},"ui")
		A.say("the group finder is left alone in combat")
		return
	end
	local ok,err
	if how=="open"then
		ok,err=pcall(PVEFrame_ShowFrame,"PVPUIFrame")
	else
		ok,err=pcall(HideUIPanel,PVEFrame)
	end
	local shown=PVEFrame:IsShown()==true
	local done=ok and shown==(how=="open")
	A.trace("finder-word",{state=not done and"refused"or how=="open"and"opened"or"closed"},"ui")
	if done then
		A.say(how=="open"and"the group finder is open on Player vs. Player. /pvph window finder close puts it away"
			or"the group finder is closed")
	else
		A.say(("the game refused to %s the group finder%s"):format(how,ok and""or": "..tostring(err)))
	end
end
