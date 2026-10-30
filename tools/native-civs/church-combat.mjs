import fs from 'node:fs/promises';
import path from 'node:path';
export async function churchCombat(sourceRoot) {
 const p=path.join(sourceRoot,'CvGameCoreDLL_Expansion2/CvUnit.cpp');
 const original=(await fs.readFile(p)).toString('latin1');let s=original.replaceAll('\r\n','\n');
 const once=(a,b)=>{if(s.split(a).length!==2)throw Error('Unexpected church source anchor '+a.slice(0,60));s=s.replace(a,b);};
 const start=s.indexOf('int CvUnit::GetReverseGreatGeneralModifier()const');const end=s.indexOf('\n}',start)+2;
 if(start<0||end<start)throw Error('Missing reverse combat function');
 let body=s.slice(start,end);body=body.replace('\tVALIDATE_OBJECT','\tVALIDATE_OBJECT\n\tconst int churchPenalty = NativeCivs::ChurchCombatPenalty(this);').replace('return iMod;','return iMod + churchPenalty;').replace('return 0;','return churchPenalty;');
 s=s.slice(0,start)+body+s.slice(end);
 once('\t\t\tchangeDamage(-iHealAmount);','\t\t\tif (NativeCivs::Promo(this, "PROMOTION_WALLACHIA_SIEGE_SPECIALTY"))\n\t\t\t\tiHealAmount = min(getDamage(), iHealAmount + 15);\n\t\t\tchangeDamage(-iHealAmount);');
 await fs.writeFile(p,Buffer.from(original.includes('\r\n')?s.replaceAll('\n','\r\n'):s,'latin1'));
}
