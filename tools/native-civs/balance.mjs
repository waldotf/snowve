import {execFileSync} from 'node:child_process';
import fs from 'node:fs/promises';
import path from 'node:path';

// Reapply the original trait/schema implementation recovered from the Dracula test build.
export async function applyBalance(sourceRoot, repoRoot) {
  execFileSync('git',['apply','--unsafe-paths','--directory='+sourceRoot.replaceAll('\\','/'),path.join(repoRoot,'tools/native-civs/wallachia-unhappiness.patch')],{cwd:repoRoot});
  await applyPopulation(sourceRoot);
}

export async function applyPopulation(sourceRoot) {
  const replaceOnce = (text, old, next) => {
    if (text.split(old).length !== 2) throw new Error('Unexpected source anchor: '+old.slice(0,100));
    return text.replace(old,next);
  };
  const file=path.join(sourceRoot,'CvGameCoreDLL_Expansion2/CvPlayer.cpp');
  const original=(await fs.readFile(file)).toString('latin1');
  let text=original.replaceAll('\r\n','\n');
  text=replaceOnce(text,'\tpCity->SetSettlerFoundedOrder(GetNumCitiesFounded());',
    '\tpCity->SetSettlerFoundedOrder(GetNumCitiesFounded());\n\t// Legalism: first two founded expansions, independently of when the policy is adopted.\n\tif (GetNumCitiesFounded() >= 2 && GetNumCitiesFounded() <= 3 &&\n\t    GetPlayerPolicies()->HasPolicy((PolicyTypes)GC.getInfoTypeForString("POLICY_LEGALISM")))\n\t    pCity->changePopulation(1);');
  text=replaceOnce(text,'\t\tprocessPolicies(eIndex, bNewValue ? 1 : -1);',
    '\t\tprocessPolicies(eIndex, bNewValue ? 1 : -1);\n#ifdef SKIRM_TRADITION\n\t\tif (bNewValue && eIndex == GC.getInfoTypeForString("POLICY_LEGALISM"))\n\t\t{\n\t\t\tint iLoop;\n\t\t\tfor (CvCity* city = firstCity(&iLoop); city; city = nextCity(&iLoop))\n\t\t\t{\n\t\t\t\tconst int order = city->GetSettlerFoundedOrder();\n\t\t\t\tif (city->getOriginalOwner() == GetID() && order >= 2 && order <= 3)\n\t\t\t\t\tcity->changePopulation(1);\n\t\t\t}\n\t\t}\n#endif');
  await fs.writeFile(file,Buffer.from(original.includes('\r\n')?text.replaceAll('\n','\r\n'):text,'latin1'));
}
