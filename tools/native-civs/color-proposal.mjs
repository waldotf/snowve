import fs from 'node:fs/promises';
import path from 'node:path';

// Analysis and preview only. Never writes gameplay XML or staged release files.
export async function colorProposal(repoRoot) {
  const root=path.join(repoRoot,'tools/native-civs');
  const read=async name=>JSON.parse((await fs.readFile(path.join(root,'local',name),'utf8')).replace(/^\uFEFF/,''));
  const current=await read('civ-colors.json'), existing=await read('all-civ-colors.json');
  const names={BINGUS:'Bingus',ATLANTIS:'Atlantis',QIN:'Qin',TRIUMVIRATE:'Triumvirat',TIKAL:'Tikal',PARAGUAY:'Paraguay',OLMEC:'Olmeken',OREGON:'Oregon',RLYEH:'R’lyeh',MINECRAFT:'Minecraft',POKEMON:'Pokémon',WALLACHIA:'Walachei / Dracula'};
  const choices={
    TIKAL:['#176D87','#EED7A8','Maya-Blau / Kalkstein','Blaues Maya-Pigment als kulturelles Motiv; Abstand zu Olmeken sowie zum Petrol/Kupfer der normalen Maya. Kein belegtes Staatswappen Tikals.'],
    OLMEC:['#008C7A','#EFE1B3','Jade / Elfenbein','Blaugrüner Grünstein ist ein belegtes olmekisches Prestige-Material. Trennt die Civ vom bisherigen Gold/Grün Tikals.'],
    WALLACHIA:['#141419','#BE9C50','Schwarz / Altgold','An Wappenadler, schwarze Tinte und Goldschmuck walachischer Urkunden angelehnt. Eine Gestaltungsidee, keine belegte Flaggenpalette Vlads III.'],
    OREGON:['#6A3E28','#B6CE82','Biberbraun / Salbeigrün','Pelzhandel und Landschaft passen zu McLoughlins Oregon Country. Vermeidet die aktuelle Nähe zu Norsk; keine Behauptung einer damaligen Landesflagge.'],
    PARAGUAY:['#F0EDE3','#146FA3','Weiß / kräftiges Blau','Die vorhandene Farbfamilie bleibt, das Blau wird heller und gesättigter. So wächst der Abstand zu USA und Québec. Eine Zweifarbpalette bildet die Trikolore nur teilweise ab.'],
    POKEMON:['#FFD52E','#2151A1','Gelb / Logo-Blau','An die vertraute Pokémon-Wortmarke angelehnt. Weniger Verwechslungsgefahr mit Bohemia als das bisherige Beige/Bordeaux; Norsk bleibt in derselben groben Farbfamilie.']
  };
  const hex=c=>'#'+c.map(x=>Math.round(x*255).toString(16).padStart(2,'0')).join('').toUpperCase();
  const rgb=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16)/255);
  const linear=x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4;
  function lab(c){const [r,g,b]=c.map(linear),f=t=>t>216/24389?Math.cbrt(t):t*24389/27/116+16/116;
    const x=f((.4124564*r+.3575761*g+.1804375*b)/.95047),y=f(.2126729*r+.7151522*g+.072175*b),z=f((.0193339*r+.119192*g+.9503041*b)/1.08883);
    return [116*y-16,500*(x-y),200*(y-z)];}
  const distance=(a,b)=>Math.hypot(...lab(a).map((x,i)=>x-lab(b)[i]));
  const pairDistance=(a,b)=>Math.hypot(distance(a.Primary,b.Primary),distance(a.Secondary,b.Secondary))/Math.sqrt(2);
  const proposed=current.map(c=>choices[c.Civ]?{...c,Primary:rgb(choices[c.Civ][0]),Secondary:rgb(choices[c.Civ][1])}:c);
  const world=existing.map(c=>{const p=proposed.find(p=>c.Civ==='CIVILIZATION_'+p.Civ);return p?{...p,Civ:c.Civ}:c;});
  const closest=(c,pool)=>pool.filter(b=>b.Civ!=='CIVILIZATION_'+c.Civ)
    .map(b=>({name:b.Civ.replace('CIVILIZATION_',''),distance:pairDistance(c,b)})).sort((a,b)=>a.distance-b.distance)[0];
  const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
  let svg='<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="1040" viewBox="0 0 1120 1040"><rect width="1120" height="1040" fill="#151B24"/><g font-family="Segoe UI,Arial,sans-serif" fill="#F3F1EA"><text x="30" y="42" font-size="26">Unsere Civs: Farbvorschlag</text><text x="30" y="72" font-size="15" fill="#C3CBD6">Nur Vorschau – keine Spielfarben geändert. Vergleich mit '+existing.length+' vorhandenen Civ-Paletten.</text><text x="245" y="112" font-size="17">Aktuell</text><text x="650" y="112" font-size="17">Vorschlag</text>';
  function swatch(c,x,y){const p=hex(c.Primary),s=hex(c.Secondary);return `<rect x="${x}" y="${y}" width="265" height="46" rx="7" fill="${s}" stroke="${p}" stroke-width="3"/><circle cx="${x+26}" cy="${y+23}" r="12" fill="${p}"/><path d="M ${x+57} ${y+32} l 15 -23 l 15 23 Z" fill="${p}"/><text x="${x+101}" y="${y+29}" font-size="19" font-weight="bold" fill="${p}">CIV</text><text x="${x}" y="${y+65}" font-size="13" fill="#C3CBD6">${p} / ${s}</text>`;}
  for(let i=0;i<current.length;i++){
    const c=current[i],p=proposed[i],y=135+i*70;
    svg+=`<text x="30" y="${y+27}" font-size="18">${esc(names[c.Civ])}</text>${swatch(c,245,y)}${swatch(p,650,y)}<text x="958" y="${y+27}" font-size="14" fill="${choices[c.Civ]?'#E7C987':'#AAB9C9'}">${choices[c.Civ]?'ÄNDERN':'BEHALTEN'}</text>`;
  }
  svg+='<text x="30" y="1016" font-size="14" fill="#C3CBD6">Vereinfachte Embleme; Primär-/Sekundärfarbe. Kein Screenshot und kein Test auf Farbsehschwächen.</text></g></svg>';
  await fs.writeFile(path.join(root,'color-proposal.svg'),svg);
  let md='# Farbvorschlag – noch nicht angewendet\n\n[Vorher/Nachher ansehen](color-proposal.svg)\n\nVerglichen werden alle '+existing.length+' definierten Civ-Farbpaare aus dem zusammengeführten Modbestand, einschließlich Basisspiel, DLCs und weiterer Mod-Civs. Das garantiert nicht, dass jede Kombination gleichzeitig auswählbar ist. Die Berechnung dient der Vorauswahl; Kartenansicht, Einheiten und Farbsehschwächen sind noch nicht getestet.\n\n## Vorgeschlagene Änderungen\n\n| Civ | Primär | Sekundär | Begründung |\n|---|---|---|---|\n';
  for(const c of proposed)if(choices[c.Civ]){const q=choices[c.Civ];md+=`| ${names[c.Civ]} | ${q[0]} | ${q[1]} | **${q[2]}:** ${q[3]} |\n`;}
  md+='\nBeibehalten: Bingus (Rosa/Violett), Atlantis (Gold/Petrol), Qin (Schwarz/Rot), Triumvirat (Gold/Weinrot), R’lyeh (Mint/Dunkelgrün), Minecraft (Schwarz/Grün). Atlantis und Triumvirat behalten zwar Gold als Primärfarbe, ihre vollständigen Paare unterscheiden sich durch Petrol bzw. Weinrot.\n\n## Abstand zu bestehenden Civs\n\nCIELAB D65, ΔE76, quadratischer Mittelwert beider Farbabstände; größer bedeutet hier weiter entfernt. Primär und Sekundär haben gleiches Gewicht. Dieser Wert ist keine verbindliche Wahrnehmungs- oder Lesbarkeitsgrenze. Die rechte Spalte berücksichtigt alle Vorschläge gleichzeitig.\n\n| Unsere Civ | Nächster Nachbar aktuell | Abstand | Nächster Nachbar im Vorschlag | Abstand |\n|---|---|---:|---|---:|\n';
  for(let i=0;i<current.length;i++){const a=closest(current[i],existing),b=closest(proposed[i],world);md+=`| ${names[current[i].Civ]} | ${a.name} | ${a.distance.toFixed(1)} | ${b.name} | ${b.distance.toFixed(1)} |\n`;}
  md+='\nTikal/Olmeken liegen aktuell bei '+pairDistance(current.find(c=>c.Civ==='TIKAL'),current.find(c=>c.Civ==='OLMEC')).toFixed(1)+' und mit diesem Vorschlag bei '+pairDistance(proposed.find(c=>c.Civ==='TIKAL'),proposed.find(c=>c.Civ==='OLMEC')).toFixed(1)+'. Pokémon/Norsk und Oregon/Hittite bleiben relativ nahe Nachbarn; die Vorschau macht diese Restkonflikte sichtbar.\n\n## Historische und gestalterische Bezugspunkte\n\nDie Hex-Werte sind neue Designentscheidungen. Material- und Wappensymbolik belegt keine exakte historische Staatsflagge.\n\n- [Met: olmekische Jade-Ohrpflöcke](https://www.metmuseum.org/art/collection/search/316286) und [Jade in Mesoamerika](https://www.metmuseum.org/pt/essays/jade-in-mesoamerica): Bedeutung von Grünstein.\n- [Met: Maya-Figur mit Maya-Blau und Hämatit](https://www.metmuseum.org/art/collection/search/312915): Blau als kultureller Bezug, nicht als nachgewiesene Flaggenfarbe Tikals.\n- [Museum Bukarest: walachische Urkunden](https://muzeulbucurestiului.ro/en/pergamente-din-patrimoniul-muzeului-municipiului-bucuresti-2/): Wappenadler sowie schwarze Tinte und Gold in der Urkundengestaltung. Kein Beleg für eine schwarz-goldene Flagge Vlads III.\n- [National Park Service: McLoughlin und Fort Vancouver](https://www.nps.gov/people/johnmcloughlin.htm): Pelzhandel, Landwirtschaft und Oregon Country als Bezug für Braun/Grün.\n- [Pokémon](https://www.pokemon.com/): Gelb/Blau als Anlehnung an die Wortmarke; keine offizielle Farbvorgabe für den Mod.\n';
  await fs.writeFile(path.join(root,'COLOR-PROPOSAL.md'),md);
  return {compared:existing.length,changed:Object.keys(choices),applied:false};
}
