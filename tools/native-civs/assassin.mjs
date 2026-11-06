import fs from 'node:fs/promises';
import path from 'node:path';
// Assassin's Creed hooks: Assassin melee damage, Behind Enemy Lines sight and Stonemason's Temple at turn start.
// Runs after skyrim.mjs, which adds the NativeCivs include to CvUnitCombat.cpp.
export async function assassin(sourceRoot) {
 const core=path.join(sourceRoot,'CvGameCoreDLL_Expansion2');
 async function edit(name,transform){
  const p=path.join(core,name);const original=(await fs.readFile(p)).toString('latin1');
  const s=transform(original.replaceAll('\r\n','\n'));
  await fs.writeFile(p,Buffer.from(original.includes('\r\n')?s.replaceAll('\n','\r\n'):s,'latin1'));
 }
 const once=(s,a,b)=>{if(s.split(a).length!==2)throw Error('Unexpected Assassin source anchor '+a.slice(0,80));return s.replace(a,b);};
 await edit('CvPlayer.cpp',s=>once(s,'\tNativeCivs::SkyrimTurn(*this);','\tNativeCivs::SkyrimTurn(*this);\n\tNativeCivs::AssassinTurn(*this);\n\tNativeCivs::StonemasonTurn(*this);'));
 await edit('CvUnitCombat.cpp',s=>{
  const start=s.indexOf('void CvUnitCombat::GenerateMeleeCombatInfo(');const end=s.indexOf('void CvUnitCombat::ResolveMeleeCombat(',start);
  if(start<0||end<start)throw Error('Missing melee combat function');
  const damage='\t\tint iDefenderDamageInflicted = pkDefender->getCombatDamage(iDefenderStrength, iAttackerStrength, pkDefender->getDamage(), /*bIncludeRand*/ false, /*bAttackerIsCity*/ false, /*bDefenderIsCity*/ false);\n';
  const body=once(s.slice(start,end),damage,damage+
   '\t\tiAttackerDamageInflicted = NativeCivs::AssassinDamage(&kAttacker, pkDefender, iAttackerDamageInflicted);\n'+
   '\t\tiDefenderDamageInflicted = NativeCivs::AssassinDamage(pkDefender, &kAttacker, iDefenderDamageInflicted);\n');
  return s.slice(0,start)+body+s.slice(end);
 });
 await edit('CvNotifications.cpp',s=>{
  s=once(s,'void CvNotifications::Activate(Notification& notification)\n{\n','void CvNotifications::Activate(Notification& notification)\n{\n\tif (NativeCivs::IsAssassinNotification(notification.m_eNotificationType, notification.m_iExtraGameData))\n\t{\n\t\tif (m_ePlayer == GC.getGame().getActivePlayer() && !NativeCivs::AssassinNotificationExpired(m_ePlayer, notification.m_iX, notification.m_iY))\n\t\t{\n\t\t\t// UI/InGame/InGame.lua opens the city like a banner click; CvGame::CanOpenCityScreen allows it\n\t\t\tICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();\n\t\t\tif (pkScriptSystem)\n\t\t\t{\n\t\t\t\tCvLuaArgsHandle args;\n\t\t\t\targs->Push(notification.m_iX);\n\t\t\t\targs->Push(notification.m_iY);\n\t\t\t\tbool bResult;\n\t\t\t\tLuaSupport::CallHook(pkScriptSystem, "SkirmAssassinOpenCity", args.get(), bResult);\n\t\t\t}\n\t\t\t// Blocks only until first opened, then stays so the city can be reopened until the sight ends; notifications are local to this machine\n\t\t\tnotification.m_iGameDataIndex = 1;\n\t\t}\n\t\treturn;\n\t}\n');
  s=once(s,'bool CvNotifications::IsNotificationExpired(int iIndex)\n{\n','bool CvNotifications::IsNotificationExpired(int iIndex)\n{\n\tif (NativeCivs::IsAssassinNotification(m_aNotifications[iIndex].m_eNotificationType, m_aNotifications[iIndex].m_iExtraGameData))\n\t\treturn NativeCivs::AssassinNotificationExpired(m_ePlayer, m_aNotifications[iIndex].m_iX, m_aNotifications[iIndex].m_iY);\n');
  s=once(s,'\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType()) return !NativeCivs::CreativePending(GET_PLAYER(m_ePlayer));','\t\t\tif (NativeCivs::IsAssassinNotification(m_aNotifications[iIndex].m_eNotificationType, m_aNotifications[iIndex].m_iExtraGameData)) return false;\n\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType()) return !NativeCivs::CreativePending(GET_PLAYER(m_ePlayer));');
  return once(s,'\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType() && !IsNotificationExpired(iIndex))','\t\t\tif (NativeCivs::IsAssassinNotification(m_aNotifications[iIndex].m_eNotificationType, m_aNotifications[iIndex].m_iExtraGameData) && m_aNotifications[iIndex].m_iGameDataIndex != 1 && !IsNotificationExpired(iIndex))\n\t\t\t{\n\t\t\t\teBlockingType = ENDTURN_BLOCKING_MAYA_LONG_COUNT;\n\t\t\t\tiNotificationIndex = m_aNotifications[iIndex].m_iLookupIndex;\n\t\t\t\treturn true;\n\t\t\t}\n\t\t\tif (m_aNotifications[iIndex].m_eNotificationType == NativeCivs::CreativeNotificationType() && !IsNotificationExpired(iIndex))');
 });
 await edit('CvGame.cpp',s=>{
  s=once(s,'#include "CvGameCoreDLLPCH.h"','#include "CvGameCoreDLLPCH.h"\n#include "NativeCivs.h"');
  const start=s.indexOf('bool CvGame::CanOpenCityScreen(PlayerTypes eOpener, CvCity* pCity)');
  if(start<0)throw Error('Missing CanOpenCityScreen');
  const anchor='#ifdef SKIRM_CONTROLCHANGES\n';
  const at=s.indexOf(anchor,start);
  if(at<0||at-start>400)throw Error('Unexpected CanOpenCityScreen body');
  return s.slice(0,at)+'\tif (NativeCivs::AssassinCanOpenCity(eOpener, pCity))\n\t{\n\t\treturn true;\n\t}\n'+s.slice(at);
 });
}
