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
