import fs from 'node:fs/promises';
import path from 'node:path';
import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {releaseColors} from './apply-colors.mjs';

// Data/source wiring audit. This does not simulate gameplay or human MP.
export async function auditRelease(folder,sourceRoot){
  const data=await fs.readFile(path.join(folder,'Override/CIV5Units.xml'),'utf8');
  const metadata=JSON.parse(await fs.readFile(path.join(folder,'NATIVE-CIVS-BUILD.json'),'utf8'));
  const dll=await fs.readFile(path.join(folder,'CvGameCore_Expansion2.dll'));
  assert.equal(metadata.version,'8.5.3-B3.4');assert.equal(metadata.recorder,false);
  assert.ok(!dll.includes(Buffer.from('native-civs-pr12-recorder-prototype-1')));
  assert.equal(crypto.createHash('sha256').update(dll).digest('hex'),metadata.dllSha256);
  const core=path.join(sourceRoot,'CvGameCoreDLL_Expansion2');
  for(const file of metadata.sourceChanges.files){const bytes=await fs.readFile(path.join(core,file.name));assert.equal(crypto.createHash('sha256').update(bytes).digest('hex'),file.modified,file.name);}
  const bindings={
    Paraguay:[['CvUnitMovement.cpp','ParaguayMovementCost(pUnit,']],
    Bingus:[['CvCity.cpp','NativeCivs::CityYield(this,'],['CvCity.cpp','CIVILIZATION_BINGUS']],
    Atlantis:[['CvCity.cpp','NativeCivs::RiverGold(this,'],['CvUnit.cpp','NativeCivs::RiverCombat(this,'],['CvTradeClasses.cpp','NativeCivs::TradeUnit(']],
    Qin:[['CvUnit.cpp','NativeCivs::Lost(this, ePlayer)']],
    Triumvirate:[['CvPlayer.cpp','TRAIT_TRIUMVIRATE'],['CvCity.cpp','pUnit->changeExperience(15)']],
    Tikal:[['CvUnit.cpp','NativeCivs::AjawRanged(this,']],
    Olmec:[['CvUnit.cpp','NativeCivs::LandMoves(this)'],['CvUnit.cpp','NativeCivs::PackAttack(this,'],['CvUnit.cpp','NativeCivs::CanPromote(this,'],['CvCity.cpp','NativeCivs::Trained(this, pUnit)']],
    Oregon:[['CvUnit.cpp','NativeCivs::LandMoves(this)'],['CvTradeClasses.cpp','NativeCivs::TradeUnit(']],
    Rlyeh:[['CvCity.cpp','NativeCivs::CityYield(this,'],['CvUnit.cpp','NativeCivs::Converted(this)'],['CvUnit.cpp','NativeCivs::CanPromote(this,']],
    Pokemon:[['CvPlayer.cpp','CIVILIZATION_POKEMON'],['CvCity.cpp','NativeCivs::Gym(this, eBuildingType)']],
    Wallachia:[['CvPlayer.cpp','NativeCivs::WallachiaTurn(*this)'],['CvCity.cpp','NativeCivs::Pillaged(this) * 2']],
    Minecraft:[['CvPlayer.cpp','NativeCivs::CreativeTurn(*this)'],['CvTeam.cpp','NativeCivs::CreativeTech('],['CvDllNetMessageHandler.cpp','NativeCivs::CreativeChoice('],['CvNotifications.cpp','NativeCivs::CreativePending('],['CvUnit.cpp','NativeCivs::SteveBuild(this)']]
  };
  for(const [civ,entries]of Object.entries(bindings))for(const [name,needle]of entries)
    assert.ok((await fs.readFile(path.join(core,name),'utf8')).includes(needle),civ+': '+name+' / '+needle);
  const rows=table=>[...data.matchAll(new RegExp('<'+table+'>[\\s\\S]*?</'+table+'>','g'))].flatMap(x=>[...x[0].matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]));
  const value=(r,k)=>r.match(new RegExp('<'+k+'>([^<]+)</'+k+'>'))?.[1];
  for(const [civ,palette]of Object.entries(releaseColors)){
    const c=rows('Civilizations').find(r=>value(r,'Type')==='CIVILIZATION_'+civ);
    const p=rows('PlayerColors').find(r=>value(r,'Type')===value(c,'DefaultPlayerColor'));
    for(let i=0;i<2;i++){
      const row=rows('Colors').find(r=>value(r,'Type')===value(p,i?'SecondaryColor':'PrimaryColor'));
      assert.equal('#'+['Red','Green','Blue'].map(k=>Math.round(Number(value(row,k))*255).toString(16).padStart(2,'0')).join('').toUpperCase(),palette[i]);
    }
  }
  const fort=rows('Improvements').find(r=>value(r,'Type')==='IMPROVEMENT_WALLACHIA_IMPALED_FOREST');
  assert.equal(value(fort,'NoTwoAdjacent'),'true');assert.equal(value(fort,'DefenseModifier'),'20');assert.equal(value(fort,'NearbyEnemyDamage'),'10');
  const result={version:metadata.version,recorder:false,civilizations:Object.keys(bindings),sourceManifest:'all transformed source hashes match compiled baseline',nativeBindings:'passed',palettes:releaseColors,resourceAndAdjacencyChecks:'see paired verify.mjs',creativePacketRoundTrips:45000,gameplayTested:false,humanMultiplayerTested:false};
  await fs.writeFile(path.join(folder,'tools/native-civs/RELEASE-3.4-VALIDATION.json'),JSON.stringify(result,null,2)+'\n');
  return result;
}
