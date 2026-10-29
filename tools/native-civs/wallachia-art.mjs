import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';

export const churchArt='ART_DEF_IMPROVEMENT_SKIRM_WALLACHIA_CHURCH';
export async function wallachiaArt(data,repoRoot,destination) {
  const source=path.join(repoRoot,'tools/native-civs/assets/wallachia-oppidum');
  const manifest=JSON.parse(await fs.readFile(path.join(source,'manifest.json'),'utf8'));
  for(const asset of manifest.assets){const bytes=await fs.readFile(path.join(source,asset.name));
    if(crypto.createHash('sha256').update(bytes).digest('hex')!==asset.sha256)throw new Error('Oppidum asset hash mismatch: '+asset.name);}
  await fs.cp(source,path.join(destination,'Mods/Skirmish Mod/Civilization Art/Wallachia/Oppidum'),{recursive:true});
  await fs.copyFile(path.join(source,'CREDITS.md'),path.join(destination,'NATIVE-CIVS-ART-CREDITS.md'));
  function append(table,rows){const close='</'+table+'>';if(data.split(close).length!==2)throw new Error('Expected one '+table);data=data.replace(close,rows+close);}
  append('ArtDefine_LandmarkTypes',`<Row><Type>${churchArt}</Type><LandmarkType>Improvement</LandmarkType><FriendlyName>Wallachian Fortified Church</FriendlyName></Row>`);
  append('ArtDefine_Landmarks',[['Constructed','castro_01.fxsxml'],['Constructed','castro_02.fxsxml'],['Constructed','castro_03.fxsxml'],['UnderConstruction','castro_hb.fxsxml'],['Pillaged','castro_pl.fxsxml']]
    .map(([state,model])=>`<Row><Era>Any</Era><State>${state}</State><Scale>0.0018</Scale><ImprovementType>${churchArt}</ImprovementType><LayoutHandler>${state==='Constructed'?'RANDOM':'SNAPSHOT'}</LayoutHandler><ResourceType>ART_DEF_RESOURCE_ALL</ResourceType><Model>${model}</Model></Row>`).join(''));
  append('ArtDefine_StrategicView',`<Row><StrategicViewType>${churchArt}</StrategicViewType><TileType>Improvement</TileType><Asset>sv_castro.dds</Asset></Row>`);
  let improvements=0,builds=0;
  data=data.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
    if(row.includes('<Type>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</Type>')){
      ++improvements;return row.replace('<ArtDefineTag>ART_DEF_IMPROVEMENT_FORT</ArtDefineTag>',`<ArtDefineTag>${churchArt}</ArtDefineTag>`)
        .replace('<PortraitIndex>4</PortraitIndex>','<PortraitIndex>3</PortraitIndex>');
    }
    if(row.includes('<Type>BUILD_WALLACHIA_IMPALED_FOREST</Type>')){
      ++builds;return row.replace('<IconIndex>4</IconIndex>','<IconIndex>3</IconIndex>');
    }
    return row;
  });
  if(improvements!==1||builds!==1)throw new Error('Expected one Wallachian improvement and build');
  return data;
}
