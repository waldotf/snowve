# Call of Duty artwork

Branch: `art/call-of-duty`. Custom, AI-generated MW2-inspired fan artwork;
these are not extracted or official Activision assets. Built-in Imagegen was
used for both source PNGs. The selected Wiki downloads were blocked and were
not imported. No external artwork license is asserted by this provenance note.

## Files and integration

- `source/icons.png`: six square cells, left to right, top to bottom: winged
  skull/dagger civ emblem, classic Captain Price, crossbow with circular arrows,
  headset/player lobby, tactical insertion flare, nuclear missile/trefoil.
- `source/price.png`: landscape Captain Price illustration.
- `source/cells/cell0.png` .. `cell5.png`, `source/emblem.png`: cut from
  `icons.png` by `split_icons.py` (the emblem is the winged skull, alpha from
  brightness).
- `preview.png`: actual circular atlas at 256 pixels per icon.
- Runtime DDS files and `CodPrice_Scene.xml` are under
  `Mods/Lek Mod/Civilization Art/CallOfDuty/`.
- `Override/CIV5Units.xml` binds the civ, leader, unique unit, lobby,
  killstreak helper and both promotions to the new atlases. The alpha atlas
  supplies the monochrome civ emblem. Existing 3D unit models are retained.
- `CodPrice_Scene.xml` uses the same static FallbackImage mechanism as the
  existing Zenobia scene. It is not an animated leader scene.

Rebuild the icon atlases (needs Pillow):

```
python3 tools/cod-art/split_icons.py
python3 tools/civart/build_civ_art.py tools/cod-art/civart.json
```

The icons are "portrait" cells of the shared civ art builder: the art is cut to
a disc of 67% of the cell with a dark rim, the same size as the other civs'
icons. The first version filled the whole cell and looked too large in game.
The alpha emblem also fills 67%. Atlas cells use indices 0 through 5 in a 4 by
2 texture. Sizes: 256, 128, 80, 64, 48, 45, 32, 24, 22 and 16 pixels.

Rebuild the leader scene and Dawn of Man, and re-apply the XML bindings, with
Windows PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/cod-art/build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/cod-art/apply.ps1
```
The source PNGs are retained so rebuilding needs no network or generation call.

The 360 No-scoper's unit flag (`CodNoScoperFlag_32.dds`, atlas
`COD_NO_SCOPER_FLAG_ATLAS`) is a white crossbow inside a circular arrow, drawn
by `source/flag.py` (no image generation). Rebuild it with:

```
cd tools/cod-art && python3 source/flag.py && cd ../..
python3 tools/civart/build_civ_art.py tools/cod-art/flag.json
```

## Generation prompts

Icons (built-in Imagegen):

> Create a production game asset sheet for a Civilization V Call of Duty fan civilization. EXACT 3 columns by 2 rows equally sized square cells, no gutters, entire image 1536x1024 or any exact 3:2 aspect. Each cell centered with safe 15% margin, no text anywhere. Top left: simplified Task Force 141 inspired white winged skull with dagger emblem on solid dark olive green, clear flat silhouette. Top middle: painterly classic Captain Price portrait, weathered middle aged British soldier with iconic boonie hat and thick moustache, head and shoulders, dark olive battlefield background. Top right: crossbow diagonally with white circular arrow encircling it representing 360 no scope, dark olive background. Bottom left: crisp white gaming headset with three player head silhouettes on dark olive background, lobby icon. Bottom middle: green tactical insertion flare device with glowing smoke, simple recognizable silhouette dark background. Bottom right: white tactical nuke radiation trefoil with small missile silhouette on dark olive background. Cohesive restrained olive black ivory palette, polished Civilization V circular portrait-compatible composition in every square but NO circular borders; fill square. No numbers, lettering, watermarks. Distinct readable silhouettes at small size.

Leader scene (built-in Imagegen):

> Use case stylized-concept. Asset type: Civilization V static diplomacy scene and Dawn of Man illustration for a Call of Duty fan civilization. Wide landscape 16:9 image. Classic Captain John Price from original Modern Warfare trilogy, recognisable weathered face, thick moustache and boonie hat, British special forces combat kit, standing center slightly right, waist-up, looking toward viewer with calm authoritative expression. Atmospheric abandoned military airfield in background, distant helicopter silhouettes and smoke, olive green black desaturated gold palette, painterly realistic Civilization V leader art quality. Face clearly visible and lit, central subject fully contained with generous space around head. No words no logos no UI no watermark.

## Validation status

Source artwork and circular atlas visually inspected. XML parsing, nested-row
checks, atlas uniqueness, DDS headers/payload lengths and file references are
checked locally. No upstream `tests/` checkers are present or claimed.
Actual texture loading and rendering are **not live-game tested**.
Check civ selection, staging/draft list, loading screen, diplomacy, Civilopedia,
city production and promotion icons in a new game before release.
No version bump, install, tag, push or release is part of this change.
