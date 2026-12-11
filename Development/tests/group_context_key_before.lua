local _,A=...
local function encode(value)
    local kind=type(value)
    if kind=='number' then return string.format('%.6f',value) end
    if kind~='table' then return kind..':'..tostring(value) end
    local keys={};for k,v in pairs(value) do if type(v)~='function' then keys[#keys+1]=k end end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    local rows={};for _,k in ipairs(keys) do rows[#rows+1]=encode(k)..'='..encode(value[k]) end
    return '{'..table.concat(rows,';')..'}'
end
function A:ContextInputKey(c)
    if not c then return '' end
    local input={}
    for k,v in pairs(c) do
        if type(v)~='table' and type(v)~='function' and k~='revision' and k~='stamp' and
            k~='unit' and k~='name' and k~='fromGuildCache' and k~='professionRevision' and
            not k:lower():find('advice',1,true) then input[k]=v end
    end
    for _,k in ipairs({'totals','talents','skills','equipped','colors','gemCounts'}) do input[k]=c[k] end
    input.items={}
    for slot,actual in pairs(c.actualItems or {}) do
        local item=actual.item
        input.items[slot]={gems=actual.gems,s=actual.s,unknown=actual.unknown,professionUnknown=actual.professionUnknown,
            id=item.id,enchant=item.enchant,meta=item.meta}
    end
    input.settings=self:Settings().advice
    input.modelSettings=self:Settings().model
    return encode(input)
end
