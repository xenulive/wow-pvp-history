-- WowPvpHistory 0.76.2
-- Author:  Xenu-Sentinels
-- Project: wow-pvp-history
--          https://github.com/xenulive/wow-pvp-history
-- License: MIT, see LICENSE
local _,A=...

local function frameFigure(frame,getter)
	local fn=frame[getter]
	if type(fn)~="function"then
		return nil
	end
	local ok,value=pcall(fn,frame)
	if not ok or(type(issecretvalue)=="function"and issecretvalue(value))or type(value)~="number"then
		return nil
	end
	return value
end

local grounds={}

local widened={}

local watched={}

local function releaseTooltip(tooltip)
	local ground=grounds[tooltip]
	if ground then
		pcall(ground.Hide,ground)
	end
	if widened[tooltip]then
		widened[tooltip]=nil
		local force=false
		pcall(tooltip.SetMinimumWidth,tooltip,0,force)
	end
end

local function watchTooltip(tooltip)
	if watched[tooltip]==nil then
		watched[tooltip]=type(tooltip.HookScript)=="function"
			and pcall(tooltip.HookScript,tooltip,"OnHide",function()
				releaseTooltip(tooltip)
			end)
	end
	return watched[tooltip]
end

local function tooltipGroundFor(tooltip)
	if tooltip==nil then
		return nil
	end
	local held=grounds[tooltip]
	if held~=nil then
		return held or nil
	end
	grounds[tooltip]=false
	local ok,made=pcall(function()
		if type(tooltip.CreateTexture)~="function"then
			return nil
		end
		local ground=tooltip:CreateTexture(nil,"BACKGROUND",nil,-8)
		ground:SetPoint("TOPLEFT",tooltip,"TOPLEFT",4,-4)
		ground:SetPoint("BOTTOMRIGHT",tooltip,"BOTTOMRIGHT",-4,4)
		ground:Hide()
		return ground
	end)
	if ok and type(made)=="table"then
		grounds[tooltip]=made
		watchTooltip(tooltip)
		return made
	end
	return nil
end

local function tooltipGroundColour()
	local held=rawget(_G,"TOOLTIP_DEFAULT_BACKGROUND_COLOR")
	if type(held)=="table"and type(held.GetRGB)=="function"then
		local ok,r,g,b=pcall(held.GetRGB,held)
		if ok and type(r)=="number"and type(g)=="number"and type(b)=="number"then
			return r,g,b
		end
	end
	return A.color("tooltipGround")
end

function A.groundTooltip(tooltip)
	local ground=tooltip~=nil and tooltipGroundFor(tooltip)or nil
	if not ground then
		return false
	end
	local r,g,b=tooltipGroundColour()
	local opaque=1
	ground:SetColorTexture(r,g,b,opaque)
	ground:Show()
	return true
end

function A.styleTooltip(tooltip)
	if tooltip==nil then
		return false
	end
	local measured=false
	if type(tooltip.SetMinimumWidth)=="function"and(watchTooltip(tooltip)or tooltip==GameTooltip)then
		local force=true
		tooltip:SetMinimumWidth(A.metric("tooltipMeasure"),force)
		widened[tooltip]=true
		measured=true
	end
	A.groundTooltip(tooltip)
	return measured
end

function A.hoverLine(owner,text)
	if not(GameTooltip and type(text)=="string")then
		return
	end
	pcall(function()
		GameTooltip:SetOwner(owner,"ANCHOR_TOP")
		A.styleTooltip(GameTooltip)
		local r,g,b=A.color("text")
		GameTooltip:SetText(text,r,g,b,1,true)
		GameTooltip:Show()
	end)
end

function A.keyedTooltip(owner,lines,anchor,kind)
	if not(GameTooltip and type(lines)=="table"and#lines>0)then
		return false
	end
	local pointed=type(anchor)=="table"and type(anchor.point)=="string"and anchor.relativeTo~=nil
	return(pcall(function()
		if pointed then
			GameTooltip:SetOwner(owner,"ANCHOR_NONE")
			GameTooltip:ClearAllPoints()
			GameTooltip:SetPoint(anchor.point,anchor.relativeTo,anchor.relativePoint or anchor.point,
				anchor.x or 0,anchor.y or 0)
		else
			GameTooltip:SetOwner(owner,type(anchor)=="string"and anchor or"ANCHOR_BOTTOM")
		end
		A.styleTooltip(GameTooltip)
		local headR,headG,headB=A.color("accent")
		local bodyR,bodyG,bodyB=A.color("text")
		GameTooltip:SetText(lines[1],headR,headG,headB,1,true)
		local longest=#tostring(lines[1])
		for i=2,#lines do
			local held=lines[i]
			if type(held)=="table"and held.gap then
				GameTooltip:AddLine(" ")
			elseif type(held)=="table"and held.key then
				local text=held.key.."  "..tostring(held.text)
				local escape=A.colorEscape(type(held.tone)=="string"and held.tone or"dim")
				GameTooltip:AddLine(escape..held.key.."|r  "..tostring(held.text),bodyR,bodyG,bodyB,true)
				if#text>longest then
					longest=#text
				end
			elseif type(held)=="string"then
				GameTooltip:AddLine(held,bodyR,bodyG,bodyB,true)
				if#held>longest then
					longest=#held
				end
			end
		end
		GameTooltip:Show()

		local used,check=type(anchor)=="string"and anchor or"ANCHOR_BOTTOM",nil
		if pointed then
			used=type(anchor.name)=="string"and anchor.name or"point"
			local flip=anchor.flip
			if type(flip)=="table"and type(flip.point)=="string"and flip.relativeTo~=nil then
				check=A.tooltipRoomBelow(GameTooltip,anchor)
				if check=="flipped"then
					GameTooltip:ClearAllPoints()
					GameTooltip:SetPoint(flip.point,flip.relativeTo,flip.relativePoint or flip.point,
						flip.x or 0,flip.y or 0)
					used=type(flip.name)=="string"and flip.name or"flip"
				end
			end
		end

		local okWidth,width=pcall(GameTooltip.GetWidth,GameTooltip)
		if type(A.trace)~="function"then
			return
		end
		A.trace("tooltip",{
			kind=type(kind)=="string"and kind or"keyed",
			lines=#lines,
			longest=longest,
			anchor=used,
			check=check,
			width=okWidth and A.unitFigure(width)or nil,
		},"ui")
	end))
end

function A.tooltipRoomBelow(tooltip,anchor)
	local relative=type(anchor)=="table"and anchor.relativeTo or nil
	if tooltip==nil or relative==nil then
		return"unread"
	end
	local bottom,relScale=frameFigure(relative,"GetBottom"),frameFigure(relative,"GetEffectiveScale")
	local height,tipScale=frameFigure(tooltip,"GetHeight"),frameFigure(tooltip,"GetEffectiveScale")
	if not(bottom and relScale and height and tipScale)or height<=0 then
		return"unread"
	end
	local drop=-(tonumber(anchor.y)or 0)
	local below=A.unitFigure(bottom*relScale-(height+drop)*tipScale)
	if below==nil then
		return"unread"
	end
	if below<0 then
		return"flipped"
	end
	return"clear"
end

function A.hideOwnedTooltip(owner)
	if owner==nil or not(GameTooltip and GameTooltip.GetOwner)then
		return
	end
	local ok,held=pcall(GameTooltip.GetOwner,GameTooltip)
	if ok and held==owner then
		pcall(GameTooltip.Hide,GameTooltip)
	end
end

function A.hideTooltip()
	if GameTooltip then
		releaseTooltip(GameTooltip)
		pcall(GameTooltip.Hide,GameTooltip)
	end
end

local hooked=false

function A.tooltipAvailable()
	return hooked
end

function A.tooltipGuid(tooltip)
	if type(tooltip)~="table"and type(tooltip)~="userdata"then
		return nil
	end
	local ok,data=pcall(function()
		return tooltip:GetPrimaryTooltipData()
	end)
	if not(ok and type(data)=="table")then
		return nil
	end
	local guid=data.guid
	if type(guid)~="string"or(type(canaccessvalue)=="function"and not canaccessvalue(guid))
		or guid==""then
		return nil
	end
	return guid
end

function A.hookUnitTooltip(append)
	if hooked or type(append)~="function"then
		return hooked
	end
	local processor=TooltipDataProcessor
	if type(processor)~="table"or type(processor.AddTooltipPostCall)~="function"then
		return false
	end
	local kind=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
	if kind==nil then
		return false
	end
	hooked=(pcall(processor.AddTooltipPostCall,kind,function(tooltip)
		local ok,err=pcall(append,tooltip)
		if not ok and type(A.noteError)=="function"then
			pcall(A.noteError,err,"tooltip")
		end
	end))==true
	return hooked
end

local sample={frame=nil,up=false}

local function sampleFrame()
	if sample.frame==nil and type(CreateFrame)=="function"then
		local config=type(A.UI_CONFIG)=="table"and A.UI_CONFIG or{}
		local folder=type(config.folder)=="string"and config.folder or"UnnamedAddon"
		local ok,frame=pcall(CreateFrame,"GameTooltip",folder.."SampleTooltip",UIParent,
			"GameTooltipTemplate")
		if ok and type(frame)=="table"and type(frame.SetOwner)=="function"then
			sample.frame=frame
		end
	end
	return sample.frame
end

function A.sampleTooltip(title)
	local tooltip=sampleFrame()
	if tooltip==nil then
		return nil
	end
	tooltip:SetOwner(UIParent,"ANCHOR_NONE")
	if type(tooltip.ClearAllPoints)=="function"and type(tooltip.SetPoint)=="function"then
		tooltip:ClearAllPoints()
		tooltip:SetPoint("CENTER",UIParent,"CENTER",0,0)
	end
	A.groundTooltip(tooltip)
	if title~=nil then
		local r,g,b=A.color("bright")
		local opaque,wrap=1,false
		tooltip:SetText(tostring(title),r,g,b,opaque,wrap)
	end
	sample.up=true
	return tooltip
end

function A.sampleTooltipShown()
	return sample.up and sample.frame or nil
end

function A.sampleTooltipHide()
	local was=sample.up
	sample.up=false
	if was and sample.frame~=nil then
		pcall(sample.frame.Hide,sample.frame)
	end
	return was
end
