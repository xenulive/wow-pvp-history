-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local CONFIG=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
local SETUP=type(CONFIG.commands)=="table"and CONFIG.commands or{}
local SLASH=type(SETUP.slash)=="string"and SETUP.slash or""
local USAGE=type(SETUP.usage)=="table"and SETUP.usage or{}

local function literal(text)
	return(text:gsub("(%W)","%%%1"))
end

local WORDS={}
do
	local opening="^"..literal(SLASH).." (%a+)"
	local seen={}
	for _,line in ipairs(USAGE)do
		local word=type(line)=="string"and line:match(opening)
		if word and not seen[word]then
			seen[word]=true
			WORDS[#WORDS+1]=word
		end
	end
end

local function say(text)
	print(A.chatPrefix()..text)
end

function A.commandWords()
	local copy={}
	for i,word in ipairs(WORDS)do
		copy[i]=word
	end
	return copy
end

local function editDistance(one,two,bound)
	if one==two then
		return 0
	end
	if math.abs(#one-#two)>bound then
		return bound+1
	end
	local older,previous,current={},{},{}
	for j=0,#two do
		previous[j]=j
	end
	for i=1,#one do
		local letter,before=one:sub(i,i),one:sub(i-1,i-1)
		current[0]=i
		local best=i
		for j=1,#two do
			local other=two:sub(j,j)
			local step=math.min(previous[j]+1,current[j-1]+1,previous[j-1]+(letter==other and 0 or 1))
			if i>1 and j>1 and before==other and letter==two:sub(j-1,j-1)then
				step=math.min(step,older[j-2]+1)
			end
			current[j]=step
			if step<best then
				best=step
			end
		end
		if best>bound then
			return bound+1
		end
		older,previous,current=previous,current,older
	end
	return previous[#two]
end

function A.nearestCommand(word)
	if type(word)~="string"or word==""then
		return nil
	end
	local wanted=word:lower()
	if#wanted>=2 then
		for _,known in ipairs(WORDS)do
			if known:sub(1,#wanted)==wanted then
				return known
			end
		end
	end
	local bound=#wanted>=5 and 2 or 1
	local best,at=nil,bound+1
	for _,known in ipairs(WORDS)do
		local far=editDistance(wanted,known,bound)
		if far<at then
			best,at=known,far
		end
	end
	return best
end

function A.printHelp()
	local printed=0
	for _,line in ipairs(USAGE)do
		if type(line)=="string"then
			say(line)
			printed=printed+1
		end
	end
	return printed
end

function A.reportUnknownCommand(word)
	local near=A.nearestCommand(word)
	local help=SLASH~=""and(SLASH.." help lists every command")or"help lists every command"
	if near then
		say(("unknown command %q. did you mean %q? %s"):format(tostring(word),near,help))
	else
		say(("unknown command %q. %s"):format(tostring(word),help))
	end
	return near
end
