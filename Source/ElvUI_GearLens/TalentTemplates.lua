local _,A=...
local T=A.Talents
local floor=math.floor
function T:Text(hu,en) return ElvUI_GearLensLanguage~="en" and hu or en end
function T:Copy(value)
    if type(value)~="table" then return value end
    local r={};for k,v in pairs(value) do r[k]=self:Copy(v) end;return r
end
function T:Message(message)
    self.message=tostring(message or "")
    if self.Refresh then self:Refresh() end
end
function T:Empty(key,name)
    if not self.trees[key] then return end
    local ranks={}
    for t,tree in ipairs(self.trees[key]) do ranks[t]={};for i in ipairs(tree.nodes) do ranks[t][i]=0 end end
    return {schema=1,key=key,kind=#self.trees[key]==1 and "pet" or "character",name=name or self:Text("Új sablon","New template"),
        description=self:Text("Saját kiosztás; a felhasználási célt itt írd le.","Personal allocation; describe its intended use here."),
        revision=1,ranks=ranks,glyphs={},status="personal"}
end
function T:Total(ranks)
    local total,trees=0,{}
    for t,row in ipairs(ranks or {}) do
        trees[t]=0;for _,n in ipairs(row) do trees[t]=trees[t]+n;total=total+n end
    end
    return total,trees
end
local function integer(n) return type(n)=="number" and n==floor(n) end
function T:Validate(template,budget)
    if type(template)~="table" or type(template.key)~="string" then return nil,"Invalid template" end
    local trees=self.trees[template.key]
    if not trees or template.kind~=(#trees==1 and "pet" or "character") then return nil,"Unknown class or pet tree" end
    if type(template.ranks)~="table" or #template.ranks~=#trees then return nil,"Incomplete talent trees" end
    local total=0
    for tab,tree in ipairs(trees) do
        local ranks=template.ranks[tab]
        if type(ranks)~="table" or #ranks~=#tree.nodes then return nil,"Incomplete talent ranks" end
        for index,node in ipairs(tree.nodes) do
            local rank=ranks[index]
            if not integer(rank) or rank<0 or rank>node.max then return nil,"Invalid rank: "..node.name end
            total=total+rank
        end
        for index,node in ipairs(tree.nodes) do
            local rank=ranks[index]
            if rank>0 then
                local lower=0
                for j,n in ipairs(tree.nodes) do if n.row<node.row then lower=lower+ranks[j] end end
                if lower<(node.row-1)*(template.kind=="pet" and 3 or 5) then
                    return nil,self:Text("Kevés pont az alsóbb sorokban: ","Not enough points in earlier tiers: ")..node.name
                end
                if node.req and ranks[node.req]<tree.nodes[node.req].max then
                    return nil,self:Text("Hiányzó előzmény: ","Missing prerequisite: ")..tree.nodes[node.req].name
                end
            end
        end
    end
    if total>(budget or (template.kind=="pet" and 20 or 71)) then return nil,self:Text("Nincs elég talentpont.","Not enough talent points.") end
    if type(template.glyphs)~="table" then return nil,"Invalid glyph list" end
    local seen={}
    for slot=1,6 do
        local id=template.glyphs[slot] or 0
        if not integer(id) or id<0 then return nil,"Invalid glyph ID" end
        if id>0 then
            local g=self.glyphs[id]
            if template.kind=="pet" or not g or g.classToken~=template.key or g.type~=(slot%2==1 and 1 or 2) or seen[id] then
                return nil,"Wrong class, duplicate or incompatible glyph (slot "..slot..")"
            end
            seen[id]=true
        end
    end
    return true,total
end
function T:Change(template,tab,index,delta,budget)
    local tree=self.trees[template.key] and self.trees[template.key][tab]
    if not tree or not tree.nodes[index] or (delta~=1 and delta~=-1) then return nil,"Invalid talent" end
    local copy=self:Copy(template);copy.ranks[tab][index]=copy.ranks[tab][index]+delta
    local ok,reason=self:Validate(copy,budget)
    if not ok then return nil,reason end
    template.ranks=copy.ranks;return true
end
local function legacyTalentFrame(db)
    if type(db)~="table" or getmetatable(db) or db[0]~=nil or type(db.GetObjectType)=="function"
        or db.schema~=nil or db.templates~=nil or db.nextID~=nil then return false end
    if type(db.trees)~="table" or type(db.library)~="table" or type(db.glyphs)~="table" then return false end
    local rows=0;for _ in pairs(db.library) do rows=rows+1;if rows>200 then return false end end
    local controls=0
    for _,key in ipairs({"learn","save","discard","group1","group2","activate"}) do
        local control=db[key]
        if type(control)=="table" and control.isSkinned==true and type(control.label)=="table" then controls=controls+1 end
    end
    return controls>=4
end
function T:RecoverLegacyTalentStorage(original)
    if not legacyTalentFrame(original) then return end
    local db={schema=1,templates={},nextID=1,recovery={kind="legacy_ui_table",original=original,recovered=0}}
    local seen={}
    -- Cached built-in rows are not personal templates. Recover only unique,
    -- valid personal identities, copying the bounded template fields rather
    -- than arbitrary UI references. The complete old table remains archived.
    for _,entry in pairs(original.library) do
        local row=type(entry)=="table" and entry.template
        if type(row)=="table" and type(row.id)=="string" and row.id:match("^own:%d+$") then seen[row.id]=(seen[row.id] or 0)+1 end
    end
    for _,entry in pairs(original.library) do
        local row=type(entry)=="table" and entry.template
        local number=type(row)=="table" and type(row.id)=="string" and tonumber(row.id:match("^own:(%d+)$"))
        if number and number>=1 and number<=1000000 and seen[row.id]==1 and row.status=="personal"
            and db.recovery.recovered<200 and type(row.name)=="string" and #row.name>0 and #row.name<=100
            and type(row.description)=="string" and #row.description>0 and #row.description<=1600
            and integer(row.revision) and row.revision>=1 and row.revision<=1000000 then
            local copy=self:Empty(row.key,row.name)
            if copy and type(row.ranks)=="table" and type(row.glyphs)=="table" then
                copy.id=row.id;copy.kind=row.kind;copy.description=row.description;copy.revision=row.revision
                for tab,tree in ipairs(self.trees[row.key]) do
                    for i in ipairs(tree.nodes) do copy.ranks[tab][i]=type(row.ranks[tab])=="table" and row.ranks[tab][i] or nil end
                end
                for slot=1,6 do copy.glyphs[slot]=row.glyphs[slot] or 0 end
                if type(row.source)=="string" and #row.source<=500 then copy.source=row.source end
                if self:Validate(copy) then
                    db.templates[copy.id]=copy;db.nextID=math.max(db.nextID,number+1);db.recovery.recovered=db.recovery.recovered+1
                end
            end
        end
    end
    return db
end
function T:Storage()
    if ElvUI_GearLensTalents==nil then ElvUI_GearLensTalents={schema=1,templates={},nextID=1} end
    local db=ElvUI_GearLensTalents
    if type(db)~="table" then return nil,"Invalid saved talent library; data preserved" end
    if db.schema==nil then
        local recovered=self:RecoverLegacyTalentStorage(db)
        if recovered then
            db=recovered;ElvUI_GearLensTalents=db
            self.storageNotice=self:Text("A saját Talent-sablonok könyvtára helyreállt. A korábbi adatok megmaradtak.","The personal Talent template library was recovered. Previous data was preserved.")
        end
    end
    if db.schema~=1 then return nil,"Unsupported saved talent schema; data preserved" end
    if type(db.templates)~="table" or not integer(db.nextID) or db.nextID<1 then return nil,"Invalid saved talent library; data preserved" end
    return db
end
function T:Save(template,id)
    local db,reason=self:Storage();if not db then return nil,reason end
    local ok,err=self:Validate(template);if not ok then return nil,err end
    if type(template.name)~="string" or #template.name<1 or #template.name>100 or type(template.description)~="string" or #template.description<1 or #template.description>1600 then
        return nil,self:Text("Név és leírás szükséges (100 / 1600 bájt).","Name and description required (100 / 1600 bytes).")
    end
    local count=0;for _ in pairs(db.templates) do count=count+1 end
    if not id and count>=200 then return nil,"Personal template limit: 200" end
    if id and not db.templates[id] then return nil,"Built-in templates must be copied first" end
    if not id then id="own:"..db.nextID;db.nextID=db.nextID+1 end
    local row=self:Copy(template);row.id=id;row.status="personal";row.revision=(db.templates[id] and db.templates[id].revision or 0)+1
    db.templates[id]=row;return id,row
end
function T:Delete(id)
    local db=self:Storage();if not db or not db.templates[id] then return nil,"Only personal templates can be deleted" end
    db.templates[id]=nil;return true
end
function T:Library(key)
    key=key or (self.pet and self:PetKey()) or select(2,UnitClass("player"))
    local rows={};for _,row in ipairs(self.builtins) do if row.key==key and (row.status~="historical" or self.showHistorical) then rows[#rows+1]=row end end
    local db=self:Storage()
    for _,row in pairs(db and db.templates or {}) do
        if type(row)=="table" and (not key or row.key==key) and self:Validate(row) then rows[#rows+1]=row end
    end
    table.sort(rows,function(a,b)
        local priority={personal=1,guide=2,reference=3,historical=4}
        if (priority[a.status] or 5)~=(priority[b.status] or 5) then return (priority[a.status] or 5)<(priority[b.status] or 5) end
        if a.status=="personal" and b.status~="personal" then return true end
        if b.status=="personal" and a.status~="personal" then return false end;return a.name<b.name end)
    return rows
end
local function escape(s) return (tostring(s):gsub("([^%w%-%._~ ])",function(c) return string.format("%%%02X",c:byte()) end)) end
local function unescape(s)
    if s:gsub("%%[0-9A-Fa-f][0-9A-Fa-f]",""):find("%%") then return end
    return (s:gsub("%%(%x%x)",function(n) return string.char(tonumber(n,16)) end))
end
function T:Checksum(s)
    local a,b=1,0
    for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
    return string.format("%08x",b*65536+a)
end
function T:Encode(template)
    local ok,err=self:Validate(template);if not ok then return nil,err end
    if type(template.name)~="string" or #template.name>100 or type(template.description)~="string" or #template.description>1600 then return nil,"Invalid description" end
    -- Do not escape metadata that the matching GLT1 decoder must reject.
    local rawSource=rawget(template,"source")
    if rawget(template,"name")=="" or rawget(template,"description")==""
        or type(rawSource)=="string" and #rawSource>500 then return nil,"Invalid template metadata" end
    local rs,gs={},{}
    for _,row in ipairs(template.ranks) do rs[#rs+1]=table.concat(row,"") end
    for i=1,6 do gs[i]=template.glyphs[i] or 0 end
    local fields={"GLT1",template.kind,template.key,escape(template.name),escape(template.description),tostring(template.revision or 1),
        table.concat(rs,"-"),table.concat(gs,","),escape(template.source or "")}
    -- Validate converted fields, retaining the original tostring order/coercions.
    local revision=tonumber(fields[6]);local source=unescape(fields[9])
    if fields[4]=="" or fields[5]=="" or not source or #source>500
        or not integer(revision) or revision<1 or revision>1000000 then return nil,"Invalid template metadata" end
    local payload=table.concat(fields,"|")
    if #payload+9>8192 then return nil,"Invalid template size (maximum 8192 bytes)" end
    return payload.."|"..self:Checksum(payload)
end
function T:Decode(payload)
    if type(payload)~="string" or #payload>8192 then return nil,"Invalid template size (maximum 8192 bytes)" end
    payload=payload:match("^%s*(.-)%s*$")
    local fields={};for v in (payload.."|"):gmatch("(.-)|") do fields[#fields+1]=v end
    if #fields~=10 or fields[1]~="GLT1" then return nil,"Unsupported template format (GLT1 required)" end
    local body=payload:match("^(.*)|[^|]+$")
    if self:Checksum(body)~=fields[10] then return nil,"Damaged or incomplete template" end
    local template=self:Empty(fields[3]);if not template then return nil,"Unknown class or pet tree" end
    template.kind=fields[2];template.name=unescape(fields[4]);template.description=unescape(fields[5]);template.source=unescape(fields[9])
    template.revision=tonumber(fields[6]);template.status="imported"
    if not template.name or #template.name==0 or #template.name>100 or not template.description or #template.description==0 or #template.description>1600
        or not template.source or #template.source>500 or not integer(template.revision) or template.revision<1 or template.revision>1000000 then return nil,"Invalid template metadata" end
    template.ranks={}
    for row in (fields[7].."-"):gmatch("(.-)-") do
        if not row:match("^%d+$") then return nil,"Invalid talent ranks" end
        local ranks={};for n in row:gmatch("%d") do ranks[#ranks+1]=tonumber(n) end
        template.ranks[#template.ranks+1]=ranks
    end
    template.glyphs={}
    for n in (fields[8]..","):gmatch("(.-),") do
        if not n:match("^%d+$") then return nil,"Invalid glyph IDs" end
        template.glyphs[#template.glyphs+1]=tonumber(n)
    end
    if #template.glyphs~=6 then return nil,"Six glyph slots required" end
    local ok,err=self:Validate(template);if not ok then return nil,err end
    return template
end
