Snowve
===============


# Overview

This snowve repo is a collection of mods for the Civilization V game. Different branches may hold different mods that are entirely distinct.

## Branches

- `snowve`: the production version of the snowve mod, the main one maintained in this repo
- `snowve-dev`: the development branch for snowve
- `ffa`: an external mod kept here for mod switching
- `skirm`: a teamer variant modded and developed externally
- `sleeping-mod` a high tempo ffa mod

## Development

The implementation of features can be split between the XML, lua, and C++. In general, when a feature can be implemented in XML, prefer this approach.

The main XML files to use as a reference for the current implementations are `Override\CIV5Units.xml` and `Override\CIV5Units_Mongol.xml`. The last definition in these files are the final override and what will actually take effect.

If a change is made, please update the documentation of the feature in the CIV5Units_Mongol.

## Working with new wonder/unit art (DDS pipeline)

Art for wonders lives in `UI/Wonders/*.dds` and is wired up through `IconTextureAtlases` (one row per icon size, `Atlas` name referenced by the building's `IconAtlas` field) plus the building's `WonderSplashImage` field. A new wonder needs 5 icon sizes (256/128/80/64/45) and 1 splash image.

Style: this mod's wonder art is a painted/illustrated look, not photographic. If the source reference is a photo, run it through a painterly stylization pass first (edge-preserving smoothing + local-neighborhood oil-paint quantization + slight desaturation/warm grade + subtle canvas noise + gentle vignette) before building the DDS files. If the source is already a painted illustration, a much lighter pass of the same pipeline is enough - don't over-process it.

Icon format (`*_iconNN.dds`, NN = 256/128/80/64/45):
- Uncompressed 32-bit BGRA, full mipmap chain down to 1x1.
- The circular badge look (e.g. Lockheed Martin, Nan Madol) comes from REAL alpha-channel transparency on a square image, not a painted dark vignette. Build a radial alpha mask: alpha=1 inside r0, feathers to 0 at r1, where r0/r1 are fractions of the half-icon-width. Current finalized values: r0=0.70, r1=0.85 (this was tuned down from an initial 0.90/0.99 after in-game feedback that the icon read too large/the border needed more inward buffer - don't go back to a larger radius without new feedback).
- Header gotcha: don't trust the DDS spec defaults. A spec-valid uncompressed-RGBA header using `DDSD_PITCH` + per-row pitch will NOT necessarily match what this game's loader expects. The proven-working convention (verified byte-for-byte against `nan_madol_iconNN.dds`) uses `DDSD_LINEARSIZE` instead of `DDSD_PITCH` in `dwFlags` (flags = 0x000A1007), with `dwPitchOrLinearSize` set to the TOTAL byte size of the base mip level (width*height*4), not the row pitch. `dwCaps` = 0x401008 (TEXTURE|COMPLEX|MIPMAP). Pixel format: `dwFlags`=0x41 (RGB|ALPHAPIXELS), 32bpp, masks R=0x00FF0000 G=0x0000FF00 B=0x000000FF A=0xFF000000.

Splash format (`*_splash.dds`):
- 972x568, DXT3 (BC2) compressed, no mipmaps.
- ImageMagick's `convert` CANNOT write true DXT3 - it silently substitutes DXT5 regardless of the `dds:compression=dxt3` define (verified by testing every case-variant of the define). You have to hand-write a BC2/DXT3 encoder (per 4x4 block: 8 bytes explicit 4-bit alpha + 8 bytes BC1-style min/max endpoint color block). A vectorizable numpy implementation exists in a previous session's scratch work if you need a starting point - otherwise rebuild it, it's a well-documented format.
- Header: `dwFlags`=0x00081007 (CAPS|HEIGHT|WIDTH|PIXELFORMAT|LINEARSIZE), `dwPitchOrLinearSize`=width*height (1 byte/pixel), `dwCaps`=0x1000 (TEXTURE only, no mipmap/complex flags), pixel format `dwFlags`=0x4 (FOURCC), FourCC=`DXT3`. Verified against `Mods/Lekmod (v 1)/New Wonders/Templo_splash.dds`, a known-working reference - match it byte-for-byte in the header, including the (spec-redundant but present in the reference) RGBBitCount=24 and RGB bitmasks.

General rule: whenever building a new DDS file, byte-compare the 128-byte header against an existing DDS file of the same kind that is confirmed working in-game (e.g. `struct.unpack` both and diff the fields) rather than trusting the DDS spec in the abstract. Multiple "Unable to load texture" bugs this project hit were caused by spec-valid-but-not-matching-this-loader header choices (PITCH vs LINEARSIZE flag, wrong caps, etc), not by malformed files.

Workflow: get the reference image into the conversation (ask the user to attach it directly if a URL can't be fetched), do all image processing in the cloud workspace (not on the user's machine), then send the finished `.dds` files back and write them into `UI/Wonders/` on the user's machine via the device bridge.

Text edits to these XML files (and to `CIV5Units_Mongol.xml`) should be done as byte-exact CRLF-preserving replacements (read/write in binary, assert the anchor string is unique before replacing, assert the resulting length change) rather than naive line-based text tools, since these files use `\r\n` line endings and `\t` indentation throughout.


## Mountain-tile yields for buildings (correction)

A previous version of this file (and the initial Maragheh Observatory implementation) claimed that yield from Mountain tiles needs a DLL change, because Building_TerrainYieldChanges explicitly excludes Mountain terrain in CvPlot.cpp (the check is `!isMountain()`). That exclusion is real, but there is an XML-only workaround already used in this mod: Building_FeatureYieldChanges (BuildingType/FeatureType/YieldType/Yield) is NOT subject to that exclusion, and mountain natural wonders (Ararat, Fuji, Kilimanjaro, Uluru, Mesa, Mt. Sinai, Mt. Kailash, Sri Pada, Potosi, Gibraltar, Volcano) are Feature-typed tiles. See the BUILDING_ARARAT rows in Building_FeatureYieldChanges (and BUILDING_MARAGHEH, added the same way) for the pattern: one row per FeatureType per YieldType, granting the yield only when the city actually works that specific tile. This only covers mountain natural wonders, not generic Mountain terrain tiles, but it is the established convention here for mountain-flavored wonders, and it needs no DLL rebuild.

Do not put mountain-flavor yields directly on the building via Building_YieldChanges (a flat, unconditional bonus) unless that is explicitly what is wanted; prefer Building_FeatureYieldChanges on the same tiles BUILDING_ARARAT uses when the ask is yield-from-worked-mountains.


## Anchor-based Row insertion: a real corruption bug and how to avoid it

When inserting a brand-new Row into an existing table by anchoring on text near the end of an existing row (rather than the table's own closing tag), the anchor MUST start at or after that row's closing </Row> tag. Anchoring on a row's last few field VALUES (e.g. its last 2-3 columns before </Row>) and inserting new content before that anchor will insert the new Row INSIDE the existing, still-open <Row> element as a nested child, instead of as a sibling after it.

This is well-formed XML (a plain parser / ET.parse will NOT catch it, since nested elements are syntactically legal) but it silently breaks the game's DB-style importer - the Civilopedia is where this surfaced. Symptom: the new building's fields appear to be present in the file, but the previous building's row now contains a nested <Row>, and the previous building's last few fields end up orphaned after the nested row instead of properly closing it.

How to check for this after any Row-insertion edit: parse the file and track a running depth counter over <Row> / </Row> tokens - depth should return to exactly 0 at end of file and should never exceed 1 while inside a table (i.e. no Row should ever be nested inside another Row). A quick python one-liner with re.finditer over <Row>|</Row> and a running counter catches this immediately; do this as a matter of course after any XML edit that inserts a new Row near an existing one, not just when something is reported broken.

Safer anchor choice: prefer anchoring on the TABLE's own closing tag (e.g. `</Buildings>`) when appending near the end of a table - this is unambiguous and can never land inside another row. If inserting a new row immediately after a SPECIFIC existing row (not just at the end of the table), anchor on that row's full closing `</Row>` tag plus enough of what follows it to stay unique, never on field values that appear before the close.
