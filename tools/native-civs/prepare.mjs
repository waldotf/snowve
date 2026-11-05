import {churchCombat} from './church-combat.mjs';
import {skyrim} from './skyrim.mjs';
import {assassin} from './assassin.mjs';
import {simcity} from './simcity.mjs';
import {applyBalance} from './balance.mjs';
import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';

// SourceRoot must be a private copy of the supplied Malros vDEV4 SDK tree.
export async function prepare(sourceRoot, repoRoot) {
  const core = path.join(sourceRoot, 'CvGameCoreDLL_Expansion2');
  const manifest = { version: 1, files: [] };
  const hash = text => crypto.createHash('sha256').update(Buffer.from(text, 'latin1')).digest('hex');
  function replace(text, old, next, count = 1) {
    const actual = text.split(old).length - 1;
    if (actual !== count) throw new Error(`Expected ${count} matches, got ${actual}: ${old.slice(0,100)}`);
    return text.split(old).join(next);
  }
  async function edit(name, transform) {
    const file = path.join(core, name);
    const original = (await fs.readFile(file)).toString('latin1');
    const nl = original.includes('\r\n') ? '\r\n' : '\n';
    const modified = transform(original.replaceAll('\r\n', '\n')).replaceAll('\n', nl);
    await fs.writeFile(file, Buffer.from(modified, 'latin1'));
    const previous = manifest.files.find(item => item.name === name);
    if (previous) previous.modified = hash(modified);
    else manifest.files.push({name, original: hash(original), modified: hash(modified)});
  }
  const inc = text => replace(text, '#include "CvGameCoreDLLPCH.h"', '#include "CvGameCoreDLLPCH.h"\n#include "NativeCivs.h"');
  await fs.copyFile(path.join(repoRoot, 'tools/native-civs/NativeCivs.h'), path.join(core, 'NativeCivs.h'));
  await fs.copyFile(path.join(repoRoot, 'tools/native-civs/NativeExtraCivs.h'), path.join(core, 'NativeExtraCivs.h'));
  await fs.copyFile(path.join(repoRoot, 'tools/native-civs/NativeCivState.h'), path.join(core, 'NativeCivState.h'));
  const movementHelper = (await fs.readFile(path.join(repoRoot, 'tools/paraguay/ParaguayMovement.inc'), 'utf8')).replaceAll('\r\n', '\n');
  await edit('CvUnitMovement.cpp', text => {
    text = replace(text, '#include "CvGameCoreUtils.h"', '#include "CvGameCoreUtils.h"\n' + movementHelper);
    const start = text.indexOf('int CvUnitMovement::MovementCost(');
    const end = text.indexOf('bool CvUnitMovement::ConsumesAllMoves(', start);
    if (start < 0 || end < 0) throw new Error('Movement function bounds missing');
    let body = text.slice(start, end);
    body = replace(body, 'return GC.getMOVE_DENOMINATOR();', 'return ParaguayMovementCost(pUnit, pFromPlot, pToPlot, GC.getMOVE_DENOMINATOR());', 2);
    body = replace(body, 'return std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost)));',
      'return ParaguayMovementCost(pUnit, pFromPlot, pToPlot, std::max(1, std::min(iRegularCost, std::min(iRouteCost, iRouteFlatCost))));', 2);
    return text.slice(0, start) + body + text.slice(end);
  });
  await edit('CvCity.cpp', text => {
    text = inc(text);
    text = replace(text, 'int iLocalHappiness = GetBaseHappinessFromBuildings();',
      'int iLocalHappiness = GetBaseHappinessFromBuildings();\n\tif (plot()->isRiver() && NativeCivs::Civ(getOwner(), "CIVILIZATION_BINGUS")) ++iLocalHappiness;');
    text = replace(text, 'return m_aiBaseYieldRateFromBuildings[eIndex] + GetGarrisonYieldBonus(eIndex);',
      'return m_aiBaseYieldRateFromBuildings[eIndex] + GetGarrisonYieldBonus(eIndex) + NativeCivs::CityYield(this, eIndex);');
    text = replace(text, 'return m_aiBaseYieldRateFromBuildings[eIndex];',
      'return m_aiBaseYieldRateFromBuildings[eIndex] + NativeCivs::CityYield(this, eIndex);');
    text = replace(text, 'return m_aiRiverPlotYield[eIndex];',
      'return m_aiRiverPlotYield[eIndex] + NativeCivs::RiverGold(this, eIndex);');
    text = replace(text, '\taddProductionExperience(pUnit, false, true);',
      '\tNativeCivs::Trained(this, pUnit);\n\taddProductionExperience(pUnit, false, true);');
    text = replace(text, '\t\t\t\tCvUnit* pUnit = kPlayer.getUnit(iResult);\n#ifdef SKIRM_COMMERCE',
      '\t\t\t\tCvUnit* pUnit = kPlayer.getUnit(iResult);\n\t\t\t\tif (pUnit->IsCombatUnit() && NativeCivs::Trait(getOwner(), "TRAIT_TRIUMVIRATE")) pUnit->changeExperience(15);\n#ifdef SKIRM_COMMERCE');
    return text;
  });
  await edit('CvPlayer.cpp', text => {
    text = inc(text);
    return replace(text, 'return m_iUnitPurchaseCostModifier;',
      'return m_iUnitPurchaseCostModifier + (NativeCivs::Trait(GetID(), "TRAIT_TRIUMVIRATE") ? -20 : 0);');
  });
  await edit('CvUnit.cpp', text => {
    text = inc(text);
    text = replace(text, 'return (m_pUnitInfo->GetMoves() + getExtraMoves() + thisTeam.getExtraMoves(eDomain)',
      'return (m_pUnitInfo->GetMoves() + NativeCivs::LandMoves(this) + getExtraMoves() + thisTeam.getExtraMoves(eDomain)', 2);
    text = replace(text, 'return m_pUnitInfo->GetRangedCombat();',
      'return NativeCivs::AjawRanged(this, m_pUnitInfo->GetRangedCombat());');
    text = replace(text, '// Generic combat bonus\n\tiTempModifier = getExtraCombatPercent();',
      '// Generic combat bonus\n\tiModifier += NativeCivs::RiverCombat(this, plot());\n\tiTempModifier = getExtraCombatPercent();');
    text = replace(text, '// Generic Attack bonus\n\tiTempModifier = getAttackModifier();',
      '// Generic Attack bonus\n\tiModifier += NativeCivs::PackAttack(this, pFromPlot ? pFromPlot : plot());\n\tiTempModifier = getAttackModifier();');
    text = replace(text, '// Extra combat percent\n\tiModifier = getExtraCombatPercent();',
      '// Extra combat percent\n\tiModifier = getExtraCombatPercent() + NativeCivs::RiverCombat(this, plot());\n\tif (bAttacking) iModifier += NativeCivs::PackAttack(this, plot());');
    text = replace(text, 'bool CvUnit::canAcquirePromotion(PromotionTypes ePromotion) const\n{\n\tVALIDATE_OBJECT',
      'bool CvUnit::canAcquirePromotion(PromotionTypes ePromotion) const\n{\n\tVALIDATE_OBJECT\n\tif (!NativeCivs::CanPromote(this, ePromotion)) return false;');
    text = replace(text, '\tsetName(pUnit->getNameNoDesc());',
      '\tNativeCivs::Converted(this);\n\tsetName(pUnit->getNameNoDesc());');
    text = replace(text, '\t\tLuaSupport::CallHook(pkScriptSystem, "UnitPrekill", args.get(), bResult);',
      '\t\tLuaSupport::CallHook(pkScriptSystem, "UnitPrekill", args.get(), bResult);');
    // Grant outside the optional Lua subsystem, at the same phase as UnitPrekill.
    const hook = '\tif (pkScriptSystem) \n\t{\n\t\tCvLuaArgsHandle args;\n\t\targs->Push(((int)getOwner()));\n\t\targs->Push(GetID());\n\t\targs->Push(getUnitType());';
    text = replace(text, hook, '\tNativeCivs::Lost(this, ePlayer);\n' + hook);
    return text;
  });
  await edit('CvTradeClasses.h', text => replace(text,
    'static UnitTypes GetTradeUnit (DomainTypes eDomain);',
    'static UnitTypes GetTradeUnit (DomainTypes eDomain, PlayerTypes eOwner = NO_PLAYER);'));
  await edit('CvTradeClasses.cpp', text => {
    text = inc(text);
    text = replace(text, 'GetTradeUnit(m_aTradeConnections[ui].m_eDomain)', 'GetTradeUnit(m_aTradeConnections[ui].m_eDomain, m_aTradeConnections[ui].m_eOriginOwner)', 5);
    text = replace(text, 'CvPlayerTrade::GetTradeUnit(kTradeConnection.m_eDomain)', 'CvPlayerTrade::GetTradeUnit(kTradeConnection.m_eDomain, kTradeConnection.m_eOriginOwner)');
    text = replace(text, 'UnitTypes eUnitType = GetTradeUnit(eDomain);', 'UnitTypes eUnitType = GetTradeUnit(eDomain, m_pPlayer->GetID());');
    text = replace(text, 'GetTradeUnit(pConnection->m_eDomain)', 'GetTradeUnit(pConnection->m_eDomain, pConnection->m_eOriginOwner)', 3);
    text = replace(text, 'UnitTypes CvPlayerTrade::GetTradeUnit (DomainTypes eDomain)', 'UnitTypes CvPlayerTrade::GetTradeUnit (DomainTypes eDomain, PlayerTypes eOwner)');
    const start = text.indexOf('UnitTypes CvPlayerTrade::GetTradeUnit (');
    const end = text.indexOf('\n}', start);
    let body = text.slice(start, end);
    body = replace(body, 'return eUnitType;', 'return eDomain == DOMAIN_LAND ? NativeCivs::TradeUnit(eUnitType, eOwner) : eUnitType;');
    return text.slice(0, start) + body + text.slice(end);
  });
  await edit('Lua/CvLuaGame.cpp', text => {
    text = replace(text, 'void CvLuaGame::RegisterMembers(lua_State* L)\n{',
      'static int NativeCivRulesVersion(lua_State* L)\n{\n\tlua_pushinteger(L, 1);\n\treturn 1;\n}\n\nvoid CvLuaGame::RegisterMembers(lua_State* L)\n{\n\tRegisterMethod(L, NativeCivRulesVersion, "GetNativeCivRulesVersion");');
    return text;
  });
  const extras = text => text.includes('#include "NativeCivs.h"') ?
    replace(text, '#include "NativeCivs.h"', '#include "NativeExtraCivs.h"') :
    replace(text, '#include "CvGameCoreDLLPCH.h"', '#include "CvGameCoreDLLPCH.h"\n#include "NativeExtraCivs.h"');
  await edit('CvCity.cpp', text => {
    text = extras(text);
    return replace(text, 'm_pCityBuildings->SetNumRealBuilding(eBuildingType, m_pCityBuildings->GetNumRealBuilding(eBuildingType) + 1);',
      'm_pCityBuildings->SetNumRealBuilding(eBuildingType, m_pCityBuildings->GetNumRealBuilding(eBuildingType) + 1);\n\tNativeCivs::Gym(this, eBuildingType);');
  });
  await edit('CvPlayer.cpp', text => {
    text = extras(text);
    text = replace(text, 'return m_iUnitUpgradeCostMod;',
      'return std::max(GC.getUNIT_UPGRADE_COST_DISCOUNT_MAX(), (int)m_iUnitUpgradeCostMod - (NativeCivs::Civ(GetID(), "CIVILIZATION_POKEMON") ? 33 : 0));');
    const hook = '\tICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();\n\tif(pkScriptSystem)\n\t{\n\t\tCvLuaArgsHandle args;\n\t\targs->Push(GetID());\n\n\t\tbool bResult;\n\t\tLuaSupport::CallHook(pkScriptSystem, "PlayerDoTurn", args.get(), bResult);';
    return replace(text, hook, '\tNativeCivs::CreativeTurn(*this);\n' + hook);
  });
  await edit('CvUnit.cpp', text => {
    text = extras(text);
    text = replace(text, 'NativeCivs::Converted(this);', 'NativeCivs::Converted(this);\n\tNativeCivs::SteveOwner(this);');
    text = replace(text, 'bool CvUnit::canHurry(const CvPlot* pPlot, bool bTestVisible) const\n{',
      'bool CvUnit::canHurry(const CvPlot* pPlot, bool bTestVisible) const\n{\n\tif (getUnitType() == NativeCivs::Id("UNIT_MINECRAFT_STEVE") || getUnitType() == NativeCivs::Id("UNIT_MINECRAFT_STEVE_USED"))\n\t{\n\t\tconst CvCity* city = pPlot ? pPlot->getPlotCity() : NULL;\n\t\treturn !isDelayedDeath() && movesLeft() > 0 && NativeCivs::Civ(getOwner(), "CIVILIZATION_MINECRAFT") && city && city->getOwner() == getOwner() && NativeCivs::Building(city, "BUILDING_MINECRAFT_CRAFTING_TABLE") && city->isProduction() && !city->isProductionProcess();\n\t}');
    text = replace(text, 'int CvUnit::getHurryProduction(const CvPlot* pPlot) const\n{',
      'int CvUnit::getHurryProduction(const CvPlot* pPlot) const\n{\n\tif (getUnitType() == NativeCivs::Id("UNIT_MINECRAFT_STEVE") || getUnitType() == NativeCivs::Id("UNIT_MINECRAFT_STEVE_USED")) return 10;');
    text = replace(text, 'bool CvUnit::canBuild(const CvPlot* pPlot, BuildTypes eBuild, bool bTestVisible, bool bTestGold) const\n{\n\tVALIDATE_OBJECT',
      'bool CvUnit::canBuild(const CvPlot* pPlot, BuildTypes eBuild, bool bTestVisible, bool bTestGold) const\n{\n\tVALIDATE_OBJECT\n\tif (eBuild == NativeCivs::Id("BUILD_MINECRAFT_INSTANT"))\n\t\treturn getUnitType() == NativeCivs::Id("UNIT_MINECRAFT_STEVE") && NativeCivs::SteveResourceBuild(this, pPlot) != NO_BUILD;');
    text = replace(text, 'bool CvUnit::build(BuildTypes eBuild)\n{\n\tVALIDATE_OBJECT',
      'bool CvUnit::build(BuildTypes eBuild)\n{\n\tVALIDATE_OBJECT\n\tif (eBuild == NativeCivs::Id("BUILD_MINECRAFT_INSTANT")) return NativeCivs::SteveBuild(this);');
    text = replace(text, 'void CvUnit::SetOriginalOwner(PlayerTypes ePlayer)\n{\n\tm_eOriginalOwner = ePlayer;',
      'void CvUnit::SetOriginalOwner(PlayerTypes ePlayer)\n{\n\tm_eOriginalOwner = ePlayer;\n\tNativeCivs::SteveOwner(this);');
    // The init hook is after the starting movement pool is assigned. Steve's
    // charge does not change movement, and is subsequently stripped on transfer.
    const hook = '\t\tLuaSupport::CallHook(pkScriptSystem, "UnitCreated", args.get(), bResult);';
    text = replace(text, hook, '\t\tLuaSupport::CallHook(pkScriptSystem, "UnitCreated", args.get(), bResult);');
    const after = '\tif(bSetupGraphical)';
    const init = text.indexOf('"UnitCreated"');
    const at = text.indexOf(after, init);
    if (at < 0) throw new Error('Unit init end missing');
    return text.slice(0, at) + '\tNativeCivs::SteveCreated(this);\n\n' + text.slice(at);
  });
  await edit('CvTeam.cpp', text => {
    text = extras(text);
    const hook = '\tif(pkScriptSystem)\n\t{\n\t\tCvLuaArgsHandle args(3);\n\t\targs->Push(GetID());\n\t\targs->Push(eTech);\n\t\targs->Push(iChange);';
    return replace(text, hook, '\tNativeCivs::CreativeTech(GetID(), eTech, iChange);\n' + hook);
  });
  await edit('CvDllNetMessageHandler.cpp', text => {
    text = extras(text);
    text = replace(text, 'void CvDllNetMessageHandler::ResponseMayaBonusChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)\n{',
      'void CvDllNetMessageHandler::ResponseMayaBonusChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)\n{\n\tif (NativeCivs::CreativeChoice(ePlayer, eGreatPersonUnit)) return;');
    return replace(text, 'void CvDllNetMessageHandler::ResponseGreatPersonChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)\n{',
      'void CvDllNetMessageHandler::ResponseGreatPersonChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)\n{\n\tif (NativeCivs::CreativeChoice(ePlayer, eGreatPersonUnit)) return;');
  });
  await edit('Lua/CvLuaGame.cpp', text => {
    // This TU uses a different PCH include list; insert before the native API.
    text = replace(text, 'static int NativeCivRulesVersion(lua_State* L)',
      '#include "../NativeExtraCivs.h"\n\nstatic int NativeMinecraftState(lua_State* L)\n{\n\tlua_pushinteger(L, NativeCivs::CreativeStateValue((PlayerTypes)lua_tointeger(L, 1), (int)lua_tointeger(L, 2)));\n\treturn 1;\n}\n\nstatic int NativeCivRulesVersion(lua_State* L)');
    return replace(text, 'RegisterMethod(L, NativeCivRulesVersion, "GetNativeCivRulesVersion");',
      'RegisterMethod(L, NativeCivRulesVersion, "GetNativeCivRulesVersion");\n\tRegisterMethod(L, NativeMinecraftState, "GetNativeMinecraftState");');
  });
  await edit('Lua/CvLuaGame.cpp', text => {
    text = replace(text, 'static int NativeCivRulesVersion(lua_State* L)',
      'static int NativeCreativeNotificationType(lua_State* L)\n{\n\tlua_pushinteger(L, (int)NativeCivs::CreativeNotificationType());\n\treturn 1;\n}\n\nstatic int NativeCivRulesVersion(lua_State* L)');
    return replace(text, 'RegisterMethod(L, NativeMinecraftState, "GetNativeMinecraftState");',
      'RegisterMethod(L, NativeMinecraftState, "GetNativeMinecraftState");\n\tRegisterMethod(L, NativeCreativeNotificationType, "GetNativeCreativeNotificationType");');
  });
  await edit('CvNotifications.cpp', text => {
    text = extras(text);
    const dismissStart=text.indexOf('bool CvNotifications::MayUserDismiss(');
    const dismissEnd=text.indexOf('void CvNotifications::Rebroadcast(',dismissStart);
    let section=text.slice(dismissStart,dismissEnd);
    section=replace(section,'\t\t\tswitch(m_aNotifications[iIndex].m_eNotificationType)',
      '\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType()) return !NativeCivs::CreativePending(GET_PLAYER(m_ePlayer));\n\t\t\tswitch(m_aNotifications[iIndex].m_eNotificationType)');
    text=text.slice(0,dismissStart)+section+text.slice(dismissEnd);
    const blockStart=text.indexOf('bool CvNotifications::GetEndTurnBlockedType(');
    const blockEnd=text.indexOf('int CvNotifications::GetNumNotifications(',blockStart);
    section=text.slice(blockStart,blockEnd);
    section=replace(section,'\t\t\tswitch(m_aNotifications[iIndex].m_eNotificationType)',
      '\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType() && !IsNotificationExpired(iIndex))\n\t\t\t{\n\t\t\t\teBlockingType = ENDTURN_BLOCKING_MAYA_LONG_COUNT;\n\t\t\t\tiNotificationIndex = m_aNotifications[iIndex].m_iLookupIndex;\n\t\t\t\treturn true;\n\t\t\t}\n\t\t\tswitch(m_aNotifications[iIndex].m_eNotificationType)');
    text=text.slice(0,blockStart)+section+text.slice(blockEnd);
    text=replace(text,'void CvNotifications::Activate(Notification& notification)\n{',
      'void CvNotifications::Activate(Notification& notification)\n{\n\tif (notification.m_eNotificationType == NativeCivs::CreativeNotificationType())\n\t{\n\t\tif (NativeCivs::CreativePending(GET_PLAYER(m_ePlayer)) && notification.m_iExtraGameData == GC.getGame().getGameTurn())\n\t\t{\n\t\t\tCvPopupInfo popup(BUTTONPOPUP_CHOOSE_MAYA_BONUS, m_ePlayer, 1296257618, notification.m_iExtraGameData);\n\t\t\tGC.GetEngineUserInterface()->AddPopup(popup);\n\t\t}\n\t\treturn;\n\t}');
    text=replace(text,'bool CvNotifications::IsNotificationExpired(int iIndex)\n{',
      'bool CvNotifications::IsNotificationExpired(int iIndex)\n{\n\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType())\n\t\treturn m_aNotifications[iIndex].m_iExtraGameData != GC.getGame().getGameTurn() || !NativeCivs::CreativePending(GET_PLAYER(m_ePlayer));');
    return replace(text,'bool CvNotifications::IsNotificationTypeEndOfTurnExpired(NotificationTypes eNotificationType, int iForSpecificEntry /*= -1*/)\n{',
      'bool CvNotifications::IsNotificationTypeEndOfTurnExpired(NotificationTypes eNotificationType, int iForSpecificEntry /*= -1*/)\n{\n\tif (eNotificationType == NativeCivs::CreativeNotificationType()) return false;');
  });
  await applyBalance(sourceRoot, repoRoot);
  await churchCombat(sourceRoot);
  await skyrim(sourceRoot);
  await assassin(sourceRoot);
  await simcity(sourceRoot);
  // Rehash files after the restored Dracula and Legalism changes.
  for (const item of manifest.files) item.modified = hash((await fs.readFile(path.join(core,item.name))).toString('latin1'));
  for (const name of ['CvPlayer.h','CvTraitClasses.cpp','CvTraitClasses.h','CvUnitCombat.cpp']) {
    const bytes=await fs.readFile(path.join(core,name));
    manifest.files.push({name,modified:hash(bytes.toString('latin1'))});
  }
  manifest.helpers = [];
  for (const name of ['NativeCivs.h','NativeExtraCivs.h','NativeCivState.h']) {
    const bytes = await fs.readFile(path.join(core,name));
    manifest.helpers.push({name,sha256:crypto.createHash('sha256').update(bytes).digest('hex')});
  }
  await fs.writeFile(path.join(sourceRoot, 'native-civs-manifest.json'), JSON.stringify(manifest, null, 2) + '\n');
  return manifest;
}
