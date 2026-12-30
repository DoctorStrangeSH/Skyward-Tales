# Skyward Tales — Art Guide

## Western meadow

The owner supplied the original `New Sprites/Skyward_Tales_All_Sprites.zip` pack. The cart, signpost, lantern, planters, cottage, chest, foliage and VFX cutouts, along with eight traveller directions, come from this collection. The new orchard sheet, suspension bridge, cloud sea and eleven creature sheets are original AI-generated art for Skyward Tales, guided by the supplied game reference. See `scripts/meadow_art.gd` for the tree crops and painted widths.

Rebuild the Greenreach map with `godot --script res://tools/capture_meadow_map.gd` on a graphical display after changing scenery. Reimport the result before capturing gameplay. The map uses the same scene, ground shader, cliff edges and sky as the game.

## Creature portraits and combat poses

Eleven original AI-generated RGBA sprite sheets in `bestiary/` each contain four creatures in four poses. The columns show the resting pose, stride, anticipation and attack. Source paintings face left. The runtime mirrors them, applies continuous motion and generates separate mipmaps for each trimmed pose. Preserve the transparent space for horns, wings and trails.

The row order and pixel bounds are in `scripts/beast_atlas.gd`. Adjust `REGIONS` when replacing a painting. The bounds are measured in source pixels from the top left. Match the planted feet to the origin and use the resting silhouette for all four poses' scale. Verify in combat and in the field guide at both camera zoom levels.

## Hero equipment and icons

Hero selection and portraits share the animated traveller in `scripts/hero_tableau.gd`. The two 5 × 5 painted icon sheets use row-major indices in `scripts/ui_atlas.gd`. Keep legacy icon files for small world props and data-driven item IDs.

The outfits use `world_hd/travellers/mantles.svg`, three weapon sprites from the supplied art collection and `shaders/traveller.gdshader`. Check alignment in all eight directions when changing the base animation or the grip points.

## One approved style

The owner's floating forest-island reference is the fixed master: detailed
three-quarter top-down fantasy pixel art, rich foliage, mossy grey/violet
stone, sunlit grass, cool shadows and warm windows. Dark plum panels and
aged gold frames keep the HUD legible above bright foliage.
Do not generate alternative styles or several options unless requested.

Current direction: [ART_DIRECTION](../docs/ART_DIRECTION.md).
Godot editing: [ISLAND01_EDITING](../docs/ISLAND01_EDITING.md).

## Sources and reproducible builds

Approved original PNGs are retained in assets/New Sprites archives.
Do not replace detailed approved art with primitive placeholders.

The first island is rebuilt with:

    python3 tools/art/island01_polish.py

Pinned dependencies: Pillow 11.3.0, numpy 2.2.6, scipy 1.15.3.
This rebuild uses the tracked approved archive, existing cloud art and region
geometry. It needs no untracked assets/incoming pack. It writes the Greenreach
ground, southern sky, minimap, oak and birch variants, bank stones and an input/output checksum manifest.

The broader legacy HD generator still requires its original local incoming
pack. Do not confuse that older requirement with the self-contained first-island
rebuild. Generated art changes must include the recipe and resulting assets.

## Title, portraits and interface

The new AI-generated illustrations in `assets/ui/` are source assets.
Keep the left part of `skyward_dusk.png` clear for the title and menu.
`starfall.png` opens the prologue and provides the night sky on the map.
`faces.png` is a four-column, four-row sheet in the order specified by
`scripts/face_atlas.gd`. The chibi animations remain separate.

The following scripts copy the original PNGs from the owner's tracked
ZIP files. Run them from the repository root to reproduce the new
village decorations and HUD icons. Then import the project in Godot.

    sh tools/art/extract_skies.sh
    sh tools/art/extract_greenreach.sh
    sh tools/art/extract_hud.sh
    godot --headless --import

Cinzel, Alegreya and Alegreya SC ship with their SIL Open Font Licenses
in `assets/fonts/`. Include those licenses with redistributed builds.

## Runtime and scenes

- Base viewport 640×360. HD world textures use two texture pixels per world
  pixel and are displayed at half scale. Preserve source detail and anchors.
- World scenery and actors are y-sorted. Ground is at z -100.
- Greenreach roads use widths in world pixels. Orchard variants include a
  flowering canopy and apple trees. Outdoor zoom is 1.0. Building scale
  also applies to the minimap and window lights.
- Six local villager illustrations use a small breathing and walking cycle.
  Combat companions keep their original eight-direction sprite sheets.
- Final screen grading samples with Nearest and stays on CanvasLayer 1;
  HUD is on layer 2, preserving text and status-bar readability.
- Greenreach's southern sky has no baked waterfalls. CliffRim owns cliffs;
  scenes/regions/greenreach_waterfalls.tscn owns its editable water.
- scenes/props/island_waterfall.tscn is tool-enabled. Keep texture grain at
  world scale when resizing. Animation pauses with gameplay.
- Directional actors require eight actual views, including proper backs.
  Do not rotate a flat front-facing drawing into eight directions.

## Review

Rebuild, import, run relevant checks and capture the actual game at 1920×1080.
Use the same camera and time of day when comparing. Do not label a mockup as
an in-game capture. Keep one current style, rather than accumulating alternatives.
