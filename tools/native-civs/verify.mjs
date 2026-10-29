import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';
import assert from 'node:assert/strict';
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
function pe(bytes) {
  assert.equal(bytes.readUInt16LE(0),0x5a4d);
  const p=bytes.readUInt32LE(0x3c);
  assert.equal(bytes.readUInt32LE(p),0x4550);
  assert.equal(bytes.readUInt16LE(p+4),0x14c);
  const o=p+24;
  assert.equal(bytes.readUInt16LE(o),0x10b);
  assert.ok(bytes.readUInt16LE(p+22)&0x2000);
  const sections=p+24+bytes.readUInt16LE(p+20), count=bytes.readUInt16LE(p+6);
  function rva(value) {
    for(let i=0;i<count;++i){const s=sections+i*40, va=bytes.readUInt32LE(s+12), size=Math.max(bytes.readUInt32LE(s+8),bytes.readUInt32LE(s+16));
      if(value>=va&&value<va+size)return bytes.readUInt32LE(s+20)+value-va;}
    throw new Error('Unmapped RVA');
  }
  const ex=rva(bytes.readUInt32LE(o+96)), base=bytes.readUInt32LE(ex+16), n=bytes.readUInt32LE(ex+24),
    names=rva(bytes.readUInt32LE(ex+32)), ords=rva(bytes.readUInt32LE(ex+36));
  const exports=[];
  for(let i=0;i<n;++i){const at=rva(bytes.readUInt32LE(names+i*4));exports.push({name:bytes.toString('ascii',at,bytes.indexOf(0,at)),ordinal:base+bytes.readUInt16LE(ords+i*2)});}
  return {machine:'x86',format:'PE32 DLL',exports};
}
export async function verify(repoRoot,options={}) {
  const folder=options.folder || path.join(repoRoot,'tools/native-civs/local/release/Malros-Native-Civs-PR1.6');
  const metadata=JSON.parse(await fs.readFile(path.join(folder,'NATIVE-CIVS-BUILD.json'),'utf8'));
  const dll=await fs.readFile(path.join(folder,'CvGameCore_Expansion2.dll'));
  assert.equal(sha(dll),metadata.dllSha256);
  assert.equal(metadata.civilizations.length,12);
  const current=pe(dll), original=pe(await fs.readFile(path.join(repoRoot,'CvGameCore_Expansion2.dll')));
  assert.deepEqual(current.exports,original.exports);
  for(const marker of ['GetNativeCivRulesVersion','GetNativeMinecraftState','skirmstats']) assert.ok(dll.includes(Buffer.from(marker)),marker);
  for(const helper of metadata.sourceChanges.helpers){const file=await fs.readFile(path.join(repoRoot,'tools/native-civs/local/source/CvGameCoreDLL_Expansion2',helper.name));assert.equal(sha(file),helper.sha256);}
  const nativeRules=await fs.readFile(path.join(repoRoot,'tools/native-civs/local/source/CvGameCoreDLL_Expansion2/NativeExtraCivs.h'),'utf8');
  assert.ok(!nativeRules.includes('Add(NOTIFICATION_GREAT_PERSON_ACTIVE_PLAYER'));
  assert.ok(/Add\(CreativeNotificationType\(\),[\s\S]*?city->getX\(\), city->getY\(\), -1, turn - 1\)/.test(nativeRules));
  const core=await fs.readFile(path.join(folder,'UI/Utilities/SkirmMinecraftCore.lua'),'utf8');
  assert.ok(core.includes('Network.SendMayaBonusChoice(pPlayer:GetID(), -1000000000 - iTurn * 16 - tOption.Index)'));
  const popup=await fs.readFile(path.join(folder,'UI/InGame/SkirmMinecraftPopup.lua'),'utf8');
  assert.ok(popup.includes('Events.SerialEventGameMessagePopup.Add'));
  assert.ok(popup.includes('info.Data2 ~= 1296257618'));
  const panel=await fs.readFile(path.join(folder,'UI/InGame/WorldView/NotificationPanel.lua'),'utf8');
  assert.ok(panel.includes('g_NameTable[creativeType] = "MinecraftCreative"'));
  assert.ok(panel.includes('IconHookup(0, 80, "MINECRAFT_ATLAS", Controls.MinecraftCreativeIcon)'));
  const nativeNotifications=await fs.readFile(path.join(repoRoot,'tools/native-civs/local/source/CvGameCoreDLL_Expansion2/CvNotifications.cpp'),'utf8');
  assert.ok(nativeNotifications.includes('eBlockingType = ENDTURN_BLOCKING_MAYA_LONG_COUNT;'));
  assert.ok(nativeNotifications.includes('CvPopupInfo popup(BUTTONPOPUP_CHOOSE_MAYA_BONUS, m_ePlayer, 1296257618'));
  for(const name of metadata.civilizations.filter(x=>x!=='Qin')) {
    const script=await fs.readFile(path.join(folder,`UI/InGame/Skirm${name}.lua`),'utf8');
    assert.ok(script.startsWith('-- Native Civs PR1 supplies'));
    assert.ok(script.includes('Game.GetNativeCivRulesVersion() == 1 then return; end'));
  }
  for(const file of ['UI/InGame/InGame.lua','Override/CIV5Units.xml','Override/CIV5Units_Mongol.xml','MPModsPack.Civ5Pkg','UI/Main Menu/SkirmPatchNotes.lua']) {
    const text=await fs.readFile(path.join(folder,file),'utf8');
    assert.ok(!/^<<<<<<<|^>>>>>>>/m.test(text),file);
    if(file!=='Override/CIV5Units.xml') assert.ok(text.includes(metadata.version),file);
  }
  const data=await fs.readFile(path.join(folder,'Override/CIV5Units.xml'),'utf8');
  assert.ok(!data.includes('<FreeBuilding>BUILDING_TRIUMVIRATE_CLIENTELA</FreeBuilding>'));
  for(const block of data.matchAll(/<Civilization_BuildingClassOverrides>[\s\S]*?<\/Civilization_BuildingClassOverrides>/g))
    assert.ok(!block[0].includes('<BuildingType>BUILDING_WALLACHIA_FORTIFIED_CHURCH</BuildingType>'));
  const church=[...data.matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]).find(x=>x.includes('<Type>BUILDING_WALLACHIA_FORTIFIED_CHURCH</Type>'));
  assert.ok(church.includes('<Cost>-1</Cost>') && !church.includes('<FreeBuildingThisCity>'));
  const improvementRows=table=>[...data.matchAll(new RegExp('<'+table+'>[\\s\\S]*?</'+table+'>','g'))]
    .flatMap(x=>[...x[0].matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]))
    .filter(row=>row.includes('<ImprovementType>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</ImprovementType>'))
    .map(row=>({tech:row.match(/<TechType>([^<]+)<\/TechType>/)?.[1]??null,yield:row.match(/<YieldType>([^<]+)<\/YieldType>/)[1],amount:Number(row.match(/<Yield>([^<]+)<\/Yield>/)[1])}));
  assert.deepEqual(improvementRows('Improvement_Yields'),[{tech:null,yield:'YIELD_PRODUCTION',amount:1}]);
  assert.deepEqual(improvementRows('Improvement_TechYieldChanges').sort((a,b)=>a.tech.localeCompare(b.tech)),[
    {tech:'TECH_CHEMISTRY',yield:'YIELD_PRODUCTION',amount:1},
    {tech:'TECH_CHIVALRY',yield:'YIELD_CULTURE',amount:1},
    {tech:'TECH_GUILDS',yield:'YIELD_GOLD',amount:1}
  ]);
  const improvement=[...data.matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]).find(row=>row.includes('<Type>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</Type>'));
  for(const marker of ['<ArtDefineTag>ART_DEF_IMPROVEMENT_SKIRM_WALLACHIA_CHURCH</ArtDefineTag>',
    '<IconAtlas>WALLACHIA_ATLAS</IconAtlas>','<DefenseModifier>20</DefenseModifier>','<NearbyEnemyDamage>10</NearbyEnemyDamage>'])assert.ok(improvement.includes(marker));
  assert.ok(!improvement.includes('ART_DEF_IMPROVEMENT_FORT'));
  assert.ok(improvement.includes('<NoTwoAdjacent>true</NoTwoAdjacent>'));
  const resourceRows=[...data.matchAll(/<Improvement_ResourceTypes>[\s\S]*?<\/Improvement_ResourceTypes>/g)]
    .flatMap(x=>[...x[0].matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]))
    .filter(row=>row.includes('<ImprovementType>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</ImprovementType>'));
  const connectedResources=resourceRows.map(row=>row.match(/<ResourceType>([^<]+)<\/ResourceType>/)[1]);
  assert.equal(new Set(connectedResources).size,connectedResources.length);
  for(const resource of ['RESOURCE_IRON','RESOURCE_HORSE','RESOURCE_COAL','RESOURCE_OIL','RESOURCE_ALUMINUM','RESOURCE_URANIUM','RESOURCE_SILK','RESOURCE_WHEAT'])assert.ok(connectedResources.includes(resource),resource);
  for(const row of resourceRows){assert.ok(row.includes('<ResourceTrade>true</ResourceTrade>'));assert.ok(row.includes('<ResourceMakesValid>false</ResourceMakesValid>'));}
  for(const table of ['Improvement_ResourceType_Yields','Improvement_ResourceType_YieldChanges'])
    for(const block of data.matchAll(new RegExp('<'+table+'>[\\s\\S]*?</'+table+'>','g')))
      assert.ok(!block[0].includes('<ImprovementType>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</ImprovementType>'));
  const manifest=JSON.parse(await fs.readFile(path.join(repoRoot,'tools/native-civs/assets/wallachia-oppidum/manifest.json'),'utf8'));
  const artRoot=path.join(folder,'Mods/Skirmish Mod/Civilization Art/Wallachia/Oppidum');
  for(const asset of manifest.assets)assert.equal(sha(await fs.readFile(path.join(artRoot,asset.name))),asset.sha256,asset.name);
  for(const [wrapper,mesh]of [['castro_01.fxsxml','castro_01.gr2'],['castro_02.fxsxml','castro_02.gr2'],['castro_03.fxsxml','castro_03.gr2'],['castro_hb.fxsxml','castro_hb.gr2'],['castro_pl.fxsxml','castro_pl.gr2']]){
    assert.ok(data.includes('<Model>'+wrapper+'</Model>'));
    assert.ok((await fs.readFile(path.join(artRoot,wrapper),'utf8')).includes('<Mesh file="'+mesh+'"'));
  }
  const texts=await fs.readFile(path.join(folder,'Override/CIV5Units_Mongol.xml'),'utf8');
  assert.ok(!texts.includes('Forest of the Impaled'));
  assert.ok(/Tag="TXT_KEY_IMPROVEMENT_WALLACHIA_IMPALED_FOREST">\s*<Text>Fortified Church<\/Text>/.test(texts));
  assert.ok(!data.includes('<FreeBuildingOnConquest>BUILDING_TRIUMVIRATE_CLIENTELA</FreeBuildingOnConquest>'));
  for(const name of ['UNIT_MINECRAFT_STEVE','UNIT_MINECRAFT_STEVE_USED']) {
    const rows=[...data.matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]).filter(x=>x.includes(`<Type>${name}</Type>`));
    assert.equal(rows.length,1);assert.ok(rows[0].includes('<BaseHurry>10</BaseHurry>'));
  }
  const result={version:metadata.version,dllSha256:metadata.dllSha256,...current,checks:'paired capability gates, version labels, helper hashes and native Steve data passed',gameplayTested:false};
  await fs.writeFile(path.join(repoRoot,'tools/native-civs/local/package-validation.json'),JSON.stringify(result,null,2)+'\n');
  return result;
}
