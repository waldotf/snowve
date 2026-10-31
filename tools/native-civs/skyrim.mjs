import fs from 'node:fs/promises';
import path from 'node:path';
// Skyrim hooks: Fus Ro Dah terrain/push, arrow-to-the-knee deaths and the per-turn Faith.
// Sovngarde Faith is part of NativeCivs::Lost, which prepare.mjs already hooks.
export async function skyrim(sourceRoot) {
 const core=path.join(sourceRoot,'CvGameCoreDLL_Expansion2');
 async function edit(name,transform){
  const p=path.join(core,name);const original=(await fs.readFile(p)).toString('latin1');
  const s=transform(original.replaceAll('\r\n','\n'));
  await fs.writeFile(p,Buffer.from(original.includes('\r\n')?s.replaceAll('\n','\r\n'):s,'latin1'));
 }
 const once=(s,a,b)=>{if(s.split(a).length!==2)throw Error('Unexpected Skyrim source anchor '+a.slice(0,80));return s.replace(a,b);};
 await edit('CvUnit.cpp',s=>once(s,'\t\tiTempModifier = pInPlot->defenseModifier(getTeam(), (pAttacker != NULL) ? pAttacker->ignoreBuildingDefense() : true);',
  '\t\tiTempModifier = pInPlot->defenseModifier(getTeam(), (pAttacker != NULL) ? pAttacker->ignoreBuildingDefense() : true);\n\t\tiTempModifier -= NativeCivs::FusRoDahTerrain(pAttacker, pInPlot);'));
 await edit('CvPlayer.cpp',s=>once(s,'\tNativeCivs::CreativeTurn(*this);','\tNativeCivs::CreativeTurn(*this);\n\tNativeCivs::SkyrimTurn(*this);'));
 await edit('CvUnitCombat.cpp',s=>{
  s=once(s,'#include "CvGameCoreDLLPCH.h"','#include "CvGameCoreDLLPCH.h"\n#include "NativeCivs.h"');
  const melee='\t\tiAttackerDamageDelta = pkAttacker->changeDamage(iDefenderDamageInflicted, pkDefender->getOwner(), -1.f);\t\t// Signal that we don\'t want the popup text.  It will be added later when the unit is at its final location\n';
  s=once(s,melee,melee+'\t\tNativeCivs::CombatDeaths(pkAttacker, pkDefender);\n');
  s=once(s,'\t\t\t\t\tpkDefender->DoFallBackFromMelee(*pkAttacker);','\t\t\t\t\tif (pkDefender->DoFallBackFromMelee(*pkAttacker)) NativeCivs::FellBack(pkAttacker);');
  const start=s.indexOf('void CvUnitCombat::ResolveRangedUnitVsCombat(');const end=s.indexOf('void CvUnitCombat::ResolveRangedCityVsUnitCombat(',start);
  if(start<0||end<start)throw Error('Missing ranged combat function');
  let body=s.slice(start,end);
  body=once(body,'\t\t\t\t\tpkAttacker->changeDamage(iDamageToAttacker, pkDefender->getOwner());\n',
   '\t\t\t\t\tpkAttacker->changeDamage(iDamageToAttacker, pkDefender->getOwner());\n\t\t\t\t\tNativeCivs::CombatDeaths(pkAttacker, pkDefender);\n');
  body=once(body,'\t\t\t\t\t//set damage but don\'t update entity damage visibility\n\t\t\t\t\tpkDefender->changeDamage(iDamage, pkAttacker->getOwner());\n',
   '\t\t\t\t\t//set damage but don\'t update entity damage visibility\n\t\t\t\t\tpkDefender->changeDamage(iDamage, pkAttacker->getOwner());\n\t\t\t\t\tNativeCivs::CombatDeaths(pkAttacker, pkDefender);\n');
  return s.slice(0,start)+body+s.slice(end);
 });
}
