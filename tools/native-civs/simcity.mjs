import fs from 'node:fs/promises';
import path from 'node:path';
// Sim City hooks: peace and Rocket Scientists yield modifiers, building Science,
// City Founder rewards and Rocket Scientists as the Sim City Apollo Program. Rocket Scientists never
// changes the Apollo count; the rules that need "the space race has started" read SpaceRaceProjectCount.
export async function simcity(sourceRoot) {
 const core=path.join(sourceRoot,'CvGameCoreDLL_Expansion2');
 async function edit(name,transform){
  const p=path.join(core,name);const original=(await fs.readFile(p)).toString('latin1');
  const s=transform(original.replaceAll('\r\n','\n'));
  await fs.writeFile(p,Buffer.from(original.includes('\r\n')?s.replaceAll('\n','\r\n'):s,'latin1'));
 }
 const once=(s,a,b)=>{if(s.split(a).length!==2)throw Error('Unexpected Sim City source anchor '+a.slice(0,80));return s.replace(a,b);};
 const all=(s,a,b,n)=>{if(s.split(a).length!==n+1)throw Error('Unexpected Sim City source anchor '+a.slice(0,80));return s.split(a).join(b);};
 await edit('CvCity.cpp',s=>{
  const player='\t\tGC.getGame().BuildProdModHelpText(toolTipSink, "TXT_KEY_PRODMOD_YIELD_PLAYER", iTempMod);\n';
  s=once(s,player,player+'\n\t// Sim City: peace and Rocket Scientists modifiers\n\tiModifier += NativeCivs::SimCityModifier(this, eIndex, toolTipSink);\n');
  return all(s,'NativeCivs::CityYield(this, eIndex)','NativeCivs::CityYield(this, eIndex) + NativeCivs::SimCityBuildingScience(this, eIndex)',2);
 });
 await edit('CvUnit.cpp',s=>once(s,'\tkPlayer.found(getX(), getY());\n#endif\n',
  '\tkPlayer.found(getX(), getY());\n#endif\n\tNativeCivs::SimCityFounded(this, pPlot);\n'));
 const include=s=>s.includes('#include "NativeCivs.h"')||s.includes('#include "NativeExtraCivs.h"')?s:once(s,'#include "CvGameCoreDLLPCH.h"','#include "CvGameCoreDLLPCH.h"\n#include "NativeCivs.h"');
 await edit('CvPlayer.cpp',s=>{
  const start=s.indexOf('bool CvPlayer::canCreate(ProjectTypes eProject, bool bContinue, bool bTestVisible) const\n{');
  if(start<0)throw Error('Missing CvPlayer::canCreate');
  s=s.slice(0,start)+once(s.slice(start),'\t// No projects for barbs\n','\tif (!NativeCivs::SimCityCanCreate(GetID(), eProject, bContinue, bTestVisible)) return false;\n\n\t// No projects for barbs\n');
  s=once(s,'if(GET_TEAM(getTeam()).getProjectCount(ePrereqProject) == 0)','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(getTeam()), ePrereqProject) == 0)');
  return once(s,'if(GET_TEAM(getTeam()).getProjectCount((ProjectTypes)iI) < pProjectInfo.GetProjectsNeeded(iI))','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(getTeam()), (ProjectTypes)iI) < pProjectInfo.GetProjectsNeeded(iI))');
 });
 await edit('CvCity.cpp',s=>{
  s=once(s,'if(isCapital() && thisTeam.getProjectCount((ProjectTypes)ApolloProgram) == 1)','if(isCapital() && NativeCivs::SpaceRaceProjectCount(thisTeam, (ProjectTypes)ApolloProgram) == 1)');
  return once(s,'\tif(eProjectType == ApolloProgram)\n\t{\n\t\tCvCity* theCapital','\tif(eProjectType == ApolloProgram || NativeCivs::IsRocketScientists(eProjectType))\n\t{\n\t\tCvCity* theCapital');
 });
 await edit('CvEconomicAI.cpp',s=>once(include(s),'if(GET_TEAM(pPlayer->getTeam()).getProjectCount(eApolloProgram) > 0)','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(pPlayer->getTeam()), eApolloProgram) > 0)'));
 await edit('CvGrandStrategyAI.cpp',s=>{
  s=once(include(s),'if(GET_TEAM(m_pPlayer->getTeam()).getProjectCount(eApolloProgram) > 0)','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(m_pPlayer->getTeam()), eApolloProgram) > 0)');
  return once(s,'if(GET_TEAM(eTeam).getProjectCount(eApolloProgram) > 0)','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(eTeam), eApolloProgram) > 0)');
 });
 await edit('CvHomelandAI.cpp',s=>all(include(s),'if(GET_TEAM(m_pPlayer->getTeam()).getProjectCount(eApolloProgram) > 0)','if(NativeCivs::SpaceRaceProjectCount(GET_TEAM(m_pPlayer->getTeam()), eApolloProgram) > 0)',2));
 // Lua only reads this count for the victory screen, which then shows the space race as started.
 await edit('Lua/CvLuaTeam.cpp',s=>once(once(s,'#include <CvGameCoreDLLPCH.h>\n','#include <CvGameCoreDLLPCH.h>\n#include "../NativeCivs.h"\n'),
  'return BasicLuaMethod(L, &CvTeam::getProjectCount);','CvTeam* pkTeam = GetInstance(L);\n\tlua_pushinteger(L, NativeCivs::SpaceRaceProjectCount(*pkTeam, (ProjectTypes)lua_tointeger(L, 2)));\n\treturn 1;'));
}
