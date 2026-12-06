-- Capture actual addon widget declarations for geometry checks and an offline
-- render. This is not a replacement for an in-client ElvUI rendering test.
PANEL_WIDGETS={};UIParent.widgetID=0
local create=CreateFrame
local function record(object,kind,parent)
    object.widgetID=#PANEL_WIDGETS+1;object.widgetKind=kind;object.parent=parent
    PANEL_WIDGETS[#PANEL_WIDGETS+1]=object
    function object:SetPoint(...) self.point={...} end
    function object:GetPoint() if self.point then return unpack(self.point) end end
    function object:SetHeight(h) self.height=h end
    function object:SetWidth(w) self.width=w end
    function object:GetWidth() return self.width or 300 end
    function object:GetHeight() return self.height or 20 end
    function object:SetJustifyH(v) self.justify=v end
    function object:SetWordWrap(v) self.wrap=v end
    return object
end
CreateFrame=function(kind,name,parent,...)
    local f=record(create(kind,name,parent,...),kind,parent)
    f.visible=true
    local font=f.CreateFontString
    function f:CreateFontString(...)
        local r=record(font(self,...),"FontString",self)
        function r:SetFont(face,size,flags) self.font={face,size,flags} end
        function r:SetTextColor(...) self.color={...} end
        return r
    end
    function f:Enable() self.enabled=true end
    function f:Disable() self.enabled=false end
    function f:SetBackdropColor(...) self.background={...} end
    return f
end
local skins={}
function skins:HandleButton(b) b.skinHandled=true;b:SetTemplate("Default") end
local E=ElvUI[1]
function E:GetModule(name) if name=="Skins" then return skins end end

function CaptureAuditPanelWidgets()
    local out={};local f=ElvUI[1].GearLens.panel
    local function inside(w) while w do if w==f then return true end;w=w.parent end end
    local function array(t) if t then local r={};for i,v in ipairs(t) do r[i]=v end;return r end end
    for _,w in ipairs(PANEL_WIDGETS) do if inside(w) then
        local p
        if w.point then p={};for i,x in ipairs(w.point) do p[i]=type(x)=="table" and (x.widgetID or 0) or x end end
        out[#out+1]={id=w.widgetID,parent=w.parent and w.parent.widgetID or 0,kind=w.widgetKind,
            text=type(w.text)=="string" and w.text or nil,point=p,width=w.width,height=w.height,
            size=w.font and w.font[2] or 11,template=w.template,background=array(w.background),hidden=w.visible==false,
            color=array(w.color),skin=w.skinHandled,root=w==f}
    end end
    return out
end
