-- WowPvpHistory 0.75.101
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local HONOR_CURRENCY=1792
local HOUR=3600
local WEEK_SLACK=HOUR

local loginAt
local sessionGain=0
local told={}

local function store(create)
	local db=A.db()
	if type(db)~="table"then
		return nil
	end
	if db.honorLog==nil and create then
		db.honorLog={}
	end
	return db.honorLog
end

local function sameWeek(entry,weekStart)
	return type(entry)=="table"and type(entry.week)=="number"and type(weekStart)=="number"
		and math.abs(entry.week-weekStart)<WEEK_SLACK
end

local function refuse(reason,once)
	if once then
		if told[reason]then
			return
		end
		told[reason]=true
	end
	A.trace("honor",{state="refused",reason=reason})
end

function A.honorGain(currencyType,quantityChange,now)
	if(currencyType~=nil and not A.canRead(currencyType))
		or(quantityChange~=nil and not A.canRead(quantityChange))then
		refuse("secret")
		return false,"secret"
	end
	if not A.clientHasNoRatedMode()then
		refuse("rated-client",true)
		return false,"rated-client"
	end
	if currencyType~=HONOR_CURRENCY then
		refuse("not-honor",true)
		return false,"not-honor"
	end
	if type(quantityChange)~="number"or quantityChange~=quantityChange or quantityChange<=0 then
		refuse("not-gain")
		return false,"not-gain"
	end
	if A.sandboxed()then
		refuse("sandbox")
		return false,"sandbox"
	end
	local weekStart=A.weekStartEpoch()
	local guid=A.ownGuid()
	if weekStart==nil or guid==nil then
		refuse("no-week")
		return false,"no-week"
	end
	local log=store(true)
	if log==nil then
		refuse("no-week")
		return false,"no-week"
	end
	now=now or time()
	local entry=log[guid]
	if not sameWeek(entry,weekStart)then
		entry={week=weekStart,total=0,hours={}}
		log[guid]=entry
	end
	local hour=now-now%HOUR
	entry.total=entry.total+quantityChange
	entry.hours[hour]=(entry.hours[hour]or 0)+quantityChange
	sessionGain=sessionGain+quantityChange
	A.trace("honor",{state="logged",n=quantityChange,total=entry.total,week=entry.week})
	return true
end

function A.honorWeekTotal()
	local weekStart,guid=A.weekStartEpoch(),A.ownGuid()
	if weekStart==nil or guid==nil then
		return nil
	end
	local log=store(false)
	local entry=log and log[guid]or nil
	if type(entry)=="table"and sameWeek(entry,weekStart)then
		return entry.total
	end
	return 0
end

function A.honorPerHourSession(now)
	if loginAt==nil or sessionGain<=0 then
		return nil
	end
	now=now or time()
	local hours=math.max(1,(now-loginAt)/HOUR)
	return math.floor(sessionGain/hours)
end

function A.honorPerHourToday(now)
	local guid=A.ownGuid()
	local log=store(false)
	local entry=log and guid and log[guid]or nil
	if type(entry)~="table"or type(entry.hours)~="table"then
		return nil
	end
	now=now or time()
	local clock=date("*t",now)
	clock.hour,clock.min,clock.sec=0,0,0
	local midnight=time(clock)
	local sum,first=0,nil
	for start,gained in pairs(entry.hours)do
		if type(start)=="number"and type(gained)=="number"and start+HOUR>midnight and start<=now then
			sum=sum+gained
			if first==nil or start<first then
				first=start
			end
		end
	end
	if first==nil or sum<=0 then
		return nil
	end
	return math.floor(sum/math.max(1,(now-first)/HOUR))
end

function A.honorBattlegrounds(character)
	local weekStart=A.weekStartEpoch()
	local db=A.db()
	if weekStart==nil or type(db)~="table"or type(db.matches)~="table"then
		return nil
	end
	local sum,count=0,0
	for _,record in ipairs(db.matches)do
		if type(record)=="table"and record.format=="bg"and record.character==character
			and type(record.participants)=="table"and record.character~=nil then
			local epoch=A.recordEpoch(record)
			local own=record.participants[record.character]
			if epoch~=nil and epoch>=weekStart and type(own)=="table"and A.recordVerdict(record)~=nil
				and type(own.honor)=="number"and own.honor>0 then
				sum,count=sum+own.honor,count+1
			end
		end
	end
	if count==0 then
		return nil
	end
	return sum,count,math.floor(sum/count+0.5)
end

function A.groupedText(value)
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then
		return nil
	end
	local whole=math.floor(math.abs(value)+0.5)
	local grouped=(tostring(whole):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
	return(value<0 and whole>0 and"-"or"")..grouped
end

function A.honorReading()
	if not A.clientHasNoRatedMode()then
		return nil
	end
	local out={week=A.honorWeekTotal()}
	local sum,count,mean=A.honorBattlegrounds(A.ownGuid())
	out.bgSum,out.bgCount,out.bgMean=sum,count,mean
	out.perHourSession,out.perHourDay=A.honorPerHourSession(),A.honorPerHourToday()
	local api=C_CurrencyInfo
	if type(api)=="table"and type(api.GetCurrencyInfo)=="function"then
		local ok,info=pcall(api.GetCurrencyInfo,HONOR_CURRENCY)
		if ok and type(info)=="table"and A.canRead(info.quantity)and A.canRead(info.maxQuantity)
			and type(info.quantity)=="number"and type(info.maxQuantity)=="number"then
			out.held,out.heldMax=info.quantity,info.maxQuantity
		end
	end
	return out
end

A.on("PLAYER_LOGIN",function()
	loginAt=time()
	sessionGain=0
end)

A.on("CURRENCY_DISPLAY_UPDATE",function(_,currencyType,_,quantityChange)
	A.honorGain(currencyType,quantityChange)
end)
