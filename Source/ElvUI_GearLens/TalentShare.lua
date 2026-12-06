local _,A=...
local T=A.Talents
local PREFIX="GLTAL1"
local function now() return GetTime and GetTime() or 0 end
local function clean(text) return (tostring(text or ""):gsub("[|%[%]%c]"," ")) end
T.shareCache={};T.sharePending={};T.shareQueue={};T.shareRates={}
function T:Share(template)
    local ok,err=self:Validate(template);if not ok then return nil,err end
    local data,reason=self:Encode(template);if not data then return nil,reason end
    local token=self:Checksum(data)
    local count=0;for _ in pairs(self.shareCache) do count=count+1 end
    if count>=20 then self.shareCache={} end
    self.shareCache[token]={data=data,time=now()}
    local text="[GLT:"..token.."] "..clean(template.name)
    if ChatFrame_OpenChat then ChatFrame_OpenChat(text) else return nil,"Chat editor unavailable; use full export" end
    return true,self:Text("A link a chatszerkesztőbe került. A címzett kérheti a teljes sablont, amíg online vagy.","Link inserted in the chat editor. Recipients can request the full template while you remain online.")
end
function T:RequestTemplate(token,sender)
    if not token or not token:match("^%x%x%x%x%x%x%x%x$") or not sender or #sender>80 or sender:find("[^%a\128-\255%-']") then return end
    local mine=self.shareCache[token]
    if mine and now()-mine.time<600 then
        local data=self:Decode(mine.data);if data then self:SelectTemplate(data);self:Open();return end
    end
    if not SendAddonMessage then self:Message("Template transport unavailable; ask for a full GLT1 export");return end
    if now()-(self.lastShareRequest or -100)<2 then return end
    self.lastShareRequest=now()
    local count=0;for _ in pairs(self.sharePending) do count=count+1 end
    if count>=4 then self:Message("Four template requests are already pending");return end
    self.sharePending[token]={sender=sender,time=now(),parts={}}
    if self.events then self.events:Show() end
    SendAddonMessage(PREFIX,"R:"..token,"WHISPER",sender)
    self:Message(self:Text("Sablon lekérése... Ha a küldő nem elérhető, kérj teljes GLT1 exportot.","Requesting template... If the sender is unavailable, ask for a full GLT1 export."))
end
function T:ReceiveTemplate(prefix,message,channel,sender)
    if prefix~=PREFIX or channel~="WHISPER" or type(message)~="string" or #message>255 or type(sender)~="string" then return end
    local token=message:match("^R:(%x%x%x%x%x%x%x%x)$")
    if token then
        local cached=self.shareCache[token]
        if not cached or now()-cached.time>=600 or now()-(self.shareRates[sender] or -100)<5 or #self.shareQueue>64 then return end
        self.shareRates[sender]=now()
        local rates=0;for _ in pairs(self.shareRates) do rates=rates+1 end
        if rates>64 then self.shareRates={[sender]=now()} end
        local size=180;local count=math.ceil(#cached.data/size)
        for i=1,count do self.shareQueue[#self.shareQueue+1]={sender=sender,data="D:"..token..":"..i..":"..count..":"..cached.data:sub((i-1)*size+1,i*size)} end
        if self.events then self.events:Show() end
        return
    end
    local id,index,count,part=message:match("^D:(%x%x%x%x%x%x%x%x):(%d+):(%d+):(.*)$")
    index=tonumber(index);count=tonumber(count)
    local request=id and self.sharePending[id]
    if not request or sender~=request.sender or now()-request.time>15 or not index or not count or count<1 or count>46 or index<1 or index>count or #part>180 then return end
    if request.count and request.count~=count then self.sharePending[id]=nil;return end
    request.count=count;request.parts[index]=part
    for i=1,count do if not request.parts[i] then return end end
    local payload=table.concat(request.parts);self.sharePending[id]=nil
    if self:Checksum(payload)~=id then self:Message("Template link checksum mismatch");return end
    local template,err=self:Decode(payload)
    if not template then self:Message(err);return end
    if not self:SelectTemplate(template) then return end;self:Open();self:Message(self:Text("Importált sablon; ellenőrizd, majd mentsd saját másolatként.","Imported template; review it, then save a personal copy."))
end
function T:ShareTick(elapsed)
    self.shareElapsed=(self.shareElapsed or 0)+elapsed
    if self.shareElapsed<.15 then return end
    self.shareElapsed=0
    for token,request in pairs(self.sharePending) do
        if now()-request.time>15 then self.sharePending[token]=nil;self:Message(self:Text("A küldő nem válaszolt. Teljes GLT1 exporttal is importálható a sablon.","The sender did not respond. A full GLT1 export can also be imported.")) end
    end
    if #self.shareQueue>0 and SendAddonMessage then
        local next=table.remove(self.shareQueue,1);SendAddonMessage(PREFIX,next.data,"WHISPER",next.sender)
    end
end
function T:InitializeShare()
    if ChatFrame_AddMessageEventFilter then
        local function filter(_,event,message,sender,...)
            if type(message)~="string" then return false end
            local safe=sender and sender:gsub("[|:]","") or ""
            local changed=message:gsub("%[GLT:(%x%x%x%x%x%x%x%x)%]",function(token)
                return "|cff76b8e7|Hgearlens:"..token..":"..safe.."|h[GearLens template]|h|r"
            end)
            return false,changed,sender,...
        end
        for _,event in ipairs({"CHAT_MSG_SAY","CHAT_MSG_YELL","CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER",
            "CHAT_MSG_GUILD","CHAT_MSG_OFFICER","CHAT_MSG_WHISPER","CHAT_MSG_WHISPER_INFORM","CHAT_MSG_CHANNEL"}) do ChatFrame_AddMessageEventFilter(event,filter) end
    end
    if SetItemRef then
        local previous=SetItemRef
        SetItemRef=function(link,...)
            local token,sender
            if type(link)=="string" then token,sender=link:match("^gearlens:(%x%x%x%x%x%x%x%x):(.+)$") end
            if token then T:RequestTemplate(token,sender);return end
            return previous(link,...)
        end
    end
end
