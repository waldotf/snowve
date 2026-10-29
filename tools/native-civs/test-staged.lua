-- Executes the actual staged Lua under Lua 5.1 with engine doubles.
-- This verifies fallback gating and the UI adapter, not Civ V or its network.
local release=os.getenv("NATIVE_CIVS_PACKAGE") or "tools/native-civs/local/release/Malros-Native-Civs-PR1.6/";
Game={GetNativeCivRulesVersion=function() return 1; end};
GameEvents=setmetatable({}, {__index=function() error("Legacy gameplay handler registered"); end});
for _,name in ipairs({"Paraguay","Bingus","Atlantis","Triumvirate","Tikal","Olmec","Oregon","Rlyeh","Pokemon","Wallachia","Minecraft"}) do
    assert(loadfile(release.."UI/InGame/Skirm"..name..".lua"))();
end

include=function() end;
local ids=0;
GameInfoTypes=setmetatable({}, {__index=function(t,k) ids=ids+1; rawset(t,k,ids); return ids; end});
GameInfo=setmetatable({}, {__index=function() return function() return function() return nil; end; end; end});
Game.GetGameTurn=function() return 42; end;
Game.GetActivePlayer=function() return 1; end;
local capital={IsOriginalCapital=function() return true; end,GetOriginalOwner=function() return 1; end};
local player={GetID=function() return 1; end,IsAlive=function() return true; end,IsHuman=function() return true; end,
    IsTurnActive=function() return true; end,GetCivilizationType=function() return GameInfoTypes.CIVILIZATION_MINECRAFT; end,
    Cities=function() local used=false; return function() if not used then used=true; return capital; end; end; end};
Game.GetNativeMinecraftState=function(owner,building)
    assert(owner==1);
    if building==GameInfoTypes.BUILDING_MINECRAFT_PENDING or building==GameInfoTypes.BUILDING_MINECRAFT_TURN then return 43; end;
    if building==GameInfoTypes.BUILDING_MINECRAFT_BONUS then return 5; end;
    return 0;
end;
Locale={ConvertTextKey=function(key) return key; end};
NotificationTypes={NOTIFICATION_GENERIC=1,NOTIFICATION_GREAT_PERSON_ACTIVE_PLAYER=2};
local packets={};
Network={SendMayaBonusChoice=function(owner,packet) packets[#packets+1]={owner,packet}; end,
    SendSellBuilding=function() error("Legacy sale transport used"); end};
assert(loadfile(release.."UI/Utilities/SkirmMinecraftCore.lua"))();
local M=SkirmMinecraft;
assert(M.IsPending(player));
assert(M.GetAmount(player,M.OPTIONS[1])==7);
assert(M.GetAmount(player,M.OPTIONS[7])==3);
assert(M.GetAmount(player,M.OPTIONS[8])==1);
assert(not M.SendChoice(player,M.OPTIONS[1],41));
assert(not M.SendChoice(player,M.OPTIONS[9],42));
assert(M.SendChoice(player,M.OPTIONS[1],42));
assert(#packets==1 and packets[1][1]==1 and packets[1][2]==-1000000673);

-- Qin retains cosmetic feedback while suppressing the duplicate Lua grant.
local granted,popups=0,0;
player.GetLeaderType=function() return 7; end;
player.ChangeJONSCulture=function(_,amount) granted=granted+amount; end;
Players={[1]=player};
GameInfo.Leader_Traits=function() local used=false; return function() if not used then used=true; return {LeaderType="LEADER_TEST"}; end; end; end;
GameInfoTypes.LEADER_TEST=7;
GameInfo.Units=function() local used=false; return function() if not used then used=true; return {ID=9,Combat=17}; end; end; end;
GameEvents={UnitPrekill={Add=function() end}};
Events={AddPopupTextEvent=function() popups=popups+1; end};
Vector2=function() end; ToHexFromGrid=function() end; HexToWorld=function() end;
assert(loadfile(release.."UI/InGame/SkirmQin.lua"))();
SkirmQinUnitPrekill(1,4,9,0,0,true,2);
assert(granted==0 and popups==1);
Game.GetNativeCivRulesVersion=nil;
SkirmQinUnitPrekill(1,4,9,0,0,true,2);
assert(granted==17 and popups==2);
print("Staged gameplay gates, Creative UI adapter and Qin grant separation passed.");
