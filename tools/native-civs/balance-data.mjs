// Paired data changes for the restored Dracula DLL hook and policy balance.
export const localUnhappinessSchema = "\t<Table name=\"Trait_BuildingClassLocalUnhappinessModifiers\">\r\n\t\t<Column name=\"TraitType\" type=\"text\" reference=\"Traits(Type)\" />\r\n\t\t<Column name=\"BuildingClassType\" type=\"text\" reference=\"BuildingClasses(Type)\" />\r\n\t\t<Column name=\"Modifier\" type=\"integer\" default=\"0\" />\r\n\t</Table>\r\n\t<Trait_BuildingClassLocalUnhappinessModifiers>\r\n\t\t<Row><TraitType>TRAIT_WALLACHIA</TraitType><BuildingClassType>BUILDINGCLASS_MARKET</BuildingClassType><Modifier>-10</Modifier></Row>\r\n\t\t<Row><TraitType>TRAIT_WALLACHIA</TraitType><BuildingClassType>BUILDINGCLASS_UNIVERSITY</BuildingClassType><Modifier>-10</Modifier></Row>\r\n\t\t<Row><TraitType>TRAIT_WALLACHIA</TraitType><BuildingClassType>BUILDINGCLASS_WORKSHOP</BuildingClassType><Modifier>-10</Modifier></Row>\r\n\t</Trait_BuildingClassLocalUnhappinessModifiers>\r\n";
export function balanceData(data) {
  if (!data.includes('name="Trait_BuildingClassLocalUnhappinessModifiers"'))
    data=data.replace('</GameData>',localUnhappinessSchema+'</GameData>');
  data=data.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
    if(row.includes('<Type>POLICY_TRADITION_FINISHER</Type>')) return row.replace('<CityGrowthMod>20</CityGrowthMod>','<CityGrowthMod>25</CityGrowthMod>');
    if(row.includes('<BuildType>BUILD_WALLACHIA_IMPALED_FOREST</BuildType>') && /<FeatureType>FEATURE_(FOREST|JUNGLE|MARSH)<\/FeatureType>/.test(row)) return row.replace('<Remove>false</Remove>','<Remove>true</Remove>');
    return row;
  });
  const row='<Row><PolicyType>POLICY_HONOR_FINISHER</PolicyType><BuildingClassType>BUILDINGCLASS_ARMORY</BuildingClassType><ProductionModifier>50</ProductionModifier></Row>\r\n';
  if (!/<PolicyType>POLICY_HONOR_FINISHER<\/PolicyType>\s*<BuildingClassType>BUILDINGCLASS_ARMORY<\/BuildingClassType>/.test(data))
    data=data.replace('</Policy_BuildingClassProductionModifiers>',row+'</Policy_BuildingClassProductionModifiers>');
  // Replace the old pillaging trait with building yields; preserve unrelated civ rows.
  data=data.replace(/(<Trait_FreePromotionUnitCombats>)([\s\S]*?)(<\/Trait_FreePromotionUnitCombats>)/g,(_,open,rows,close)=>open+rows.replace(/<Row>[\s\S]*?<\/Row>/g,row=>row.includes('<TraitType>TRAIT_WALLACHIA</TraitType>')?'':row).replace(/^[ \t]+(?=\r?$)/gm,'')+close);
  for (const building of ['MARKET','WORKSHOP','UNIVERSITY']) for (const yieldType of ['GOLD','CULTURE']) {
    const key='<TraitType>TRAIT_WALLACHIA</TraitType><BuildingClassType>BUILDINGCLASS_'+building+'</BuildingClassType><YieldType>YIELD_'+yieldType+'</YieldType>';
    if (!data.includes(key)) data=data.replace('</Trait_BuildingClassYieldChanges>','<Row>'+key+'<YieldChange>1</YieldChange></Row>\r\n</Trait_BuildingClassYieldChanges>');
  }
  return data;
}
export function balanceText(text) {
  const modify=(tag,fn)=>{const rx=new RegExp('(<Replace Tag="'+tag+'">\\s*<Text>)([\\s\\S]*?)(</Text>)','g');
    if([...text.matchAll(rx)].length!==1)throw new Error('Missing balance text '+tag);
    text=text.replace(rx,(_,open,body,close)=>open+fn(body)+close);};
  modify('TXT_KEY_TRAIT_WALLACHIA',()=> 'Markets, Workshops and Universities each provide +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold and reduce population Unhappiness in their own city by 10% (30% with all three). Unique replacements count.');
  modify('TXT_KEY_POLICY_BRANCH_TRADITION_HELP',body=>body.replace('Grants a further +20%','Grants a further +25%'));
  modify('TXT_KEY_POLICY_BRANCH_HONOR_HELP',body=>body.includes('Production towards Armories.')?body:body.trimEnd()+'[NEWLINE][ICON_MINUS] +50% [ICON_PRODUCTION] Production towards Armories.');
  modify('TXT_KEY_POLICY_LEGALISM_HELP',body=>body.includes('Population in your first two founded cities')?body:body.trimEnd()+'[NEWLINE][ICON_MINUS] +1 [ICON_CITIZEN] Population in your first two founded cities after the [ICON_CAPITAL] Capital, including cities founded before adopting this policy.');
  text=text.replace('Forest, Jungle and Marsh stay.','Building it removes Forest, Jungle and Marsh.');
  text=text.replace('Cannot be adjacent to another Fortified Church. Enemy units','Cannot be adjacent to another Fortified Church. Building it removes Forest, Jungle and Marsh. Enemy units');
  text=text.replace('When pillaged it is not destroyed, and the pillaged tile counts for House of Dracul.','When pillaged it is not destroyed, but its effects are disabled until repaired.');
  return text;
}
