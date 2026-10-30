import {churchData,churchText} from './church-data.mjs';
import {balanceData,balanceText} from './balance-data.mjs';
import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';
import {calendarUI} from './calendar-ui.mjs';
import {wallachiaArt} from './wallachia-art.mjs';
import {connectWallachiaResources} from './wallachia-resources.mjs';

export const version = '8.5.3-B3.3-NativeCivs-PR1.6';
export const folderName = 'Malros-Native-Civs-PR1.6';
const rules = ['Paraguay','Bingus','Atlantis','Triumvirate','Tikal','Olmec','Oregon','Rlyeh','Pokemon','Wallachia','Minecraft'];
function once(text, old, next) {
  if (text.split(old).length !== 2) throw new Error(`Expected one match: ${old.slice(0,90)}`);
  return text.replace(old,next);
}
export async function stage(modRoot, sourceRoot, repoRoot, options = {}) {
  const destination = path.join(repoRoot,'tools/native-civs/local/release',folderName);
  await fs.mkdir(destination,{recursive:true});
  for (const dir of ['Mods','Override','UI','Map Pack'])
    await fs.cp(path.join(modRoot,dir),path.join(destination,dir),{recursive:true});
  for (const file of ['MPModsPack.Civ5Pkg','zlib1.dll','UpdateRatings.cmd','UpdateRatings.ps1'])
    await fs.copyFile(path.join(modRoot,file),path.join(destination,file));
  const dll = await fs.readFile(path.join(sourceRoot,'BuildOutput/VS2008_ModWin32/CvGameCore_Expansion2.dll'));
  if (!dll.includes(Buffer.from('GetNativeCivRulesVersion')) || !dll.includes(Buffer.from('GetNativeMinecraftState')) || !dll.includes(Buffer.from('GetNativeCreativeNotificationType')))
    throw new Error('Candidate DLL does not contain native civ API');
  await fs.writeFile(path.join(destination,'CvGameCore_Expansion2.dll'),dll);
  const gate = '-- Native Civs PR1 supplies this rule in the paired DLL.\r\nif Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end\r\n';
  for (const name of rules) {
    const file = path.join(destination,`UI/InGame/Skirm${name}.lua`);
    const original = await fs.readFile(file,'utf8');
    if (original.includes('-- Native Civs PR1 supplies')) throw new Error('Already staged');
    await fs.writeFile(file,gate+original);
  }
  const qinFile=path.join(destination,'UI/InGame/SkirmQin.lua');
  let qin=await fs.readFile(qinFile,'utf8');
  qin=once(qin,'pPlayer:ChangeJONSCulture( iCulture );',
    'if not (Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1) then pPlayer:ChangeJONSCulture( iCulture ); end');
  await fs.writeFile(qinFile,qin);
  const coreFile=path.join(destination,'UI/Utilities/SkirmMinecraftCore.lua');
  let core=await fs.readFile(coreFile,'utf8');
  core=once(core,'function M.GetState( pPlayer, iBuilding )',
    'function M.GetState( pPlayer, iBuilding )\r\n\tif Game.GetNativeMinecraftState then return Game.GetNativeMinecraftState(pPlayer:GetID(), iBuilding); end');
  core=once(core,'local frame = SkirmMinecraftChoice.Encode(iTurn, tOption.Index);',
    'if Game.GetNativeMinecraftState then\r\n\t\tif pCapital == nil then return false; end\r\n\t\tNetwork.SendMayaBonusChoice(pPlayer:GetID(), -1000000000 - iTurn * 16 - tOption.Index);\r\n\t\treturn true;\r\n\tend\r\n\tlocal frame = SkirmMinecraftChoice.Encode(iTurn, tOption.Index);');
  await fs.writeFile(coreFile,core);
  const ingameFile=path.join(destination,'UI/InGame/InGame.lua');
  let ingame=await fs.readFile(ingameFile,'utf8');
  ingame=once(ingame,'ContextPtr:LoadNewContext("SkirmMinecraft")',
    'ContextPtr:LoadNewContext("SkirmMinecraft")\r\nContextPtr:LoadNewContext("SkirmMinecraftPopup")');
  // Steve's real build/hurry missions are shown by the standard unit panel.
  ingame=ingame.replace(/^.*LoadNewContext\("SkirmMinecraftSteveAction"\).*\r?\n/gm,'');
  ingame=ingame.replaceAll('8.5.3-B3.3',version);
  ingame+='\r\nEvents.SequenceGameInitComplete.Add(function()\r\n\tif not Game.GetNativeCivRulesVersion or Game.GetNativeCivRulesVersion() ~= 1 or not Game.GetNativeCreativeNotificationType then\r\n\t\tEvents.GameplayAlertMessage("[COLOR_NEGATIVE_TEXT]Native Civs PR1.6: wrong DLL installed. Use the DLL supplied with this test build.[ENDCOLOR]");\r\n\tend\r\nend);\r\n';
  await fs.writeFile(ingameFile,ingame);
  const dataFile=path.join(destination,'Override/CIV5Units.xml');
  let data=await fs.readFile(dataFile,'utf8');
  data=once(data,'<FreeBuilding>BUILDING_TRIUMVIRATE_CLIENTELA</FreeBuilding>','');
  data=once(data,'<FreeBuildingOnConquest>BUILDING_TRIUMVIRATE_CLIENTELA</FreeBuildingOnConquest>','');
  let removedChurch=0;
  data=data.replace(/<Civilization_BuildingClassOverrides>[\s\S]*?<\/Civilization_BuildingClassOverrides>/g,table=>
    table.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
      if(row.includes('<CivilizationType>CIVILIZATION_WALLACHIA</CivilizationType>') && row.includes('<BuildingType>BUILDING_WALLACHIA_FORTIFIED_CHURCH</BuildingType>')){++removedChurch;return '';}
      return row;
    }));
  if(removedChurch!==1)throw new Error('Expected one Wallachian unique temple override');
  // Keep the legacy database ID reserved while making its old definition inert.
  data=data.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
    if(!row.includes('<Type>BUILDING_WALLACHIA_FORTIFIED_CHURCH</Type>'))return row;
    return row.replace(/<Cost>[^<]*<\/Cost>/,'<Cost>-1</Cost>')
      .replace(/<HurryCostModifier>[^<]*<\/HurryCostModifier>/,'<HurryCostModifier>-1</HurryCostModifier>')
      .replace(/<FreeBuildingThisCity>[^<]*<\/FreeBuildingThisCity>/,'');
  });
  data=data.replace(/<Building_YieldChanges>[\s\S]*?<\/Building_YieldChanges>/g,table=>
    table.replace(/<Row>[\s\S]*?<\/Row>/g,row=>row.includes('<BuildingType>BUILDING_WALLACHIA_FORTIFIED_CHURCH</BuildingType>')?'':row));
  const impaled='<ImprovementType>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</ImprovementType>';
  let removedBaseGold=0, replacedChivalry=0;
  data=data.replace(/<Improvement_Yields>[\s\S]*?<\/Improvement_Yields>/g,table=>
    table.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
      if(row.includes(impaled) && row.includes('<YieldType>YIELD_GOLD</YieldType>')){++removedBaseGold;return '';}
      return row;
    }));
  data=data.replace(/<Improvement_TechYieldChanges>[\s\S]*?<\/Improvement_TechYieldChanges>/g,table=>
    table.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
      if(!row.includes(impaled) || !row.includes('<TechType>TECH_CHIVALRY</TechType>'))return row;
      ++replacedChivalry;
      return row.replace('<YieldType>YIELD_GOLD</YieldType>','<YieldType>YIELD_CULTURE</YieldType>')
        + row.replace('<TechType>TECH_CHIVALRY</TechType>','<TechType>TECH_GUILDS</TechType>');
    }));
  if(removedBaseGold!==1 || replacedChivalry!==1)throw new Error('Expected original Wallachian improvement yields');
  data=await wallachiaArt(data,repoRoot,destination);
  data=connectWallachiaResources(data);
  let steves=0;
  data=data.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
    if (!row.includes('<Type>UNIT_MINECRAFT_STEVE</Type>') && !row.includes('<Type>UNIT_MINECRAFT_STEVE_USED</Type>')) return row;
    ++steves;
    return /<BaseHurry>[^<]*<\/BaseHurry>/.test(row) ? row.replace(/<BaseHurry>[^<]*<\/BaseHurry>/,'<BaseHurry>10</BaseHurry>') : row.replace('</Row>','<BaseHurry>10</BaseHurry></Row>');
  });
  if (steves !== 2) throw new Error('Expected both Steve unit definitions');
  // Keep database IDs stable; unused legacy rows remain defined but ungranted.
  if (!/<UnitType>UNIT_MINECRAFT_STEVE<\/UnitType>\s*<BuildType>BUILD_MINECRAFT_INSTANT<\/BuildType>/.test(data))
    data=once(data,'</Unit_Builds>','<Row><UnitType>UNIT_MINECRAFT_STEVE</UnitType><BuildType>BUILD_MINECRAFT_INSTANT</BuildType></Row>\r\n</Unit_Builds>');
  await fs.writeFile(path.join(destination,'UI/InGame/SkirmWallachia.lua'),"-- House of Dracul uses trait building yields and local population Unhappiness in the paired DLL.\r\n-- No Lua grants: the former pillaged-tile production, XP, Resistance and Razing bonuses are removed.\r\n");
  data=churchData(balanceData(data));
  await fs.writeFile(dataFile,data);
  for (const file of ['Override/CIV5Units_Mongol.xml','MPModsPack.Civ5Pkg']) {
    const filePath=path.join(destination,file);
    let text=await fs.readFile(filePath,'utf8');
    text=text.replaceAll('8.5.3-B3.3',version);
    text=text.replace('When its Trade Route ends, it returns as a Caravan.', 'When its Trade Route ends, it returns as a Wagon Train.');
    if(file==='Override/CIV5Units_Mongol.xml'){
      const descriptions={
        TXT_KEY_TRAIT_MINECRAFT:"Each turn, choose a bonus for the original [ICON_CAPITAL] Capital: +2 [ICON_FOOD] Food, +2 [ICON_PRODUCTION] Production, +10 [ICON_GOLD] Gold, +2 [ICON_CULTURE] Culture, +5 [ICON_PEACE] Faith, +10 [ICON_GOLDEN_AGE] Golden Age Points, +1 [ICON_GREAT_PEOPLE] Great Engineer Point, 1 tile, or the weakest land Unit unlocked by the most recently researched technology that unlocks a land Unit. The bonus is granted immediately.[NEWLINE][NEWLINE]Each bonus can be chosen once per round. The Unit must be chosen last. After each round, yield bonuses increase by 5 and the Great Engineer Point bonus increases by 2. If a turn is forced to end without a choice, that turn's reward is lost; after a second missed choice, a random bonus is granted. This ability is active only while you control your original [ICON_CAPITAL] Capital.",
        TXT_KEY_UNIT_HELP_MINECRAFT_STEVE:"Builds Improvements. Only Minecraft may build it. This Unit costs more than the Worker which it replaces and can instantly improve a resource tile in your own territory once. It loses this ability if captured or gifted. It cannot work in other civilizations' territory. It can also be consumed in a City with a Crafting Table to provide 10 [ICON_PRODUCTION] Production.",
        TXT_KEY_CIV5_IMPROVEMENT_WALLACHIA_IMPALED_FOREST_HELP:"Unique Wallachian tile improvement. +20% Defense for units on this tile. Enemy units at war with you that start their turn next to it lose 10 HP. +1 [ICON_PRODUCTION] Production; +1 [ICON_GOLD] Gold with Guilds, +1 [ICON_CULTURE] Culture with Chivalry, +1 [ICON_PRODUCTION] Production with Chemistry. Only in your team's territory, on flat land or Hills, also on resources (which it connects without adding Mine, Plantation or other resource-improvement yields), not next to another Fortified Church; Forest, Jungle and Marsh stay. When pillaged it is not destroyed, and the pillaged tile counts for House of Dracul.",
        TXT_KEY_BUILD_WALLACHIA_IMPALED_FOREST_HELP:"It will take a Worker several turns to construct this unique Wallachian tile improvement in your team's territory. Connects the resource on its tile without adding other improvements' yields. Cannot be adjacent to another Fortified Church. Enemy units next to it lose 10 HP each turn. It yields +1 [ICON_PRODUCTION] Production, +1 [ICON_GOLD] Gold with Guilds, +1 [ICON_CULTURE] Culture with Chivalry, and another +1 [ICON_PRODUCTION] Production with Chemistry.",
        TXT_KEY_CIV5_IMPROVEMENT_WALLACHIA_IMPALED_FOREST_TEXT:"Fortified churches served as places of worship and refuges during conflict. Defensive walls, towers and protected enclosures helped communities shelter from raiders. This unique Wallachian tile improvement represents such a defended religious site."
      };
      for(const [tag,description]of Object.entries(descriptions)){
        const pattern=new RegExp('(<Replace Tag="'+tag+'">\\s*<Text>)[\\s\\S]*?(</Text>)','g');
        if([...text.matchAll(pattern)].length!==1)throw new Error('Missing civ text '+tag);
        text=text.replace(pattern,(_,open,close)=>open+description+close);
      }
      text=text.replaceAll('Forest of the Impaled','Fortified Church');
      text=churchText(balanceText(text));
    }
    await fs.writeFile(filePath,text);
  }
  const notes=`g_PatchNotes = {
 ID = "${version}-church-aura-unreleased", ModVersion = "Malros Mod ${version}",
 Subtitle = "Native Civs - PR1.6 Wallachia balance",
 Sections = {
  { Header = "Before testing", Entries = {
   "Start a new game. All multiplayer players must use this exact test build.",
   "Creative Mode uses a native calendar choice: Minecraft notification, selected bonus and OK confirmation. The choice blocks ending the turn.",
   "This version contains twelve custom civilizations. Gameplay and multiplayer tests are still pending."
  } },
  { Header = "Civilization changes", Entries = {
   "Paraguay: territory movement costs are included in route calculations.",
   "Bingus and R'lyeh: conditional building yields are calculated directly.",
   "Atlantis: river bonuses are calculated directly; returning trade units retain their unique type.",
   "Triumvirate: native unit discount, purchase XP and garrison Gold.",
   "Tikal: the Ajaw's base ranged strength follows the current era.",
   "Olmec and Oregon: native movement and unit rules.",
   "Qin: Culture from lost units is granted by the game core.",
   "Pokemon: native upgrade discount and Gym reward.",
   "Wallachia: the Fortified Church is removed. Wallachia builds the normal Temple, without free Walls. Markets, Workshops and Universities each provide +1 Culture, +1 Gold and -10% local population Unhappiness. Former pillaging bonuses are removed.",
   "Fortified Church: unique Wallachian tile improvement with its own model, icons and Civilopedia. Connects land resources without copying other improvements’ yields; no two may be adjacent. Adjacent enemies have -10% Combat Strength; no defense bonus or HP damage. Yields remain: +1 base Production; +1 Gold with Guilds, +1 Culture with Chivalry, +1 additional Production with Chemistry. Oppidum art: TarcisioCM and Leugi. Name and church portrait: JFD and Janboruta.",
   "Minecraft: native Creative Mode state/rewards and Steve actions. Engineer points grow by 2 per cycle; one tile per tile choice."
  } }
 }
};
`;
  await fs.writeFile(path.join(destination,'UI/Main Menu/SkirmPatchNotes.lua'),notes.replaceAll('\n','\r\n'));
  await calendarUI(destination,repoRoot,options.assetRoot || "C:/Program Files (x86)/Steam/steamapps/common/Sid Meier's Civilization V/Assets/DLC/Expansion2/UI/InGame");
  const buildManifest=JSON.parse(await fs.readFile(path.join(sourceRoot,'native-civs-manifest.json'),'utf8'));
  const metadata={version, dllSha256:crypto.createHash('sha256').update(dll).digest('hex'),
    civilizations:[...rules,'Qin'], sourceChanges:buildManifest, validation:{compiled:true,gameplay:false,multiplayer:false,oldSaveMigration:false}};
  await fs.writeFile(path.join(destination,'NATIVE-CIVS-BUILD.json'),JSON.stringify(metadata,null,2)+'\n');
  await fs.copyFile(path.join(repoRoot,'tools/native-civs/TESTING.md'),path.join(destination,'NATIVE-CIVS-TESTING.md'));
  return {destination, ...metadata};
}
