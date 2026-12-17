local _,A=...
local gold={215/255,181/255,109/255,1}
local leases=setmetatable({},{__mode="k"})
local owners=setmetatable({},{__mode="k"})
local framed=setmetatable({},{__mode="k"})

-- Decorate only our native InlineGroups. Pooled surfaces regain their exact
-- original RGBA after the final owner hides or releases its marker.
function A.ReleaseSectionBorder(owner)
    local surface=owners[owner];if not surface then return end;owners[owner]=nil
    local lease=leases[surface];if not lease then return end
    lease.count=lease.count-1
    if lease.count==0 then surface:SetBackdropBorderColor(unpack(lease.color));leases[surface]=nil end
end
function A.AcquireSectionBorder(owner,surface)
    if not surface or not surface.GetBackdropBorderColor or not surface.SetBackdropBorderColor then return end
    if owners[owner]~=surface then
        A.ReleaseSectionBorder(owner)
        local lease=leases[surface]
        if not lease then lease={count=0,color={surface:GetBackdropBorderColor()}};leases[surface]=lease end
        lease.count=lease.count+1;owners[owner]=surface
    end
    surface:SetBackdropBorderColor(unpack(gold))
end
local function sectionControl()
    local gui=LibStub and LibStub("AceGUI-3.0",true)
    if not gui or not gui.RegisterWidgetType then return end
    local kind="GearLensSection"
    if not gui:GetWidgetVersion(kind) then
        gui:RegisterWidgetType(kind,function()
            local w=gui:Create("Label");w.type=kind
            local release=w.OnRelease
            w.frame:EnableMouse(false)
            w.frame:HookScript("OnShow",function()
                local parent=w.parent
                A.AcquireSectionBorder(w,parent and parent.content and parent.content:GetParent())
            end)
            w.frame:HookScript("OnHide",function() A.ReleaseSectionBorder(w) end)
            w.OnRelease=function(self) A.ReleaseSectionBorder(self);if release then release(self) end end
            return w
        end,1)
    end
    return kind
end
local function caption(en,hu)return function()return A.Translate(en,hu)end end
local function section(name,order,args)
    return {type="group",inline=true,order=order,name=function(info)
        local text=type(name)=="function" and name(info) or name
        return text:find("|cffd7b56d",1,true)==1 and text or "|cffd7b56d"..text.."|r"
    end,args=args,width="full"}
end
local function pull(page,key,en,hu,ids,order)
    local args={}
    for _,id in ipairs(ids)do args[id]=page.args[id];page.args[id]=nil end
    page.args[key]=section(caption(en,hu),order,args)
end
local function description(en,hu,order)
    return {type="description",width="full",order=order,name=caption(en,hu)}
end
local function helpReader(page)
    local args=page.args
    pull(page,"sectionSearch","Language and search","Nyelv és keresés",{"language","search"},1)
    local title=args.title;args.title=nil
    local body={}
    for id,option in pairs(args)do if id:match("^paragraph%d+$")then body[id]=option;args[id]=nil end end
    if not next(body)then body.empty=description("Try another search or clear the search field to show all chapters.","Keress más kifejezésre, vagy töröld a keresőmezőt az összes fejezet megjelenítéséhez.",1)end
    args.sectionReader=section(title.name,2,body)
end
function A:FrameConfiguration(root)
    if framed[root]then return root end;framed[root]=true
    local p=root.args
    root.childGroups="tree"
    local order={"character","talents","quality","detail","classes","group","layout","offlineHelp"}
    for i,id in ipairs(order)do p[id].order=i*10;p[id].childGroups="tree"end
    p.overview=section(caption("Quick access","Gyors elérés"),0,{
        intro=description("Choose a page in the left tree. Settings apply to this character; saved enhancement plans change only when you request a new plan.","A bal oldali fában válassz oldalt. A beállítások erre a karakterre érvényesek; a mentett felszerelési célokat az Új terv gomb számolja újra.",0),
        character={type="execute",order=1,width="double",name=caption("Your enhancement plan (/gl)","Saját felszerelési terv (/gl)"),func=function()A:OpenOwnAudit()end},
        talents={type="execute",order=2,width="double",name=caption("Talents and glyphs (/glt)","Talentek és glyphek (/glt)"),func=function()A.Talents:Open()end},
        group={type="execute",order=3,width="double",name=caption("Group gear audit (/glraid)","Csoport felszerelés-ellenőrzése (/glraid)"),func=function()A:OpenPanel();A:PresentAudit()end},
        help={type="execute",order=4,width="double",name=caption("Help (/glhelp)","Súgó (/glhelp)"),func=function()A.OpenHelp("start")end},
    })
    p.overview.inline=false
    pull(p.character,"sectionPlan","Enhancement plan","Felszerelési terv",{"panel","profile","help","advice"},1)
    pull(p.character,"sectionTargets","Recommendation targets","Ajánlási célok",{"arpMode","hasteTargets"},2)
    pull(p.character,"sectionRaid","Raid assumptions","Raidfeltételezések",{"raidSpellHit","raidHaste","heroicPresence"},3)
    pull(p.character,"sectionAcquisition","Enchant acquisition","Enchantok beszerzése",{"excludeHonorEnchants","excludePvpCurrencyEnchants"},4)
    for _,o in pairs(p.character.args.sectionAcquisition.args)do o.width="full"end
    pull(p.character,"sectionScores","Scores and compatibility","Pontszámok és kompatibilitás",{"characterScore","gsCompatibility"},5)
    pull(p.talents,"sectionWindow","Talent window","Talentablak",{"open","enabled"},1)
    pull(p.talents,"sectionTemplates","Templates and comparison","Sablonok és összevetés",{"description"},2)
    pull(p.quality,"sectionQualities","Evaluated item qualities","Figyelt tárgyminőségek",{"intro","qualities"},1)
    pull(p.quality,"sectionEvaluation","Evaluation inputs","Értékelés alapja",{"leveling"},2)
    -- Move the original action objects, retaining their closures and semantics.
    local filters={all=p.detail.args.all,own=p.detail.args.own,
        guide=description("Expand this page in the left tree to choose classes and specs. These filters control the detailed tooltip.","A classok és specek kiválasztásához nyisd le ezt az oldalt a bal oldali fában. Ezek a szűrők a részletes tooltip tartalmát vezérlik.",0)}
    p.detail.args.all=nil;p.detail.args.own=nil
    p.classes.args.sectionFilters=section(caption("Quick filters","Gyors szűrés"),0,filters)
    for id,page in pairs(p.classes.args)do if page.type=="group"and not page.inline then
        page.childGroups="tree";page.args={sectionClass=section(page.name,1,page.args)}
    end end
    pull(p.detail,"sectionDisplay","Tooltip display","Tooltip megjelenítése",{"intro","enabled","mode"},1)
    pull(p.detail,"sectionContent","Content and badges","Tartalom és jelölések",{"showScores","showBadges","showLegend"},2)
    pull(p.detail,"sectionDefaults","GearLens defaults","GearLens alapbeállításai",{"reset"},3)
    p.detail.args.sectionDefaults.args.note=description("Reset all GearLens settings for this character. Saved plans and talent templates are retained.","A karakter összes GearLens-beállításának visszaállítása. A mentett tervek és talentsablonok megmaradnak.",0)
    local reset=p.detail.args.sectionDefaults.args.reset
    reset.name=caption("Reset character settings","Karakterbeállítások visszaállítása");reset.width="double"
    reset.confirm=caption("Reset all GearLens settings for this character?","Visszaállítod a karakter összes GearLens-beállítását?")
    pull(p.group,"sectionAudit","Group enhancement plan","Csoport felszerelési terve",{"open","help"},1)
    pull(p.group,"sectionInspect","Inspect data","Inspect-adatok",{"clear"},2)
    p.group.args.sectionInspect.args.note=description("Clear the InspectData cache used for other characters. Data will be collected again as characters are inspected.","A más karakterekhez használt InspectData-cache törlése. Az adatok az újabb inspectek során ismét összegyűlnek.",0)
    pull(p.layout,"sectionSidekick","Sidekick","Sidekick",{"attached","moveAudit"},1)
    pull(p.layout,"sectionMinimap","Minimap button","Minimapgomb",{"launcher","moveLauncher"},2)
    pull(p.layout,"sectionMovement","Position and saved targets","Elhelyezés és rögzített célok",{"note"},3)
    local help=p.offlineHelp
    if not self.DocumentationLocale then
        for _,page in pairs(help.args)do if page.type=="group"and not page.inline then page.childGroups="tree";helpReader(page)end end
        helpReader(help)
    end
    local kind=sectionControl()
    local function decorate(node)
        if node.type=="group"and node.inline and not node.args.border then
            node.args.sectionBorder={type="description",name=" ",order=-100,width="full",dialogControl=kind}
        end
        for _,child in pairs(node.args or {})do decorate(child)end
    end
    decorate(root)
    return root
end
