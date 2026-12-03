"""Check the packaged art references, DDS mip chains and native GR2 round-trip."""
import argparse
import hashlib
import json
import re
from pathlib import Path
import struct
import subprocess
import xml.etree.ElementTree as ET
from materials import ATLAS
from package_wonders import ROOT,REPO,DEST,MODELS,DEFINES


def verify(native=False):
    manifest=json.loads((ROOT/'game-assets-manifest.json').read_text())
    assert len(manifest)==5
    definitions=ET.parse(DEFINES).getroot()
    # BNW's own eight wonders must stay in the replacing copy, or they lose their art.
    bnw={'ART_DEF_BUILDING_UFFIZI','ART_DEF_BUILDING_GLOBE_THEATER','ART_DEF_BUILDING_BROADWAY',
         'ART_DEF_BUILDING_INTERNATIONAL_SPACE_STATION','ART_DEF_BUILDING_PARTHENON','ART_DEF_BUILDING_PRORA',
         'ART_DEF_BUILDING_RED_FORT','ART_DEF_BUILDING_BOROBUDUR'}
    types=[e.findtext('Type') for e in definitions]
    assert bnw<=set(types) and len(types)==len(bnw)+len(MODELS)
    pkg=ET.parse(REPO/'MPModsPack.Civ5Pkg').getroot()
    assert pkg.find('WonderDefines') is None
    db=ET.parse(REPO/'Override/CIV5Units.xml').getroot()
    buildings={b.findtext('Type'):b for b in db.findall('./Buildings/Row')}
    sources={e['name']:e for e in json.loads((ROOT/'manifest.json').read_text())}
    half={e['completed_model']:e for e in json.loads((ROOT/'construction-manifest.json').read_text())}
    reports=[]
    builtins={'Unit_Irradiance.dds','Unit_Environment_Sharp.dds','Unit_Environment_Dull.dds'}
    for name,building in MODELS.items():
        tag='SKIRM_WONDER_'+name.upper()
        assert buildings[building].findtext('ArtDefineTag')==tag
        matches=[e for e in definitions if e.findtext('Type')==tag]
        assert len(matches)==1
        state=matches[0].find('WonderArtState')
        assert state.get('state')=='Any' and float(state.findtext('fScale'))>0
        asset=ET.parse(DEST/state.findtext('Granny')).getroot()
        gr2=DEST/asset.find('Mesh').get('file')
        assert gr2.exists() and gr2.stat().st_size>4096
        entry=next(e for e in manifest if e['building']==building)
        assert hashlib.sha256(gr2.read_bytes()).hexdigest()==entry['sha256']
        # Halicarnassus-template wonders, like the DLC wonders, carry no decision tree.
        assert asset.find('DecisionTree') is None
        listed={t.get('file') for t in asset.findall('Texture')}
        assert {f'Skirm_{name}_Ground.dds',f'Skirm_{name}_GroundHB.dds'}<=listed
        for tex in asset.findall('Texture'):
            assert tex.get('file') in builtins or (DEST/tex.get('file')).is_file()
        report={'building':building,'sha256':entry['sha256'],'reference_checks':'passed'}
        if native:
            exe=ROOT/'.toolchain/nexus-buddy/NexusBuddy/bin/Release/Gr2Convert.exe'
            result=subprocess.run([str(exe),'--inspect-contained',str(gr2)],text=True,capture_output=True,timeout=60)
            if result.returncode: raise RuntimeError(result.stdout+result.stderr)
            output=result.stdout
            expected={name:sources[name]['triangles'],name+'_hb':half[name]['triangles'],
                      'Ground':2,'HB_Ground':2,'Tree_Cutter':2}
            assert 'MODELS=5 MESHES=5' in output
            assert 'Loaded wonder strings' not in output
            for stem,count in expected.items():
                assert f'MESH {stem} verts=' in output
                assert f'tris={count}' in output
            assert output.count('MATERIAL SkirmWonderAtlas shader=BuildingShader')==2
            assert len(re.findall(r'shader=LandmarkShader\s',output))==2
            assert output.count('shader=LandmarkShader_Stencil')==1
            report.update({'native_round_trip':'passed_without_gsd','construction_triangles':expected[name+'_hb'],
                           'constructed_triangles':expected[name],'ground_decal_triangles':2,'tree_cut_triangles':2})
        reports.append(report)
        print(name+': packaged references'+(' and native round-trip' if native else '')+' passed')
    for name in ('SkirmWonder_Diffuse.dds','SkirmWonder_SREF.dds'):
        data=(DEST/name).read_bytes()
        assert data[:4]==b'DDS '
        height,width=struct.unpack_from('<II',data,12)
        assert (width,height)==ATLAS
        levels=struct.unpack_from('<I',data,28)[0]
        assert levels==11
        expected=128+sum(max(1,width>>i)*max(1,height>>i)*4 for i in range(levels))
        assert len(data)==expected
    print('Both DDS textures have complete 11-level mip chains')
    if native:
        (ROOT/'native-verification.json').write_text(json.dumps({'in_game_visual_test':'pending','checks':reports},indent=2)+'\n')


if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--native',action='store_true')
    verify(p.parse_args().native)
