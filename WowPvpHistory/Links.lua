-- WowPvpHistory 0.75.102
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local ADDON,A=...

local LINK_TYPE="addon"
local PREFIX=LINK_TYPE..":"..ADDON..":"

local PLAYER_KIND="player"
local MATCH_KIND="match"
local PLAYERS_KIND="players"
local ROSTER_KIND="roster"
local UNDO_KIND="undo"

local registered=false

local function carriable(text)
	return type(text)=="string"and text~=""and not text:find("[|\r\n]")
end

local function link(kind,payload,text)
	if not carriable(text)then
		return text
	end
	if not(registered and carriable(payload))then
		return text
	end

	return("|H%s%s:%s|h|cff%s[%s]|r|h"):format(PREFIX,kind,payload,A.linkColor(),text)
end

function A.playerLink(guid,text,kept)
	return link(PLAYER_KIND,guid,A.listNameText(text,kept))
end

function A.matchLink(id,text)
	if type(id)~="number"then
		return text
	end
	return link(MATCH_KIND,A.matchIdText(id),text)
end

function A.undoLink(id,text)
	if type(id)~="number"then
		return text
	end
	return link(UNDO_KIND,tostring(id),text)
end

function A.rosterLink(id,text)
	if type(id)~="number"then
		return text
	end
	return link(ROSTER_KIND,A.matchIdText(id),text)
end

function A.playersLink(search,text)
	return link(PLAYERS_KIND,search,text)
end

function A.linksAvailable()
	return registered
end

local function route(raw)
	if not(type(raw)=="string"and A.canRead(raw))or raw:sub(1,#PREFIX)~=PREFIX then
		return false
	end

	local kind,payload=raw:sub(#PREFIX+1):match("^(%a+):(.+)$")
	if not kind then
		return false
	end

	if kind==PLAYER_KIND then
		A.trace("open",{source="link",reason=PLAYER_KIND},"ui")
		if type(A.openPlayer)=="function"then
			A.openPlayer(payload,false,"link")
		end
		return true
	end

	if kind==MATCH_KIND then
		local id=tonumber(payload)
		A.trace("open",{source="link",reason=MATCH_KIND,id=id},"ui")
		if id and type(A.raiseMatchWindow)=="function"then
			A.raiseMatchWindow("match",id,"link")
		end
		return true
	end

	if kind==ROSTER_KIND then
		local id=tonumber(payload)
		A.trace("open",{source="link",reason=ROSTER_KIND,id=id},"ui")
		if id and type(A.showNotesForMatch)=="function"then
			A.showNotesForMatch(id)
		end
		return true
	end

	if kind==UNDO_KIND then
		if type(A.reportUndo)=="function"then
			A.reportUndo(tonumber(payload)or-1)
		end
		return true
	end

	if kind==PLAYERS_KIND then
		A.trace("open",{source="link",reason=PLAYERS_KIND},"ui")
		if type(A.showNotes)=="function"and A.showNotes()then
			A.setNotesSearch(payload)
		end
		return true
	end

	return false
end

local function register()
	local registry=EventRegistry
	if type(registry)~="table"or type(registry.RegisterCallback)~="function"then
		return false
	end

	local ok=pcall(registry.RegisterCallback,registry,"SetItemRef",function(_,raw)
		local routed,err=pcall(route,raw)
		if not routed then
			A.noteError(err,"link")
		end
	end)
	return ok
end

registered=register()==true
