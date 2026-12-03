"""Stage converted wonder assets and register them in this MP modpack.

Registration goes through a loose copy of BNW's Civ5ArtDefines_Expansion2_Wonders.xml
(see README: the package's own <WonderDefines> is never read by the game).

Only repository files are written. The installed game is never modified.
"""
from pathlib import Path
import hashlib
import json
import re
import shutil
import struct
import xml.etree.ElementTree as ET
from PIL import Image

ROOT=Path(__file__).resolve().parent
REPO=ROOT.parents[1]
DEST=REPO/'Mods/Skirmish Mod/Building Art/Wonders'
MODELS={
    'nine_garrisons':'BUILDING_NINE_GARRISONS',
    'althing':'BUILDING_ALTHING',
    'huey_teocalli':'BUILDING_LAKE_WONDER',
    'tintagel_castle':'BUILDING_TINTAGEL',
    'via_appia':'BUILDING_APPIAN',
}
from materials import ATLAS
from export_br2 import ART_SCALE, BR2_SCALE
GROUND_TEXTURES=('SkirmWonder_GroundSREF.dds','SkirmWonder_GroundHeight.dds')
DEFINES=DEST/'Civ5ArtDefines_Expansion2_Wonders.xml'
BEGIN=b'\t<!-- SKIRM CUSTOM WONDERS BEGIN: added by tools/wonder-models/package_wonders.py -->\r\n'
END=b'\t<!-- SKIRM CUSTOM WONDERS END -->'


def save_dds_mips(im,target):
    import io
    level=im.convert('RGBA'); payload=[]; header=None
    while True:
        stream=io.BytesIO();level.save(stream,format='DDS');raw=stream.getvalue()
        assert raw[:4]==b'DDS ' and len(raw)==128+level.width*level.height*4
        if header is None: header=bytearray(raw[:128])
        payload.append(raw[128:])
        if level.size==(1,1): break
        level=level.resize((max(1,level.width//2),max(1,level.height//2)),Image.Resampling.LANCZOS)
    struct.pack_into('<I',header,8,struct.unpack_from('<I',header,8)[0]|0x20000)
    struct.pack_into('<I',header,28,len(payload))
    struct.pack_into('<I',header,108,0x401008)
    target.write_bytes(bytes(header)+b''.join(payload))


def register_art(art,bnw_defines=None):
    """Write our WonderArtInfos into the loose copy of BNW's wonder art defines.

    New art types only work this way: the game ignores <WonderDefines> in this
    package, but a loose file named like an official one replaces it. The copy
    keeps BNW's own entries byte for byte; ours sit between the markers.
    """
    base=DEFINES.read_bytes() if DEFINES.exists() else Path(bnw_defines).read_bytes()
    base=re.sub(re.escape(BEGIN)+rb'.*?'+re.escape(END)+rb'\r\n',b'',base,flags=re.S)
    assert base.count(b'</WonderArtInfos>')==1
    block=BEGIN
    for entry in art:
        tag=entry.findtext('Type');state=entry.find('WonderArtState')
        block+=(f'\t<WonderArtInfo>\r\n\t\t<Type>{tag}</Type>\r\n\t\t<WonderArtState state="Any">\r\n'
                f'\t\t\t<fScale>{state.findtext("fScale")}</fScale>\r\n\t\t\t<Granny>{state.findtext("Granny")}</Granny>\r\n'
                '\t\t</WonderArtState>\r\n\t</WonderArtInfo>\r\n').encode()
    block+=END+b'\r\n'
    data=base.replace(b'</WonderArtInfos>',block+b'</WonderArtInfos>')
    ET.fromstring(data)
    DEFINES.write_bytes(data)


def main(converted=None,bnw_defines=None):
    converted=ROOT/'.toolchain/release-gr2' if converted is None else converted
    for name in MODELS:
        if not (converted/f'Skirm_{name}.gr2').exists():
            raise FileNotFoundError('Missing converted model: '+name)
    DEST.mkdir(parents=True,exist_ok=True)
    with Image.open(ROOT/'assets/nine_garrisons/diffuse.png') as diffuse:
        save_dds_mips(diffuse,DEST/'SkirmWonder_Diffuse.dds')
    # BuildingShader SREF is a conservative low-reflectance map, not the generic
    # source normal/height maps. Those remain authoring assets only.
    save_dds_mips(Image.new('RGB',ATLAS,(16,16,16)),DEST/'SkirmWonder_SREF.dds')
    # The ground decals' LandmarkShader also samples a spec and a height map: flat and dull.
    save_dds_mips(Image.new('RGB',(16,16),(10,10,10)),DEST/GROUND_TEXTURES[0])
    save_dds_mips(Image.new('RGB',(16,16),(128,128,128)),DEST/GROUND_TEXTURES[1])
    art=ET.Element('WonderArtInfos')
    manifest=[]
    for name,building in MODELS.items():
        stem='Skirm_'+name
        shutil.copyfile(converted/(stem+'.gr2'),DEST/(stem+'.gr2'))
        for src,suffix in (('ground.png','_Ground.dds'),('ground_hb.png','_GroundHB.dds')):
            with Image.open(ROOT/'assets'/name/src) as ground:
                save_dds_mips(ground,DEST/(stem+suffix))
        # Like the DLC wonders built on the same template: no decision tree, every texture listed.
        asset=ET.Element('Asset')
        ET.SubElement(asset,'Mesh',file=stem+'.gr2',source='Max')
        for tex in ('SkirmWonder_Diffuse.dds','SkirmWonder_SREF.dds','Unit_Irradiance.dds',
                    'Unit_Environment_Sharp.dds','Unit_Environment_Dull.dds',
                    stem+'_Ground.dds',stem+'_GroundHB.dds')+GROUND_TEXTURES:
            ET.SubElement(asset,'Texture',file=tex,source='Max')
        ET.indent(asset)
        ET.ElementTree(asset).write(DEST/(stem+'.fxsxml'),encoding='utf-8',xml_declaration=True)
        entry=ET.SubElement(art,'WonderArtInfo')
        tag='SKIRM_WONDER_'+name.upper()
        ET.SubElement(entry,'Type').text=tag
        state=ET.SubElement(entry,'WonderArtState',state='Any')
        ET.SubElement(state,'fScale').text=str(ART_SCALE)
        ET.SubElement(state,'Granny').text=stem+'.fxsxml'
        manifest.append({'building':building,'art_define':tag,'file':stem+'.gr2',
            'sha256':hashlib.sha256((DEST/(stem+'.gr2')).read_bytes()).hexdigest(),
            'template':'Mausoleum of Halicarnassus (DLC_06)',
            'states':{'UnderConstruction':'HB_Halicarnassus','Constructed':'Halicarnassus',
                      'Ground':'Ground','UnderConstructionGround':'HB_Ground','TreeCut':'Tree_Cutter'},
            'source_to_gr2_scale':round(BR2_SCALE,4),'art_scale':ART_SCALE,'in_game_visual_test':'pending'})
    register_art(art,bnw_defines)
    # Byte edits keep the large combined game database file's formatting intact.
    db=REPO/'Override/CIV5Units.xml';data=db.read_bytes()
    for name,building in MODELS.items():
        marker=('<Type>'+building+'</Type>').encode()
        assert data.count(marker)==1,building
        center=data.index(marker);lo=data.rfind(b'<Row',0,center);hi=data.index(b'</Row>',center)+6
        row=data[lo:hi]
        a=row.index(b'<ArtDefineTag>')+len(b'<ArtDefineTag>');b=row.index(b'</ArtDefineTag>',a)
        updated=row[:a]+('SKIRM_WONDER_'+name.upper()).encode()+row[b:]
        updated=re.sub(rb'</ArtDefineTag>[ \t]+(?=\r?\n)',b'</ArtDefineTag>',updated)
        data=data[:lo]+updated+data[hi:]
    db.write_bytes(data)
    # The game never reads a <WonderDefines> file of this package (tested in game).
    assert b'<WonderDefines>' not in (REPO/'MPModsPack.Civ5Pkg').read_bytes()
    (ROOT/'game-assets-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print('Staged and registered five wonder GR2 assets in the repository modpack')


if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser();p.add_argument('--converted',type=Path)
    p.add_argument('--bnw-defines',type=Path,help="Assets/DLC/Expansion2/Buildings/Wonders/"
                   "Civ5ArtDefines_Expansion2_Wonders.xml, only needed if the repository copy is missing")
    a=p.parse_args()
    main(a.converted,a.bnw_defines)
