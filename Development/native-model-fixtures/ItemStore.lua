local _, A = ...
-- The complete database stays as compact strings. Only recently used records
-- become Lua tables; eviction never removes the underlying item facts.
local capacity, count, nextSlot = 24, 0, 1
local queue, cache = {}, {}
local EMPTY = {}
local function stats(text)
    if text=="" then return EMPTY end
    local result={}
    for key,value in text:gmatch("([^,:]+):([^,]+)") do result[key]=tonumber(value) end
    return result
end
local function decode(_,id)
    local text=A.itemRecords[id]
    if not text then return end
    local c,sub,inv,mask,faction,level,limit,unique,set,special,s,sockets,bonus,quality = text:match(
        "^([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")
    if not c then return end
    local colors=EMPTY
    if sockets~="" then
        colors={};for color in sockets:gmatch("%d+") do colors[#colors+1]=tonumber(color) end
    end
    local m={c=tonumber(c),sub=tonumber(sub),inv=tonumber(inv),mask=tonumber(mask),
        faction=tonumber(faction),level=tonumber(level),limit=tonumber(limit),
        unique=unique=="1",set=tonumber(set),special=special=="1",s=stats(s),sockets=colors,bonus=stats(bonus),q=tonumber(quality)}
    local evicted=queue[nextSlot]
    if evicted then rawset(cache,evicted,nil) else count=count+1 end
    queue[nextSlot]=id;nextSlot=nextSlot%capacity+1
    rawset(cache,id,m)
    return m
end
A.items=setmetatable(cache,{__index=decode})
function A:ItemCacheInfo() return count,capacity end
