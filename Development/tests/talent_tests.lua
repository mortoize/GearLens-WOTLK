local _,A=...
local T=A.Talents
local C=TALENT_CLIENT
local checks=0
local function check(value,message) checks=checks+1;assert(value,message or "Talent check failed") end
local function eq(a,b) return T:Checksum(T:Encode(a))==T:Checksum(T:Encode(b)) end
local profiles={}
for _,template in ipairs(T.builtins) do
    local valid,err=T:Validate(template);check(valid,template.id..": "..tostring(err))
    check(#template.description>0,"Missing purpose description")
    check(template.status~="bis","Unverified build marked BiS")
    for _,p in ipairs(template.profiles) do profiles[p]=true end
    local encoded=T:Encode(template);local decoded,reason=T:Decode(encoded)
    check(decoded,reason);check(decoded.key==template.key and decoded.description==template.description and eq(template,decoded),"Export round trip changed template")
    local pet=template.kind=="pet";local points=T:Total(template.ranks)
    for _,mode in ipairs(TALENT_QUICK and {} or {0,1}) do
        for _,group in ipairs(pet and {1} or {1,2}) do
            ResetTalentClient(template.key,points,mode);C.active=group;C.delay=true
            local ok,err=T:Commit(template,pet,group,false);check(ok,template.id..": "..tostring(err))
            check(C.mode==tostring(mode),"User preview preference changed")
            check(T.transaction~=nil,"Learning claimed completion before observed ranks")
            check(T:Total(T:Read(pet,group).ranks)==0,"Observed talents changed before server result")
            DeliverTalentLearning();T:CheckTransaction(.1);check(not T.transaction,"Observed completion not accepted")
            check(T:Total(T:Read(pet,group).ranks)==points,"Full allocation did not learn")
        end
    end
end
for _,p in ipairs(A.profiles) do check(profiles[p.id],"Missing reference for "..p.id) end
check(#A.profiles==33,"Talent library changed scoring profiles")

ResetTalentClient("WARRIOR",71,1)
local empty=T:Empty("WARRIOR")
check(not T:Change(empty,1,31,1),"Deep talent unlocked without tier points")
local fury
for _,t in ipairs(T.builtins) do if t.id=="ref:2" then fury=T:Copy(t);break end end
check(fury,"Fury reference absent")
local arms=T.trees.WARRIOR[1];local impale,deep
for i,n in ipairs(arms.nodes) do if n.name=="Impale" then impale=i elseif n.name=="Deep Wounds" then deep=i end end
check(impale and deep,"Dependency fixture not found")
check(not T:Change(fury,1,impale,-1),"Removing prerequisite left Deep Wounds allocated")
check(not T:Validate(fury,70),"Character budget ignored")
check(not T:Decode(T:Encode(fury).."x"),"Corrupt payload accepted")
check(not T:Decode(string.rep("x",8193)),"Oversized payload accepted")
local wrong=T:Copy(fury);wrong.glyphs[2]=wrong.glyphs[1];check(not T:Validate(wrong),"Glyph type mismatch accepted")
wrong=T:Copy(fury);wrong.glyphs[3]=wrong.glyphs[1];check(not T:Validate(wrong),"Duplicate glyph accepted")
wrong=T:Copy(fury);wrong.ranks[1][1]=100;check(not T:Validate(wrong),"Rank limit ignored")

T.pet=false;T.group=1
check(T:LiveClick(1,1,1),"Native preview click failed")
check(T:Total(T:Read(false,1).ranks)==0 and T:Read(false,1).pending,"Preview spent a real talent")
check(not T:SetMode(false),"Mode change silently discarded pending preview")
check(T:LiveClick(1,1,-1),"Preview point cannot be removed")
check(T:SetMode(false),"Cannot select native instant mode")
check(T:LiveClick(1,1,1),"Instant point learning failed")
T:CheckTransaction(.1);check(not T.transaction and T:Total(T:Read(false,1).ranks)==1,"Instant point not confirmed")
check(not T:LiveClick(1,1,-1),"Instant mode refunded a learned talent")
T.group=2;check(not T:LiveClick(1,1,1),"Inactive group was mutable")
check(T:Activate() and C.active==2,"Dual spec activation failed")
check(T:LiveClick(1,1,1),"Newly active group cannot learn");T:CheckTransaction(.1)
check(T:Total(T:Read(false,1).ranks)==1 and T:Total(T:Read(false,2).ranks)==1,"Dual groups share allocations")
C.combat=true;check(not T:LiveClick(1,1,1),"Combat learning allowed");C.combat=false

ResetTalentClient("WARRIOR",71,0);C.fail=true
check(not T:Commit(fury,false,1),"Injected native failure reported success")
check(C.mode=="0" and not T.transaction,"Failure did not restore preference")
ResetTalentClient("WARRIOR",71,0);C.reject=true
check(not T:Commit(fury,false,1),"Rejected preview reported success")
check(C.mode=="0","Rejection changed preference")
ResetTalentClient("WARRIOR",71,1);C.delay=true
check(T:Commit(fury,false,1),"Timeout fixture failed");T:CheckTransaction(9)
check(not T.transaction and T.message:find("confirmed") or T.message:find("visszaigazolás"),"Missing confirmation falsely succeeded")
ResetTalentClient("WARRIOR",71,0);T.pet=false;T.group=1
check(T:LiveClick(1,1,1));T:CheckTransaction(.1)
local reduced=T:Empty("WARRIOR");check(not T:Commit(reduced,false,1),"Conflicting real ranks were refunded")

ResetTalentClient("FEROCITY",16,1)
local pet20
for _,t in ipairs(T.builtins) do if t.key=="FEROCITY" and T:Total(t.ranks)==20 then pet20=t end end
check(pet20 and not T:Commit(pet20,true,1),"Pet BM point bonus guessed without actual points")
check(C.mode=="1","Pet rejection changed preference")

local before=T:Encode(fury);local id,err=T:Save(fury);check(id,err)
local own=T:Storage().templates[id];check(own and own.status=="personal","Own copy not isolated")
own.name="Saját / Custom | ékezet";own.description="Raid 10 / Raid 25\nPurpose: | special % characters éáő"
check(T:Save(own,id),"Own template edit failed")
local round=T:Decode(T:Encode(own));check(round and round.description==own.description,"UTF-8 description lost in export")
check(T:Encode(fury)==before,"Copy changed built-in")
check(not T:Save(fury,fury.id),"Built-in overwritten")
check(T:Delete(id) and not T:Storage().templates[id],"Own template delete failed")
ElvUI_GearLensTalents={schema=999,templates={keep=true}}
check(not T:Save(fury) and ElvUI_GearLensTalents.templates.keep,"Future save schema erased")
ElvUI_GearLensTalents=nil

T:InitializeShare();T:Share(fury);check(C.chat:find("%[GLT:"),"No share token in chat editor")
local token=C.chat:match("GLT:(%x+)")
T:ReceiveTemplate("wrong","R:"..token,"WHISPER","Friend");check(#T.shareQueue==0,"Foreign comm prefix accepted")
T:ReceiveTemplate("GLTAL1","R:"..token,"WHISPER","Friend");check(#T.shareQueue>0,"Requested template not queued")
local queued=T:Copy(T.shareQueue);T.shareQueue={};T.shareCache={};C.time=10
T:RequestTemplate(token,"Friend");check(C.sent[2]=="R:"..token,"Template request failed")
T.sharePending[token].time=10
T:ReceiveTemplate("GLTAL1",queued[1].data,"WHISPER","Stranger");check(T.sharePending[token].parts[1]==nil,"Unrequested sender payload accepted")
-- Suppress only Open while exercising transport; UI gets a separate test below.
local open=T.Open;T.Open=function() end
for i=#queued,1,-1 do T:ReceiveTemplate("GLTAL1",queued[i].data,"WHISPER","Friend") end
check(T.edit and eq(T.edit,fury),"Out-of-order chat chunks lost template data")
T.Open=open
SetItemRef("item:123");check(C.fallbackLink=="item:123","Existing link handler broken")

-- Build the actual Lua panel and dispatch its stored click scripts.
ResetTalentClient("WARRIOR",71,1);T:Open();local f=T.frame
check(f.width==980 and f.height==654 and f.template=="Default","Panel footprint or native ElvUI skin incorrect")
T:Live(false,1);f.trees[1].nodes[1]:Fire("OnClick","LeftButton")
check(T:Read(false,1).pending,"UI left-click not wired to preview")
f.mode:Fire("OnClick");check(C.mode=="1","Mode button lost pending preview")
f.discard:Fire("OnClick");check(not T:Read(false,1).pending,"UI discard not wired")
f.mode:Fire("OnClick");check(C.mode=="0","UI mode toggle failed")
T:SelectTemplate(fury);local immutable=T:Encode(fury)
f.glyphs[1]:Fire("OnClick","LeftButton");check(T.glyphDialog and T.glyphDialog:IsShown(),"Template glyph picker absent")
T.glyphDialog.rows[1]:Fire("OnClick");check(T.edit.glyphs[1]==0 and T:Encode(fury)==immutable,"Glyph editing changed built-in")
T:Description();check(T.descriptionDialog:IsShown(),"Description editor absent")
T.descriptionDialog.name:SetText("Fury · Raid 10");T.descriptionDialog.description:SetText("Raid 10 personal conditions")
T.descriptionDialog.save:Fire("OnClick");check(T.edit.description=="Raid 10 personal conditions","Description changes lost")
T:Export();check(T:Decode(T.dialog.box:GetText()),"UI full export invalid")
T:Snapshot();check(T.edit.key=="WARRIOR","Observed snapshot failed")
T:Live(false,2);check(T.group==2 and f.activate.enabled,"Inactive view cannot activate")
T.routes=nil;T:InstallRoutes();ToggleTalentFrame();check(not f:IsShown(),"Native route did not toggle GearLens")
A:Settings().talentEditor=false;ToggleTalentFrame();check(C.nativeOpened,"Native fallback unavailable")
A:Settings().talentEditor=true
-- A zero preview rank in instant mode must not hide an observed learned rank.
ResetTalentClient("WARRIOR",71,0);T:Live(false,1);check(T:LiveClick(1,1,1));T:CheckTransaction(.1)
local realInfo=GetTalentInfo
GetTalentInfo=function(...) local v={realInfo(...)};v[9]=0;return unpack(v) end
local live=T:Read(false,1);check(not live.pending and live.preview.ranks[1][1]==live.ranks[1][1],"Disabled native preview hid learned ranks")
GetTalentInfo=realInfo
-- A newly imported allocation must not restore a different import's draft.
local import1=T:Empty("WARRIOR");import1.description="First import";T:SelectTemplate(import1)
local import2=T:Empty("WARRIOR");import2.description="Different import";T:SelectTemplate(import2)
check(T.edit.key=="WARRIOR" and T.edit.description=="Different import","Unrelated imported draft substituted")

-- Glyph confirmation uses the selected active group, even if the native
-- PlayerTalentFrame still displays group 1 or has never been loaded.
ResetTalentClient("WARRIOR",71,1);C.active=2;T:Live(false,2)
C.glyphs[2]=T:Copy(fury.glyphs);PlayerTalentFrame={talentGroup=1}
function StaticPopup_Show(which) C.popup={which=which};return C.popup end
function RemoveGlyphFromSocket(slot) C.removed=slot;C.glyphs[C.active][slot]=0 end
function PlaceGlyphInSocket(slot) C.placed=slot end
SetModifiers(true,false);check(T:GlyphClick(1,"RightButton"));check(C.popup.which=="GEARLENS_REMOVE_GLYPH","Native stale-group popup used")
StaticPopupDialogs[C.popup.which].OnAccept(C.popup);check(C.removed==1 and C.glyphs[2][1]==0,"Group 2 glyph removal failed")
SetModifiers(false,false);C.glyphCursor=true
check(T:GlyphClick(3,"LeftButton"));check(C.popup.which=="GEARLENS_PLACE_GLYPH" and not C.placed,"Replacement skipped confirmation")
C.active=1;StaticPopupDialogs[C.popup.which].OnAccept(C.popup);check(not C.placed,"Glyph confirmation affected a different active group")
C.active=2;StaticPopupDialogs[C.popup.which].OnAccept(C.popup);check(C.placed==3,"Confirmed physical glyph was not placed")
C.glyphLocked=5;check(not T:GlyphClick(5,"LeftButton"),"Locked glyph socket mutable");C.glyphLocked=nil
C.combat=true;check(not T:GlyphClick(3,"LeftButton"),"Glyph combat guard missing");C.combat=false

-- Register the actual comm event adapter and preserve score/plan identity.
check(T.events.events.CHAT_MSG_ADDON,"Native comm event unregistered")
local oldContext=A.context;local oldPlans=ElvUI_GearLensPlans;T:SelectTemplate(fury)
check(A.context==oldContext and ElvUI_GearLensPlans==oldPlans,"Preview replaced observed scoring or enhancement plans")
-- Live glyph application uses physical glyphs and confirmation tied to the
-- selected active group, even when Blizzard's hidden panel still says group 1.
ResetTalentClient("WARRIOR",71,1);C.active=2;T:Live(false,2);T.edit=nil
function StaticPopup_Show(name) C.popup={name=name};return C.popup end
function PlaceGlyphInSocket(slot) C.placed={slot=slot,group=C.active} end
function RemoveGlyphFromSocket(slot) C.removed={slot=slot,group=C.active} end
C.glyphs[2]=T:Copy(fury.glyphs);C.glyphCursor=true
check(T:GlyphClick(1,"LeftButton") and C.popup.name=="GEARLENS_PLACE_GLYPH" and not C.placed,"Installed glyph replaced without confirmation")
C.active=1;StaticPopupDialogs[C.popup.name].OnAccept(C.popup);check(not C.placed,"Stale glyph confirmation crossed talent groups")
C.active=2;T:GlyphClick(1,"LeftButton");StaticPopupDialogs[C.popup.name].OnAccept(C.popup)
check(C.placed and C.placed.group==2,"Glyph confirmation used hidden native panel group")
C.glyphLocked=3;check(not T:GlyphClick(3,"LeftButton"),"Locked glyph slot was mutable");C.glyphLocked=nil
C.combat=true;check(not T:GlyphClick(1,"LeftButton"),"Combat glyph mutation allowed");C.combat=false
SetModifiers(true,false);check(T:GlyphClick(1,"RightButton"));StaticPopupDialogs[C.popup.name].OnAccept(C.popup)
check(C.removed and C.removed.group==2,"Glyph removal failed on second group");SetModifiers(false,false)
T:Live(false,1);T:Open();T:SelectTemplate(fury)
TALENT_PANEL_WIDGETS={width=f.width,height=f.height,context=f.context:GetText(),description=f.description:GetText(),nodes={},glyphs={},library={}}
for tab,tree in ipairs(f.trees) do
 for i,b in ipairs(tree.nodes) do if b.node then TALENT_PANEL_WIDGETS.nodes[#TALENT_PANEL_WIDGETS.nodes+1]={tab=tab,row=b.node.row,col=b.node.col,name=b.node.name,rank=b.rankValue,max=b.node.max,req=b.node.req} end end
end
for i,b in ipairs(f.glyphs) do TALENT_PANEL_WIDGETS.glyphs[i]=b.label:GetText() end
for i,b in ipairs(f.library) do if b.template then TALENT_PANEL_WIDGETS.library[i]=b.template.name end end
check(T.events.events.PREVIEW_TALENT_POINTS_CHANGED and T.events.events.PREVIEW_PET_TALENT_POINTS_CHANGED,"External native previews cannot refresh the editor")
-- The character tooltip uses native talent context, including selected group.
T:Live(false,2)
local talentTooltipCalls=0
function GameTooltip:SetTalent(tab,index,inspect,pet,group) talentTooltipCalls=talentTooltipCalls+1;check(group==2,"Native tooltip used wrong talent group") end
f.trees[1].nodes[1]:Fire("OnEnter");check(talentTooltipCalls==1,"Live talent tooltip did not use native context")
return checks




