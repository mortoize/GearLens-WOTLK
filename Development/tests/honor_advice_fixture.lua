local _,A=...
function HonorAdviceContext(enchant,inspect,guid,defense)
    enchant=enchant or 0
    local item={id=999003,enchant=enchant,link="item:999003:"..enchant..":0:0:0:0:0:0:80",
        meta={c=4,sub=4,inv=3,mask=4294967295,level=80,itemLevel=264,q=4,s={sta=1000,def=defense or 700,armor=20000},sockets={},bonus={},effects={},native=true}}
    local c={guid=guid or "Player-Honor-Test",activeGroup=1,own=not inspect,inspected=inspect,professionsReported=true,
        level=80,class="WARRIOR",activeProfile="PROTWAR",talents={},skills={},actualItems={},equipped={},totals={},gemCounts={},colors={},glyphs={},glyphsKnown=true}
    local stats=A:ModelItemStats(item,3);A:AddStats(stats,A:ActualEnchantStats(item,c))
    c.actualItems[3]={item=item,gems={},s=stats};c.equipped[3]=item.link;c.totals=A.CopyStats(stats)
    return c
end
