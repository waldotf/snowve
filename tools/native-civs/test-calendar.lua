-- Runs actual staged UI code with engine doubles; no rendering/gameplay claim.
local release=os.getenv("NATIVE_CIVS_PACKAGE") or "tools/native-civs/local/release/Malros-Native-Civs-PR1.6/";
local function fixture()
    local env=setmetatable({}, {__index=_G});
    local function control()
        local c={hidden=true,callbacks={}};
        function c:SetHide(v) self.hidden=v; end;
        function c:SetDisabled(v) self.disabled=v; end;
        function c:RegisterCallback(k,v) self.callbacks[k]=v; end;
        function c:GetOffsetVal() return 0,0; end;
        function c:GetSizeY() return 100; end;
        function c:GetRatio() return 1; end;
        return setmetatable(c,{__index=function() return function() end; end});
    end
    env.Controls=setmetatable({}, {__index=function(t,k) local c=control();rawset(t,k,c);return c;end});
    env.Events=setmetatable({}, {__index=function(t,k)
        local event={handlers={},calls=0};
        function event.Add(f) event.handlers[#event.handlers+1]=f; end;
        function event.CallImmediate(...) event.calls=event.calls+1;for _,f in ipairs(event.handlers)do f(...);end;end;
        setmetatable(event,{__call=function(_,...)event.CallImmediate(...);end});rawset(t,k,event);return event;
    end});
    env.instances={};env.ContextPtr={hidden=true};
    function env.ContextPtr:BuildInstanceForControl(name,instance)
        setmetatable(instance,{__index=function(t,k)local c=control();rawset(t,k,c);return c;end});
        env.instances[#env.instances+1]=instance;
    end
    function env.ContextPtr:SetShowHideHandler(f)self.showhide=f;end;
    function env.ContextPtr:SetInputHandler(f)self.input=f;end;
    function env.ContextPtr:SetUpdate(f)self.update=f;end;
    function env.ContextPtr:SetHide(hidden)
        if self.hidden~=hidden then self.hidden=hidden;if self.showhide then self.showhide(hidden,false);end;end;
    end
    function env.ContextPtr:IsHidden()return self.hidden;end;
    env.iconCalls={};env.IconHookup=function(index,size,atlas,target)
        env.iconCalls[#env.iconCalls+1]={index=index,size=size,atlas=atlas,target=target};return true;
    end;
    env.CivIconHookup=function()end;
    env.include=function()end;
    env.Mouse={eLClick=1,eRClick=2,eLDblClick=3};env.KeyEvents={KeyDown=1};
    env.ButtonPopupTypes={BUTTONPOPUP_CHOOSE_MAYA_BONUS=17};
    local nextID=100;
    env.NotificationTypes=setmetatable({}, {__index=function(t,k)nextID=nextID+1;rawset(t,k,nextID);return nextID;end});
    env.GameInfoTypes=setmetatable({}, {__index=function(t,k)nextID=nextID+1;rawset(t,k,nextID);return nextID;end});
    env.GameInfo=setmetatable({}, {__index=function()return function()return function()return nil;end;end;end});
    env.pending=43;env.timer=0;env.packets={};
    env.Game={GetActivePlayer=function()return 1;end,GetGameTurn=function()return 42;end,
        GetNativeCivRulesVersion=function()return 1;end,GetNativeCreativeNotificationType=function()return -2016289436;end,
        GetNativeMinecraftState=function(owner,building)
            if building==env.GameInfoTypes.BUILDING_MINECRAFT_PENDING then return env.pending;end;
            if building==env.GameInfoTypes.BUILDING_MINECRAFT_BONUS then return 5;end;return 0;
        end};
    local city={IsOriginalCapital=function()return true;end,GetOriginalOwner=function()return 1;end};
    env.Players={[1]={GetID=function()return 1;end,IsHuman=function()return true;end,IsAlive=function()return true;end,
        IsTurnActive=function()return true;end,GetCivilizationType=function()return env.GameInfoTypes.CIVILIZATION_MINECRAFT;end,
        Cities=function()local used=false;return function()if not used then used=true;return city;end;end;end}};
    env.Locale={ConvertTextKey=function(key)return key;end};
    env.UI={RebroadcastNotifications=function()end,IsTouchScreenEnabled=function()return false;end,
        incTurnTimerSemaphore=function()env.timer=env.timer+1;end,decTurnTimerSemaphore=function()env.timer=env.timer-1;end,
        GetUnitPortraitIcon=function(unit)assert(unit~=1296257618);return 0,"UNIT_ATLAS";end};
    env.UIManager={GetScreenSizeVal=function()return 1200,900;end};
    env.Network={SendMayaBonusChoice=function(owner,packet)env.packets[#env.packets+1]={owner,packet};end};
    return env;
end
local function load(env,name)local f=assert(loadfile(release..name));setfenv(f,env);return f();end;

local panel=fixture();
load(panel,"UI/InGame/WorldView/NotificationPanel.lua");
panel.OnNotificationAdded(1,-2016289436,"Creative notice","Creative Mode",-1,42,1);
assert(not panel.Controls.MinecraftCreativeButton.hidden);
local icon=panel.iconCalls[#panel.iconCalls];
assert(icon.index==0 and icon.size==80 and icon.atlas=="MINECRAFT_ATLAS" and icon.target==panel.Controls.MinecraftCreativeIcon);
panel.OnNotificationAdded(2,panel.NotificationTypes.NOTIFICATION_MAYA_LONG_COUNT,"Maya notice","Maya",-1,42,1);
assert(not panel.Controls.FreeGreatPersonButton.hidden);
panel.RemoveNotificationID(1);
assert(panel.Controls.MinecraftCreativeButton.hidden and not panel.Controls.FreeGreatPersonButton.hidden);
panel.OnNotificationAdded(3,-2016289436+4294967296,"Creative notice","Creative Mode",-1,42,1);
assert(not panel.Controls.MinecraftCreativeButton.hidden);
panel.RemoveNotificationID(3);

local popup=fixture();
load(popup,"UI/Utilities/SkirmMinecraftCore.lua");
load(popup,"UI/InGame/SkirmMinecraftPopup.lua");
local function message(marker,turn,owner)
    popup.Events.SerialEventGameMessagePopup({Type=17,Data1=owner or 1,Data2=marker,Data3=turn or 42});
end
message(-1);assert(popup.ContextPtr.hidden); -- Genuine Maya popup belongs to Maya.
message(1296257618,41);assert(popup.ContextPtr.hidden); -- Stale turn.
message(1296257618,42,2);assert(popup.ContextPtr.hidden); -- Hotseat owner mismatch.
message(1296257618);assert(not popup.ContextPtr.hidden and popup.timer==1);
assert(popup.Events.SerialEventGameMessagePopupShown.calls==1);
assert(popup.Controls.ConfirmButton.disabled);
message(1296257618);assert(popup.Events.SerialEventGameMessagePopupShown.calls==1);
popup.instances[1].Button.callbacks[1]();
assert(not popup.Controls.ConfirmButton.disabled);
popup.Controls.ConfirmButton.callbacks[1]();
assert(#popup.packets==1 and popup.packets[1][2]==-1000000673);
assert(not popup.ContextPtr.hidden); -- Wait for synchronized confirmation.
popup.pending=0;popup.Events.SerialEventGameDataDirty();
assert(popup.ContextPtr.hidden and popup.timer==0);
assert(popup.Events.SerialEventGameMessagePopupProcessed.calls==1);
print("Calendar UI: Minecraft icon, Maya isolation, selection/OK, synchronized acknowledgement and timer balancing passed.");
