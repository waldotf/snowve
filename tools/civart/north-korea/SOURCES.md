# North Korea art sources

The built-in ImageGen tool produced the diplomacy scene, Dawn of Man painting, Education Center icon and Tokwon icon for this mod. The leader portrait is cropped from the diplomacy scene. Tokwon uses Tibet's existing improvement model on the map.

The North Korea emblem uses a five-point star mask, drawn for this mod. The full-color medal is a red star on a light disc. The alpha atlas supplies the star shape for team-colored UI markers.

Rebuild with `python tools/civart/build_civ_art.py tools/civart/north-korea/civart.json`.

## ImageGen prompts

### Kim Il-sung

Use case: historical-scene. Create a wide 16:9 static diplomacy screen illustration for a Civilization V custom civilization. Historically recognizable Kim Il-sung in his late fifties, neat swept-back dark hair, broad face, sober charcoal Mao suit with a small red lapel pin, waist-up at center, head entirely in frame with room for cropping a square portrait from the center. His expression is composed and observant, hands relaxed, eye-level. Behind him a restrained early-1970s Pyongyang government reception hall with dark wood, warm desk lighting, pale stone columns, muted red drapery and a distant view of the Taedong River through tall windows. Painterly realism, textured strategy-game historical key art, atmospheric and dignified without heroic propaganda. No lettering, border, watermark, other people, or UI.

### Dawn of Man

Use case: historical-scene. Landscape 16:9 painted Civilization V Dawn of Man loading-screen illustration for North Korea. Broad view of mid-20th-century Pyongyang on the Taedong River from a hillside at dawn, reconstructed low-rise neighborhoods, one monumental stone civic building and a bridge, distant layered Korean mountains, misty blue river against amber morning light, a grounded historical interpretation. Large shapes and readable composition, painterly historical strategy-game art, no lettering, no UI, no framing, no people in foreground. The scene should feel visually distinct from the diplomacy hall.

### Education Center

Use case: stylized-concept. Single square painted icon source for a Civilization V building atlas, centered compact three-quarter view of a mid-century Pyongyang university education center. Simplified symmetrical two-wing pale stone institutional building, dark roof, broad steps and a red accent over the entrance, soft pine-green landscape and warm muted blue sky. The silhouette must read at 45 pixels and stay completely within the central 70 percent so a circular crop is safe. Painterly game-icon lighting, no lettering or border, no UI, no people.

### Tokwon

Use case: stylized-concept. Single square painted icon source for a Civilization V improvement atlas. A small traditional Korean Buddhist monastic pavilion inspired by Tokwon: deep green curved tiled roof, muted vermilion posts, low stone terrace and rocky Korean hills as backdrop. Distinct green silhouette readable at 45 pixels, entire pavilion inside central 70 percent for circular crop. Painterly game-icon lighting, clear separation between architecture and backdrop, no writing, no UI, no people. This is a menu icon, not a 3D game model.
