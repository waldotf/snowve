export function churchData(data) {
 return data.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
  if(row.includes('<Type>IMPROVEMENT_WALLACHIA_IMPALED_FOREST</Type>'))return row.replace('<DefenseModifier>20</DefenseModifier>','<DefenseModifier>0</DefenseModifier>').replace('<NearbyEnemyDamage>10</NearbyEnemyDamage>','<NearbyEnemyDamage>0</NearbyEnemyDamage>');
  if(row.includes('<Type>PROMOTION_WALLACHIA_SIEGE_SPECIALTY</Type>'))return row.replace('<AttackFortifiedMod>25</AttackFortifiedMod>','<AttackFortifiedMod>0</AttackFortifiedMod>').replace('<Description>TXT_KEY_PROMOTION_VS_FORTIFIED</Description>','<Description>TXT_KEY_PROMOTION_WALLACHIA_PILLAGE_HEAL</Description>').replace('<PediaEntry>TXT_KEY_PROMOTION_VS_FORTIFIED</PediaEntry>','<PediaEntry>TXT_KEY_PROMOTION_WALLACHIA_PILLAGE_HEAL</PediaEntry>');
  return row;
 });
}
export function churchText(text) {
 const descriptions={
  TXT_KEY_BUILDING_WALLACHIA_FORTIFIED_CHURCH_HELP:'Legacy building, unavailable for construction. Wallachia builds the normal Temple. Its Fortified Church is a tile improvement.',
  TXT_KEY_BUILDING_WALLACHIA_FORTIFIED_CHURCH_STRATEGY:'This legacy Temple replacement is disabled. Wallachia uses the normal Temple without free Walls; Workers construct the Fortified Church tile improvement.',
  TXT_KEY_PROMOTION_WALLACHIA_SIEGE_SPECIALTY_HELP:'Heals 15 additional HP when pillaging a non-route improvement. Kept on upgrade.',
  TXT_KEY_UNIT_HELP_WALLACHIA_VITEAZ:'Wallachian Knight replacement. Ignores enemy Zones of Control and heals 15 additional HP when pillaging a non-route improvement (35 HP instead of the normal 20, up to missing HP). Keeps both abilities on upgrade.',
  TXT_KEY_UNIT_WALLACHIA_VITEAZ_STRATEGY:'The Viteaz replaces the Knight. It ignores enemy Zones of Control and heals 15 additional HP when pillaging a non-route improvement. Both abilities are kept on upgrade. Like the Knight, it can move after attacking, receives no defensive terrain bonuses and has a penalty when attacking Cities.',
  TXT_KEY_CIV5_IMPROVEMENT_WALLACHIA_IMPALED_FOREST_HELP:'Unique Wallachian tile improvement. Enemy units at war with its owner have -10% Combat Strength while directly adjacent to an unpillaged Fortified Church; multiple churches do not stack. +1 [ICON_PRODUCTION] Production; +1 [ICON_GOLD] Gold with Guilds, +1 [ICON_CULTURE] Culture with Chivalry, +1 additional [ICON_PRODUCTION] Production with Chemistry. Built in team territory, on flat land or Hills, including resources (connects them without adding other improvements\' yields). No two may be adjacent. Construction removes Forest, Jungle and Marsh. Pillaging disables its effects until repaired.',
  TXT_KEY_BUILD_WALLACHIA_IMPALED_FOREST_HELP:'Constructs a Fortified Church in team territory. Directly adjacent enemy units have -10% Combat Strength while it is unpillaged. Connects resources; no two churches may be adjacent. Removes Forest, Jungle and Marsh. +1 Production; +1 Gold with Guilds, +1 Culture with Chivalry and +1 additional Production with Chemistry.'
 };
 for(const [tag,description] of Object.entries(descriptions)){
  const rx=new RegExp('(<Replace Tag="'+tag+'">\\s*<Text>)[\\s\\S]*?(</Text>)','g');
  if([...text.matchAll(rx)].length!==1)throw Error('Missing church text '+tag);
  text=text.replace(rx,(_,a,b)=>a+description+b);
 }
 if(!text.includes('Tag="TXT_KEY_PROMOTION_WALLACHIA_PILLAGE_HEAL"'))text=text.replace('</Language_en_US>','<Replace Tag="TXT_KEY_PROMOTION_WALLACHIA_PILLAGE_HEAL"><Text>Raider\'s Recovery</Text></Replace>\r\n</Language_en_US>');
 return text;
}
