import fs from 'node:fs/promises';
import path from 'node:path';
export async function audit(repoRoot){
  const colors=JSON.parse((await fs.readFile(path.join(repoRoot,'tools/native-civs/local/civ-colors.json'),'utf8')).replace(/^\uFEFF/,''));
  const names={BINGUS:'Bingus',ATLANTIS:'Atlantis',QIN:'Qin',TRIUMVIRATE:'Triumvirat',TIKAL:'Tikal',PARAGUAY:'Paraguay',OLMEC:'Olmeken',OREGON:'Oregon',RLYEH:"R’lyeh",MINECRAFT:'Minecraft',POKEMON:'Pokémon',WALLACHIA:'Walachei / Dracula'};
  const linear=v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4;
  const luminance=c=>.2126*linear(c[0])+.7152*linear(c[1])+.0722*linear(c[2]);
  const hex=c=>'#'+c.map(v=>Math.round(v*255).toString(16).padStart(2,'0')).join('').toUpperCase();
  function lab(c){const [r,g,b]=c.map(linear);const f=v=>v>216/24389?Math.cbrt(v):(24389/27*v+16)/116;
    const x=f((.4124564*r+.3575761*g+.1804375*b)/.95047),y=f(.2126729*r+.7151522*g+.072175*b),z=f((.0193339*r+.119192*g+.9503041*b)/1.08883);
    return [116*y-16,500*(x-y),200*(y-z)];}
  const distance=(a,b)=>Math.hypot(...lab(a).map((v,i)=>v-lab(b)[i]));
  const pairs=[];for(let i=0;i<colors.length;i++)for(let j=i+1;j<colors.length;j++){
    const a=colors[i],b=colors[j],primary=distance(a.Primary,b.Primary),secondary=distance(a.Secondary,b.Secondary);
    pairs.push({a:names[a.Civ],b:names[b.Civ],primary,secondary,combined:Math.hypot(primary,secondary)/Math.sqrt(2)});}
  pairs.sort((a,b)=>a.combined-b.combined);
  const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;');
  let svg='<svg xmlns="http://www.w3.org/2000/svg" width="900" height="850" viewBox="0 0 900 850"><rect width="900" height="850" fill="#151B26"/><g font-family="Segoe UI,Arial,sans-serif" fill="#EEF3FA"><text x="28" y="40" font-size="25">Unsere zwölf Civs – aktuelle Standardfarben</text><text x="28" y="68" font-size="14" fill="#B9C4D8">XML-Farbwerte; keine Palettenänderung. Kombination rechts als vereinfachte Vorschau.</text><text x="250" y="105">Primär</text><text x="440" y="105">Sekundär</text><text x="655" y="105">Kombination</text>';
  for(let i=0;i<colors.length;i++){const c=colors[i],y=122+i*53,p=hex(c.Primary),s=hex(c.Secondary);svg+=`<text x="28" y="${y+28}" font-size="17">${esc(names[c.Civ])}</text><rect x="250" y="${y}" width="156" height="40" rx="6" fill="${p}"/><text x="264" y="${y+25}" font-size="15" fill="${luminance(c.Primary)>.4?'#141414':'#FFFFFF'}">${p}</text><rect x="440" y="${y}" width="156" height="40" rx="6" fill="${s}"/><text x="454" y="${y+25}" font-size="15" fill="${luminance(c.Secondary)>.4?'#141414':'#FFFFFF'}">${s}</text><rect x="655" y="${y}" width="154" height="40" rx="6" fill="${s}" stroke="${p}" stroke-width="3"/><circle cx="731" cy="${y+20}" r="11" fill="${p}"/>`;}
  svg+='<text x="28" y="800" fill="#F4D787" font-size="17">Engster Farbkonflikt: Tikal / Olmeken (Gold + Dunkelgrün).</text><text x="28" y="827" fill="#B9C4D8" font-size="14">Weitere Goldtöne: Atlantis, Triumvirat und Oregon. Im Spiel zusätzlich Grenzen und Flaggen prüfen.</text></g></svg>';
  await fs.writeFile(path.join(repoRoot,'tools/native-civs/color-audit.svg'),svg);
  let report='# Farbprüfung unserer zwölf Civs\n\nGeprüft sind die Standardwerte aus `Colors` und `PlayerColors` des Testpakets.\nDie Paletten wurden nicht verändert. Ingame-Beleuchtung, Flaggen, Grenzen und\nFarbwechsel bei mehrfach gewählten Civs sind noch nicht visuell geprüft.\n\n';
  report+='| Civ | Primär | Sekundär |\n| --- | --- | --- |\n';
  for(const c of colors)report+=`| ${names[c.Civ]} | ${hex(c.Primary)} | ${hex(c.Secondary)} |\n`;
  report+='\n## Ähnlichste Kombinationen\n\nVergleich in CIELAB (ΔE76), beide Farben gleich gewichtet; kleinere Werte\nbedeuten mehr Ähnlichkeit. Dies ist eine Rangfolge, kein Nachweis für\nBarrierefreiheit oder eine Simulation der tatsächlichen Spielansicht.\n\n| Paar | Primär-Abstand | Sekundär-Abstand | Kombiniert |\n| --- | ---: | ---: | ---: |\n';
  for(const p of pairs.slice(0,6))report+=`| ${p.a} / ${p.b} | ${p.primary.toFixed(1)} | ${p.secondary.toFixed(1)} | ${p.combined.toFixed(1)} |\n`;
  report+='\n## Bewertung\n\n- **Tikal und Olmeken:** stärkster Konflikt; beide Gold/Grün, auch in Kombination sehr ähnlich. Eine der beiden Civs sollte eine andere Palette bekommen.\n- **Walachei und Tikal/Atlantis:** ebenfalls verwandt; Olive/Gold und dunkles Grün/Petrol liegen näher beieinander als bei den übrigen Paaren.\n- **Atlantis, Triumvirat, Tikal und Olmeken:** ähnliche helle Gold-Primärfarben. Die Sekundärfarben trennen Atlantis (Petrol), Triumvirat (Weinrot) und die beiden grünen Civs besser.\n- **Qin und Minecraft:** fast gleiches dunkles Primär, aber Rot gegen Hellgrün trennt die vollständigen Kombinationen. Einfarbige Darstellungen bleiben ähnlich.\n- **Oregon und Paraguay:** beide dunkles Blau als Sekundärfarbe; Gold gegen Weiß unterscheidet sie gut.\n\nEmpfehlung: zuerst die Olmeken von Tikal absetzen, etwa mit Orange/Kupfer und\neinem dunklen Violett. Danach die Gold-Gruppe gezielt in der Kartenansicht\nprüfen. Eine automatische Umfärbung wurde nicht vorgenommen.\n\n[Farbfelder ansehen](color-audit.svg)\n';
  await fs.writeFile(path.join(repoRoot,'tools/native-civs/COLOR-AUDIT.md'),report);
  return pairs.slice(0,6);
}
