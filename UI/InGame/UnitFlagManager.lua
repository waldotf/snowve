-------------------------------------------------
-- Unit Flag Manager
--
-- Skirm: taken as is from Snowve (snowve-dev UI/UnitFlagManager.lua) for Movement Outlines, the flag rims colored by
-- what the active team's units can still do this turn, with the map options checkbox (UI/MiniMap/MiniMapPanel). The
-- notes below are Snowve's and the lines they mark keep their "Snowve" names, so the two copies diff cleanly. The one
-- change: the High Contrast Civ Colors recolor listens to skirm's LuaEvents.SkirmCivColorsChanged.
--
-- Snowve: city aircraft counts after planes moved in the fog, base game UI only.
-- The count of aircraft stationed in a city (the flag next to its banner) was only rebuilt when an aircraft moved,
-- was created or died in view, and it is hidden while the city is not visible. Planes that rebased into or out of a
-- city while it was in the fog left the count missing or stale. Now a city plot that comes into view is recounted,
-- and every city is recounted at the start of each turn and when the whole map's fog changes.
-- EUI draws aircraft differently and its copy is unchanged.
--
-- Snowve: Movement Outlines, both copies (EUI's is also in UI_bc1_xits): the flag rim of the active team's military
-- units shows what they can still do this turn: pale green full movement, pale red moved, pale purple attacked, grey no
-- moves left. One setting, UnitFlagRims in "Enhanced User Interface Options": EUI's Options > Interface where that EUI
-- has it (EUI.MovementOutlines), the map options checkbox otherwise. LuaEvents.EUI_MovementOutlinesChanged.
--
-- Snowve: EUI copy only (also in UI_bc1_xits): FinishMove and UpdateFlagType look the unit up again by ID
-- (SnowveLiveUnit) and skip one that is already gone. The engine can send a unit's embark, garrison or move event
-- after deleting it, and the unit saved in the flag then errored on its first call (Sentry SNOWVE-GR).
--
-- Snowve: EUI copy only: another team's flag is never shaded by its unit's moves, which showed whether an enemy
-- unit had moved. EUI dims only the active team on UnitShouldDimFlag, but CreateNewFlag shaded every flag by
-- CanMove (a reload mid-turn, a unit trained, bought or upgraded), and the turn-start refresh now unshades the rest.
-- The plain EUI build (UI_bc1, not xits) dims every team on UnitShouldDimFlag too; this file replaces it.
--
-- Snowve: LuaEvents.SnowveCivColorsChanged (High Contrast Civ Colors map option, UI/SnowveCivColors.lua; in skirm
-- LuaEvents.SkirmCivColorsChanged, UI/InGame/SkirmCivColors.lua) recolors
-- every flag at once in both copies; new flags read the new colors anyway.
--
-- This file holds two copies, because Snowve's package beats EUI's and this file replaces EUI's UnitFlagManager.lua:
--   1. without EUI, or EUI without its UnitFlagManager folder: the base game's (BNW)
--      Assets/DLC/Expansion2/UI/InGame/UnitFlagManager.lua, then return;
--   2. with EUI's UnitFlagManager folder: EUI's UnitFlagManager/UnitFlagManager.lua (UI_bc1_xits).
-- Both copies are unchanged except for the lines marked "Snowve" (and the base one sits inside the "if not EUI or ..." block).
-- The .xml is not overridden, so each copy is paired with its own UnitFlagManager.xml.
-- EUI is modular and players remove folders from it (No Quitters' EUI 1.28g setup deletes UnitFlagManager).
-- Then EUI is loaded but this file is paired with the base game's .xml, so the copy is picked by a control only EUI's .xml has (Controls.AirbaseFlags), not by EUI alone.
-- 9.2.0 went by EUI alone, and EUI's copy on the base .xml drew no unit flags at all.
-- If EUI or the base game change their UnitFlagManager.lua, re-copy it here and redo the marked lines.
-------------------------------------------------
include( "EUI_utilities" )

if not EUI or not Controls.AirbaseFlags then
-- ======== 1. base game (BNW) InGame/UnitFlagManager.lua ========
-- UnitFlagManager
-------------------------------------------------
include( "IconSupport" );
include( "InstanceManager" );
local g_MilitaryManager = InstanceManager:new( "NewUnitFlag", "Anchor", Controls.MilitaryFlags );
local g_CivilianManager = InstanceManager:new( "NewUnitFlag", "Anchor", Controls.CivilianFlags );
local g_AirCraftManager = InstanceManager:new( "NewUnitFlag", "Anchor", Controls.AirCraftFlags );

local g_MasterList = {};
local g_LastPlayerID;
local g_LastUnitID;
local g_PrintDebug = false;
local g_GarrisonedUnitFlagsInStrategicView = true;

local BlackFog = 0; -- invisible
local GreyFog  = 1; -- once seen
local WhiteFog = 2; -- eyes on
local g_DimAlpha = 0.45;
local g_DimAirAlpha = 0.6;

-- Snowve: the flag's alpha: dimmed when out of moves, except a selected flag (the base game's rule).
local function SnowveFlagShade( flag )
    if( flag.m_IsDimmed and not flag.m_OverrideDimmedFlag ) then
        return g_DimAlpha;
    end
    return 1.0;
end

-- Snowve: Movement Outlines setting. Unset: on with an EUI that has the option (EUI.MovementOutlines), off otherwise.
local function SnowveRimsSetting()
    local v = Modding.OpenUserData( "Enhanced User Interface Options", 1 ).GetValue( "UnitFlagRims" );
    return v == 1 or ( v == nil and EUI ~= nil and EUI.MovementOutlines == true );
end
local g_SnowveRimsEnabled = SnowveRimsSetting();

-- Snowve: rim colors for the active team's units by what they can still do this turn (see the file header).
local SNOWVE_RIM_FULL     = Vector4( 0.70, 1.00, 0.70, 1 ); -- full movement: pale green
local SNOWVE_RIM_MOVED    = Vector4( 1.00, 0.65, 0.65, 1 ); -- moved, has moves left: pale red
local SNOWVE_RIM_ATTACKED = Vector4( 0.82, 0.68, 1.00, 1 ); -- attacked, has moves left: pale purple
local SNOWVE_RIM_SPENT    = Vector4( 0.55, 0.55, 0.55, 1 ); -- no moves left

-- Snowve: missiles (air, no melee strength) are not civilians.
local function SnowveIsCivilian( pUnit )
    return not pUnit:IsCombatUnit() and not pUnit:IsRanged() and pUnit:GetDomainType() ~= DomainTypes.DOMAIN_AIR;
end

-- Snowve: the rim color and a key for it, or nil to keep the civ color.
local function SnowveRimColor( pUnit )
    if( not g_SnowveRimsEnabled or pUnit == nil or pUnit:IsDead() or pUnit:GetTeam() ~= Game.GetActiveTeam()
        or SnowveIsCivilian( pUnit ) ) then
        return nil;
    elseif( pUnit:MovesLeft() <= 0 ) then
        return SNOWVE_RIM_SPENT, "spent";
    elseif( pUnit.GetNumAttacksMadeThisTurn ~= nil and pUnit:GetNumAttacksMadeThisTurn() > 0 ) then
        return SNOWVE_RIM_ATTACKED, "attacked";
    elseif( pUnit:MovesLeft() >= pUnit:MaxMoves() ) then
        return SNOWVE_RIM_FULL, "full";
    end
    return SNOWVE_RIM_MOVED, "moved";
end

local GarrisonOffset = Vector2( -43, -39 );
local GarrisonOtherOffset = Vector2( -55, -34 );
local CityNonGarrisonOffset = Vector2( 45, -45 );
local CivilianOffset = Vector2( 0, -25 );

local g_AirFlagNormalOffset = -24;
local g_AirFlagHealthOffset = -19;

local g_CityFlags = {};
local g_CityFlagPlots = {};
local g_SelectedContainer = ContextPtr:LookUpControl( "../SelectedUnitContainer" );
local g_SelectedFlag = nil;
local CityWorldPositionOffset = { x = 0, y = 0, z = 35 };

local g_UnitFlagClass = 
{
    ------------------------------------------------------------------
    -- default values
    ------------------------------------------------------------------
    m_Instance = {},
    
    m_FlagType = 0,
    m_UnitType = 0,
    m_IsSelected = false,
    m_IsCurrentlyVisible = true,
    m_IsInvisible = false,
    m_IsGarrisoned = false,
    m_IsDimmed = false,
    m_IsForceHide = false,
    m_OverrideDimedFlag = false,
    m_HasCivilianSelectFlag = false,
    m_Health   = 1,
    
    m_Player   = -1,
    m_PlayerID = -1,
    m_CivID    = -1,
    m_UnitID   = -1,
    
    m_IsAirCraft = false,
    m_IsTrade = false,
    m_IsCivilian = false,
    m_CargoControls = nil,
    m_CarrierFlag = nil,
    m_CityFlag    = nil,
    m_CargoIsActive = false,
    
    m_Escort = nil;


    ------------------------------------------------------------------
    -- constructor
    ------------------------------------------------------------------
    new = function( self, playerID, unitID, fogState, invisible )
        local o = {};
        setmetatable( o, self );
        self.__index = self;
        o.m_Instance = {};
        
        if( playerID ~= -1 )
        then
			local pUnit = Players[ playerID ]:GetUnitByID( unitID );
			
		    if( pUnit:IsCombatUnit() and not pUnit:IsEmbarked()) then
                o.m_InstanceManager = g_MilitaryManager;
            else
                if( pUnit:GetDomainType() == DomainTypes.DOMAIN_AIR ) then
                    o.m_InstanceManager = g_AirCraftManager;
                    o.m_IsAirCraft = true;
                else
                    o.m_InstanceManager = g_CivilianManager;
                end
            end

            o.m_Instance = o.m_InstanceManager:GetInstance();
            o:Initialize( playerID, unitID, fogState, invisible );
           
            ---------------------------------------------------------
            -- Can carry units
            if( pUnit:CargoSpace() > 0 ) then
            
                --print( "unit has cargo space, building air button" );
                o.m_CargoControls = {};
                ContextPtr:BuildInstanceForControl( "AirButton", o.m_CargoControls, o.m_Instance.AirAnchor );
                o.m_CargoControls.PullDown:RegisterSelectionCallback( UnitFlagClicked );
                o.m_CargoControls.PullDown:ReprocessAnchoring();
               -- print( "creation cargo" );
                o:UpdateCargo();
            end

            ---------------------------------------------------------
            -- build the table for this player and store the flag
            local playerTable = g_MasterList[ playerID ];
            if playerTable == nil 
            then
                playerTable = {};
                g_MasterList[ playerID ] = playerTable
            end
            g_MasterList[ playerID ][ unitID ] = o;
            
            -- If the unit is cargo, link to the carrier, if it is already created.  If not, the carrier will create the link
            if (pUnit:IsCargo() and o.m_CarrierFlag == nil) then
				local pCarrier = pUnit:GetTransportUnit();
				if (pCarrier ~= nil) then
    				local pCarrierFlag = g_MasterList[ pCarrier:GetOwner() ][ pCarrier:GetID() ];
    				-- Check to see if it is there, it is possible it has yet to be created
    				if (pCarrierFlag ~= nil) then
    					o.m_CarrierFlag = pCarrierFlag;
    					pCarrierFlag:UpdateCargo();
    				end
    			end
    		end            
	        
			-- Threatening? (Disabled)
			--if (pUnit:IsThreateningAnyMinorCiv()) then
				--OnMarkThreateningEvent( playerID, unitID, true )
			--else
	            --o:SetFlash( false );
			--end
        end
        
        return o;
    end,
     
    
        
    ------------------------------------------------------------------
    -- constructor
    ------------------------------------------------------------------
    Initialize = function( o, playerID, unitID, fogState, invisible )
        o.m_Player = Players[ playerID ];
        o.m_PlayerID = playerID;
        o.m_UnitID = unitID;
        
        if( g_PrintDebug ) then print( string.format( "Creating UnitFlag for: Player[%i] Unit[%i]", playerID, unitID ) ); end
        
		local pUnit = Players[ playerID ]:GetUnitByID( unitID );
        if( pUnit == nil )
        then
            print( string.format( "Unit not found for UnitFlag: Player[%i] Unit[%i]", playerID, unitID ) );
            return nil;
        end
     
		o.m_IsTrade = pUnit:IsTrade();
        o.m_IsCivilian = not pUnit:IsCombatUnit() or pUnit:IsEmbarked();
        o.m_IsInvisible = invisible;
        
        -- Technically, we should get a UnitGarrisoned event after the creation event if
        -- the unit is garrisoned.  So IsGarrisoned should always be false at creation.
        -- In the interest of preserving behavior I'm allowing m_IsGarrisoned to be set
        -- using IsGarrisoned() on creation.  However, in the strategic view this causes
        -- a visibility error in some odd cases so there it always starts as false.
        if( InStrategicView() )
        then
			o.m_IsGarrisoned = false;
		else
			o.m_IsGarrisoned = pUnit:IsGarrisoned();
		end
      
        ---------------------------------------------------------
        -- Hook up the button
        local pPlayer = Players[Game.GetActivePlayer()];
        local active_team = pPlayer:GetTeam();
        local team = o.m_Player:GetTeam();
        			
		if (o.m_Player:IsHuman()) then
            o.m_Instance.NormalButton:SetVoid1( playerID );
            o.m_Instance.NormalButton:SetVoid2( unitID );
            o.m_Instance.NormalButton:RegisterCallback( Mouse.eLClick, UnitFlagClicked );
            o.m_Instance.NormalButton:RegisterCallback( Mouse.eMouseEnter, UnitFlagEnter );
            o.m_Instance.NormalButton:RegisterCallback( Mouse.eMouseExit, UnitFlagExit );
            
            o.m_Instance.HealthBarButton:SetVoid1( playerID );
            o.m_Instance.HealthBarButton:SetVoid2( unitID );
            o.m_Instance.HealthBarButton:RegisterCallback( Mouse.eLClick, UnitFlagClicked );
            o.m_Instance.HealthBarButton:RegisterCallback( Mouse.eMouseEnter, UnitFlagEnter );
            o.m_Instance.HealthBarButton:RegisterCallback( Mouse.eMouseExit, UnitFlagExit );
		end            		
		
        if( active_team == team ) then
            o.m_Instance.NormalButton:SetDisabled( false );
            o.m_Instance.NormalButton:SetConsumeMouseOver( true );

            o.m_Instance.HealthBarButton:SetDisabled( false );
            o.m_Instance.HealthBarButton:SetConsumeMouseOver( true );
            
		    local pPlot = pUnit:GetPlot();
		    if( pPlot:IsCity() ) then
			    o.m_CityFlag = UpdateCityCargo( pPlot );
		    end

        else
            o.m_Instance.NormalButton:SetDisabled( true );
            o.m_Instance.NormalButton:SetConsumeMouseOver( false );
            o.m_Instance.NormalButton:RegisterCallback( Mouse.eMouseEnter, function() 
				local pMouseOverUnit = Players[ playerID ]:GetUnitByID( unitID );
				if (pMouseOverUnit ~= nil) then
					Game.MouseoverUnit(pMouseOverUnit,true);
				end
				end);
            o.m_Instance.NormalButton:RegisterCallback( Mouse.eMouseExit, function() 
				local pMouseOverUnit = Players[ playerID ]:GetUnitByID( unitID );
				if (pMouseOverUnit ~= nil) then
					Game.MouseoverUnit(pMouseOverUnit,false);
				end
				end);
            o.m_Instance.HealthBarButton:SetDisabled( true );
            o.m_Instance.HealthBarButton:SetConsumeMouseOver( false );
        end


        ---------------------------------------------------------
        -- update all the info
        o:UpdateName();
        o:SetUnitColor();
        o:SetUnitType();
        o:UpdateFlagType();
        o:UpdateHealth();
        o:UpdateSelected();
        o:SetFogState( fogState );
        o:UpdateFlagOffset();
        o:UpdateVisibility();
    
    
        ---------------------------------------------------------
        -- Set the world position
        local worldPosX, worldPosY, worldPosZ = GridToWorld( pUnit:GetX(), pUnit:GetY() );
        worldPosZ = worldPosZ + 35;               
        
        o:UnitMove( worldPosX, worldPosY, worldPosZ );
        
    end,
        
       
    
    ------------------------------------------------------------------
    ------------------------------------------------------------------
    destroy = function( self )
        if( self.m_InstanceManager ~= nil )
        then
            -- tell our escort we're dead
            if( self.m_Escort ~= nil ) then
                self.m_Escort.m_IsForceHide = false;
                self.m_Escort:UpdateVisibility();
                self.m_Escort:SetEscort( nil );
            end
			self:SetEscort( nil );
            
            if( self.m_CargoControls ~= nil ) then
                self.m_Instance.AirAnchor:DestroyAllChildren();
                self.m_CargoIsActive = false;
                self.m_CargoControls = nil;
            end
           
            self:UpdateSelected( false );
                        
            if( self.m_CarrierFlag ~= nil ) then
    		    self.m_CarrierFlag:UpdateCargo();
		    end
		    
            if( self.m_CityFlag ~= nil ) then
		        UpdateCityCargo( g_CityFlagPlots[ self.m_CityFlag ] );
		    end
		    
            self.m_InstanceManager:ReleaseInstance( self.m_Instance );
            g_MasterList[ self.m_PlayerID ][ self.m_UnitID ] = nil;
        end
    end,
    


    ------------------------------------------------------------------
    ------------------------------------------------------------------
    SetUnitColor = function( self )
        local iconColor, flagColor = self.m_Player:GetPlayerColors();
        
        if( self.m_Player:IsMinorCiv() )
        then
            flagColor, iconColor = iconColor, flagColor;
        end

        self.m_Instance.FlagBase:SetColor( flagColor );
        self.m_Instance.UnitIcon:SetColor( iconColor );
        self.m_Instance.FlagBaseOutline:SetColor( iconColor );
        self.m_SnowveRimKey = "civ"; -- Snowve
        self:SnowveUpdateRim(); -- Snowve

    end,

    ------------------------------------------------------------------
    -- Snowve: the rim shows the unit's state for the active team (SnowveRimColor), the civ color otherwise.
    ------------------------------------------------------------------
    SnowveUpdateRim = function( self )
        local rim, key = SnowveRimColor( self.m_Player:GetUnitByID( self.m_UnitID ) );
        if( rim == nil ) then
            key = "civ";
        end
        if( key == self.m_SnowveRimKey ) then
            return;
        end
        self.m_SnowveRimKey = key;
        if( rim == nil ) then
            local iconColor, flagColor = self.m_Player:GetPlayerColors();
            if( self.m_Player:IsMinorCiv() ) then
                iconColor = flagColor;
            end
            rim = iconColor;
        end
        self.m_Instance.FlagBaseOutline:SetColor( rim );
    end,



    ------------------------------------------------------------------
    ------------------------------------------------------------------
    SetUnitType = function( self )
            
        local unit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if unit == nil then
			return;
		end
				
		local thisUnitInfo = GameInfo.Units[unit:GetUnitType()];
		 
 		local textureOffset, textureSheet = IconLookup( thisUnitInfo.UnitFlagIconOffset, 32, thisUnitInfo.UnitFlagAtlas );				
		self.m_Instance.UnitIcon:SetTexture( textureSheet );
		self.m_Instance.UnitIconShadow:SetTexture( textureSheet );
		self.m_Instance.UnitIcon:SetTextureOffset( textureOffset );
		self.m_Instance.UnitIconShadow:SetTextureOffset( textureOffset );

    end,



    ------------------------------------------------------------------
    ------------------------------------------------------------------
    SetFogState = function( self, fogState )
        if( fogState ~= WhiteFog ) then
            self:SetHide( true );
        else
            self:SetHide( false );
        end
        
        self.m_FogState = fogState;
    end,
    
    ------------------------------------------------------------------
    ------------------------------------------------------------------
    SetHide = function( self, bHide )
		self.m_IsCurrentlyVisible = not bHide;
		self:UpdateVisibility();
    end,
    
    ------------------------------------------------------------
    ------------------------------------------------------------
    UpdateVisibility = function( self )
		local bVisible = self.m_IsCurrentlyVisible and not self.m_IsInvisible and not self.m_IsForceHide;
    	if InStrategicView() then
    		local bShowInStrategicView = bVisible and g_GarrisonedUnitFlagsInStrategicView and self.m_IsGarrisoned;
    		self.m_Instance.Anchor:SetHide(not bShowInStrategicView);
    	else
    		self.m_Instance.Anchor:SetHide(not bVisible);
    		-- Set the escorted unit too.
    		-- Do not change this in relation to the 'invisible' flag, that is a state of only that unit.  i.e. A sub does not hide the escorted unit
    		if( self.m_Escort ~= nil ) then
				local bEscortVisible = self.m_IsCurrentlyVisible and not self.m_IsForceHide;
        		self.m_Escort.m_Instance.Anchor:SetHide(not bEscortVisible);
        	end
        	if( self.m_CargoControls ~= nil and bVisible) then
        		self:UpdateCargo();
    		end
    	end
    end,
    
    ------------------------------------------------------------
    ------------------------------------------------------------
    GarrisonComplete = function( self, bGarrisoned )    
		self.m_IsGarrisoned = bGarrisoned;
		self:UpdateVisibility();
		self:UpdateFlagOffset();
    end,
 
    ------------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateHealth = function( self )
    
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if pUnit == nil then
			return;
		end	
			
        local healthPercent = math.max( math.min( pUnit:GetCurrHitPoints() / pUnit:GetMaxHitPoints(), 1 ), 0 );
        if( g_PrintDebug ) then print( "Setting health: " .. tostring( healthPercent ) .. " " .. tostring( self.m_PlayerID ) .. " " .. tostring( self.m_UnitID ) ); end
    
        -- going to damaged state
        if( healthPercent < 1 )
        then
            -- show the bar and the button anim
            self.m_Instance.HealthBarBG:SetHide( false );
            self.m_Instance.HealthBar:SetHide( false );
            self.m_Instance.HealthBarButton:SetHide( false );
            
            if( self.m_CargoControls ~= nil ) then
                self.m_CargoControls.PullDown:SetOffsetX( g_AirFlagHealthOffset );
            end
        
            -- hide the normal button
            self.m_Instance.NormalButton:SetHide( true );
            
            -- handle the selection indicator    
            if( self.m_IsSelected )
            then
                self.m_Instance.NormalSelect:SetHide( true );
                self.m_Instance.HealthBarSelect:SetHide( false );
            end
                    
            if( healthPercent > 0.66 )
            then
                self.m_Instance.HealthBar:SetFGColor( Vector4( 0, 1, 0, 1 ) );
            elseif( healthPercent > 0.33 )
            then
                self.m_Instance.HealthBar:SetFGColor( Vector4( 1, 1, 0, 1 ) );
            else
                self.m_Instance.HealthBar:SetFGColor( Vector4( 1, 0, 0, 1 ) );
            end
            
        --------------------------------------------------------------------    
        -- going to full health
        else
            self.m_Instance.HealthBar:SetFGColor( Vector4( 0, 1, 0, 1 ) );
            
            -- hide the bar and the button anim
            self.m_Instance.HealthBarBG:SetHide( true );
            self.m_Instance.HealthBar:SetHide( true );
            self.m_Instance.HealthBarButton:SetHide( true );
            if( self.m_CargoControls ~= nil ) then
                self.m_CargoControls.PullDown:SetOffsetX( g_AirFlagNormalOffset );
            end
        
            -- show the normal button
            self.m_Instance.NormalButton:SetHide( false );
        
            -- handle the selection indicator    
            if( self.m_IsSelected )
            then
                self.m_Instance.NormalSelect:SetHide( false );
                self.m_Instance.HealthBarSelect:SetHide( true );
            end
        end
        
        self.m_Instance.HealthBar:SetPercent( healthPercent );
        self.m_Health = healthPercent;
    end,
   
    
    

    ------------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateSelected = function( self, isSelected )
        self.m_IsSelected = isSelected; --self.m_Unit:IsSelected();
        if( g_PrintDebug ) then print( "Setting selected: " .. tostring( self.m_IsSelected ) .. " " .. tostring( self.m_PlayerID ) .. " " .. tostring( self.m_UnitID ) ); end
        
        if( self.m_Health >= 1 )
        then
            self.m_Instance.NormalSelect:SetHide( not self.m_IsSelected );
            self.m_Instance.HealthBarSelect:SetHide( true );
        else
            self.m_Instance.HealthBarSelect:SetHide( not self.m_IsSelected );
            self.m_Instance.NormalSelect:SetHide( true );
        end
        
        if( self.m_IsSelected ) then
            self.m_Instance.Anchor:ChangeParent( g_SelectedContainer );
            g_SelectedFlag = self;
        else
            
            if( self.m_IsAirCraft ) then
                self.m_Instance.Anchor:ChangeParent( Controls.AirCraftFlags );
            elseif( self.m_IsCivilian ) then
                self.m_Instance.Anchor:ChangeParent( Controls.CivilianFlags );
            elseif( self.m_IsGarrisoned ) then
                self.m_Instance.Anchor:ChangeParent( Controls.GarrisonFlags );
            else
                self.m_Instance.Anchor:ChangeParent( Controls.MilitaryFlags );
            end
            
        end
        
        self:OverrideDimmedFlag( self.m_IsSelected );
        
    end,
    
    
    ------------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateFlagType = function ( self )
    
        local textureName;
        local maskName;
        
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if pUnit == nil then
			return;
		end	
		
		if self.m_IsGarrisoned and not pUnit:IsGarrisoned() then
			self.m_IsGarrisoned = false;
			if InStrategicView() then
				self.m_Instance.Anchor:SetHide(true);
			end
		end
			
        if( pUnit:IsEmbarked() ) then 
            textureName = "UnitFlagEmbark.dds";
            maskName = "UnitFlagEmbarkMask.dds";
            self.m_Instance.UnitIconShadow:SetOffsetVal( -1, -2 );
        elseif( pUnit:IsGarrisoned() ) then
            textureName = "UnitFlagBase.dds";
            maskName = "UnitFlagMask.dds";
            self.m_Instance.UnitIconShadow:SetOffsetVal( -1, 1 );
        elseif( pUnit:GetFortifyTurns() > 0 ) then
            --[[
            if( pUnit:isRanged() )
            then
                -- need art for this
                textureName = "UnitFlagRanged.dds";
                maskName = "UnitFlagRangedMask.dds";
                self.m_Instance.UnitIconShadow:SetOffsetVal( 0, 0 );
            else
            --]]
                textureName = "UnitFlagFortify.dds";
                maskName = "UnitFlagFortifyMask.dds";
                self.m_Instance.UnitIconShadow:SetOffsetVal( -1, 0 );
            --end

        elseif( self.m_IsTrade ) then
            textureName = "UnitFlagTrade.dds";
            maskName = "UnitFlagTradeMask.dds";
            self.m_Instance.UnitIconShadow:SetOffsetVal( -1, 0 );

            
        elseif( not self.m_IsCivilian ) then
            textureName = "UnitFlagBase.dds";
            maskName = "UnitFlagMask.dds";
            self.m_Instance.UnitIconShadow:SetOffsetVal( -1, 0 );
        else
            textureName = "UnitFlagCiv.dds";
            maskName = "UnitFlagCivMask.dds";
            self.m_Instance.UnitIconShadow:SetOffsetVal( -1, -3 );
        end
        
        self.m_Instance.UnitIconShadow:ReprocessAnchoring();
        
        
        self.m_Instance.FlagShadow:SetTexture( textureName );
        self.m_Instance.FlagBase:SetTexture( textureName );
        self.m_Instance.FlagBaseOutline:SetTexture( textureName );
        self.m_Instance.NormalSelect:SetTexture( textureName );
        self.m_Instance.HealthBarSelect:SetTexture( textureName );
        self.m_Instance.LightEffect:SetTexture( textureName );
        self.m_Instance.HealthBarBG:SetTexture( textureName );
        self.m_Instance.NormalAlphaAnim:SetTexture( textureName );
        self.m_Instance.HealthBarAlphaAnim:SetTexture( textureName );
        
        self.m_Instance.NormalScrollAnim:SetMask( maskName );
        self.m_Instance.HealthBarScrollAnim:SetMask( maskName );
    end,


    ------------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateName = function ( self )
            
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if pUnit == nil then
			return;
		end	

        local pPlayer = Players[Game.GetActivePlayer()];
        local active_team = pPlayer:GetTeam();
        local team = self.m_Player:GetTeam();

		local unitNameString;
		if(pUnit:HasName()) then
			local desc = Locale.ConvertTextKey("TXT_KEY_PLOTROLL_UNIT_DESCRIPTION_CIV",  self.m_Player:GetCivilizationAdjectiveKey(), pUnit:GetNameKey());
			unitNameString = string.format("%s[NEWLINE](%s)", Locale.Lookup(pUnit:GetNameNoDesc()), desc);
		else
			unitNameString = Locale.ConvertTextKey("TXT_KEY_PLOTROLL_UNIT_DESCRIPTION_CIV",  self.m_Player:GetCivilizationAdjectiveKey(), pUnit:GetNameKey());
		end

        if( active_team == team ) then
            local string;
            if(PreGame.IsMultiplayerGame() and self.m_Player:IsHuman()) then
                string = Locale.ConvertTextKey("TXT_KEY_MULTIPLAYER_UNIT_TT", self.m_Player:GetNickName(), self.m_Player:GetCivilizationAdjectiveKey(), pUnit:GetNameKey() );
			else
				string = unitNameString; 
            end
            
            local eReligion = pUnit:GetReligion();
			if (eReligion > ReligionTypes.RELIGION_PANTHEON) then
				string = string .. " - " .. Locale.Lookup(Game.GetReligionName(eReligion));
			end
			
			if( playerID == Game.GetActivePlayer() ) then
                string = string .. Locale.ConvertTextKey( "TXT_KEY_UPANEL_CLICK_TO_SELECT" );
			end
			self.m_Instance.UnitIcon:SetToolTipString( string );
        else
            if(PreGame.IsMultiplayerGame() and self.m_Player:IsHuman()) then
				self.m_Instance.UnitIcon:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_MULTIPLAYER_UNIT_TT", self.m_Player:GetNickName(), self.m_Player:GetCivilizationAdjectiveKey(), pUnit:GetNameKey()));
			else
				self.m_Instance.UnitIcon:SetToolTipString(unitNameString); 
            end
        end
		
    end,


    ------------------------------------------------------------------
    ------------------------------------------------------------------
    CheckEscort = function( self )
        --if( nil == nil ) then return; end
        
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if pUnit == nil then
			return;
		end
		
		if (pUnit:GetDomainType() == DomainTypes.DOMAIN_AIR) then
			if (pUnit:IsImmobile()) then
		        if( g_PrintDebug ) then print( string.format( "Immobile air unit... not checking for escort!") ); end
		        
				return;
			end
		end
			
        local plot = pUnit:GetPlot();
        if( plot == nil )
        then 
            return
        end
        
        local escortUnit = nil;
        
        -- check current hex for other units
        if( plot:GetNumUnits() > 1 )
        then
            for i = 0, plot:GetNumUnits() - 1, 1
            do
		        if( g_PrintDebug ) then print( string.format( "Determining Escort for: Player[%i] Unit[%i] - %i", self.m_PlayerID, self.m_UnitID, i ) ); end
				
                local test = plot:GetUnit( i );
                if( test ~= nil and test:GetID() ~= self.m_UnitID and not test:IsGarrisoned() and not test:IsDead() and not test:IsDelayedDeath() )
                then
					escortUnit = test;
					break;
                end
            end
        
        end
        
       
        -- we have a new escort
        if( escortUnit ~= nil )
        then
            local playerTable = g_MasterList[ escortUnit:GetOwner() ];
            if( playerTable == nil )
            then
                if( g_PrintDebug ) then print( "Escort Unit found, but no flag built yet" ); end
                return;
            end
            
            local escortFlag = playerTable[ escortUnit:GetID() ];
            if( escortFlag == nil )
            then
                if( g_PrintDebug ) then print( "Escort Unit found, but no flag built yet" ); end
                return;
            end
            
            -- we had an old escort 
            if( self.m_Escort ~= nil and escortFlag ~= self.m_Escort )
            then
                if( g_PrintDebug ) then print( "informing old escort of our new plans " ); end
                self.m_Escort.m_IsForceHide = false;
                self.m_Escort:UpdateVisibility();
                self.m_Escort:SetEscort( nil );
            end
            
            if( g_PrintDebug ) then print( "Setting Escort to " .. tostring(escortFlag.m_PlayerID) .. " " .. tostring(escortFlag.m_UnitID)); end
            
            self:SetEscort( escortFlag );
            escortFlag:SetEscort( self );
         
        -- we do not have a new escort, but we had an old one
        elseif ( self.m_Escort ~= nil )
        then
            if( g_PrintDebug ) then print( "Clearing Both Escorts: " .. " " .. tostring( self.m_PlayerID ) .. " " .. tostring( self.m_UnitID ) ); end
            self.m_Escort.m_IsForceHide = false;
			self.m_Escort:UpdateVisibility();
            self.m_Escort:SetEscort( nil );
            self:SetEscort( nil );
        end   
    end,
   
    
    
    ------------------------------------------------------------------
    -- used by CheckEscort to maintain the Other Unit
    ------------------------------------------------------------------
    SetEscort = function( self, newEscort )
        
        if( newEscort ~= self.m_Escort ) then
			-- Not the same escort?  Break any link the escort has to us now.
			-- This keeps it clean and simple and prevents issues when there are 2+ units in a hex
			-- which can happen, before a forced stack move.
			if ( self.m_Escort and self.m_Escort.m_Escort == self ) then
				-- I don't want this to be recursive, so manually disconnect.
				self.m_Escort.m_Escort = nil;
		        self.m_Escort:UpdateFlagOffset();
			end
        end
       
        self.m_Escort = newEscort;
            
        self:UpdateFlagOffset()
    end,
    
    
    -----------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateCargo = function( self )
        
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if( pUnit == nil or pUnit:CargoSpace() <= 0 ) then
            return;
        end
        
        if( self.m_CargoControls == nil )  then
            print( "bad cargo controls... ? ? ?" );
            return;
        end
        
        
        if( not pUnit:HasCargo() ) then
            self.m_CargoControls.PullDown:SetHide( true );
        else
            self.m_CargoControls.PullDown:SetHide( false );
            self.m_CargoControls.PullDown:ClearEntries();
            
            if( self.m_Instance.HealthBar:IsHidden() == false ) then
                self.m_CargoControls.PullDown:SetOffsetX( g_AirFlagHealthOffset );
            else
                self.m_CargoControls.PullDown:SetOffsetX( g_AirFlagNormalOffset );
            end
            local cargoCount = 0;
            
            -----------------------------------------------
            -- button for the carrier
            controlTable = {};
            self.m_CargoControls.PullDown:BuildEntry( "UnitInstance", controlTable );
            controlTable.Button:SetText( pUnit:GetName() );
            controlTable.Button:SetVoids( self.m_playerID, self.m_UnitID );
            if( pUnit:MovesLeft() > 0 ) then
                controlTable.Button:SetAlpha( 1.0 );
            else
                controlTable.Button:SetAlpha( 0.6 );
            end

            self.m_CargoIsActive = false;
            local pPlot = pUnit:GetPlot();
            local numUnits = pPlot:GetNumUnits();
            for i = 0, numUnits - 1 do
            
                local pPlotUnit = pPlot:GetUnit( i );
                if( pPlotUnit:IsCargo() and pPlotUnit:GetTransportUnit():GetID() == self.m_UnitID ) then
                
                    -- we're carrying
                    controlTable = {};
                    self.m_CargoControls.PullDown:BuildEntry( "UnitInstance", controlTable );
                    
                    controlTable.Button:SetText( pPlotUnit:GetName() );
                    controlTable.Button:SetVoids( self.m_playerID, pPlotUnit:GetID() );
                    
                    if( pPlotUnit:MovesLeft() > 0 ) then
                        self.m_CargoIsActive = true;
                        controlTable.Button:SetAlpha( 1.0 );
                    else
                        controlTable.Button:SetAlpha( 0.6 );
                    end
                    cargoCount = cargoCount + 1;
                    -- Make sure the cargo flag has a link back to us
    				local pCargoFlag = g_MasterList[ pPlotUnit:GetOwner() ][ pPlotUnit:GetID() ];
    				-- Check to see if it is there, it is possible it has yet to be created
    				if (pCargoFlag ~= nil) then
    					pCargoFlag.m_CarrierFlag = self;
    				end                    
                end
            end
            
            self.m_CargoControls.Count:SetText( cargoCount );
            self.m_CargoControls.PullDown:LocalizeAndSetToolTip( "TXT_KEY_STATIONED_AIRCRAFT", cargoCount );
            self.m_CargoControls.PullDown:CalculateInternals();
            
            if( self.m_CargoIsActive == false ) then
                self.m_CargoControls.PullDown:GetButton():SetAlpha( g_DimAirAlpha );
            end
        end
    end,



    -----------------------------------------------------------------
    ------------------------------------------------------------------
    SetFlash = function( self, bFlashOn )
        self.m_Instance.UnitIconAnim:SetToBeginning();
        
        if( bFlashOn ) then
            self.m_Instance.UnitIconAnim:Play();
        end
        
    end,
    
    
    -----------------------------------------------------------------
    ------------------------------------------------------------------
    SetDim = function( self, bDim )
		self.m_IsDimmed = bDim;
        self:UpdateDimmedState();
        
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if( pUnit:IsCargo() and self.m_CarrierFlag ~= nil ) then
		    self.m_CarrierFlag:UpdateCargo();
	    elseif( self.m_CargoControls ~= nil ) then
	        self:UpdateCargo();
        end
        
        if( self.m_CityFlag ~= nil ) then
            UpdateCityCargo( pUnit:GetPlot() );
        end
    end,
   
    
    -----------------------------------------------------------------
    ------------------------------------------------------------------
    OverrideDimmedFlag = function( self, bOverride )
		self.m_OverrideDimmedFlag = bOverride;
        self:UpdateDimmedState();
    end,
    
    
    -----------------------------------------------------------------
    ------------------------------------------------------------------
    UpdateDimmedState = function( self )
		self:SnowveUpdateRim(); -- Snowve
		local shadeAlpha = SnowveFlagShade( self ); -- Snowve: was g_DimAlpha when dimmed and not overridden
		if( shadeAlpha < 1.0 ) then
            self.m_Instance.Anchor:SetAlpha( shadeAlpha );
            self.m_Instance.HealthBar:SetAlpha( 1.0 / shadeAlpha ); -- Health bar doesn't get dimmed (Hacky I know)
            
            if( self.m_CargoControls ~= nil ) then
                if( self.m_CargoIsActive ) then
                    self.m_CargoControls.PullDown:GetButton():SetAlpha( 1.0 / shadeAlpha ); -- active cargo doesn't get dimmed (Hacky I know)
                    self.m_CargoControls.Count:SetAlpha( 1.0 / shadeAlpha );
                else
                    self.m_CargoControls.PullDown:GetButton():SetAlpha( 1.0 );
                    self.m_CargoControls.Count:SetAlpha( 1.0 );
                end
            end
        else
            self.m_Instance.Anchor:SetAlpha( 1.0 );
            self.m_Instance.HealthBar:SetAlpha( 1.0 );
            
            if( self.m_CargoControls ~= nil ) then
                if( self.m_CargoIsActive ) then
                    self.m_CargoControls.PullDown:GetButton():SetAlpha( 1.0 );
                else
                    self.m_CargoControls.PullDown:GetButton():SetAlpha( g_DimAirAlpha );
                end
            end
        end
    end,


    -----------------------------------------------------------------
    ------------------------------------------------------------------
    UnitMove = function( self, posX, posY, posZ )
    
        self:CheckEscort();
        self:UpdateFlagOffset();
           
        ------------------------
        if( g_PrintDebug ) then print( "Setting flag position" ); end
        self.m_Instance.Anchor:SetWorldPositionVal( posX, posY, posZ );
        
        if( self.m_HasCivilianSelectFlag )
        then
            if( g_PrintDebug ) then print( "Updating select flag pos" ); end
            --g_CivilianSelectFlag.m_Instance.Anchor:SetWorldPositionVal( posX, posY, posZ );
        end
        
    end,



    ------------------------------------------------------------------
    ------------------------------------------------------------------
	UpdateFlagOffset = function( self )
	
		local pUnit = Players[ self.m_PlayerID ]:GetUnitByID( self.m_UnitID );
        if pUnit == nil then
			return;
		end	

        local plot = pUnit:GetPlot();
        
        if plot == nil then
			return;
        end
        
        local offset = Vector2( 0, 0 );
        	            
        if pUnit:IsGarrisoned() then
            if( Game.GetActiveTeam() == Players[ self.m_PlayerID ]:GetTeam() ) then
				offset = GarrisonOffset;
			else
				offset = GarrisonOtherOffset;
            end 
            
            -- When garrisoned, we want to line up the icon with the city banner.  Some units sit at different heights, so repostion the icon world position to match the city banner
        	local worldPos = Vector4( GridToWorld( pUnit:GetX(), pUnit:GetY() ) );
        	self.m_Instance.Anchor:SetWorldPosition( VecAdd( worldPos, CityWorldPositionOffset ) );
            
        elseif plot:IsCity() then
            offset = CityNonGarrisonOffset;
        end

        if( self.m_CarrierFlag ~= nil ) then
            offset = VecAdd( offset, CivilianOffset );
            
        -- if we're a civilian and there's someone else with us            
        elseif( self.m_IsCivilian and self.m_Escort ~= nil ) then
            if( not self.m_Escort.m_IsCivilian or -- if they are also a civilian try to only offset one of us
                self.m_UnitID < self.m_Escort.m_UnitID ) then
                offset = VecAdd( offset, CivilianOffset );
            end
        end
        
        -- set the ui offset
        self.m_Instance.FlagShadow:SetOffset( offset );
    end,
}

--g_CivilianSelectFlag = g_UnitFlagClass:new( -1 );
--ContextPtr:BuildInstance( "NewUnitFlag", g_CivilianSelectFlag.m_Instance );
--g_CivilianSelectFlag.m_Instance.Anchor:SetHide( true );

-------------------------------------------------
-- On Unit Created
-------------------------------------------------
function OnUnitCreated( playerID, unitID, hexVec, unitType, cultureType, civID, primaryColor, secondaryColor, unitFlagIndex, fogState, selected, military, notInvisible )
    if( Players[ playerID ] == nil or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    -- support for debug panel
    g_LastPlayerID = playerID;
    g_LastUnitID   = unitID;
    
    if( g_PrintDebug ) then print( "  Unit Created: " .. tostring( playerID ) .. " " .. tostring( unitID ) .. " " .. fogState ); end
    
    g_UnitFlagClass:new( playerID, unitID, fogState, not notInvisible );
end
Events.SerialEventUnitCreated.Add( OnUnitCreated );



-------------------------------------------------
-- On Unit Position Changed
-- sent by the engine while it walks a unit around
-------------------------------------------------
function OnUnitPositionChanged( playerID, unitID, unitPosition )
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() )
        --Players[ playerID ]:GetUnitByID( unitID ) == nil or
        --Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    if( g_MasterList[ playerID ] == nil or
        g_MasterList[ playerID ][ unitID ] == nil ) 
    then
        --print( string.format( "Unit not found for OnUnitMove: Player[%i] Unit[%i]", playerID, unitID ) );
    else                
		local pUnit = Players[ playerID ]:GetUnitByID( unitID );
		if (pUnit ~= nil and pUnit:IsGarrisoned() ) then			
            -- When garrisoned, we want to line up the icon with the city banner.  
            -- Some units sit at different heights, so repostion the icon world position to match the city banner
        	local worldPosX, worldPosY, worldPosZ = GridToWorld( pUnit:GetX(), pUnit:GetY() );
        	unitPosition.z = worldPosZ;
        end
        
        local position = VecAdd( unitPosition, CityWorldPositionOffset );
                	
        g_MasterList[ playerID ][ unitID ]:UnitMove( position.x, position.y, position.z );
    end
end
Events.LocalMachineUnitPositionChanged.Add( OnUnitPositionChanged );



--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
function OnFlagTypeChange( playerID, unitID )
        
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    if( g_MasterList[ playerID ] == nil or
        g_MasterList[ playerID ][ unitID ] == nil ) 
    then
        --print( string.format( "Unit not found for OnFlagTypeChange: Player[%i] Unit[%i]", playerID, unitID ) );
    else
        local unit = g_MasterList[ playerID ][ unitID ];
        unit:UpdateFlagType();
        unit:UpdateFlagOffset();
    end
end
Events.UnitActionChanged.Add( OnFlagTypeChange );
Events.UnitGarrison.Add( OnFlagTypeChange );
Events.UnitEmbark.Add( OnFlagTypeChange );


-------------------------------------------------
-- nukes teleport instead of moving
-------------------------------------------------
function OnUnitTeleported( i, j, playerID, unitID )
    -- spoof out the move queue changed logic.
    OnUnitMoveQueueChanged( playerID, unitID, false );
end
Events.SerialEventUnitTeleportedToHex.Add( OnUnitTeleported );
	
	
-------------------------------------------------
-- On Unit Move Queue Changed
-------------------------------------------------
function OnUnitMoveQueueChanged( playerID, unitID, bRemainingMoves )

	if( not bRemainingMoves )then

		local thisUnit = Players[ playerID ]:GetUnitByID( unitID );
		if( thisUnit ~= nil and g_MasterList[ playerID ] ~= nil ) then

			local flag = g_MasterList[ playerID ][ unitID ];
			
			if( flag ~= nil ) then

   				flag:GarrisonComplete( thisUnit:IsGarrisoned() );

    			if( flag.m_CarrierFlag ~= nil ) then
    			    flag.m_CarrierFlag:UpdateCargo();
    		    end

    			if( thisUnit:IsCargo() ) then
    				flag.m_CarrierFlag = g_MasterList[ playerID ][ thisUnit:GetTransportUnit():GetID() ];
    			    
    			    if( flag.m_CarrierFlag ~= nil ) then
        			    flag.m_CarrierFlag:UpdateCargo();
    			    end
    		    else
    		        flag.m_CarrierFlag = nil;
    		    end


    		    local pPlot = thisUnit:GetPlot();
    			if( flag.m_CityFlag ~= nil ) then
    				UpdateCityCargo( g_CityFlagPlots[ flag.m_CityFlag ] );
    			    flag.m_CityFlag = nil;
    			end

    		    if( pPlot:IsCity() ) then
    			    flag.m_CityFlag = UpdateCityCargo( pPlot );
    			end

    		    flag:UpdateFlagOffset();
    		end
		end
	end
end
Events.UnitMoveQueueChanged.Add( OnUnitMoveQueueChanged );


-------------------------------------------------
-------------------------------------------------
function UpdateCityCargo( pPlot )
    --if( not pPlot:IsCity() ) then
        --return;
    --end
    
    local cargoCount = 0;
    local numUnits = pPlot:GetNumUnits();
    
    -- count the air units
    for i = 0, numUnits - 1 do
        local pPlotUnit = pPlot:GetUnit( i );
        if( pPlotUnit:GetDomainType() == DomainTypes.DOMAIN_AIR ) then
            cargoCount = cargoCount + 1;
        end
    end
    
    local cityFlagInstance = g_CityFlags[ pPlot:GetX() .. " " .. pPlot:GetY() ];
    if( cargoCount > 0 and pPlot:IsCity() ) then
        if( cityFlagInstance == nil ) then
            cityFlagInstance = {};
            ContextPtr:BuildInstanceForControl( "CityFlag", cityFlagInstance, Controls.CityContainer );
            cityFlagInstance.PullDown:RegisterSelectionCallback( UnitFlagClicked );
            g_CityFlags[ pPlot:GetX() .. " " .. pPlot:GetY() ] = cityFlagInstance;
            g_CityFlagPlots[ cityFlagInstance ] = pPlot;
        		        
        	local worldPos = Vector4( GridToWorld( pPlot:GetX(), pPlot:GetY() ) );
        	cityFlagInstance.Anchor:SetWorldPosition( VecAdd( worldPos, CityWorldPositionOffset ) );
	    end

        cityFlagInstance.PullDown:ClearEntries();
        
        -- actually add the air units
        for i = 0, numUnits - 1 do
            local pPlotUnit = pPlot:GetUnit( i );
            if( pPlotUnit:GetDomainType() == DomainTypes.DOMAIN_AIR ) then
            
                controlTable = {};
                cityFlagInstance.PullDown:BuildEntry( "UnitInstance", controlTable );
                
               -- 
				local unitName = pPlotUnit:GetName();
               
				local bw, bh = controlTable.Button:GetSizeVal();
                controlTable.Button:SetText(unitName);
                local tw, th = controlTable.Button:GetTextControl():GetSizeVal();
                
                local newWidth = math.max(150, tw+50);
                
                controlTable.Button:SetSizeVal(newWidth,bh);
                controlTable.Button:SetText(unitName);
              
                controlTable.Button:ReprocessAnchoring();
                controlTable.Button:SetVoids( pPlotUnit:GetOwner(), pPlotUnit:GetID() );
                
                if( pPlotUnit:MovesLeft() > 0 ) then
                    controlTable.Button:SetAlpha( 1.0 );
                else
                    controlTable.Button:SetAlpha( 0.6 );
                end
            end
        end
    
        cityFlagInstance.Count:SetText( cargoCount );
        cityFlagInstance.PullDown:LocalizeAndSetToolTip( "TXT_KEY_STATIONED_AIRCRAFT", cargoCount );
        cityFlagInstance.PullDown:CalculateInternals();
        cityFlagInstance.PullDown:SetHide( false );
        
        return cityFlagInstance;
    else
        if( cityFlagInstance ~= nil ) then
			cityFlagInstance.PullDown:SetHide( true );
        end
    end
end 


-------------------------------------------------
-------------------------------------------------
function OnCityCreated( hexPos, playerID, cityID, cultureType, eraType, continent, populationSize, size, fowState )
    local gridPosX, gridPosY = ToGridFromHex( hexPos.x, hexPos.y );
    --print( "gridPosX, gridPosY: "..tostring(gridPosX)..","..tostring(gridPosY) );
    local pCityFlag = UpdateCityCargo( Map.GetPlot( gridPosX, gridPosY ) );
    
    -- Set the visibility
    if (pCityFlag ~= nil) then
		local bInvisible = fowState ~= WhiteFog;
		
		pCityFlag.Anchor:SetHide( bInvisible );
   	end
    
end
Events.SerialEventCityCreated.Add( OnCityCreated );


-------------------------------------------------
-- On Unit Garrison
-------------------------------------------------
function OnUnitGarrison( playerID, unitID, bGarrisoned )
	if not UnitMoving(playerID, unitID) and g_MasterList[ playerID ] ~= nil then
		local flag = g_MasterList[ playerID ][ unitID ];
		if flag ~= nil then
			flag:GarrisonComplete(bGarrisoned);
		end
	end
end
Events.UnitGarrison.Add( OnUnitGarrison );


-------------------------------------------------
-- On Unit Destroyed
-------------------------------------------------
function OnUnitVisibility( playerID, unitID, visible, checkFlag, blendTime )
	if checkFlag then
		if( g_MasterList[ playerID ] ~= nil and
			g_MasterList[ playerID ][ unitID ] ~= nil ) then
	        
			local flag = g_MasterList[ playerID ][ unitID ];
			flag.m_IsInvisible = not visible;
			flag:UpdateVisibility();
		end
	end
end
Events.UnitVisibilityChanged.Add( OnUnitVisibility );


-------------------------------------------------
-- On Unit Destroyed
-------------------------------------------------
function OnUnitDestroyed( playerID, unitID )
    if( g_MasterList[ playerID ] == nil or
        g_MasterList[ playerID ][ unitID ] == nil ) 
    then
        --print( string.format( "Unit not found for OnUnitDestroyed: Player[%i] Unit[%i]", playerID, unitID ) );
    else
        g_MasterList[ playerID ][ unitID ]:destroy();
    end
end
Events.SerialEventUnitDestroyed.Add( OnUnitDestroyed );


-------------------------------------------------
-- On Flag Clicked
-------------------------------------------------
function UnitFlagClicked( playerID, unitID )
    Events.SerialEventUnitFlagSelected( playerID, unitID );
end


function UnitFlagEnter( playerID, unitID )
    if( g_MasterList[ playerID ] ~= nil and
        g_MasterList[ playerID ][ unitID ] ~= nil ) then
        
        g_MasterList[ playerID ][ unitID ]:OverrideDimmedFlag( true );
    end
end

function UnitFlagExit( playerID, unitID )
    if( g_MasterList[ playerID ] ~= nil and
        g_MasterList[ playerID ][ unitID ] ~= nil ) then
        
        local flag = g_MasterList[ playerID ][ unitID ];
        flag:OverrideDimmedFlag( flag.m_IsSelected );
    end
end



-------------------------------------------------
-------------------------------------------------
function OnUnitSelect( playerID, unitID, i, j, k, isSelected )

    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    if( g_MasterList[ playerID ] == nil or
        g_MasterList[ playerID ][ unitID ] == nil ) 
    then
        print( string.format( "Unit not found for OnUnitSelect: Player[%i] Unit[%i]", playerID, unitID ) );
    else
        g_MasterList[ playerID ][ unitID ]:UpdateSelected( isSelected );
    end
end
Events.UnitSelectionChanged.Add( OnUnitSelect );



--------------------------------------------------------------------------------
-- Unit SetDamage was called - we only enter this function if the amount of damage actually changed
--------------------------------------------------------------------------------
function OnUnitSetDamage( playerID, unitID, iDamage, iPreviousDamage )
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    if( g_MasterList[ playerID ] == nil or
        g_MasterList[ playerID ][ unitID ] == nil ) 
    then
        --print( "Unit not found for OnUnitSetDamage: Player[" .. tostring( playerID ) .. "] Unit[" .. tostring( unitID ) .. "]" );
    else
        g_MasterList[ playerID ][ unitID ]:UpdateHealth();
    end
end
Events.SerialEventUnitSetDamage.Add( OnUnitSetDamage );

--------------------------------------------------------------------------------
-- A unit has changed its name, update the tool tip string
--------------------------------------------------------------------------------
function OnUnitNameChanged( playerID, unitID )
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end
    
    if( g_MasterList[ playerID ] ~= nil ) then
		local pFlag = g_MasterList[ playerID ][ unitID ];
		if (pFlag ~= nil) then
			pFlag:UpdateName();
		end
    end
end
Events.UnitNameChanged.Add( OnUnitNameChanged );


------------------------------------------------------------
-- this goes off when a hex is seen or unseen
------------------------------------------------------------
function OnHexFogEvent( hexPos, fogState, bWholeMap )
    if( bWholeMap ) 
    then
        for playerID,playerTable in pairs( g_MasterList ) 
        do
            for unitID,flag in pairs( playerTable ) 
            do
                flag:SetFogState( fogState );
            end
        end

		-- Do the city flags
		local bInvisible = fogState ~= WhiteFog;
		-- Snowve: recount the aircraft of every city before showing the flags (see SnowveRefreshAllCityCargo)
		if( not bInvisible ) then
			SnowveRefreshAllCityCargo();
		end
		for cityIndex, pCityFlag in pairs(g_CityFlags) do
			pCityFlag.Anchor:SetHide( bInvisible );
		end
    else
        local gridVecX, gridVecY = ToGridFromHex( hexPos.x, hexPos.y );
        local plot = Map.GetPlot( gridVecX, gridVecY );
        
        if( plot ~= nil ) then
            -- Snowve: a city coming into view gets its aircraft recounted; planes that arrived or left
            -- while the city was in the fog never triggered UpdateCityCargo
            if( fogState == WhiteFog and plot:IsCity() ) then
                local pCargoFlag = UpdateCityCargo( plot );
                if( pCargoFlag ~= nil ) then
                    -- the fog event says the plot is in view, whatever IsVisible reports at this moment
                    pCargoFlag.PullDown:SetHide( false );
                end
            end

            local unitCount = plot:GetNumLayerUnits();	-- Get all layers, so we update the trade units as well
            
            for i = 0, unitCount - 1, 1
            do
                local unit = plot:GetLayerUnit( i );	-- Get all layers, so we update the trade units as well
                if( unit ~= nil ) 
                then
                    local owner, unitID = unit:GetOwner(), unit:GetID();
                    if( g_MasterList[ owner ] ~= nil and
                        g_MasterList[ owner ][ unitID ] ~= nil )
                    then
                        --print( " FOG OF WAR'd!! " .. owner .. " " .. unitID .. " " .. fogState );
                        g_MasterList[ owner ][ unitID ]:SetFogState( fogState );
                    end
                end
            end
            
            -- Do city flag
			local bInvisible = fogState ~= WhiteFog;
			for cityIndex, pCityFlag in pairs( g_CityFlags )
			do				
				-- The flag doesn't seem to store its plot, so we have to search using the instance to plot map.
				local pCityFlagPlot = g_CityFlagPlots[ pCityFlag ];
				if (pCityFlagPlot == plot ) then
					pCityFlag.Anchor:SetHide( bInvisible );
					break;
				end				
			end
        end
    end
end
Events.HexFOWStateChanged.Add( OnHexFogEvent );


------------------------------------------------------------
-- Snowve: recount the stationed aircraft of every city.
-- The count was only rebuilt when an aircraft moved, was created or died in view, so planes that
-- rebased into (or out of) a city while it was in the fog left a missing or stale count until
-- another plane moved there in view. Runs at the start of every turn and when the whole map's fog changes.
------------------------------------------------------------
function SnowveRefreshAllCityCargo()
    local iActiveTeam = Game.GetActiveTeam();
    for iPlayer = 0, GameDefines.MAX_PLAYERS - 1 do
        local pPlayer = Players[ iPlayer ];
        if( pPlayer ~= nil and pPlayer:IsAlive() ) then
            for pCity in pPlayer:Cities() do
                local pPlot = pCity:Plot();
                local pCityFlag = UpdateCityCargo( pPlot );
                if( pCityFlag ~= nil ) then
                    pCityFlag.Anchor:SetHide( not pPlot:IsVisible( iActiveTeam, true ) );
                end
            end
        end
    end
end
Events.ActivePlayerTurnStart.Add( SnowveRefreshAllCityCargo );




--------------------------------------------------------------------------------
-- Update the name of all unit flags.
--------------------------------------------------------------------------------
function UpdateAllFlagNames()
        for playerID,playerTable in pairs( g_MasterList ) do
            for unitID,flag in pairs( playerTable ) do
                flag:UpdateName( fogState );
            end
        end
end
-- We have to update all flags because we don't know which player was updated (disconnected/reconnected/etc).
Events.MultiplayerGamePlayerUpdated.Add(UpdateAllFlagNames);


------------------------------------------------------------
-- this goes off when a unit moves into or out of the fog
------------------------------------------------------------
function OnUnitFogEvent( playerID, unitID, fogState )
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end

    playerTable = g_MasterList[ playerID ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ unitID ];
        if( flag ~= nil ) 
        then
            flag:SetFogState( fogState );
        end
    end
end
Events.UnitStateChangeDetected.Add( OnUnitFogEvent );



------------------------------------------------------------
-- this goes off when gameplay decides a unit's flag should be dimmed or not
------------------------------------------------------------
function OnDimEvent( playerID, unitID, bDim )
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end

    playerTable = g_MasterList[ playerID ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ unitID ];
        if( flag ~= nil ) 
        then
        	local active_team = Players[Game.GetActivePlayer()]:GetTeam();
        	local team = Players[playerID]:GetTeam();
        	
        	if( active_team == team )
        	then
                --print( "  Unit dim: " .. tostring( playerID ) .. " " .. tostring( unitID ) .. " " .. iDim );
                flag:SetDim( bDim  );
        	end
        end
    end
end
Events.UnitShouldDimFlag.Add( OnDimEvent );

------------------------------------------------------------
-- Snowve: rims and shade again for every flag: the active team's show their state, a team that stopped being the
-- active one (hot seat) gets its civ color back. SnowveUpdateRim only touches a rim whose state changed.
------------------------------------------------------------
function SnowveRefreshAttackedShade()
    for playerID, playerTable in pairs( g_MasterList ) do
        for _, flag in pairs( playerTable ) do
            flag:UpdateDimmedState();
        end
    end
end
Events.ActivePlayerTurnStart.Add( SnowveRefreshAttackedShade );
Events.SerialEventUnitInfoDirty.Add( SnowveRefreshAttackedShade );
LuaEvents.EUI_MovementOutlinesChanged.Add( function( bEnabled ) -- Snowve: Movement Outlines option
    g_SnowveRimsEnabled = bEnabled;
    SnowveRefreshAttackedShade();
end );
LuaEvents.SkirmCivColorsChanged.Add( function() -- Snowve: High Contrast Civ Colors option
    for playerID, playerTable in pairs( g_MasterList ) do
        for _, flag in pairs( playerTable ) do
            flag:SetUnitColor();
        end
    end
end );



------------------------------------------------------------
-- this goes off when gameplay decides a unit is threatening and wants it marked
------------------------------------------------------------
function OnMarkThreateningEvent( playerID, unitID, bMark )
	
	--print("Marking Unit as Threatening: " .. tostring(playerID) .. ", " .. tostring(unitID) .. ", " .. tostring(bMark));
	
    if( Players[ playerID ] == nil or
		not Players[ playerID ]:IsAlive() or
        Players[ playerID ]:GetUnitByID( unitID ) == nil or
        Players[ playerID ]:GetUnitByID( unitID ):IsDead() )
    then
        return;
    end

    playerTable = g_MasterList[ playerID ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ unitID ];
        if( flag ~= nil ) 
        then
            --print( "  Unit mark threatening: " .. tostring( playerID ) .. " " .. tostring( unitID ) .. " " .. tostring(bMark) );
            flag:SetFlash(bMark);
        end
    end
end
Events.UnitMarkThreatening.Add( OnMarkThreateningEvent );










-- -------------------------------------------------------
-- temp to make updating units easier
-- -------------------------------------------------------
g_LastPlayerID = 0;
g_LastUnitID   = 0;



------------------------------------------------------------
-- scan for all cities when we are loaded
-- this keeps the banners from disappearing on hotload
------------------------------------------------------------
if( ContextPtr:IsHotLoad() )
then
    local i = 0;
    local player = Players[i];
    while player ~= nil 
    do
        if( player:IsAlive() )
        then
            for unit in player:Units() do
                local plot = Map.GetPlot( unit:GetX(), unit:GetY() );
                if( plot ~= nil ) then
                    if( plot:IsVisible( Game.GetActiveTeam() ) ) then
                        OnUnitCreated( player:GetID(), unit:GetID(), 0, 0, 0, 0, 0, 0, 0, WhiteFog, 0, 0, true );
                    end
                end
            end
        end

        i = i + 1;
        player = Players[i];
    end
end

------------------------------------------------------------
------------------------------------------------------------
function OnStrategicViewStateChanged( bStrategicView, bCityBanners )
	g_GarrisonedUnitFlagsInStrategicView = bStrategicView and bCityBanners;
	for playerID,playerTable in pairs( g_MasterList ) 
	do
		for unitID,flag in pairs( playerTable ) 
		do
			flag:UpdateVisibility();
		end
	end
end
Events.StrategicViewStateChanged.Add(OnStrategicViewStateChanged);


------------------------------------------------------------
------------------------------------------------------------
function OnCityDestroyed( hexPos, playerID, cityID )
    local pPlot = Map.GetPlot( ToGridFromHex( hexPos.x, hexPos.y ) );
    if( pPlot ~= nil ) then
        local count = pPlot:GetNumUnits();
        for i = 0, count - 1 do
            local pUnit = pPlot:GetUnit( i );
            if( pUnit ~= nil ) then
                local playerTable = g_MasterList[ pUnit:GetOwner() ];
                if( playerTable ~= nil ) then
                    local pFlag = playerTable[ pUnit:GetID() ];
                    if( pFlag ~= nil ) then
                        pFlag:UpdateFlagOffset();
                    end
                end
            end
        end
        
        UpdateCityCargo( pPlot );
    end
end
Events.SerialEventCityDestroyed.Add(OnCityDestroyed);
Events.SerialEventCityCaptured.Add(OnCityDestroyed);


------------------------------------------------------------
------------------------------------------------------------
function OnCombatBegin( m_AttackerPlayer,
                        m_AttackerUnitID,
                        m_AttackerUnitDamage,
                        m_AttackerFinalUnitDamage,
                        m_AttackerMaxHitPoints,
                        m_DefenderPlayer,
                        m_DefenderUnitID,
                        m_DefenderUnitDamage,
                        m_DefenderFinalUnitDamage,
                        m_DefenderMaxHitPoints, 
                        m_bContinuation )
                        
    local playerTable = g_MasterList[ m_AttackerPlayer ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ m_AttackerUnitID ];
        if( flag ~= nil ) 
        then
			flag.m_IsForceHide = true;
            flag:UpdateVisibility();
            if( flag.m_Escort ~= nil ) then
                flag.m_Escort.m_IsForceHide = true;
                flag.m_Escort:UpdateVisibility();
            end
        end
    end
    
	playerTable = g_MasterList[ m_DefenderPlayer ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ m_DefenderUnitID ];
        if( flag ~= nil) 
        then
            flag.m_IsForceHide = true;
            flag:UpdateVisibility();
            if( flag.m_Escort ~= nil ) then
                flag.m_Escort.m_IsForceHide = true;
                flag.m_Escort:UpdateVisibility();
            end
        end
    end
end
Events.RunCombatSim.Add( OnCombatBegin );


------------------------------------------------------------
------------------------------------------------------------
function OnCombatEnd( m_AttackerPlayer,
                      m_AttackerUnitID,
                      m_AttackerUnitDamage,
                      m_AttackerFinalUnitDamage,
                      m_AttackerMaxHitPoints,
                      m_DefenderPlayer,
                      m_DefenderUnitID,
                      m_DefenderUnitDamage,
                      m_DefenderFinalUnitDamage,
                      m_DefenderMaxHitPoints )
                         
    local playerTable = g_MasterList[ m_AttackerPlayer ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ m_AttackerUnitID ];
        if( flag ~= nil ) 
        then
			flag.m_IsForceHide = false;
            flag:UpdateVisibility();
            if( flag.m_Escort ~= nil ) then
                flag.m_Escort.m_IsForceHide = false;
                flag.m_Escort:UpdateVisibility();
            end
        end
    end
    
	playerTable = g_MasterList[ m_DefenderPlayer ];
    if( playerTable ~= nil ) 
    then
        local flag = playerTable[ m_DefenderUnitID ];
        if( flag ~= nil ) 
        then
			flag.m_IsForceHide = false;
            flag:UpdateVisibility();
            if( flag.m_Escort ~= nil ) then
                flag.m_Escort.m_IsForceHide = false;
                flag.m_Escort:UpdateVisibility();
            end
        end
    end           
end
Events.EndCombatSim.Add( OnCombatEnd );


----------------------------------------------------------------
-- on shutdown, we need to get the selected flag instance back, 
-- or we'll assert clearing the registered button handler
function OnShutdown()
    -- doesn't really matter where we put it, as long as we own it again.
    if( g_SelectedFlag ~= nil ) then
        g_SelectedFlag.m_Instance.Anchor:ChangeParent( Controls.MilitaryFlags );
    end
end
ContextPtr:SetShutdown( OnShutdown );

----------------------------------------------------------------
-- 'Active' (local human) player has changed
----------------------------------------------------------------
function OnActivePlayerChanged( iActivePlayer, iPrevActivePlayer )

	local iActivePlayerID = Game.GetActivePlayer();
	
    if( g_SelectedFlag ~= nil ) then
        g_SelectedFlag.m_Instance.Anchor:ChangeParent( Controls.MilitaryFlags );
        g_SelectedFlag = nil;
    end
	
	-- Rebuild all the tool tip strings.
	for playerID,playerTable in pairs( g_MasterList ) 
	do
		local pPlayer = Players[ playerID ];
		
		local bIsActivePlayer = ( playerID == iActivePlayer );
				
		-- Only need to do this for human players
		if (pPlayer:IsHuman()) then	
			for unitID, pFlag in pairs( playerTable ) 
			do
				local pUnit = pPlayer:GetUnitByID( unitID );
				if ( pUnit ~= nil ) then        	
					local toolTipString;
					if (PreGame.IsMultiplayerGame()) then
						toolTipString = Locale.ConvertTextKey("TXT_KEY_MULTIPLAYER_UNIT_TT", pPlayer:GetNickName(), pPlayer:GetCivilizationAdjectiveKey(), pUnit:GetNameKey());
					else
						if (pUnit:HasName()) then
							local desc = Locale.ConvertTextKey("TXT_KEY_PLOTROLL_UNIT_DESCRIPTION_CIV",  pPlayer:GetCivilizationAdjectiveKey(), pUnit:GetNameKey());
							toolTipString = string.format("%s (%s)", Locale.Lookup(pUnit:GetName()), desc);
						else
							toolTipString = Locale.ConvertTextKey("TXT_KEY_PLOTROLL_UNIT_DESCRIPTION_CIV",  pPlayer:GetCivilizationAdjectiveKey(), pUnit:GetNameKey());
						end
					end

					local eReligion = pUnit:GetReligion();
					if (eReligion > ReligionTypes.RELIGION_PANTHEON) then
						toolTipString = toolTipString .. " - " .. Locale.ConvertTextKey(GameInfo.Religions[eReligion].Description);
					end

					if ( bIsActivePlayer ) then
						toolTipString = toolTipString .. Locale.ConvertTextKey( "TXT_KEY_UPANEL_CLICK_TO_SELECT" );
						pFlag.m_Instance.NormalButton:SetDisabled( false );
						pFlag.m_Instance.NormalButton:SetConsumeMouseOver( true );
						pFlag.m_Instance.HealthBarButton:SetDisabled( false );
						pFlag.m_Instance.HealthBarButton:SetConsumeMouseOver( true );
					else
						pFlag.m_Instance.NormalButton:SetDisabled( true );
						pFlag.m_Instance.NormalButton:SetConsumeMouseOver( false );
						pFlag.m_Instance.HealthBarButton:SetDisabled( true );
						pFlag.m_Instance.HealthBarButton:SetConsumeMouseOver( false );					
					end
					
					pFlag.m_Instance.UnitIcon:SetToolTipString( toolTipString );			
					pFlag:UpdateFlagOffset();
				end
			end
		end
	end
end
Events.GameplaySetActivePlayer.Add(OnActivePlayerChanged);

-- ======== end of the base game copy ========
return;
end

-- ======== 2. EUI's UnitFlagManager/UnitFlagManager.lua (UI_bc1_xits) ========
--==========================================================
-- UnitFlagManager
-- Known bugs:
-- destroy: check fix for need to update plot & cargo & airbase
-- subs: check visibility fix
-- flag offsets vs UI precedence
--==========================================================

local math_max = math.max
local math_min = math.min
local math_ceil = math.ceil
local math_pi = math.pi
local math_cos = math.cos
local math_sin = math.sin
local pairs = pairs
local string_format = string.format
local table_insert = table.insert
local table_remove = table.remove
local type = type

include( "EUI_utilities" )
local IconLookup = EUI.IconLookup
local IconHookup = EUI.IconHookup
local CivIconHookup = EUI.CivIconHookup
local Color = EUI.Color
local GameInfo = EUI.GameInfoCache
local PrimaryColors = EUI.PrimaryColors
local BackgroundColors = EUI.BackgroundColors
include( "EUI_unit_include" )
local ShortUnitTip = EUI.ShortUnitTip

local ContextPtr = ContextPtr
local DomainTypes_DOMAIN_AIR = DomainTypes.DOMAIN_AIR
local Events = Events
local Game = Game
local GridToWorld = GridToWorld
local InStrategicView = InStrategicView
local Locale = Locale
local Map_GetPlot = Map.GetPlot
local Map_GetPlotByIndex = Map.GetPlotByIndex
local Mouse = Mouse
local Players = Players
local PreGame = PreGame
local ReligionTypes = ReligionTypes
local ToGridFromHex = ToGridFromHex
local UI_GetUnitFlagIcon = UI.GetUnitFlagIcon
local UI_GetUnitPortraitIcon = UI.GetUnitPortraitIcon
local UnitMoving = UnitMoving

local GetPlotNumUnits = Map_GetPlot(0,0).GetNumLayerUnits or Map_GetPlot(0,0).GetNumUnits
local GetPlotUnit = Map_GetPlot(0,0).GetLayerUnit or Map_GetPlot(0,0).GetUnit

local g_ScrapControls = Controls.AirCraftFlags --!!! TODO
local g_AirCraftFlags = Controls.AirCraftFlags
local g_CivilianFlags = Controls.CivilianFlags
local g_MilitaryFlags = Controls.MilitaryFlags
local g_GarrisonFlags = Controls.GarrisonFlags
local g_AirbaseControls = Controls.AirbaseFlags
local g_SelectedFlags = Controls.SelectedFlags
g_SelectedFlags:ChangeParent( ContextPtr:LookUpControl( "../SelectedUnitContainer" ) or ContextPtr )

local g_toolTipControls = {}
TTManager:GetTypeControlTable( "EUI_UnitTooltip", g_toolTipControls )

local g_SelectedFlag
local g_SelectedCargo = {}
local g_AirbaseFlags = {}
local g_UnitFlags = {}
for i = -1, #Players do
	g_UnitFlags[i]={}
end
local g_spareNewUnitFlags = {}
local g_spareAirbaseFlags = {}
local g_usedPromotions = {}
local g_sparePromotions = {}

local g_activePlayerID = Game.GetActivePlayer()
local g_activeTeamID = Game.GetActiveTeam()
local g_activePlayer = Players[ g_activePlayerID ]
local g_activeTeam = Teams[ g_activeTeamID ]

local g_colorGreen = Color( 0, 1, 0, 1 )
local g_colorYellow = Color( 1, 1, 0, 1 )
local g_colorRed = Color( 1, 0, 0, 1 )
local g_colorWhite = Color( 1, 1, 1, 1 )

-- Snowve: Movement Outlines setting. Unset: on with an EUI that has the option (EUI.MovementOutlines), off otherwise.
local function SnowveRimsSetting()
	local v = Modding.OpenUserData( "Enhanced User Interface Options", 1 ).GetValue( "UnitFlagRims" )
	return v == 1 or ( v == nil and EUI ~= nil and EUI.MovementOutlines == true )
end
local g_SnowveRimsEnabled = SnowveRimsSetting()

-- Snowve: rim colors for the active team's units by what they can still do this turn (see the file header).
local SNOWVE_RIM_FULL     = Color( 0.70, 1.00, 0.70, 1 ) -- full movement: pale green
local SNOWVE_RIM_MOVED    = Color( 1.00, 0.65, 0.65, 1 ) -- moved, has moves left: pale red
local SNOWVE_RIM_ATTACKED = Color( 0.82, 0.68, 1.00, 1 ) -- attacked, has moves left: pale purple
local SNOWVE_RIM_SPENT    = Color( 0.55, 0.55, 0.55, 1 ) -- no moves left

-- Snowve: missiles (air, no melee strength) are not civilians.
local function SnowveIsCivilian( unit )
	return not unit:IsCombatUnit() and not unit:IsRanged() and unit:GetDomainType() ~= DomainTypes.DOMAIN_AIR
end

-- Snowve: the rim color, or nil to keep the civ color.
local function SnowveRimColor( unit )
	if not g_SnowveRimsEnabled or not unit or unit:IsDead() or unit:GetTeam() ~= Game.GetActiveTeam()
		or SnowveIsCivilian( unit )
	then
		return nil
	elseif unit:MovesLeft() <= 0 then
		return SNOWVE_RIM_SPENT
	elseif unit.GetNumAttacksMadeThisTurn and unit:GetNumAttacksMadeThisTurn() > 0 then
		return SNOWVE_RIM_ATTACKED
	elseif unit:MovesLeft() >= unit:MaxMoves() then
		return SNOWVE_RIM_FULL
	end
	return SNOWVE_RIM_MOVED
end

-- Snowve: set the flag's rim; only touches it when the color changed (PrimaryColors entries are cached tables).
local function SnowveUpdateRim( flag, unit )
	local rim = SnowveRimColor( unit ) or PrimaryColors[ flag.m_PlayerID ]
	if rim and rim ~= flag.m_SnowveRim then
		flag.m_SnowveRim = rim
		flag.FlagBaseOutline:SetColor( rim )
	end
end

local DebugPrint = print

local function DebugUnit( playerID, unitID, ... )
	local player = Players[ playerID ]
	local unit = player and player:GetUnitByID( unitID )
	DebugPrint( "Player#", playerID, "unit#", unitID, unit and Locale.Lookup(unit:GetNameKey()), "unitXY=", unit and unit:GetX(), unit and unit:GetY(), ... )
end
local function DebugFlag( flag, ... )
	if type(flag)=="table" then
		DebugUnit( flag.m_PlayerID, flag.m_UnitID, "flagXY=", flag.m_Plot and flag.m_Plot:GetX(), flag.m_Plot and flag.m_Plot:GetY(), ... )
	else
		DebugPrint( "flag=", flag, ... )
	end
end

--==========================================================
-- Manage flag interractions with user
--==========================================================
local function UnitFlagClicked( playerID, unitID )
	Events.SerialEventUnitFlagSelected( playerID, unitID )
end

local function CargoFlagClicked( playerID, unitID )
	local player = Players[ playerID ]
	local unit = player and player:GetUnitByID( unitID )
	if unit then
		local plot = unit:GetPlot()
		if plot then
			for i = 0, GetPlotNumUnits( plot ) - 1 do
				local cargoUnit = GetPlotUnit( plot, i )
				if cargoUnit:GetTransportUnit() == unit then
					playerID, unitID = cargoUnit:GetOwner(), cargoUnit:GetID()
					if cargoUnit:CanMove() then break end
				end
			end
		end
	end
	Events.SerialEventUnitFlagSelected( playerID, unitID )
end

local function AirbaseFlagClicked( plotIndex )
	local plot = Map_GetPlotByIndex( plotIndex )
	if plot then
		local playerID, unitID
		for i = 0, GetPlotNumUnits( plot ) - 1 do
			local unit = GetPlotUnit( plot, i )
			if not unit:IsCargo() and unit:GetDomainType() == DomainTypes_DOMAIN_AIR then
				playerID, unitID = unit:GetOwner(), unit:GetID()
				if unit:CanMove() then break end
			end
		end
		if playerID and unitID then
			Events.SerialEventUnitFlagSelected( playerID, unitID )
		end
	end
end

local function UnitFlagToolTip( button )
	local playerID, unitID = button:GetVoid1(), button:GetVoid2()
	local player = Players[ playerID ]
	local unit = player and player:GetUnitByID( unitID )
	if unit then
		local toolTipString = ShortUnitTip( unit )
		if playerID == g_activePlayerID then
			toolTipString = toolTipString .. Locale.ConvertTextKey( "TXT_KEY_UPANEL_CLICK_TO_SELECT" )
		end
		g_toolTipControls.Text:SetText( toolTipString )

		local iconIndex, iconAtlas = UI_GetUnitPortraitIcon( unit )
		IconHookup( iconIndex, 128, iconAtlas, g_toolTipControls.UnitPortrait )
 		CivIconHookup( playerID, 64, g_toolTipControls.CivIcon, g_toolTipControls.CivIconBG, g_toolTipControls.CivIconShadow, false, true )
		local i = 0
		if not( unit.IsTrade and unit:IsTrade() ) then
			for unitPromotion in GameInfo.UnitPromotions() do
				if unit:IsHasPromotion(unitPromotion.ID) and unitPromotion.ShowInUnitPanel ~= false then
					i = i + 1
					local instance = g_usedPromotions[i]
					if not instance then
						instance = table_remove( g_sparePromotions )
						if instance then
							instance.Promotion:ChangeParent( g_toolTipControls.Stack )
						else
							instance = {}
							ContextPtr:BuildInstanceForControl( "Promotion", instance, g_toolTipControls.Stack )
						end
						g_usedPromotions[i] = instance
					end
					IconHookup( unitPromotion.PortraitIndex, 32, unitPromotion.IconAtlas, instance.Promotion )
				end
			end
		end
		for j = i+1, #g_usedPromotions do
			table_insert( g_sparePromotions, g_usedPromotions[j] )
			g_usedPromotions[j].Promotion:ChangeParent( g_ScrapControls )
			g_usedPromotions[j] = nil
		end
		g_toolTipControls.Stack:SetWrapWidth( math_ceil( i / math_ceil( i / 10 ) ) * 26 )
		g_toolTipControls.Box:DoAutoSize()
		g_toolTipControls.Box:DoAutoSize()
	end
end

--==========================================================
local function SetFlagParent( flag )
	-- DebugFlag( flag, "SetFlagParent" ) end
	if flag.m_IsSelected then
		flag.Anchor:ChangeParent( g_SelectedFlags )
	elseif flag.m_TransportUnit or flag.m_IsAirCraft then
		flag.Anchor:ChangeParent( g_AirCraftFlags )
	elseif flag.m_IsCivilian then
		flag.Anchor:ChangeParent( g_CivilianFlags )
	elseif flag.m_IsGarrisoned then
		flag.Anchor:ChangeParent( g_GarrisonFlags )
	else
		flag.Anchor:ChangeParent( g_MilitaryFlags )
	end
end

--==========================================================
local function UpdatePlotFlags( plot )
	-- DebugPrint( "UpdatePlotFlags at plot XY=", plot:GetX(), plot:GetY() ) end
	local flags = {}
	local aflags = {}
	local unit, flag, n
	local city = plot:GetPlotCity()
	if city then
		local l, r, y = -43, 43, Game.GetActiveTeam() == city:GetTeam() and -39 or -36
		local gflags = {}
		for i = 0, GetPlotNumUnits( plot ) - 1 do
			unit = GetPlotUnit( plot, i )
			flag = g_UnitFlags[ unit:GetOwner() ][ unit:GetID() ]
			if flag and flag.m_Plot then
				if unit:IsCargo() then
				elseif flag.m_IsAirCraft then
					table_insert( aflags, unit )
				elseif unit:IsGarrisoned() then
					table_insert( gflags, flag )
				else
					table_insert( flags, flag )
				end
			end
		end
		n = #flags
		-- DebugPrint( n,"flags found in city") end
		if n == 1 then
			flags[1].Container:SetOffsetVal( r, y )
		elseif n > 1 then
			local a = -math_min(35/(n-1),20)
			local b = y-a
			for i=n, 1, -1 do
				-- DebugFlag( flags[i],"update offset at position", i ) end
				flags[i].Container:SetOffsetVal( r, a*i+b )
				SetFlagParent( flags[i] )
			end
		end
		n = #gflags
		-- DebugPrint( n,"gflags found in city") end
		if n == 1 then
			gflags[1].Container:SetOffsetVal( l, y )
		elseif n > 1 then
			local a = -math_min(35/(n-1),20)
			local b = y-a
			for i=n, 1, -1 do
				-- DebugFlag( flags[i],"update offset at position", i ) end
				gflags[i].Container:SetOffsetVal( l, a*i+b )
				SetFlagParent( gflags[i] )
			end
		end
	else
		for i = 0, GetPlotNumUnits( plot ) - 1 do
			unit = GetPlotUnit( plot, i )
			flag = g_UnitFlags[ unit:GetOwner() ][ unit:GetID() ]
			-- DebugFlag( flag,"candidate is aircraft?", flag and flag.m_IsAirCraft ) end
			if flag and flag.m_Plot then
				if unit:IsCargo() then
				elseif flag.m_IsAirCraft then
					table_insert( aflags, unit )
				else
					table_insert( flags, flag )
				end
			end
		end
		n = #flags
		-- DebugPrint( n,"flags found outside city") end
		if n == 1 then
			flags[1].Container:SetOffsetVal( 0, 0 )
		elseif n > 1 then
			local a = -math_min(35/(n-1),20)
			for i=n, 1, -1 do
				-- DebugFlag( flags[i],"update offset at position", i ) end
				flags[i].Container:SetOffsetVal( 0, (i-1)*a )
				SetFlagParent( flags[i] )
			end
		end
	end
	n = #aflags
	-- DebugPrint( n,"airbase flags found") end
	local plotIndex = plot:GetPlotIndex()
	flag = g_AirbaseFlags[ plotIndex ]
	if n > 0 then
		if not flag then
			flag = table_remove( g_spareAirbaseFlags )
			if flag then
				flag.Anchor:ChangeParent( g_AirbaseControls )
			else
				flag = {}
				ContextPtr:BuildInstanceForControl( "AirbaseFlag", flag, g_AirbaseControls )
				flag.Button:RegisterCallback( Mouse.eLClick, AirbaseFlagClicked )
			end
			g_AirbaseFlags[ plotIndex ] = flag
			local x, y, z = GridToWorld( plot:GetX(), plot:GetY() )
			flag.Anchor:SetWorldPositionVal( x, y, z + 35 ) -- World Position Offset
			flag.Button:SetVoid1( plotIndex )
		end
		flag.Anchor:SetHide( not plot:IsVisible( g_activeTeamID, true ) )
		flag.Button:SetText( n )
		flag.Button:LocalizeAndSetToolTip( "TXT_KEY_STATIONED_AIRCRAFT", n )
	elseif flag then
		g_AirbaseFlags[ plotIndex ] = nil
		flag.Anchor:ChangeParent( g_ScrapControls )
		table_insert( g_spareAirbaseFlags, flag )
	end
end--UpdatePlotFlags

--==========================================================
local function SetFlagSelected( flag, isSelected )
	-- DebugFlag( flag, "SetFlagSelected, isSelected=", isSelected ) end
	flag.m_IsSelected = isSelected
	flag.FlagHighlight:SetHide( not isSelected )
	-- RestoreCargoFlagParents
	for i = 1, #g_SelectedCargo do
		SetFlagParent( g_SelectedCargo[i] )
		g_SelectedCargo[i] = nil
	end
	if isSelected then
		local selectedUnit = flag.m_Player:GetUnitByID( flag.m_UnitID )
		local plot = selectedUnit and selectedUnit:GetPlot()
		if plot then
			local transportUnit = selectedUnit:GetTransportUnit()
			local cargoUnit, cargoFlag
			if transportUnit then
				-- DebugFlag( flag, "selected unit is carge" ) end
				local x, y
				local transportFlag = g_UnitFlags[ transportUnit:GetOwner() ][ transportUnit:GetID() ]
				if transportFlag then
					x, y = transportFlag.Container:GetOffsetVal()
				else
					x, y = 0, 0
				end
				local cargo = transportUnit:GetCargo()
				local a = math_min( math_pi / 3, 5.7 / cargo )
				local a0 = -a*(cargo-1)/2 - math_pi
				local j = 0
				-- DebugFlag( transportFlag, "transport identified, cargo#=", cargo ) end
				for i = 0, GetPlotNumUnits( plot ) - 1 do
					cargoUnit = GetPlotUnit( plot, i )
					if cargoUnit:GetTransportUnit() == transportUnit then
						cargoFlag = g_UnitFlags[ cargoUnit:GetOwner() ][ cargoUnit:GetID() ]
						if cargoFlag then
							-- DebugFlag( cargoFlag, "added to cargo at position", j ) end
							table_insert( g_SelectedCargo, cargoFlag )
							cargoFlag.Container:SetOffsetVal( math_cos( a*j + a0 )*38 + x, math_sin( a*j + a0 )*38 + y )
							cargoFlag.Anchor:ChangeParent( g_SelectedFlags )
						end
						j = j + 1
					end
				end
			elseif flag.m_IsAirCraft then
				local airbase = {}
				for i = 0, GetPlotNumUnits( plot ) - 1 do
					cargoUnit = GetPlotUnit( plot, i )
					cargoFlag = g_UnitFlags[ cargoUnit:GetOwner() ][ cargoUnit:GetID() ]
					if cargoFlag and cargoFlag.m_IsAirCraft and not cargoUnit:GetTransportUnit() then
						table_insert( airbase, cargoFlag )
					end
				end
				local n=#airbase
				-- DebugPrint( n, "aircraft found") end
				if n > 0 then
					local a = math_min( 0.5, 2.7 / n )
					local a0 = -a*(n+1)/2 - math_pi/2
					for i = 1, n do
						cargoFlag = airbase[i]
						-- DebugFlag( cargoFlag, "adding aircraft to airbase at position", i ) end
						table_insert( g_SelectedCargo, cargoFlag )
						cargoFlag.Anchor:ChangeParent( g_SelectedFlags )
						cargoFlag.Container:SetOffsetVal( math_cos( a*i + a0 )*80, math_sin( a*i + a0 )*80 )
					end
				end
			end
		end
		g_SelectedFlag = flag
	elseif g_SelectedFlag == flag then
		g_SelectedFlag = nil
	end
	SetFlagParent( flag )
end--SetFlagSelected

--==========================================================
-- Snowve: the flag's unit looked up again by its ID, or nil once it is gone or dead. The engine can send a unit's
-- embark, garrison or move event after the unit was deleted (its SerialEventUnitDestroyed comes later), and a method
-- call on the unit saved in flag.m_Unit is then a Lua error (Sentry SNOWVE-GR: IsEmbarked in UpdateFlagType,
-- GetTransportUnit in FinishMove).
local function SnowveLiveUnit( flag )
	local unit = flag.m_Player and flag.m_Player:GetUnitByID( flag.m_UnitID )
	if unit and not unit:IsDead() then
		flag.m_Unit = unit
		return unit
	end
end

--==========================================================
local function FinishMove( flag )
	-- DebugFlag( flag, "FinishMove" ) end
	-- Have we changed carrier ?
	local unit = SnowveLiveUnit( flag ) -- Snowve: was flag.m_Unit
	if not unit then return end -- Snowve
	local transportUnit = unit:GetTransportUnit()
	if flag.m_TransportUnit ~= transportUnit then
		if flag.m_TransportUnit then
			local oldCarrier = g_UnitFlags[ flag.m_TransportUnit:GetOwner() ][ flag.m_TransportUnit:GetID() ]
			if oldCarrier then
				local cargo = oldCarrier.m_Unit:GetCargo()
				oldCarrier.CargoBG:SetHide( cargo < 1 )
				oldCarrier.Cargo:SetText( cargo )
			end
		end
		flag.m_TransportUnit = transportUnit
		if transportUnit then
			local newCarrier = g_UnitFlags[ transportUnit:GetOwner() ][ transportUnit:GetID() ]
			if newCarrier then
				local cargo = transportUnit:GetCargo()
				newCarrier.CargoBG:SetHide( cargo < 1 )
				newCarrier.Cargo:SetText( cargo )
			end
		end
	end
	-- Have we changed location ?
	local oldPlot = flag.m_Plot
	local newPlot = unit:GetPlot()
	if oldPlot ~= newPlot then
		flag.m_Plot = newPlot
		if oldPlot then
			UpdatePlotFlags( oldPlot )
		end
		if newPlot then
			local x, y, z = GridToWorld( newPlot:GetX(), newPlot:GetY() )
			flag.Anchor:SetWorldPositionVal( x, y, z + 35 ) -- World Position Offset
			UpdatePlotFlags( newPlot )
		end
	end
end

--==========================================================
local function UpdateFlagType( flag )
	-- DebugFlag( flag, "UpdateFlagType" ) end

	local unit = SnowveLiveUnit( flag ) -- Snowve: was flag.m_Unit
	if not unit then return end -- Snowve
	local textureName, maskName

	if unit:IsEmbarked() then
		textureName = "UnitFlagEmbark.dds"
		maskName = "UnitFlagEmbarkMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, -2 )

	elseif unit:IsGarrisoned() then
		textureName = "UnitFlagBase.dds"
		maskName = "UnitFlagMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, 1 )

	elseif unit:GetFortifyTurns() > 0 then
		textureName = "UnitFlagFortify.dds"
		maskName = "UnitFlagFortifyMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, 0 )

	elseif flag.m_IsTrade then
		textureName = "UnitFlagTrade.dds"
		maskName = "UnitFlagTradeMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, 0 )

	elseif not flag.m_IsCivilian then
		textureName = "UnitFlagBase.dds"
		maskName = "UnitFlagMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, 0 )
	else
		textureName = "UnitFlagCiv.dds"
		maskName = "UnitFlagCivMask.dds"
		flag.UnitIconShadow:SetOffsetVal( -1, -3 )
	end

	flag.UnitIconShadow:ReprocessAnchoring()

	flag.FlagShadow:SetTexture( textureName )
	flag.FlagBase:SetTexture( textureName )
	flag.FlagBaseOutline:SetTexture( textureName )
	flag.LightEffect:SetTexture( textureName )
	flag.HealthBarBG:SetTexture( textureName )
	flag.AlphaAnim:SetTexture( textureName )
	flag.FlagHighlight:SetTexture( textureName )
	flag.ScrollAnim:SetMask( maskName )
end--UpdateFlagType

--==========================================================
local function UpdateFlagHealth( flag, damage )
	-- DebugFlag( flag, "UpdateFlagHealth, damage=", damage ) end
	if damage > 0 then
		local healthPercent = 1 - damage / flag.m_MaxHitPoints
		if healthPercent > 0.66 then
			flag.HealthBar:SetFGColor( g_colorGreen )
		elseif healthPercent > 0.33 then
			flag.HealthBar:SetFGColor( g_colorYellow )
		elseif healthPercent > 0 then
			flag.HealthBar:SetFGColor( g_colorRed )
		else --unit is dead...
			healthPercent = 0
		end
		-- show the health bar
		flag.HealthBar:SetPercent( healthPercent )
		flag.HealthBarBG:SetHide( false )
		flag.HealthBar:SetHide( false )
		flag.AlphaAnim:SetTextureOffsetVal( 64, 64 )
		flag.FlagHighlight:SetTextureOffsetVal( 64, 128 )
		flag.CargoBG:SetOffsetX( 35 )
	else --full health
		-- hide the health bar
		flag.HealthBarBG:SetHide( true )
		flag.HealthBar:SetHide( true )
		flag.AlphaAnim:SetTextureOffsetVal( 0, 64 )
		flag.FlagHighlight:SetTextureOffsetVal( 0, 128 )
		flag.CargoBG:SetOffsetX( 35 )
	end
end--UpdateFlagHealth

--==========================================================
-- constructor
--==========================================================
local function CreateNewFlag( playerID, unitID, isSelected, isHiddenByFog, isInvisibleToActiveTeam )

	-- DebugUnit( playerID, unitID, "CreateNewFlag, isSelected=", isSelected, "isHiddenByFog", isHiddenByFog, "isInvisibleToActiveTeam", isInvisibleToActiveTeam ) end
	local player = Players[ playerID ]
	local unit = player and player:GetUnitByID( unitID )
	if unit and not unit:IsDead() then

		local teamID = player:GetTeam()
		local isAircraft = false
		local isCivilian = false
		local parentContainer
		if unit:IsCombatUnit() and not unit:IsEmbarked() then
			parentContainer = g_MilitaryFlags
		elseif unit:GetDomainType() == DomainTypes_DOMAIN_AIR then
			parentContainer = g_AirCraftFlags
			isAircraft = true
		else
			parentContainer = g_CivilianFlags
			isCivilian = true
		end

		local flag = table_remove( g_spareNewUnitFlags )
		if flag then
			flag.Anchor:ChangeParent( parentContainer )
			flag.FlagHighlight:SetColor( g_colorWhite )
		else
			flag = {}
			ContextPtr:BuildInstanceForControl( "UnitFlag", flag, parentContainer )
			flag.Button:RegisterCallback( Mouse.eLClick, UnitFlagClicked )
			flag.Cargo:RegisterCallback( Mouse.eLClick, CargoFlagClicked )
			flag.Button:SetToolTipCallback( UnitFlagToolTip )
		end
		---------------------------------------------------------
		-- Hook up the button
		flag.Cargo:SetVoids( playerID, unitID )
		flag.Button:SetVoids( playerID, unitID )

		---------------------------------------------------------
		-- store the flag and build the table for this player
		g_UnitFlags[ playerID ][ unitID ] = flag
		flag.m_TransportUnit = nil
		flag.m_IsAirCraft = isAircraft
		flag.m_IsCivilian = isCivilian
		flag.m_IsGarrisoned = unit:IsGarrisoned()
		flag.m_IsHiddenByFog = isHiddenByFog
		flag.m_IsInvisibleToActiveTeam = isInvisibleToActiveTeam
		flag.m_Plot = nil
		flag.m_IsSelected = isSelected
		flag.m_IsTrade = unit.IsTrade and unit:IsTrade()
		flag.m_MaxHitPoints = unit:GetMaxHitPoints()
		flag.m_Player = player
		flag.m_PlayerID = playerID
		flag.m_Unit = unit
		flag.m_UnitID = unitID

		---------------------------------------------------------
		-- Set Colors
		flag.FlagBase:SetColor( BackgroundColors[ playerID ] )
		local color = PrimaryColors[  playerID ]
		flag.UnitIcon:SetColor( color )
		flag.FlagBaseOutline:SetColor( color )
		flag.m_SnowveRim = color -- Snowve
		SnowveUpdateRim( flag, unit ) -- Snowve

		---------------------------------------------------------
		-- Set Textures
		local flagOffset, flagAtlas = UI_GetUnitFlagIcon( unit )
		local textureOffset, textureSheet = IconLookup( flagOffset, 32, flagAtlas )
		flag.UnitIcon:SetTexture( textureSheet )
		flag.UnitIconShadow:SetTexture( textureSheet )
		flag.UnitIcon:SetTextureOffset( textureOffset )
		flag.UnitIconShadow:SetTextureOffset( textureOffset )

		---------------------------------------------------------
		-- Can carry units
		local cargo = unit:GetCargo()
		flag.CargoBG:SetHide( cargo < 1 )
		flag.Cargo:SetText( cargo )

		---------------------------------------------------------
		-- update all other info
		flag.Anchor:SetHide( isHiddenByFog or isInvisibleToActiveTeam )
		-- Snowve: shade only the active team's flags by their moves; another team's flag must not show that its unit has
		-- moved (UnitShouldDimFlag below checks the team the same way; EUI checked it only there)
		flag.FlagShadow:SetAlpha( ( g_activeTeamID ~= teamID or unit:CanMove() ) and 1 or 0.5 )
		flag.Button:SetDisabled( g_activeTeamID ~= teamID )
		flag.Button:SetConsumeMouseOver( g_activeTeamID == teamID )
		UpdateFlagType( flag )
		UpdateFlagHealth( flag, unit:GetDamage() )
		SetFlagSelected( flag, isSelected )
		if not isSelected and g_activeTeam:IsAtWar( teamID ) then
			flag.FlagHighlight:SetHide( false )
			flag.FlagHighlight:SetColor( g_colorRed )
		end
		FinishMove( flag )

		return flag
	else
		-- DebugUnit( playerID, unitID, "is nil or dead" ) end
	end

end--CreateNewFlag

--==========================================================
local function DestroyFlag( flag )
	-- DebugFlag( flag, "DestroyFlag" ) end
	flag.Anchor:ChangeParent( g_ScrapControls )
	table_insert( g_spareNewUnitFlags, flag )
	g_UnitFlags[ flag.m_PlayerID ][ flag.m_UnitID ] = nil
	if flag.m_Plot then
		UpdatePlotFlags( flag.m_Plot )
	end
end--DestroyFlag

--==========================================================
local function ForceHide( playerID, unitID, isForceHide )
	-- DebugUnit( playerID, unitID, "ForceHide, isForceHide=", isForceHide ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		flag.Anchor:SetHide( isForceHide or flag.m_IsHiddenByFog or flag.m_IsInvisibleToActiveTeam )
	end
end--ForceHide

--==========================================================
-- On Unit Created
--==========================================================
Events.SerialEventUnitCreated.Add(
function( playerID, unitID, hexPos, unitType, cultureType, civID, primaryColor, secondaryColor, unitFlagIndex, fogState, isSelected, isMilitary, isVisible )
	-- DebugUnit( playerID, unitID, "SerialEventUnitCreated, fogState=", fogState, "isSelected=", isSelected, "isVisible=", isVisible, "XY=", ToGridFromHex( hexPos.x, hexPos.y ) ) end
	CreateNewFlag( playerID, unitID, isSelected, fogState ~= 2, not isVisible )
end)

--==========================================================
-- On Unit Position Changed
-- sent by the engine while it walks a unit around
--==========================================================
Events.LocalMachineUnitPositionChanged.Add(
function( playerID, unitID, unitPosition )
	-- DebugUnit( playerID, unitID, "LocalMachineUnitPositionChanged" ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		-- DebugFlag( flag, "Setting flag position while moving" ) end
		flag.Anchor:SetWorldPositionVal( unitPosition.x, unitPosition.y, unitPosition.z + 35 ) -- World Position Offset
		local plot = flag.m_Plot
		if plot then
			if UnitMoving( playerID, unitID ) then
				flag.m_Plot = nil
			end
			local unit = SnowveLiveUnit( flag ) -- Snowve: was flag.m_Unit, deleted once the unit was killed or upgraded mid-move
			local targetPlot = unit and unit:GetPlot()
			if targetPlot ~= plot then
				UpdatePlotFlags( plot )
				-- DebugFlag( flag, "starting to move: setting flag offset to", 0, 0 ) end
				return flag.Container:SetOffsetVal( 0, 0 )
			end
		end
	else
		-- DebugUnit( playerID, unitID, "not found for LocalMachineUnitPositionChanged" ) end
	end
end)

--==========================================================
-- On Flag Type Change
--==========================================================
local function OnFlagTypeChange( playerID, unitID )
	-- DebugUnit( playerID, unitID, "OnFlagTypeChange" ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		UpdateFlagType( flag )
	end
end
Events.UnitActionChanged.Add( OnFlagTypeChange )
Events.UnitEmbark.Add( OnFlagTypeChange ) -- GameplayUnitEmbark

--==========================================================
-- On Unit Move Queue Changed
--==========================================================
local function OnUnitMoveQueueChanged( playerID, unitID, hasRemainingMoves )
	-- DebugUnit( playerID, unitID, "OnUnitMoveQueueChanged, hasRemainingMoves=", hasRemainingMoves ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		return FinishMove( flag )
	end
end--OnUnitMoveQueueChanged
Events.UnitMoveQueueChanged.Add( OnUnitMoveQueueChanged )

Events.SerialEventUnitTeleportedToHex.Add(
function( hexX, hexY, playerID, unitID )
	-- DebugUnit( playerID, unitID, "SerialEventUnitTeleportedToHex, XY=", ToGridFromHex( hexX, hexY ) ) end
	-- nukes teleport instead of moving
	-- spoof out the move queue changed logic.
	OnUnitMoveQueueChanged( playerID, unitID )
end)

--==========================================================
-- On Unit Visibility Changed (GameplayUnitVisibility)
--==========================================================
Events.UnitVisibilityChanged.Add(
function( playerID, unitID, isVisible, checkFlag )--, blendTime )
	-- DebugUnit( playerID, unitID, "UnitVisibilityChanged, isVisible=", isVisible, "checkFlag=", checkFlag ) end
	if checkFlag then
		local flag = g_UnitFlags[ playerID ][ unitID ]
		if flag then
			flag.m_IsInvisibleToActiveTeam = not isVisible
			flag.Anchor:SetHide( not isVisible or flag.m_IsHiddenByFog ) -- Snowve: was m_IsInvisibleToActiveTeamm_IsHiddenByFog, a nil global, so the fog was ignored
		end
	end
end)

--==========================================================
-- On Unit Destroyed (GameplayUnitDestroyed)
--==========================================================
Events.SerialEventUnitDestroyed.Add(
function( playerID, unitID )
	-- DebugUnit( playerID, unitID, "SerialEventUnitDestroyed" ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		DestroyFlag( flag )
	else
		-- DebugUnit( playerID, unitID, "flag not found for SerialEventUnitDestroyed" ) end
	end
end)

--==========================================================
-- On Unit Selection Change
--==========================================================
Events.UnitSelectionChanged.Add(
function( playerID, unitID, _, _, _, isSelected )
	-- DebugUnit( playerID, unitID, "UnitSelectionChanged, isSelected=", isSelected ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		SetFlagSelected( flag, isSelected )
	else
		-- DebugUnit( playerID, unitID, "flag not found for UnitSelectionChanged", isSelected ) end
	end
end)

--==========================================================
-- GameplayUnitSetDamage is called only if
-- the amount of damage actually changed
--==========================================================
Events.SerialEventUnitSetDamage.Add(
function( playerID, unitID, damage )--, previousDamage )
	-- !!! can be called for dead unit !!!
	-- DebugUnit( playerID, unitID, "SerialEventUnitSetDamage, damage=", damage ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		UpdateFlagHealth( flag, damage )
	else
		-- DebugUnit( playerID, unitID, "flag not found for SerialEventUnitSetDamage" ) end
	end
end)

--==========================================================
-- this goes off when a hex is seen or unseen
--==========================================================
Events.HexFOWStateChanged.Add(
function( hexPos, fogState, isWholeMap )
	-- DebugPrint( "HexFOWStateChanged, fogState=", fogState, "isWholeMap=", isWholeMap, "XY=", ToGridFromHex( hexPos.x, hexPos.y ) ) end
	local isInvisible = fogState ~= 2 -- eyes on
	if isWholeMap then
		-- unit flags
		for playerID = 0, #Players do
			for unitID, flag in pairs( g_UnitFlags[ playerID ] ) do
				flag.m_IsHiddenByFog = isInvisible
				flag.Anchor:SetHide( isInvisible or flag.m_IsInvisibleToActiveTeam )
			end
		end
		-- city flags
		for plotIndex, flag in pairs( g_AirbaseFlags ) do
			flag.Anchor:SetHide( isInvisible )
		end
	else
		local plot = Map_GetPlot( ToGridFromHex( hexPos.x, hexPos.y ) )
		if plot then
			-- unit flags
			for i = 0, GetPlotNumUnits( plot ) - 1 do
				local unit = GetPlotUnit( plot, i )
				local flag = unit and g_UnitFlags[ unit:GetOwner() ][ unit:GetID() ]
				if flag then
					flag.m_IsHiddenByFog = isInvisible
					flag.Anchor:SetHide( isInvisible or flag.m_IsInvisibleToActiveTeam )
				end
			end
			-- city flag
			local flag = g_AirbaseFlags[ plot:GetPlotIndex() ]
			if flag then
				flag.Anchor:SetHide( isInvisible )
			end
		end
	end
end)

--==========================================================
-- this goes off when a unit moves into or out of the fog
--==========================================================
Events.UnitStateChangeDetected.Add(
function( playerID, unitID, fogState )
	-- DebugUnit( playerID, unitID, "UnitStateChangeDetected, fogState=", fogState ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		flag.m_IsHiddenByFog = fogState ~=2
		flag.Anchor:SetHide( fogState ~=2 or flag.m_IsInvisibleToActiveTeam )
	else
		-- DebugUnit( playerID, unitID, "flag not found for UnitStateChangeDetected", fogState ) end
	end
end)

--==========================================================
-- this goes off when GameplayUnitShouldDimFlag
-- decides a unit's flag dimming should change
--==========================================================
Events.UnitShouldDimFlag.Add(
function( playerID, unitID, isDimmed )
	-- DebugUnit( playerID, unitID, "UnitShouldDimFlag, isDimmed=", isDimmed ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
	local active_team = Game.GetActiveTeam();
	local team = Players[playerID]:GetTeam();
	local isActiveTeam = (active_team == team);
		flag.FlagShadow:SetAlpha( (isDimmed and isActiveTeam) and 0.5 or 1.0 )
		SnowveUpdateRim( flag, Players[playerID]:GetUnitByID( unitID ) ) -- Snowve
	else
		-- DebugUnit( playerID, unitID, "flag not found for UnitShouldDimFlag" ) end
	end
end)

-- Snowve: rims and shade again for every flag: the active team's show their state, a team that stopped being the
-- active one (hot seat) gets its civ color back. SnowveUpdateRim only touches a rim whose color changed.
local function SnowveRefreshAttackedShade()
	local activeTeam = Game.GetActiveTeam()
	for playerID, flags in pairs( g_UnitFlags ) do
		local player = Players[ playerID ]
		if player then
			for unitID, flag in pairs( flags ) do
				local unit = player:GetUnitByID( unitID )
				if unit and not unit:IsDead() then
					SnowveUpdateRim( flag, unit )
					if player:GetTeam() == activeTeam then
						flag.FlagShadow:SetAlpha( unit:MovesLeft() <= 0 and 0.5 or 1 )
					else
						flag.FlagShadow:SetAlpha( 1 ) -- another team's moves are not shown
					end
				end
			end
		end
	end
end
Events.ActivePlayerTurnStart.Add( SnowveRefreshAttackedShade )
Events.SerialEventUnitInfoDirty.Add( SnowveRefreshAttackedShade )
LuaEvents.EUI_MovementOutlinesChanged.Add( function( bEnabled ) -- Snowve: Movement Outlines option
	g_SnowveRimsEnabled = bEnabled
	SnowveRefreshAttackedShade()
end )
-- Snowve: High Contrast Civ Colors option. EUI.ResetCache refills PrimaryColors/BackgroundColors in place from the
-- new colors (UI/SnowveCivColors.lua also fires AfterModsActivate, which does it in every EUI context).
LuaEvents.SkirmCivColorsChanged.Add( function()
	if EUI.ResetCache then
		EUI.ResetCache()
	end
	for playerID, flags in pairs( g_UnitFlags ) do
		local player = Players[ playerID ]
		if player then
			for unitID, flag in pairs( flags ) do
				local color = PrimaryColors[ playerID ]
				flag.FlagBase:SetColor( BackgroundColors[ playerID ] )
				flag.UnitIcon:SetColor( color )
				flag.FlagBaseOutline:SetColor( color )
				flag.m_SnowveRim = color
				local unit = player:GetUnitByID( unitID )
				if unit and not unit:IsDead() then
					SnowveUpdateRim( flag, unit )
				end
			end
		end
	end
end )

--==========================================================
-- On Unit Garrison
--==========================================================
Events.UnitGarrison.Add(
function( playerID, unitID, isGarrisoned )
	-- DebugUnit( playerID, unitID, "UnitGarrison, isGarrisoned=", isGarrisoned ) end
	local flag = g_UnitFlags[ playerID ][ unitID ]
	if flag then
		flag.m_IsGarrisoned = isGarrisoned
		SetFlagParent( flag )
		UpdateFlagType( flag )
	end
end)

--==========================================================
-- On City Created / Destroyed / Captured
--==========================================================
local function OnCity( hexPos )
	-- DebugPrint( "SerialEventCityDestroyed or SerialEventCityCaptured, XY=", ToGridFromHex( hexPos.x, hexPos.y ) ) end
	local plot = Map_GetPlot( ToGridFromHex( hexPos.x, hexPos.y ) )
	if plot then
		UpdatePlotFlags( plot )
	end
end
Events.SerialEventCityDestroyed.Add( OnCity )
Events.SerialEventCityCaptured.Add( OnCity )
Events.SerialEventCityCreated.Add( OnCity )

Events.SerialEventEnterCityScreen.Add(
function()
	g_SelectedFlags:SetHide( true )
end)
Events.SerialEventExitCityScreen.Add(
function()
	g_SelectedFlags:SetHide( InStrategicView() )
end)

--==========================================================
Events.StrategicViewStateChanged.Add( function( isStrategicView, isCityBanners )
	-- DebugPrint( "StrategicViewStateChanged, isStrategicView=", isStrategicView, "isCityBanners=", isCityBanners ) end
	g_CivilianFlags:SetHide( isStrategicView )
	g_MilitaryFlags:SetHide( isStrategicView )
	g_GarrisonFlags:SetHide( isStrategicView and not isCityBanners )
	g_AirbaseControls:SetHide( isStrategicView )
	g_SelectedFlags:SetHide( isStrategicView )
end)

--==========================================================
-- Hide flag during combat
--==========================================================
Events.RunCombatSim.Add(
function( m_AttackerPlayerID,
		m_AttackerUnitID,
		m_AttackerUnitDamage,
		m_AttackerFinalUnitDamage,
		m_AttackerMaxHitPoints,
		m_DefenderPlayerID,
		m_DefenderUnitID,
		m_DefenderUnitDamage,
		m_DefenderFinalUnitDamage,
		m_DefenderMaxHitPoints,
		m_bContinuation )
	-- DebugUnit( m_AttackerPlayerID, m_AttackerUnitID, "RunCombatSim", m_AttackerUnitDamage, m_AttackerFinalUnitDamage, m_AttackerMaxHitPoints, m_DefenderPlayerID, m_DefenderUnitID, m_DefenderUnitDamage, m_DefenderFinalUnitDamage, m_DefenderMaxHitPoints, m_bContinuation ) end
	ForceHide( m_AttackerPlayerID, m_AttackerUnitID, true )
	ForceHide( m_DefenderPlayerID, m_DefenderUnitID, true )
end)

--==========================================================
-- Show flag after combat
--==========================================================
Events.EndCombatSim.Add(
function( m_AttackerPlayerID,
		m_AttackerUnitID,
		m_AttackerUnitDamage,
		m_AttackerFinalUnitDamage,
		m_AttackerMaxHitPoints,
		m_DefenderPlayerID,
		m_DefenderUnitID,
		m_DefenderUnitDamage,
		m_DefenderFinalUnitDamage,
		m_DefenderMaxHitPoints )
	-- DebugUnit( m_AttackerPlayerID, m_AttackerUnitID, "EndCombatSim", m_AttackerUnitDamage, m_AttackerFinalUnitDamage, m_AttackerMaxHitPoints, m_DefenderPlayerID, m_DefenderUnitID, m_DefenderUnitDamage, m_DefenderFinalUnitDamage, m_DefenderMaxHitPoints ) end
	ForceHide( m_AttackerPlayerID, m_AttackerUnitID, false )
	ForceHide( m_DefenderPlayerID, m_DefenderUnitID, false )
end)

--==========================================================
-- War Declared
--==========================================================
Events.WarStateChanged.Add(
function( teamID1, teamID2, isAtWar )
	if teamID1 == g_activeTeamID then
		teamID1 = teamID2
	elseif teamID2 ~= g_activeTeamID then
		return
	end
	local isAtPeace = not isAtWar
	for playerID = 0, #Players do
		local player = Players[playerID]
		if player and player:IsAlive() and player:GetTeam() == teamID1 then
			for unitID, flag in pairs( g_UnitFlags[playerID] ) do
				flag.FlagHighlight:SetHide( isAtPeace )
				flag.FlagHighlight:SetColor( isAtPeace and g_colorWhite or g_colorRed )
			end
		end
	end
end)

--==========================================================
-- 'Active' (local human) player has changed TODO
--==========================================================
Events.GameplaySetActivePlayer.Add( function( activePlayerID )--, iPrevActivePlayerID )
	-- DebugPrint( "GameplaySetActivePlayer, activePlayerID=", activePlayerID ) end
	g_activePlayerID = activePlayerID
	g_activeTeamID = Game.GetActiveTeam()
	g_activePlayer = Players[ activePlayerID ]
	g_activeTeam = Teams[ g_activeTeamID ]
	if g_SelectedFlag then
		SetFlagSelected( g_SelectedFlag, false )
	end
	for playerID = 0, #Players do
		local player = Players[ playerID ]
		if player and player:IsAlive() then
			local teamID = player:GetTeam()
			local isActiveTeam = teamID == g_activeTeamID
			local isAtPeace = not g_activeTeam:IsAtWar( teamID )
			for unitID, flag in pairs( g_UnitFlags[playerID] ) do
				flag.Button:SetDisabled( not isActiveTeam )
				flag.Button:SetConsumeMouseOver( isActiveTeam )
				flag.FlagHighlight:SetHide( isAtPeace )
				flag.FlagHighlight:SetColor( isAtPeace and g_colorWhite or g_colorRed )
			end
		end
	end
end)

--==========================================================
-- on shutdown, we need to get our children back,
-- or they will get duplicted on future hotload
-- and we'll assert clearing the registered button handler
--==========================================================
ContextPtr:SetShutdown( function()
	-- DebugPrint( "SetShutdown" ) end
	g_SelectedFlags:ChangeParent( ContextPtr )
end)

--==========================================================
-- scan for all units when we are loaded
-- this keeps the flags from disappearing on hotload
--==========================================================
if ContextPtr:IsHotLoad() then
	-- DebugPrint( "IsHotLoad" ) end
	-- DestroyFlag any existing unit flags
	for playerID = 0, #Players do
		-- DebugPrint( playerID, "flag count:", #g_UnitFlags )end
		for unitID, flag in pairs( g_UnitFlags[playerID] ) do
			DestroyFlag( flag )
		end
	end
	for playerID = 0, #Players do
		local player = Players[playerID]
		if player and player:IsAlive() then
			for unit in player:Units() do
				local plot = unit:GetPlot()
				CreateNewFlag( playerID, unit:GetID(), unit:IsSelected(), plot and not plot:IsVisible( g_activeTeamID, true ), unit:IsInvisible( g_activeTeamID, true ) )
			end
		end
	end
end
