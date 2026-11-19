"""Import the Workshop Warrior Priest model and crop its icon atlases."""

import argparse
from pathlib import Path
import shutil
import sys
import xml.etree.ElementTree as ET

from PIL import Image


HERE = Path(__file__).resolve().parent
SOURCE = HERE / "workshop/empire/Art"
DESTINATION = HERE.parents[2] / "Mods/Skirmish Mod/Civilization Art/Warhammer Empire"
PREFIX = "WHEmpire_"
CUSTOM_TEXTURES = ("BearWarrior.dds", "BearWarrior_sref.dds")
SHADER_TEXTURES = {
    "BaseTextureMap": PREFIX + CUSTOM_TEXTURES[0],
    "SREFMap": PREFIX + CUSTOM_TEXTURES[1],
    "IrradianceCubeMap": "Unit_Irradiance.dds",
    "DullEnvironmentCubeMap": "Unit_Environment_Dull.dds",
    "EnvironmentCubeMap": "Unit_Environment_Sharp.dds",
}


def shader_slots(granny):
    value = granny.value
    meshes = value(granny.info, "Meshes")
    model, = value(granny.info, "Models")
    assert meshes and meshes == [value(binding, "Mesh") for binding in value(model, "MeshBindings")]
    material, = value(granny.info, "Materials")
    for mesh in meshes:
        bindings = value(mesh, "MaterialBindings")
        groups = value(value(mesh, "PrimaryTopology"), "Groups")
        assert bindings and groups
        for group in groups:
            index = value(group, "MaterialIndex")
            assert 0 <= index < len(bindings) and value(bindings[index], "Material") == material

    shader = value(material, "ExtendedData")
    assert value(shader, "ShaderSet") == "UnitShader_Skinned" and not value(shader, "Invisible")
    block = value(shader, "ParameterSet1")
    names = value(block, "ParamNames")
    indices = value(block, "ParamStoreIdx")
    textures = value(block, "ParamDataT")
    return {
        value(name, "String"): textures[value(index, "Int32")]
        for name, index in zip(names, indices)
        if value(name, "String") in SHADER_TEXTURES
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--granny-tools", type=Path, required=True, help="directory containing gr2.py")
    parser.add_argument("--decoder", type=Path, required=True, help="Fell Beast Oodle1 decoder executable")
    args = parser.parse_args()
    sys.path[:0] = [str(args.granny_tools.resolve()), str(HERE.parent)]
    from gr2 import Granny
    from build_civ_art import write_dds

    model_name = "BearWarrior.gr2"
    granny = Granny(SOURCE / model_name, args.decoder.resolve())
    slots = shader_slots(granny)
    assert slots.keys() == SHADER_TEXTURES.keys()
    for usage, slot in slots.items():
        granny.link(granny.field(slot, "String")[0], granny.add_string(SHADER_TEXTURES[usage]))

    model_path = DESTINATION / (PREFIX + model_name)
    granny.save(model_path)
    result = Granny(model_path)
    result_slots = shader_slots(result)
    assert {usage: result.value(slot, "String") for usage, slot in result_slots.items()} == SHADER_TEXTURES

    wrapper_name = "BearWarrior.fxsxml"
    wrapper = (SOURCE / wrapper_name).read_bytes()
    for filename in (model_name, *CUSTOM_TEXTURES):
        wrapper = wrapper.replace(f'file="{filename}"'.encode(), f'file="{PREFIX}{filename}"'.encode())
    asset = ET.fromstring(wrapper)
    assert asset.find("Mesh").get("file") == model_path.name
    assert {node.get("file") for node in asset.findall("Texture")} == set(SHADER_TEXTURES.values())
    (DESTINATION / (PREFIX + wrapper_name)).write_bytes(wrapper)
    for filename in CUSTOM_TEXTURES:
        shutil.copyfile(SOURCE / filename, DESTINATION / (PREFIX + filename))

    atlases = [(f"WarriorPriestAtlas{size}.dds", size, 8) for size in (45, 64, 80, 128, 256)]
    atlases.append(("WarriorPriestAlphaAtlas32.dds", 32, 4))
    for filename, size, grid in atlases:
        with Image.open(SOURCE / filename) as sheet:
            assert sheet.size == (size * grid, size * grid)
            write_dds(sheet.convert("RGBA").crop((0, 0, size, size)), DESTINATION / (PREFIX + filename))

    print("Verified GR2 mesh material bindings and shader textures against the fxsxml.")


if __name__ == "__main__":
    main()
