local _, A = ...
local abs=math.abs
A.rankLabels={[1]="BiS",[2]="Alternatív BiS",[3]="Pre-BiS",[4]="Alternatív Pre-BiS"}
A.statLabels={str="Strength",agi="Agility",sta="Stamina",int="Intellect",spi="Spirit",sp="Spell Power",
    ap="Attack Power",mp5="Mana / 5 sec",hit="Hit Rating",exp="Expertise Rating",crit="Critical Strike Rating",
    haste="Haste Rating",arp="Armor Penetration",dps="Weapon DPS",rdps="Ranged DPS",armor="Armor",
    bonusarmor="Bonus Armor",def="Defense Rating",dodge="Dodge Rating",parry="Parry Rating",block="Block Rating",
    bv="Block Value",health="Health",mana="Mana",gems="Gem / socket",enchant="Enchant"}

-- Diagnostic contribution breakdown for the below-80 legacy formula only.
-- The level-80 cap/DR model is nonlinear and does not expose additive parts.
function A:Breakdown(item,p,context,pool)
    local result={}
    local divisor=self:Divisor(p)
    local function add(key,amount,points)
        if abs(points)>0.0000001 then result[key]={key=key,amount=amount,points=points} end
    end
    for key,value in pairs(item.meta.s) do
        if key~="sp" and key~="heal" and key~="damage" then
            local weight=p.weights[key]
            if key=="health" and not weight then weight=(p.weights.sta or 0)/10 end
            add(key,value,value*(weight or 0)/divisor)
        end
    end
    local power=math.max(item.meta.s.sp or 0,p.role=="HEAL" and (item.meta.s.heal or 0) or (item.meta.s.damage or 0))
    add("sp",power,power*(p.weights.sp or 0)/divisor)
    local gems,_,enchant=self:Preparation(item,p,context,pool)
    add("gems",nil,gems/divisor);add("enchant",nil,enchant/divisor)
    return result
end

function A:ComparisonReasons(candidate,baseline,displaced,p,context,pool)
    local changes={}
    local function include(item,sign,preparation)
        for key,part in pairs(A:Breakdown(item,p,context,preparation)) do
            local row=changes[key]
            if not row then row={key=key,amount=part.amount and 0 or nil,points=0};changes[key]=row end
            row.points=row.points+sign*part.points
            if row.amount then row.amount=row.amount+sign*(part.amount or 0) end
        end
    end
    include(candidate,1,pool);include(baseline,-1,pool)
    if displaced then include(displaced,-1,{displaced.enchant}) end
    local result={positive={},negative={},all={},net=0}
    for _,row in pairs(changes) do
        result.net=result.net+row.points
        if abs(row.points)>0.0000001 then
            result.all[#result.all+1]=row
            local list=row.points>0 and result.positive or result.negative;list[#list+1]=row
        end
    end
    local function biggest(x,y) if abs(x.points)==abs(y.points) then return x.key<y.key end;return abs(x.points)>abs(y.points) end
    table.sort(result.all,biggest);table.sort(result.positive,biggest);table.sort(result.negative,biggest)
    return result
end

function A:TopContributions(item,p,context)
    local result={}
    for _,part in pairs(self:Breakdown(item,p,context)) do if part.points>0 then result[#result+1]=part end end
    table.sort(result,function(x,y) if x.points==y.points then return x.key<y.key end;return x.points>y.points end)
    return result
end

function A:RankRows(item,class,settings)
    local result={}
    for _,p in ipairs(self.byClass[class] or {}) do
        if not settings or settings.specs[p.id]~=false then
            local claim=self:Claim(item,p)
            if claim then result[#result+1]={p=p,claim=claim} end
        end
    end
    return result
end
