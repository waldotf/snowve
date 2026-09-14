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

#ifdef NQM_GUID
// {13C6CA53-50FF-4A66-941B-5D5DAA90C684}
static const GUID CIV5_XP2_DLL_GUID =
{ 0x13c6ca53, 0x50ff, 0x4a66, { 0x94, 0x1b, 0x5d, 0x5d, 0xaa, 0x90, 0xc6, 0x84 } };
#else
// {C3B2B6B3-439C-480b-8536-1CF39FCFC682}
// {83F34FF0-3D60-43e7-AEDB-82C79867EE3F}
static const GUID CIV5_XP2_DLL_GUID = 
{ 0x83f34ff0, 0x3d60, 0x43e7, { 0xae, 0xdb, 0x82, 0xc7, 0x98, 0x67, 0xee, 0x3f } };
#endif

// Sentry reports this as the event "release" (CvSentry.cpp: ReleaseString), so bump it on every
// DLL rebuild -- left at "1.0.0" forever, every crash from every build looks like the same one.
// This is for telling builds apart in triage only: Sentry matches PDBs by debug ID, not by this
// string, so symbolication depends on uploading the PDB, not on what is written here.
static const char* CIV5_XP2_DLL_VERSION = "7.20.1";
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
