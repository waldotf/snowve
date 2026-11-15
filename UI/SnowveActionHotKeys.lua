-------------------------------------------------
-- Hotkey labels on the promotion and worker build buttons, base game UI only
--
-- The key shows to the right of each button (e.g. "Z"), the modifiers small above it (e.g. "Alt"). UI/UnitPanel.lua
-- (its base game half, lines marked "Snowve") makes room for them and sends LuaEvents.SnowveActionHotKey(button,
-- mods, key, bSmall) for every promotion and build button; this context puts one label instance on each button
-- (ChangeParent), so UnitPanel.xml stays the base game's or EUI's. The labels hide with their button.
-- Loaded from UI/InGame.lua. Nothing goes over the network.
-------------------------------------------------
local g_Labels = {}; -- button -> label instance

LuaEvents.SnowveActionHotKey.Add( function( button, strMods, strKey, bSmall )
	if button == nil then
		return;
	end
	local instance = g_Labels[button];
	if instance == nil then
		if strKey == "" then
			return;
		end
		instance = {};
		ContextPtr:BuildInstanceForControl( bSmall and "HotKeyLabelsSmall" or "HotKeyLabels", instance, Controls.Holder );
		instance.Root:ChangeParent( button );
		g_Labels[button] = instance;
	end
	instance.Root:SetSize( button:GetSize() );
	instance.Key:SetText( strKey );
	instance.Mods:SetText( strMods );
end );
