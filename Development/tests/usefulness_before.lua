local _,A=...
function A:Usefulness(item,p,score)
    local wanted=self:RankSlot(item);local packed=(self.referenceScales or {})[p.id]
    if not packed or not wanted then return 0 end
    local index=0
    for value in packed:gmatch("[^,]+") do
        index=index+1
        if index==wanted then local ceiling=tonumber(value) or 0;return ceiling>0 and math.min(1,math.max(0,score)/ceiling) or 0 end
    end
    return 0
end
