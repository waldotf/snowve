-------------------------------------------------
-- Attacked marker on unit flags
--
-- Your own units that attacked this turn and can still move get crossed swords ([ICON_WAR]) at the lower left of
-- their unit flag, so a unit that still has moves after attacking (Blitz, moves after attack, ranged units) stands
-- out from the units that haven't attacked yet. Air units are left out (their flags sit in the city banner).
--
-- Lekmod puts the icon into the unit flag itself. Here the flag files (UnitFlagManager.lua/.xml) are left to EUI or
-- the base game, so this context draws its own world-anchored icons at the flag positions instead. It is loaded in
-- UI/InGame.xml after SelectedUnitContainer (where UnitFlagManager moves the selected unit's flag), so the icons draw
-- over every flag, the selected one too.
-- The offsets match the base game's flag layout (UnitFlagManager.lua: flag 64x64 centered on the anchor, z + 35;
-- garrison and city offsets); EUI places flags in cities a little differently.
-- Needs Unit:GetNumAttacksMadeThisTurn from the DLL; without it the context does nothing.
-- Display only: nothing is sent over the network.
-------------------------------------------------
include( "InstanceManager" );
include( "FLuaVector" );

local g_IconIM = InstanceManager:new( "AttackedIcon", "Anchor", Controls.IconContainer );
local g_Icons = {}; -- unitID -> instance, for the active player's units

local FLAG_Z = 35;                     -- flags float this high above the unit (CityWorldPositionOffset)
local ICON_OFFSET = { x = -13, y = 16 }; -- the icon's place on the flag, from the flag's center
local GARRISON_OFFSET = { x = -43, y = -39 };
local CITY_NON_GARRISON_OFFSET = { x = 45, y = -45 };

local function ShowsIcon( unit )
	return unit:GetNumAttacksMadeThisTurn() > 0 and unit:MovesLeft() > 0
		and unit:GetDomainType() ~= DomainTypes.DOMAIN_AIR and not unit:IsDead();
end

local function PlaceIcon( instance, unit )
	local plot = unit:GetPlot();
	local x, y = ICON_OFFSET.x, ICON_OFFSET.y;
	if unit:IsGarrisoned() then
		x, y = x + GARRISON_OFFSET.x, y + GARRISON_OFFSET.y;
	elseif plot ~= nil and plot:IsCity() then
		x, y = x + CITY_NON_GARRISON_OFFSET.x, y + CITY_NON_GARRISON_OFFSET.y;
	end
	instance.Icon:SetOffsetVal( x, y );
	local wx, wy, wz = GridToWorld( unit:GetX(), unit:GetY() );
	instance.Anchor:SetWorldPositionVal( wx, wy, wz + FLAG_Z );
end

local function Refresh()
	g_IconIM:ResetInstances();
	g_Icons = {};
	local player = Players[ Game.GetActivePlayer() ];
	if player == nil or player.Units == nil then
		return;
	end
	for unit in player:Units() do
		if unit.GetNumAttacksMadeThisTurn == nil then
			return; -- DLL without the method
		end
		if ShowsIcon( unit ) then
			local instance = g_IconIM:GetInstance();
			PlaceIcon( instance, unit );
			g_Icons[ unit:GetID() ] = instance;
		end
	end
end

Events.SerialEventUnitInfoDirty.Add( Refresh );
Events.ActivePlayerTurnStart.Add( Refresh );
Events.ActivePlayerTurnEnd.Add( Refresh );
Events.GameplaySetActivePlayer.Add( Refresh );
Events.SerialEventUnitDestroyed.Add( Refresh );
Events.UnitGarrison.Add( Refresh );
Events.SequenceGameInitComplete.Add( Refresh );

-- follow a marked unit while it walks (the flag follows the unit's model the same way)
Events.LocalMachineUnitPositionChanged.Add( function( playerID, unitID, unitPosition )
	local instance = g_Icons[ unitID ];
	if instance ~= nil and playerID == Game.GetActivePlayer() then
		instance.Anchor:SetWorldPositionVal( unitPosition.x, unitPosition.y, unitPosition.z + FLAG_Z );
	end
end );
-- the move ends on a new tile (garrison/city offsets): place it again
Events.SerialEventUnitMove.Add( function( playerID, unitID )
	if playerID == Game.GetActivePlayer() and g_Icons[ unitID ] ~= nil then
		Refresh();
	end
end );

-- hidden in the strategic view, like the flags
Events.StrategicViewStateChanged.Add( function( bStrategicView )
	Controls.IconContainer:SetHide( bStrategicView );
end );
