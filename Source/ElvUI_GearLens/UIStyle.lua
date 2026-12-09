local _,A=...
local E=ElvUI and ElvUI[1]
local fonts=setmetatable({},{__mode="k"})
A.uiColors={gold={215/255,181/255,109/255},blue={118/255,184/255,231/255},body={.9,.9,.9}}
function A:ColorText(role,value)
    return (role=="gold" and "|cffd7b56d" or "|cff76b8e7")..value.."|r"
end
-- Register native ElvUI templates/fonts so profile media updates reach widgets.
-- Only GearLens-owned controls are styled here.
function A:StyleFrame(frame)
    if frame.SetTemplate then frame:SetTemplate("Default") end
end
function A:StyleFont(label,size,role)
    role=role or (fonts[label] and fonts[label].role) or "body"
    fonts[label]={size=size or 11,role=role}
    local general=E and E.db and E.db.general
    local fontSize=math.max(8,(general and general.fontSize or 11)+(size or 11)-11)
    if label.FontTemplate then label:FontTemplate(nil,fontSize)
    elseif GameTooltipText then local face,_,flags=GameTooltipText:GetFont();label:SetFont(face,fontSize,flags) end
    local color=self.uiColors[role]
    if role=="body" then
        color=E and E.media and E.media.textcolor
        if not color and GameFontHighlight and GameFontHighlight.GetTextColor then color={GameFontHighlight:GetTextColor()} end
    end
    if label.SetTextColor then label:SetTextColor(unpack(color or self.uiColors.body)) end
end
function A:SetFontRole(label,role)
    self:StyleFont(label,fonts[label] and fonts[label].size or 11,role)
end
function A:AlignButtonLabel(label,button,height)
    if label.ClearAllPoints then label:ClearAllPoints() end
    label:SetPoint("LEFT",button,"LEFT",5,0)
    label:SetPoint("RIGHT",button,"RIGHT",-5,0)
    local L=_G["ElvUI_GearLens_DocumentationLocale"];if L then L:FitButton(button,label)end
    if label.SetHeight then label:SetHeight(height) end
    if label.SetJustifyV then label:SetJustifyV("MIDDLE") end
end
function A:FitWindow(frame,width,height)
    local w=UIParent.GetWidth and UIParent:GetWidth() or GetScreenWidth()
    local h=UIParent.GetHeight and UIParent:GetHeight() or (GetScreenHeight and GetScreenHeight() or 768)
    if frame.SetScale then frame:SetScale(math.min(1,math.max(1,w-24)/width,math.max(1,h-24)/height)) end
    if not frame.gearLensMoved then
        frame:ClearAllPoints();frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
    end
    frame:SetClampedToScreen(true)
end
function A:MarkSpecTab(button,active,selected)
    if not button.activeBorder then
        button.activeBorder={}
        for i=1,4 do
            local t=button:CreateTexture(nil,"OVERLAY");t:SetTexture(unpack(self.uiColors.gold))
            local edge=i==1 and "TOP" or i==2 and "BOTTOM" or i==3 and "LEFT" or "RIGHT"
            if i<3 then
                t:SetPoint(edge.."LEFT",button,edge.."LEFT",0,0);t:SetPoint(edge.."RIGHT",button,edge.."RIGHT",0,0);t:SetHeight(2)
            else
                t:SetPoint("TOP"..edge,button,"TOP"..edge,0,0);t:SetPoint("BOTTOM"..edge,button,"BOTTOM"..edge,0,0);t:SetWidth(2)
            end
            button.activeBorder[i]=t
        end
        local t=button:CreateTexture(nil,"OVERLAY");t:SetTexture(unpack(self.uiColors.blue));t:SetHeight(2)
        t:SetPoint("BOTTOMLEFT",button,"BOTTOMLEFT",4,4);t:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",-4,4);button.selectedLine=t
    end
    button.gearLensActive=active;button.gearLensSelected=selected
    for _,t in ipairs(button.activeBorder) do if active then t:Show() else t:Hide() end end
    if selected then button.selectedLine:Show() else button.selectedLine:Hide() end
    self:SetFontRole(button.label,selected and "blue" or "body")
end
if E and E.UpdateFontTemplates and hooksecurefunc then
    hooksecurefunc(E,"UpdateFontTemplates",function()
        for label,style in pairs(fonts) do A:StyleFont(label,style.size,style.role) end
        if A.LayoutAuditPanel and A.panel then A:LayoutAuditPanel();A:LayoutAuditWorkspace() end
    end)
end
function A:StyleButton(button)
    local skins=E and E.GetModule and E:GetModule("Skins",true)
    if skins and skins.HandleButton then skins:HandleButton(button)
    else self:StyleFrame(button) end
end
function A:StyleEditBox(box,viewport)
    local skins=E and E.GetModule and E:GetModule("Skins",true)
    if viewport then self:StyleFrame(viewport)
    elseif skins and skins.HandleEditBox then skins:HandleEditBox(box)
    else self:StyleFrame(box) end
    self:StyleFont(box)
    if self.StyleInput then self:StyleInput(box,viewport,viewport) end
end
function A:StyleScroll(scroll)
    local skins=E and E.GetModule and E:GetModule("Skins",true)
    local bar=scroll.ScrollBar or _G[(scroll:GetName() or "").."ScrollBar"]
    if bar and skins and skins.HandleScrollBar then skins:HandleScrollBar(bar) end
end
function A:MarkSelected(button,selected)
    local border=button.backdrop or button
    if not border.GetBackdropBorderColor then return end
    if not button.gearLensSelectionHook and hooksecurefunc then
        button.gearLensSelectionHook=true
        hooksecurefunc(border,"SetBackdropBorderColor",function(_,r,g,b,a)
            if button.gearLensSelected and not button.gearLensSelectionPaint then
                if r~=A.uiColors.blue[1] or g~=A.uiColors.blue[2] or b~=A.uiColors.blue[3] then button.gearLensRestBorder={r,g,b,a or 1} end
                A:MarkSelected(button,true)
            end
        end)
    end
    if selected and not button.gearLensSelected then button.gearLensRestBorder={border:GetBackdropBorderColor()} end
    button.gearLensSelected=selected;button.gearLensSelectionPaint=true
    if selected then border:SetBackdropBorderColor(unpack(self.uiColors.blue))
    elseif button.gearLensRestBorder and #button.gearLensRestBorder>=3 then border:SetBackdropBorderColor(unpack(button.gearLensRestBorder));button.gearLensRestBorder=nil end
    button.gearLensSelectionPaint=nil
end
function A:StyleTooltip(tip)
    local module=E and E.GetModule and E:GetModule("Tooltip",true)
    if module and module.db and module.SetStyle then module:SetStyle(tip)
    else self:StyleFrame(tip) end
end
