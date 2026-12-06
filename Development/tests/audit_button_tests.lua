local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
local function center(f)
    local l,b,r,t=AUDIT_HIT_BOUNDS(f);return (l+r)/2,(b+t)/2
end
local function outside(a,b)
    local l1,b1,r1,t1=AUDIT_HIT_BOUNDS(a);local l2,b2,r2,t2=AUDIT_HIT_BOUNDS(b)
    return r1<=l2 or l1>=r2 or t1<=b2 or b1>=t2
end
local function reachable(button,host,model)
    local x,y=center(button)
    check(AuditHitTarget(x,y)==button,"mouse hit model instead of audit button")
    check(button.mouseExplicit and button.clickExplicit and button.enabled,"audit button does not explicitly accept left-click input")
    check(outside(button,model),"audit button still occupies the model drag area")
    check(outside(button,host.testClose),"audit button overlaps the native close button")
    local l,b,r,t=AUDIT_HIT_BOUNDS(button)
    check(l>=0 and b>=0 and r<=1920 and t<=1080,"audit launcher is off-screen")
    for _,p in ipairs({{l+2,b+2},{l+2,t-2},{r-2,b+2},{r-2,t-2}}) do
        check(AuditHitTarget(p[1],p[2])==button,"audit button has a dead hit region")
    end
end
CharacterFrame:Show()
local own=A.adviceFooter
reachable(own,CharacterFrame,CharacterModelFrame)
local x,y=center(own);check(AuditMouseClick(x,y)==own,"own button did not receive a screen-coordinate click")
check(A.panel and A.panel:IsShown() and A.panel.context==A.context,"own click did not open own audit")
A.panel:Hide()
A.inspect.last={guid="ButtonGuest",name="Guest",class="WARRIOR",level=80,race="Orc",faction="Horde",activeGroup=1,
    specIndex=2,equipment={},gems={},ranks=";",gear="empty test outfit",pointsText="0/71/0",stamp=1,state="U"}
InspectFrame:Show();A:EnsureInspectAdviceButton()
local inspect=A.inspectAdviceButton
reachable(inspect,InspectFrame,InspectModelFrame)
x,y=center(inspect);check(AuditMouseClick(x,y)==inspect,"inspect button did not receive a screen-coordinate click")
check(A.panel.context and A.panel.context.guid=="ButtonGuest" and A.panel.context.inspected,"inspect click did not open the target's audit")
A.panel:Hide()
for _,scenario in ipairs({{0,1},{5,.8},{160,1.2},{500,1}}) do
    local top,scale=scenario[1],scenario[2]
    for _,host in ipairs({CharacterFrame,InspectFrame}) do
        host:SetScale(scale);host:SetPoint("TOPLEFT",UIParent,"TOPLEFT",host==CharacterFrame and 10 or 900,-top)
    end
    A:PositionAdviceButton();A:EnsureInspectAdviceButton()
    reachable(own,CharacterFrame,CharacterModelFrame);reachable(inspect,InspectFrame,InspectModelFrame)
end
-- Tabs/skins may change frame levels or replace the backdrop after creation.
CharacterFrame:SetFrameLevel(50);A:PositionAdviceButton()
reachable(own,CharacterFrame,CharacterModelFrame)
local native=CharacterFrame.backdrop
CharacterFrame.backdrop=nil;A:PositionAdviceButton()
reachable(own,CharacterFrame,CharacterModelFrame)
CharacterFrame.backdrop=native;A:PositionAdviceButton()
local move=own.SetPoint;local moves=0
function own:SetPoint(...) moves=moves+1;return move(self,...) end
for i=1,20 do A:PositionAdviceButton() end
check(moves==0,"unchanged button position is rewritten repeatedly")
InspectFrame:Hide();check(not inspect:IsShown(),"inspect launcher outlives the inspect window")
CharacterFrame:Hide()
local cx,cy=center(own);check(AuditHitTarget(cx,cy)~=own,"hidden sheet leaves a clickable launcher behind")
return n
