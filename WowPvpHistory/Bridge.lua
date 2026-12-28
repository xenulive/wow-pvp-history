-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local REASON_MAX=24

local function reasonWord(reason)
	if type(reason)=="string"and#reason<=REASON_MAX and reason:find("^%l[%l%-]*$")then
		return reason
	end
	return"unreadable"
end

local function raisedAt(err)
	return type(err)=="string"and err:match("([%w_%-]+%.lua:%d+):")or"unreadable"
end

local function copied(from,fields)
	local out={}
	for key,field in pairs(fields)do
		if type(field)=="table"then
			if type(from[key])=="table"then
				out[key]=copied(from[key],field)
			end
		elseif type(from[field])~="table"then
			out[field]=from[field]
		end
	end
	return out
end

local function ask(fn,how,...)
	local got,why=fn(...)
	if not how.fields then
		if type(got)=="boolean"and got then
			return"answered",true
		end
		return"refused",nil,reasonWord(why)
	end
	if type(got)~="table"then
		if why=="none"then
			return"none",nil,why
		end
		return"refused",nil,reasonWord(why)
	end
	if not how.list then
		return"answered",copied(got,how.fields)
	end
	local out={}
	for _,entry in ipairs(got)do
		if type(entry)=="table"then
			out[#out+1]=copied(entry,how.fields)
		end
	end
	if#out==0 then
		return"none"
	end
	return"answered",out
end

local function published(how)
	local api=rawget(_G,how.peer)
	if type(api)~="table"or type(api.version)~="number"or api.version<how.version then
		return nil
	end
	return type(api[how.call])=="function"and api[how.call]or nil
end

function A.lookUp(how,...)
	local state,answer,reason="absent",nil,nil
	local ok,fn=pcall(published,how)
	if not ok then
		state,reason="threw",raisedAt(fn)
	elseif fn then
		ok,state,answer,reason=pcall(ask,fn,how,...)
		if not ok then
			state,answer,reason="threw",nil,raisedAt(state)
		end
	end
	if not how.quiet then
		A.trace("lookup",{peer=how.peer,call=how.call,state=state,reason=reason},"data")
	end
	return state,answer,reason
end
