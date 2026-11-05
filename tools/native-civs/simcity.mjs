import fs from 'node:fs/promises';
import path from 'node:path';
// Sim City hooks: peace and Rocket Scientists yield modifiers, building Science,
// City Founder rewards and Rocket Scientists as the Sim City Apollo Program.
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
 await edit('CvPlayer.cpp',s=>{
  const start=s.indexOf('bool CvPlayer::canCreate(ProjectTypes eProject, bool bContinue, bool bTestVisible) const\n{');
  if(start<0)throw Error('Missing CvPlayer::canCreate');
  return s.slice(0,start)+once(s.slice(start),'\t// No projects for barbs\n','\tif (!NativeCivs::SimCityCanCreate(GetID(), eProject)) return false;\n\n\t// No projects for barbs\n');
 });
 await edit('CvTeam.cpp',s=>once(s,'\t\tGC.getGame().incrementProjectCreatedCount(eIndex, iChange);\n',
  '\t\tGC.getGame().incrementProjectCreatedCount(eIndex, iChange);\n\t\tNativeCivs::SimCityProjectCount(*this, eIndex, iChange);\n'));
}
