/*	-------------------------------------------------------------------------------------------------------
	© 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#pragma once

#include "_Defines.h"

//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
// WARNING! This must be unique for each DLL!
// If you are a modder and you are creating your own DLL from the original source, this must be changed to a unique GUID.
// Use the Visual Studio Create GUID option in the Tools menu to create a new GUID.

// {13C6CA53-50FF-4A66-941B-5D5DAA90C684}
static const GUID CIV5_XP2_DLL_GUID =
{ 0x13c6ca53, 0x50ff, 0x4a66, { 0x94, 0x1b, 0x5d, 0x5d, 0xaa, 0x90, 0xc6, 0x84 } };

// Sentry's release normally comes from the SNOWVE_VERSION define in Override/GlobalDefines.xml. This is
// only the fallback for events sent before the game database loads, and the version the game itself
// is told. Rebuilds are told apart automatically by the dll_build tag (see CvSentry.cpp).
static const char* CIV5_XP2_DLL_VERSION = "8.4.0";
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
