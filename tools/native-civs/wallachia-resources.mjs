// Resource access only. Never copy resource yields or normal improvement yields.
export function connectWallachiaResources(data) {
  const rows=table=>[...data.matchAll(new RegExp('<'+table+'>[\\s\\S]*?</'+table+'>','g'))]
    .flatMap(x=>[...x[0].matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]));
  const field=(row,name)=>row.match(new RegExp('<'+name+'>([^<]+)</'+name+'>'))?.[1];
  const land=new Set(rows('Improvements').filter(row=>field(row,'Water')!=='true').map(row=>field(row,'Type')));
  const type='IMPROVEMENT_WALLACHIA_IMPALED_FOREST';
  const resources=[...new Set(rows('Improvement_ResourceTypes')
    .filter(row=>land.has(field(row,'ImprovementType')) && field(row,'ResourceTrade')!=='false')
    .map(row=>field(row,'ResourceType')))].sort();
  if(!resources.includes('RESOURCE_IRON')||!resources.includes('RESOURCE_SILK'))throw new Error('Missing standard land-resource connections');
  if(rows('Improvement_ResourceTypes').some(row=>field(row,'ImprovementType')===type))throw new Error('Wallachian resource rows already present');
  const added=resources.map(resource=>`<Row><ImprovementType>${type}</ImprovementType><ResourceType>${resource}</ResourceType><ResourceMakesValid>false</ResourceMakesValid><ResourceTrade>true</ResourceTrade></Row>`).join('');
  const end='</Improvement_ResourceTypes>';
  if(data.split(end).length!==2)throw new Error('Expected one Improvement_ResourceTypes table');
  return data.replace(end,added+end);
}
