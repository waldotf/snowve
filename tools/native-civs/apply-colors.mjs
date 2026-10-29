export const releaseColors={
  TIKAL:['#176D87','#EED7A8'],OLMEC:['#008C7A','#EFE1B3'],
  WALLACHIA:['#141419','#BE9C50'],OREGON:['#6A3E28','#B6CE82'],
  PARAGUAY:['#F0EDE3','#146FA3'],POKEMON:['#FFD52E','#2151A1']
};
export function applyColors(data){
  const rows=table=>[...data.matchAll(new RegExp('<'+table+'>[\\s\\S]*?</'+table+'>','g'))].flatMap(x=>[...x[0].matchAll(/<Row>[\s\S]*?<\/Row>/g)].map(x=>x[0]));
  const value=(row,key)=>row.match(new RegExp('<'+key+'>([^<]+)</'+key+'>'))?.[1];
  const changes=[];
  for(const [civ,palette]of Object.entries(releaseColors)){
    const definition=rows('Civilizations').find(r=>value(r,'Type')==='CIVILIZATION_'+civ);
    if(!definition)throw new Error('Missing civilization '+civ);
    const player=rows('PlayerColors').find(r=>value(r,'Type')===value(definition,'DefaultPlayerColor'));
    if(!player)throw new Error('Missing player colors '+civ);
    for(let i=0;i<2;i++){
      const type=value(player,i?'SecondaryColor':'PrimaryColor');let found=0;
      data=data.replace(/<Colors>[\s\S]*?<\/Colors>/g,table=>table.replace(/<Row>[\s\S]*?<\/Row>/g,row=>{
        if(value(row,'Type')!==type)return row;++found;
        const before=['Red','Green','Blue'].map(k=>Number(value(row,k)));
        const after=[1,3,5].map(at=>parseInt(palette[i].slice(at,at+2),16)/255);
        changes.push({civ,role:i?'secondary':'primary',type,before,after,hex:palette[i]});
        return ['Red','Green','Blue'].reduce((r,key,j)=>r.replace(new RegExp('(<'+key+'>)[^<]+(</'+key+'>)'),(_,a,b)=>a+after[j]+b),row);
      }));
      if(found!==1)throw new Error('Expected one color row '+type);
    }
  }
  return {data,changes};
}
